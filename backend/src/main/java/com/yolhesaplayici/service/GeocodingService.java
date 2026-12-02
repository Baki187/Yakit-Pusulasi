package com.yolhesaplayici.service;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import lombok.extern.slf4j.Slf4j;
import org.springframework.cache.annotation.Cacheable;
import org.springframework.http.HttpEntity;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpMethod;
import org.springframework.http.ResponseEntity;
import org.springframework.http.client.SimpleClientHttpRequestFactory;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestTemplate;

import java.net.HttpURLConnection;
import java.net.URI;
import java.net.URISyntaxException;
import java.net.URLDecoder;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Optional;
import java.util.Set;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

@Slf4j
@Service
public class GeocodingService {

    private final RestTemplate restTemplate;
    private final RestTemplate noRedirectRestTemplate;
    private final ObjectMapper objectMapper;
    private long lastRequestTime = 0;

    public GeocodingService(ObjectMapper objectMapper, RestTemplate restTemplate) {
        this.objectMapper = objectMapper;
        this.restTemplate = restTemplate;
        
        SimpleClientHttpRequestFactory factory = new SimpleClientHttpRequestFactory() {
            @Override
            protected void prepareConnection(HttpURLConnection connection, String httpMethod) throws java.io.IOException {
                super.prepareConnection(connection, httpMethod);
                connection.setInstanceFollowRedirects(false);
                connection.setConnectTimeout(5000);
                connection.setReadTimeout(8000);
            }
        };
        this.noRedirectRestTemplate = new RestTemplate(factory);
    }

    /**
     * 1 saniyede maksimum 1 istek gönderilmesini sağlar (Nominatim kuralı).
     */
    private synchronized void throttle() {
        long now = System.currentTimeMillis();
        long elapsed = now - lastRequestTime;
        if (elapsed < 1000) {
            try {
                Thread.sleep(1000 - elapsed);
            } catch (InterruptedException e) {
                Thread.currentThread().interrupt();
            }
        }
        lastRequestTime = System.currentTimeMillis();
    }

    private HttpEntity<String> getHeaders() {
        HttpHeaders headers = new HttpHeaders();
        headers.set("User-Agent", "YakitPusulasi/1.0");
        return new HttpEntity<>(headers);
    }

    // Boş sonuç (hata veya eşleşme yok) önbelleğe alınmaz; Nominatim bir kez hata verirse sonraki aramada tekrar denenir.
    @Cacheable(value = "geocodeSearch", key = "#query", unless = "#result == null || #result.isEmpty()")
    public List<Map<String, Object>> search(String query) {
        throttle();
        String url = "https://nominatim.openstreetmap.org/search?q={query}&format=jsonv2&addressdetails=1&limit=5";
        
        try {
            ResponseEntity<JsonNode> response = restTemplate.exchange(
                    url, HttpMethod.GET, getHeaders(), JsonNode.class, query);
            
            List<Map<String, Object>> results = new ArrayList<>();
            if (response.getBody() != null && response.getBody().isArray()) {
                for (JsonNode node : response.getBody()) {
                    Map<String, Object> map = new HashMap<>();
                    map.put("lat", node.path("lat").asDouble());
                    map.put("lon", node.path("lon").asDouble());
                    map.put("displayName", node.path("display_name").asText());
                    map.put("type", node.path("type").asText());
                    results.add(map);
                }
            }
            return results;
        } catch (Exception e) {
            log.error("Nominatim arama hatası: ", e);
            return new ArrayList<>();
        }
    }

    @Cacheable(value = "geocodeReverse", key = "#lat + '_' + #lon", unless = "#result == null || #result.isEmpty()")
    public Map<String, Object> reverse(double lat, double lon) {
        throttle();
        String url = "https://nominatim.openstreetmap.org/reverse?lat={lat}&lon={lon}&format=jsonv2&addressdetails=1";
        
        try {
            ResponseEntity<JsonNode> response = restTemplate.exchange(
                    url, HttpMethod.GET, getHeaders(), JsonNode.class, lat, lon);
            
            Map<String, Object> map = new HashMap<>();
            if (response.getBody() != null) {
                JsonNode node = response.getBody();
                map.put("lat", node.path("lat").asDouble());
                map.put("lon", node.path("lon").asDouble());
                map.put("displayName", node.path("display_name").asText());
            }
            return map;
        } catch (Exception e) {
            log.error("Nominatim reverse hatası: ", e);
            return new HashMap<>();
        }
    }

    /** Google Maps linklerindeki koordinat biçimleri, öncelik sırasıyla. */
    private static final List<Pattern> COORDINATE_PATTERNS = List.of(
            Pattern.compile("!3d(-?\\d+(?:\\.\\d+)?)!4d(-?\\d+(?:\\.\\d+)?)"),     // yer işaretinin kendisi
            Pattern.compile("@(-?\\d+(?:\\.\\d+)?),(-?\\d+(?:\\.\\d+)?)"),         // harita merkezi
            Pattern.compile("[?&]q=(-?\\d+(?:\\.\\d+)?),(-?\\d+(?:\\.\\d+)?)")     // ?q=lat,lon
    );

    private static final Pattern PLACE_PATTERN = Pattern.compile("/place/([^/?]+)");

    /** Yalnızca bu adreslerdeki kısa linkler için sunucu dışarıya istek atar. */
    private static final Set<String> SHORT_LINK_HOSTS = Set.of("goo.gl", "maps.app.goo.gl");

    public Map<String, Object> resolveSharedLink(String url) {
        Map<String, Object> result = new HashMap<>();
        if (url == null || url.isBlank()) {
            return result;
        }
        String longUrl = url.trim();

        // 1. Kısa linkse yönlendirmeyi oku (yalnızca goo.gl / maps.app.goo.gl)
        if (isGoogleShortLink(longUrl)) {
            try {
                ResponseEntity<String> response = noRedirectRestTemplate.exchange(
                        longUrl, HttpMethod.GET, getHeaders(), String.class);
                if (response.getStatusCode().is3xxRedirection()) {
                    URI location = response.getHeaders().getLocation();
                    if (location != null) {
                        longUrl = location.toString();
                    }
                }
            } catch (Exception e) {
                log.warn("Kısa link çözülemedi: {}", longUrl, e);
            }
        }

        // 2. Linkten koordinat çıkar
        Optional<double[]> coords = extractCoordinates(longUrl);
        if (coords.isPresent()) {
            double lat = coords.get()[0];
            double lon = coords.get()[1];
            result.put("lat", lat);
            result.put("lon", lon);

            Map<String, Object> rev = reverse(lat, lon);
            result.put("label", rev.getOrDefault("displayName", "Paylaşılan Konum"));
            return result;
        }

        // 3. Koordinat yoksa linkteki yer adını arat (ör. /place/Kadikoy+Moda/...)
        Matcher placeMatcher = PLACE_PATTERN.matcher(longUrl);
        if (placeMatcher.find()) {
            String placeName = URLDecoder.decode(placeMatcher.group(1), StandardCharsets.UTF_8);
            List<Map<String, Object>> searchResults = search(placeName);
            if (!searchResults.isEmpty()) {
                Map<String, Object> first = searchResults.get(0);
                result.put("lat", first.get("lat"));
                result.put("lon", first.get("lon"));
                result.put("label", first.get("displayName"));
                return result;
            }
        }

        return result; // Boş döner
    }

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
                if (lat >= -90 && lat <= 90 && lon >= -180 && lon <= 180) {
                    return Optional.of(new double[]{lat, lon});
                }
            }
        }
        return Optional.empty();
    }

    /** Linkin adresi tam olarak goo.gl veya maps.app.goo.gl mi? ("goo.gl" geçmesi yetmez) */
    static boolean isGoogleShortLink(String url) {
        try {
            URI uri = new URI(url.trim());
            String scheme = uri.getScheme();
            String host = uri.getHost();
            return scheme != null && host != null
                    && (scheme.equalsIgnoreCase("https") || scheme.equalsIgnoreCase("http"))
                    && uri.getPort() == -1
                    && uri.getUserInfo() == null
                    && SHORT_LINK_HOSTS.contains(host.toLowerCase(Locale.ROOT));
        } catch (URISyntaxException e) {
            return false;
        }
    }
}
