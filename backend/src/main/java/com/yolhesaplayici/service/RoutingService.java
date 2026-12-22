package com.yolhesaplayici.service;

import com.yolhesaplayici.dto.GeoPointDto;
import com.yolhesaplayici.exception.RouteNotFoundException;
import com.yolhesaplayici.exception.RoutingUnavailableException;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpEntity;
import org.springframework.http.HttpMethod;
import org.springframework.stereotype.Service;
import org.springframework.web.client.HttpClientErrorException;
import org.springframework.web.client.RestClientException;
import org.springframework.web.client.RestTemplate;

import java.net.URI;
import java.util.List;
import java.util.Locale;
import java.util.stream.Collectors;

/**
 * OSRM rota servisi. İstek adresi koordinat içerdiği için hata iletisi ve istisna loglanmaz,
 * yalnızca hatanın türü yazılır.
 */
@Slf4j
@Service
public class RoutingService {

    private static final String THROTTLE_KEY = "osrm";
    private static final String OK = "Ok";

    private final RestTemplate restTemplate;
    private final HttpEntity<Void> externalRequest;
    private final ExternalCallThrottle throttle;
    private final String baseUrl;

    public RoutingService(RestTemplate restTemplate, HttpEntity<Void> externalRequest,
                          ExternalCallThrottle throttle,
                          @Value("${osrm.base-url}") String baseUrl) {
        this.restTemplate = restTemplate;
        this.externalRequest = externalRequest;
        this.throttle = throttle;
        this.baseUrl = baseUrl;
    }

    // OSRM yanıtının kullanılan alanları
    private record OsrmResponse(String code, List<OsrmRoute> routes) {}

    private record OsrmRoute(double distance, double duration, OsrmGeometry geometry, List<OsrmLeg> legs) {}

    private record OsrmGeometry(List<double[]> coordinates) {}

    private record OsrmLeg(List<OsrmStep> steps) {}

    private record OsrmStep(double distance, double duration, String name, String ref, OsrmGeometry geometry) {}

    /** Noktalardan verilen sırayla geçen tek rota. */
    public RoutingResult route(List<GeoPointDto> points) {
        OsrmResponse response = fetch(points);
        if (!OK.equals(response.code()) || response.routes() == null || response.routes().isEmpty()) {
            throw new RouteNotFoundException();
        }
        OsrmRoute route = response.routes().get(0);
        if (route.legs() == null || route.geometry() == null || route.geometry().coordinates() == null) {
            throw unavailable("eksik yanıt");
        }
        List<RoutingResult.Step> steps = route.legs().stream()
                .filter(leg -> leg.steps() != null)
                .flatMap(leg -> leg.steps().stream())
                .map(step -> new RoutingResult.Step(step.distance(), step.duration(), step.name(), step.ref(),
                        step.geometry() == null ? null : step.geometry().coordinates()))
                .toList();
        return new RoutingResult(route.distance(), route.duration(), steps, route.geometry().coordinates());
    }

    private OsrmResponse fetch(List<GeoPointDto> points) {
        if (!throttle.acquire(THROTTLE_KEY)) {
            throw unavailable("istek sırası dolu");
        }
        try {
            OsrmResponse body = restTemplate.exchange(uri(points), HttpMethod.GET,
                    externalRequest, OsrmResponse.class).getBody();
            if (body == null) {
                throw unavailable("boş yanıt");
            }
            return body;
        } catch (HttpClientErrorException.BadRequest ex) {
            // OSRM "rota yok" durumunu 400 ve gövdede code (NoRoute, NoSegment...) ile bildirir
            return parseError(ex);
        } catch (HttpClientErrorException ex) {
            throw unavailable("HTTP " + ex.getStatusCode().value());
        } catch (RestClientException ex) {
            throw unavailable(ex.getClass().getSimpleName());
        }
    }

    private OsrmResponse parseError(HttpClientErrorException ex) {
        try {
            OsrmResponse body = ex.getResponseBodyAs(OsrmResponse.class);
            if (body != null && body.code() != null) {
                return body;
            }
        } catch (RestClientException notOsrm) {
            // OSRM gövdesi değil; aşağıda ulaşılamıyor sayılır
        }
        throw unavailable("HTTP " + ex.getStatusCode().value());
    }

    private URI uri(List<GeoPointDto> points) {
        String coordinates = points.stream()
                .map(point -> String.format(Locale.ROOT, "%.6f,%.6f", point.lon(), point.lat()))
                .collect(Collectors.joining(";"));
        return URI.create(baseUrl + "/route/v1/driving/" + coordinates
                + "?steps=true&overview=full&geometries=geojson");
    }

    private static RoutingUnavailableException unavailable(String reason) {
        log.warn("Rota servisi yanıt vermedi: {}", reason);
        return new RoutingUnavailableException();
    }
}
