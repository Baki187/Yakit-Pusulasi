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
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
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

    @Cacheable(value = "geocodeSearch", key = "#query")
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

    @Cacheable(value = "geocodeReverse", key = "#lat + '_' + #lon")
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

    public Map<String, Object> resolveSharedLink(String url) {
        String longUrl = url;
        
        // 1. Kısa linkse redirect'i takip et
        if (url.contains("goo.gl") || url.contains("maps.app.goo.gl")) {
            try {
                ResponseEntity<String> response = noRedirectRestTemplate.exchange(
                        url, HttpMethod.GET, getHeaders(), String.class);
                if (response.getStatusCode().is3xxRedirection()) {
                    URI location = response.getHeaders().getLocation();
                    if (location != null) {
                        longUrl = location.toString();
                    }
                }
            } catch (Exception e) {
                log.warn("Kısa link çözülemedi: " + url, e);
            }
        }

        Map<String, Object> result = new HashMap<>();
        
        // 2. Regex ile koordinat ara
        Pattern p1 = Pattern.compile("!3d(-?\\d+\\.\\d+)!4d(-?\\d+\\.\\d+)");
        Pattern p2 = Pattern.compile("@(-?\\d+\\.\\d+),(-?\\d+\\.\\d+)");
        Pattern p3 = Pattern.compile("[?&]q=(-?\\d+\\.\\d+),(-?\\d+\\.\\d+)");
        
        Matcher m = p1.matcher(longUrl);
        if (!m.find()) {
            m = p2.matcher(longUrl);
            if (!m.find()) {
                m = p3.matcher(longUrl);
            }
        }
        
        if (m.find()) {
            double lat = Double.parseDouble(m.group(1));
            double lon = Double.parseDouble(m.group(2));
            result.put("lat", lat);
            result.put("lon", lon);
            
            // Reverse geocode ile adını bul
            Map<String, Object> rev = reverse(lat, lon);
            result.put("label", rev.getOrDefault("displayName", "Paylaşılan Konum"));
            return result;
        }
        
        // 3. Koordinat yoksa, URL içindeki yer adını arat (Fallback)
        // Örn: /place/Kadikoy+Moda/...
        Pattern placePattern = Pattern.compile("/place/([^/]+)/");
        Matcher placeMatcher = placePattern.matcher(longUrl);
        if (placeMatcher.find()) {
            String placeName = placeMatcher.group(1).replace("+", " ");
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
}
