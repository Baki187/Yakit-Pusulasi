package com.yolhesaplayici.service;

import com.fasterxml.jackson.databind.JsonNode;
import com.yolhesaplayici.dto.OsrmRouteResponse;
import com.yolhesaplayici.dto.OsrmSegment;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.http.ResponseEntity;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestTemplate;

import java.util.ArrayList;
import java.util.List;import com.yolhesaplayici.exception.RouteNotFoundException;
import com.yolhesaplayici.exception.OsrmServiceException;
import org.springframework.http.HttpEntity;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpMethod;
import org.springframework.http.ResponseEntity;

@Slf4j
@Service
@RequiredArgsConstructor
public class OsrmService {

    private final RestTemplate restTemplate;

    /**
     * OSRM API'den iki nokta arası rotayı hesaplar.
     */
    public OsrmRouteResponse getRoute(double startLat, double startLon, double endLat, double endLon) {
        String url = String.format(java.util.Locale.US,
                "https://router.project-osrm.org/route/v1/driving/%f,%f;%f,%f?steps=true&annotations=true&overview=full&geometries=geojson",
                startLon, startLat, endLon, endLat);
        try {
            HttpHeaders headers = new HttpHeaders();
            headers.set("User-Agent", "Menzilim/1.0 (yolhesaplayici backend)");
            HttpEntity<Void> entity = new HttpEntity<>(headers);

            ResponseEntity<JsonNode> response = restTemplate.exchange(url, HttpMethod.GET, entity, JsonNode.class);

            if (!response.getStatusCode().is2xxSuccessful() || response.getBody() == null) {
                throw new OsrmServiceException("OSRM geçersiz yanıt döndü: " + response.getStatusCode(), null);
            }

            JsonNode root = response.getBody();
            String code = root.path("code").asText("");

            if (!"Ok".equals(code)) {
                if ("NoRoute".equals(code) || "NoSegment".equals(code)) {
                    throw new RouteNotFoundException("Bu iki nokta arasında rota bulunamadı");
                }
                throw new OsrmServiceException("OSRM beklenmeyen kod döndü: " + code, null);
            }

            JsonNode routes = root.path("routes");
            if (routes.isEmpty()) {
                throw new RouteNotFoundException("Bu iki nokta arasında rota bulunamadı");
            }

            JsonNode route = routes.get(0);
            double totalDistance = route.path("distance").asDouble(); // metre
            double totalDuration = route.path("duration").asDouble(); // saniye

            JsonNode leg = route.path("legs").get(0);
            JsonNode steps = leg.path("steps");

            // Rota Geometrisi (Polyline GeoJSON)
            List<List<Double>> routeGeometryList = new ArrayList<>();
            JsonNode geometryCoords = route.path("geometry").path("coordinates");
            if (geometryCoords.isArray()) {
                for (JsonNode coord : geometryCoords) {
                    if (coord.isArray() && coord.size() >= 2) {
                        List<Double> point = new ArrayList<>();
                        point.add(coord.get(0).asDouble()); // lon
                        point.add(coord.get(1).asDouble()); // lat
                        routeGeometryList.add(point);
                    }
                }
            }

            double cityMeters = 0;
            double highwayMeters = 0;
            List<OsrmSegment> segmentsList = new ArrayList<>();

            // Segment sınıflandırma: OSRM'den gelen step duration ve distance oranıyla
            // hız hesaplaması (m/s -> km/h) ve isim/ref tabanlı sınıflandırma.
            for (JsonNode step : steps) {
                double stepDistance = step.path("distance").asDouble();
                if (stepDistance == 0)
                    continue;

                String name = step.path("name").asText("").toLowerCase();
                String ref = step.path("ref").asText("").toLowerCase();

                // Heuristic: isim veya ref'te otoyol ibareleri var mı?
                boolean isHighway = ref.contains("o-") || ref.contains("d-100") || name.contains("otoyol")
                        || name.contains("çevreyolu");

                // Eğer OSRM step driving modundayken hızı veriyorsa (bazı versiyonlarda
                // step.weight / step.duration vb. ile)
                double stepDuration = step.path("duration").asDouble();
                if (stepDuration > 0 && !isHighway) {
                    double speedKmh = (stepDistance / stepDuration) * 3.6;
                    if (speedKmh >= 80) {
                        isHighway = true;
                    }
                }

                if (isHighway) {
                    highwayMeters += stepDistance;
                    segmentsList.add(new OsrmSegment("HIGHWAY", stepDistance / 1000.0));
                } else {
                    cityMeters += stepDistance;
                    segmentsList.add(new OsrmSegment("URBAN", stepDistance / 1000.0));
                }
            }

            return OsrmRouteResponse.builder()
                    .totalDistanceKm(totalDistance / 1000.0)
                    .totalDurationSec(totalDuration)
                    .cityKm(cityMeters / 1000.0)
                    .highwayKm(highwayMeters / 1000.0)
                    .segments(segmentsList)
                    .routeGeometry(routeGeometryList)
                    .build();

        } catch (RouteNotFoundException | OsrmServiceException e) {
            throw e;
        } catch (Exception e) {
            log.error("OSRM Rota hatası: {}", e.getMessage(), e);
            throw new OsrmServiceException("OSRM Rota hatası: " + e.getMessage(), e);
        }
    }
}
