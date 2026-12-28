package com.yolhesaplayici.service;

import com.yolhesaplayici.dto.GeoPointDto;
import org.springframework.http.HttpEntity;
import org.springframework.http.HttpMethod;
import org.springframework.web.client.RestTemplate;

import java.net.URI;
import java.util.List;
import java.util.Locale;
import java.util.stream.Collectors;

/** OSRM sunucusu: noktalar istek adresindedir. */
record OsrmServer(String baseUrl, RestTemplate restTemplate, HttpEntity<Void> externalRequest)
        implements RouteServer {

    @Override
    public RoutingResult route(List<GeoPointDto> points) {
        String coordinates = points.stream()
                .map(point -> String.format(Locale.ROOT, "%.6f,%.6f", point.lon(), point.lat()))
                .collect(Collectors.joining(";"));
        URI uri = URI.create(baseUrl + "/route/v1/driving/" + coordinates
                + "?steps=true&overview=full&geometries=geojson");
        return OsrmResponse.read(() ->
                restTemplate.exchange(uri, HttpMethod.GET, externalRequest, OsrmResponse.class).getBody());
    }
}
