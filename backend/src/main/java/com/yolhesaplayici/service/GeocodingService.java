package com.yolhesaplayici.service;

import com.yolhesaplayici.dto.GeocodeResultDto;
import com.yolhesaplayici.exception.GeocodingUnavailableException;
import com.yolhesaplayici.exception.ResourceNotFoundException;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.cache.Cache;
import org.springframework.cache.CacheManager;
import org.springframework.http.HttpEntity;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpMethod;
import org.springframework.http.ResponseEntity;
import org.springframework.stereotype.Service;
import org.springframework.web.client.HttpClientErrorException;
import org.springframework.web.client.RestClientException;
import org.springframework.web.client.RestTemplate;

import java.net.URI;
import java.net.URISyntaxException;
import java.net.URLDecoder;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.Objects;
import java.util.Optional;
import java.util.Set;
import java.util.function.LongSupplier;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * Adres arama (anahtarı varsa Geoapify, sonra Nominatim, sonra Photon) ve paylaşılan Google Maps bağlantıları.
 * Arama metni, koordinat, bağlantı ve anahtar loglanmaz; istisna iletileri istek adresini içerdiği için yalnızca hatanın türü yazılır.
 */
@Service
public class GeocodingService {

    private static final String SEARCH_CACHE = "geocodeSearch";
    private static final String REVERSE_CACHE = "geocodeReverse";

    private static final int MIN_QUERY_LENGTH = 2;
    private static final int MAX_QUERY_LENGTH = 200;
    private static final int MAX_REDIRECTS = 3;

    private static final String DEFAULT_LANGUAGE = "tr";
    private static final Set<String> LANGUAGES = Set.of(DEFAULT_LANGUAGE, "en");
    private static final String SHARED_LOCATION_NAME = "Paylaşılan Konum";

    /** Google Maps linklerindeki koordinat biçimleri, öncelik sırasıyla. */
    private static final List<Pattern> COORDINATE_PATTERNS = List.of(
            Pattern.compile("!3d(-?\\d+(?:\\.\\d+)?)!4d(-?\\d+(?:\\.\\d+)?)"),     // yer işaretinin kendisi
            Pattern.compile("@(-?\\d+(?:\\.\\d+)?),(-?\\d+(?:\\.\\d+)?)"),         // harita merkezi
            Pattern.compile("[?&]q=(-?\\d+(?:\\.\\d+)?),(-?\\d+(?:\\.\\d+)?)")     // ?q=lat,lon
    );

    private static final Pattern PLACE_PATTERN = Pattern.compile("/place/([^/?]+)");

    /** Yalnızca bu adreslerdeki kısa linkler için sunucu dışarıya istek atar. */
    private static final Set<String> SHORT_LINK_HOSTS = Set.of("goo.gl", "maps.app.goo.gl");
    private static final String MAPS_HOST = "maps.google.com";
    /** Bu adreslerde yalnızca /maps yolu kabul edilir. */
    private static final Set<String> GOOGLE_HOSTS = Set.of("google.com", "www.google.com");

    private final ExternalServerChain<AddressServer> servers;
    private final RestTemplate noRedirectRestTemplate;
    private final HttpEntity<Void> externalRequest;
    private final CacheManager cacheManager;

    @Autowired
    public GeocodingService(RestTemplate restTemplate, RestTemplate noRedirectRestTemplate,
                            HttpEntity<Void> externalRequest, ExternalCallThrottle throttle, CacheManager cacheManager,
                            ProvinceCenters provinceCenters,
                            @Value("${geoapify.base-url}") String geoapifyUrl,
                            @Value("${geoapify.api-key}") String geoapifyKey,
                            @Value("${nominatim.base-url}") String nominatimUrl,
                            @Value("${photon.base-url}") String photonUrl) {
        this(restTemplate, noRedirectRestTemplate, externalRequest, throttle, cacheManager, provinceCenters, geoapifyUrl,
                geoapifyKey, nominatimUrl, photonUrl, System::nanoTime);
    }

    GeocodingService(RestTemplate restTemplate, RestTemplate noRedirectRestTemplate, HttpEntity<Void> externalRequest,
                     ExternalCallThrottle throttle, CacheManager cacheManager, ProvinceCenters provinceCenters,
                     String geoapifyUrl, String geoapifyKey, String nominatimUrl, String photonUrl, LongSupplier nanoClock) {
        List<AddressServer> addressServers = new ArrayList<>();
        if (!geoapifyKey.isBlank()) {
            addressServers.add(new GeoapifyServer(geoapifyUrl, geoapifyKey.strip(), restTemplate, externalRequest,
                    provinceCenters));
        }
        addressServers.add(new NominatimServer(nominatimUrl, restTemplate, externalRequest));
        addressServers.add(new PhotonServer(photonUrl, restTemplate, externalRequest));
        this.servers = new ExternalServerChain<>("Adres servisi", addressServers, throttle, nanoClock);
        this.noRedirectRestTemplate = noRedirectRestTemplate;
        this.externalRequest = externalRequest;
        this.cacheManager = cacheManager;
    }

    /** @param language 'tr' | 'en'; boş veya desteklenmeyen değer 'tr' sayılır */
    public List<GeocodeResultDto> search(String query, String language) {
        String text = query.strip();
        if (text.length() < MIN_QUERY_LENGTH || text.length() > MAX_QUERY_LENGTH) {
            throw new IllegalArgumentException(
                    "Arama metni " + MIN_QUERY_LENGTH + "-" + MAX_QUERY_LENGTH + " karakter olmalıdır");
        }
        String lang = normalizeLanguage(language);
        Cache cache = cache(SEARCH_CACHE);
        String key = lang + "|" + text;
        CachedResults cached = cache.get(key, CachedResults.class);
        if (cached != null) {
            return cached.results();
        }
        List<GeocodeResultDto> results = servers.firstReply(server -> server.search(text, lang))
                .orElseThrow(GeocodingUnavailableException::new);
        cache.put(key, new CachedResults(results));
        return results;
    }

    public GeocodeResultDto reverse(double lat, double lon, String language) {
        if (!isValidCoordinate(lat, lon)) {
            throw new IllegalArgumentException("Geçersiz koordinat");
        }
        String lang = normalizeLanguage(language);
        Cache cache = cache(REVERSE_CACHE);
        String key = lang + "|" + lat + "|" + lon;
        GeocodeResultDto cached = cache.get(key, GeocodeResultDto.class);
        if (cached != null) {
            return cached;
        }
        GeocodeResultDto result = servers.firstReply(server -> server.reverse(lat, lon, lang))
                .orElseThrow(GeocodingUnavailableException::new);
        cache.put(key, result);
        return result;
    }

    /** Google Maps bağlantısındaki konum; kısa bağlantı önce açılır. */
    public GeocodeResultDto resolveSharedLink(String url) {
        String link = url.strip();
        if (!isSupportedLink(link)) {
            throw new IllegalArgumentException("Yalnızca Google Haritalar bağlantıları desteklenir");
        }
        String longLink = expandShortLink(link);

        Optional<double[]> coordinates = extractCoordinates(longLink);
        if (coordinates.isPresent()) {
            return describe(coordinates.get()[0], coordinates.get()[1]);
        }
        // Koordinat yoksa linkteki yer adı aranır (ör. /place/Kadikoy+Moda/...)
        return extractPlaceName(longLink)
                .flatMap(name -> search(name, DEFAULT_LANGUAGE).stream().findFirst())
                .orElseThrow(GeocodingService::locationNotFound);
    }

    /** Konum bağlantıdan zaten biliniyor: adresi bulunamasa da döndürülür. */
    private GeocodeResultDto describe(double lat, double lon) {
        try {
            GeocodeResultDto address = reverse(lat, lon, DEFAULT_LANGUAGE);
            return new GeocodeResultDto(lat, lon, address.name(), address.displayAddress(),
                    address.city(), address.country());
        } catch (ResourceNotFoundException | GeocodingUnavailableException ex) {
            return new GeocodeResultDto(lat, lon, SHARED_LOCATION_NAME, SHARED_LOCATION_NAME, null, null);
        }
    }

    /** Yönlendirmeler yalnızca desteklenen adreslere ve en çok {@link #MAX_REDIRECTS} kez izlenir. */
    private String expandShortLink(String link) {
        String current = link;
        for (int i = 0; i < MAX_REDIRECTS && isGoogleShortLink(current); i++) {
            String target = redirectTarget(current);
            if (target == null || !isSupportedLink(target)) {
                throw locationNotFound();
            }
            current = target;
        }
        return current;
    }

    private String redirectTarget(String link) {
        try {
            ResponseEntity<Void> response = noRedirectRestTemplate.exchange(
                    URI.create(link), HttpMethod.GET, externalRequest, Void.class);
            return response.getStatusCode().is3xxRedirection()
                    ? response.getHeaders().getFirst(HttpHeaders.LOCATION) : null;
        } catch (HttpClientErrorException ex) {
            return null; // silinmiş veya hatalı kısa bağlantı
        } catch (RestClientException ex) {
            ExternalServerChain.logFailure("Kısa bağlantı servisi", link, ExternalServerChain.reasonOf(ex));
            throw new GeocodingUnavailableException();
        }
    }

    private static ResourceNotFoundException locationNotFound() {
        return new ResourceNotFoundException("Bağlantıda konum bulunamadı");
    }

    private static String normalizeLanguage(String language) {
        String lang = language == null ? "" : language.strip().toLowerCase(Locale.ROOT);
        return LANGUAGES.contains(lang) ? lang : DEFAULT_LANGUAGE;
    }

    private static boolean isValidCoordinate(double lat, double lon) {
        return lat >= -90 && lat <= 90 && lon >= -180 && lon <= 180; // NaN da reddedilir
    }

    private Cache cache(String name) {
        return Objects.requireNonNull(cacheManager.getCache(name), name);
    }

    /** Önbellekte listenin türü belli olsun diye */
    private record CachedResults(List<GeocodeResultDto> results) {}

    /**
     * Linkteki ilk geçerli koordinatı döner: [lat, lon].
     * Her desen için find() yalnızca bir kez çağrılır (eski kodda ikinci çağrı eşleşmeyi kaçırıyordu).
     */
    static Optional<double[]> extractCoordinates(String url) {
        for (Pattern pattern : COORDINATE_PATTERNS) {
            Matcher m = pattern.matcher(url);
            if (m.find()) {
                double lat = Double.parseDouble(m.group(1));
                double lon = Double.parseDouble(m.group(2));
                if (isValidCoordinate(lat, lon)) {
                    return Optional.of(new double[]{lat, lon});
                }
            }
        }
        return Optional.empty();
    }

    private static Optional<String> extractPlaceName(String url) {
        Matcher matcher = PLACE_PATTERN.matcher(url);
        if (!matcher.find()) {
            return Optional.empty();
        }
        String name = URLDecoder.decode(matcher.group(1), StandardCharsets.UTF_8).strip();
        return Optional.of(name.length() > MAX_QUERY_LENGTH ? name.substring(0, MAX_QUERY_LENGTH) : name)
                .filter(text -> text.length() >= MIN_QUERY_LENGTH);
    }

    /** Linkin adresi tam olarak goo.gl veya maps.app.goo.gl mi? ("goo.gl" geçmesi yetmez) */
    static boolean isGoogleShortLink(String url) {
        return parseWebLink(url)
                .filter(uri -> SHORT_LINK_HOSTS.contains(hostOf(uri)))
                .isPresent();
    }

    /** Kısa bağlantı, maps.google.com veya google.com/maps mi? */
    static boolean isSupportedLink(String url) {
        return isGoogleShortLink(url) || parseWebLink(url)
                .filter(uri -> MAPS_HOST.equals(hostOf(uri))
                        || (GOOGLE_HOSTS.contains(hostOf(uri)) && isMapsPath(uri.getPath())))
                .isPresent();
    }

    private static boolean isMapsPath(String path) {
        return path != null && (path.equals("/maps") || path.startsWith("/maps/"));
    }

    private static String hostOf(URI uri) {
        return uri.getHost().toLowerCase(Locale.ROOT);
    }

    /** Kullanıcı bilgisi ve özel kapı içermeyen http(s) adresi */
    private static Optional<URI> parseWebLink(String url) {
        try {
            URI uri = new URI(url.strip());
            String scheme = uri.getScheme();
            boolean valid = scheme != null && uri.getHost() != null
                    && (scheme.equalsIgnoreCase("https") || scheme.equalsIgnoreCase("http"))
                    && uri.getPort() == -1
                    && uri.getUserInfo() == null;
            return valid ? Optional.of(uri) : Optional.empty();
        } catch (URISyntaxException e) {
            return Optional.empty();
        }
    }
}
