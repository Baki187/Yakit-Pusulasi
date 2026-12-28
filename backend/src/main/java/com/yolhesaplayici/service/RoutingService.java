package com.yolhesaplayici.service;

import com.yolhesaplayici.dto.GeoPointDto;
import com.yolhesaplayici.exception.RoutingUnavailableException;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpEntity;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestTemplate;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.function.LongSupplier;

/** Rota servisi: ayardaki OSRM sunucuları sırayla, sonra anahtarı tanımlıysa Stadia Maps denenir. */
@Service
public class RoutingService {

    private final ExternalServerChain<RouteServer> servers;

    @Autowired
    public RoutingService(RestTemplate restTemplate, HttpEntity<Void> externalRequest,
                          ExternalCallThrottle throttle,
                          @Value("${osrm.base-url}") String osrmUrls,
                          @Value("${stadia.base-url}") String stadiaUrl,
                          @Value("${stadia.api-key}") String stadiaKey) {
        this(restTemplate, externalRequest, throttle, osrmUrls, stadiaUrl, stadiaKey, System::nanoTime);
    }

    RoutingService(RestTemplate restTemplate, HttpEntity<Void> externalRequest, ExternalCallThrottle throttle,
                   String osrmUrls, String stadiaUrl, String stadiaKey, LongSupplier nanoClock) {
        List<RouteServer> routeServers = new ArrayList<>();
        Arrays.stream(osrmUrls.split(","))
                .map(String::strip)
                .filter(url -> !url.isEmpty())
                .forEach(url -> routeServers.add(new OsrmServer(url, restTemplate, externalRequest)));
        if (routeServers.isEmpty()) {
            throw new IllegalStateException("osrm.base-url (OSRM_URL) en az bir adres içermeli");
        }
        if (!stadiaKey.isBlank()) {
            routeServers.add(new StadiaServer(stadiaUrl, stadiaKey.strip(), restTemplate, externalRequest));
        }
        this.servers = new ExternalServerChain<>("Rota servisi", routeServers, throttle, nanoClock);
    }

    /** Noktalardan verilen sırayla geçen tek rota. */
    public RoutingResult route(List<GeoPointDto> points) {
        return servers.firstReply(server -> server.route(points)).orElseThrow(RoutingUnavailableException::new);
    }
}
