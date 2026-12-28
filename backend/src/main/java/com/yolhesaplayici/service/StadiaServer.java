package com.yolhesaplayici.service;

import com.fasterxml.jackson.annotation.JsonProperty;
import com.yolhesaplayici.dto.GeoPointDto;
import org.springframework.http.HttpEntity;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpMethod;
import org.springframework.http.MediaType;
import org.springframework.web.client.RestTemplate;

import java.util.List;

/** Stadia Maps (Valhalla) rota servisi. Anahtar yalnızca başlıkta gönderilir, adrese yazılmaz. */
class StadiaServer implements RouteServer {

    /** Stadia GeoJSON geometriyi kabul etmez (400); kodlanmış çizgi {@link OsrmResponse} içinde çözülür. */
    private static final String SHAPE_FORMAT = "polyline6";

    private final String baseUrl;
    private final RestTemplate restTemplate;
    private final HttpHeaders headers;

    StadiaServer(String baseUrl, String apiKey, RestTemplate restTemplate, HttpEntity<Void> externalRequest) {
        this.baseUrl = baseUrl;
        this.restTemplate = restTemplate;
        this.headers = new HttpHeaders();
        this.headers.addAll(externalRequest.getHeaders());
        this.headers.set(HttpHeaders.AUTHORIZATION, "Stadia-Auth " + apiKey);
        this.headers.setContentType(MediaType.APPLICATION_JSON);
    }

    private record RouteRequest(List<Location> locations, String costing, String format,
                                @JsonProperty("shape_format") String shapeFormat, String units) {}

    private record Location(double lat, double lon, String type) {}

    @Override
    public String baseUrl() {
        return baseUrl;
    }

    @Override
    public RoutingResult route(List<GeoPointDto> points) {
        List<Location> locations = points.stream()
                .map(point -> new Location(point.lat(), point.lon(), "break"))
                .toList();
        RouteRequest body = new RouteRequest(locations, "auto", "osrm", SHAPE_FORMAT, "kilometers");
        return OsrmResponse.read(() -> restTemplate.exchange(baseUrl + "/route/v1", HttpMethod.POST,
                new HttpEntity<>(body, headers), OsrmResponse.class).getBody());
    }
}
