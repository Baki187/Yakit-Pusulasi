package com.yolhesaplayici.service;

import com.yolhesaplayici.dto.GeocodeResultDto;
import com.yolhesaplayici.exception.GeocodingUnavailableException;
import com.yolhesaplayici.exception.ResourceNotFoundException;
import lombok.extern.slf4j.Slf4j;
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
import java.util.Arrays;
import java.util.List;
import java.util.Locale;
import java.util.Objects;
import java.util.Optional;
import java.util.Set;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import java.util.stream.Stream;

/**
 * Nominatim adres servisi ve paylaşılan Google Maps bağlantıları. Arama metni, koordinat ve bağlantı
 * loglanmaz; istisna iletileri istek adresini içerdiği için yalnızca hatanın türü yazılır.
 */
@Slf4j
@Service
public class GeocodingService {

    private static final String THROTTLE_KEY = "nominatim";
    private static final String SEARCH_CACHE = "geocodeSearch";
    private static final String REVERSE_CACHE = "geocodeReverse";

    private static final int MIN_QUERY_LENGTH = 2;
    private static final int MAX_QUERY_LENGTH = 200;
    private static final int MAX_RESULTS = 8;
    private static final int MAX_REDIRECTS = 3;

    private static final String DEFAULT_LANGUAGE = "tr";
    private static final Set<String> LANGUAGES = Set.of(DEFAULT_LANGUAGE, "en");
    /** Türkiye'nin sınır kutusu: içindeki sonuçlar öne alınır, dışındakiler elenmez. */
    private static final String TURKEY_VIEWBOX = "25.6,42.2,44.9,35.8";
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

    private final RestTemplate restTemplate;
    private final RestTemplate noRedirectRestTemplate;
    private final HttpEntity<Void> externalRequest;
    private final ExternalCallThrottle throttle;
    private final CacheManager cacheManager;
    private final String baseUrl;

    public GeocodingService(RestTemplate restTemplate, RestTemplate noRedirectRestTemplate,
                            HttpEntity<Void> externalRequest, ExternalCallThrottle throttle, CacheManager cacheManager,
                            @Value("${nominatim.base-url}") String baseUrl) {
        this.restTemplate = restTemplate;
        this.noRedirectRestTemplate = noRedirectRestTemplate;
        this.externalRequest = externalRequest;
        this.throttle = throttle;
        this.cacheManager = cacheManager;
        this.baseUrl = baseUrl;
    }

    // Nominatim yanıtının kullanılan alanları (JSON adlarıyla). Sonuç yoksa yalnızca error doludur.
    private record NominatimPlace(Double lat, Double lon, String name, String display_name,
                                  NominatimAddress address, String error) {}

    private record NominatimAddress(String city, String province, String town, String municipality,
                                    String village, String country) {}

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
        NominatimPlace[] places = fetch(NominatimPlace[].class,
                "/search?q={q}&format=jsonv2&addressdetails=1&limit={limit}&accept-language={lang}&viewbox={viewbox}",
                text, MAX_RESULTS, lang, TURKEY_VIEWBOX);
        List<GeocodeResultDto> results = Arrays.stream(places)
                .filter(place -> place.lat() != null && place.lon() != null)
                .map(GeocodingService::toResult)
                .toList();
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
        NominatimPlace place = fetch(NominatimPlace.class,
                "/reverse?lat={lat}&lon={lon}&format=jsonv2&addressdetails=1&accept-language={lang}",
                decimal(lat), decimal(lon), lang);
        if (place.error() != null || place.lat() == null || place.lon() == null) {
            throw new ResourceNotFoundException("Bu konum için adres bulunamadı"); // ör. açık deniz
        }
        GeocodeResultDto result = toResult(place);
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
            throw unavailable(ex);
        }
    }

    private <T> T fetch(Class<T> type, String pathAndQuery, Object... variables) {
        if (!throttle.acquire(THROTTLE_KEY)) {
            log.warn("Adres servisi isteği reddedildi: istek sırası dolu");
            throw new GeocodingUnavailableException();
        }
        try {
            T body = restTemplate.exchange(baseUrl + pathAndQuery, HttpMethod.GET,
                    externalRequest, type, variables).getBody();
            if (body == null) {
                log.warn("Adres servisi boş yanıt verdi");
                throw new GeocodingUnavailableException();
            }
            return body;
        } catch (RestClientException ex) {
            throw unavailable(ex);
        }
    }

    private static GeocodingUnavailableException unavailable(RestClientException ex) {
        log.warn("Adres servisi yanıt vermedi: {}", ex.getClass().getSimpleName());
        return new GeocodingUnavailableException();
    }

    private static ResourceNotFoundException locationNotFound() {
        return new ResourceNotFoundException("Bağlantıda konum bulunamadı");
    }

    private static GeocodeResultDto toResult(NominatimPlace place) {
        String address = place.display_name() == null ? "" : place.display_name();
        String name = place.name() != null && !place.name().isBlank()
                ? place.name() : address.split(",", 2)[0].strip();
        NominatimAddress details = place.address();
        return new GeocodeResultDto(place.lat(), place.lon(), name, address,
                details == null ? null : cityOf(details),
                details == null ? null : details.country());
    }

    /** Türkiye'de il, "province" alanındadır; ilçe ve köyden önce gelir. */
    private static String cityOf(NominatimAddress address) {
        return Stream.of(address.city(), address.province(), address.town(), address.municipality(),
                        address.village())
                .filter(Objects::nonNull)
                .findFirst()
                .orElse(null);
    }

    private static String normalizeLanguage(String language) {
        String lang = language == null ? "" : language.strip().toLowerCase(Locale.ROOT);
        return LANGUAGES.contains(lang) ? lang : DEFAULT_LANGUAGE;
    }

    /** Üstel gösterim (1.0E-5) olmadan */
    private static String decimal(double value) {
        return String.format(Locale.ROOT, "%.7f", value);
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
