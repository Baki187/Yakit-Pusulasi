package com.yolhesaplayici.service;

import com.yolhesaplayici.dto.GeoPointDto;
import com.yolhesaplayici.exception.RouteNotFoundException;
import com.yolhesaplayici.exception.RoutingUnavailableException;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.NestedExceptionUtils;
import org.springframework.http.HttpEntity;
import org.springframework.http.HttpMethod;
import org.springframework.stereotype.Service;
import org.springframework.web.client.HttpClientErrorException;
import org.springframework.web.client.HttpStatusCodeException;
import org.springframework.web.client.RestClientException;
import org.springframework.web.client.RestTemplate;

import java.net.URI;
import java.util.Arrays;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Optional;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.TimeUnit;
import java.util.function.LongSupplier;
import java.util.stream.Collectors;

/**
 * OSRM rota servisi. Sunucular ayardaki sırayla denenir; yanıt vermeyen bir süre atlanır.
 * İstek adresi koordinat içerdiği için hata iletisi ve istisna loglanmaz, yalnızca sunucu adı ve
 * hatanın türü yazılır.
 */
@Slf4j
@Service
public class RoutingService {

    private static final long SKIP_NANOS = TimeUnit.MINUTES.toNanos(10);
    private static final String OK = "Ok";

    private final RestTemplate restTemplate;
    private final HttpEntity<Void> externalRequest;
    private final ExternalCallThrottle throttle;
    private final List<Server> servers;
    private final LongSupplier nanoClock;
    /** Yanıt vermeyen sunucu → hatanın zamanı */
    private final Map<Server, Long> failedAt = new ConcurrentHashMap<>();

    @Autowired
    public RoutingService(RestTemplate restTemplate, HttpEntity<Void> externalRequest,
                          ExternalCallThrottle throttle,
                          @Value("${osrm.base-url}") String baseUrls) {
        this(restTemplate, externalRequest, throttle, baseUrls, System::nanoTime);
    }

    RoutingService(RestTemplate restTemplate, HttpEntity<Void> externalRequest,
                   ExternalCallThrottle throttle, String baseUrls, LongSupplier nanoClock) {
        this.restTemplate = restTemplate;
        this.externalRequest = externalRequest;
        this.throttle = throttle;
        this.servers = Arrays.stream(baseUrls.split(","))
                .map(String::strip)
                .filter(url -> !url.isEmpty())
                .map(url -> new Server(url, URI.create(url).getHost()))
                .toList();
        this.nanoClock = nanoClock;
        if (servers.isEmpty()) {
            throw new IllegalStateException("osrm.base-url (OSRM_URL) en az bir adres içermeli");
        }
    }

    private record Server(String baseUrl, String host) {}

    // OSRM yanıtının kullanılan alanları
    private record OsrmResponse(String code, List<OsrmRoute> routes) {}

    private record OsrmRoute(double distance, double duration, OsrmGeometry geometry, List<OsrmLeg> legs) {}

    private record OsrmGeometry(List<double[]> coordinates) {}

    private record OsrmLeg(List<OsrmStep> steps) {}

    private record OsrmStep(double distance, double duration, String name, String ref, OsrmGeometry geometry) {}

    /** Noktalardan verilen sırayla geçen tek rota. */
    public RoutingResult route(List<GeoPointDto> points) {
        for (Server server : candidates()) {
            Optional<OsrmResponse> response = fetch(server, points);
            if (response.isPresent()) {
                failedAt.remove(server);
                return toResult(response.get());
            }
            failedAt.put(server, nanoClock.getAsLong());
        }
        throw new RoutingUnavailableException();
    }

    /** Son 10 dakikada hata vermeyen sunucular; hepsi hata verdiyse tümü. */
    private List<Server> candidates() {
        long now = nanoClock.getAsLong();
        List<Server> available = servers.stream()
                .filter(server -> {
                    Long failed = failedAt.get(server);
                    return failed == null || now - failed >= SKIP_NANOS;
                })
                .toList();
        return available.isEmpty() ? servers : available;
    }

    private static RoutingResult toResult(OsrmResponse response) {
        if (!OK.equals(response.code()) || response.routes() == null || response.routes().isEmpty()) {
            throw new RouteNotFoundException();
        }
        OsrmRoute route = response.routes().get(0);
        List<RoutingResult.Step> steps = route.legs().stream()
                .filter(leg -> leg.steps() != null)
                .flatMap(leg -> leg.steps().stream())
                .map(step -> new RoutingResult.Step(step.distance(), step.duration(), step.name(), step.ref(),
                        step.geometry() == null ? null : step.geometry().coordinates()))
                .toList();
        return new RoutingResult(route.distance(), route.duration(), steps, route.geometry().coordinates());
    }

    /** Boş sonuç: sunucu kullanılabilir yanıt vermedi, sıradaki denenmelidir. */
    private Optional<OsrmResponse> fetch(Server server, List<GeoPointDto> points) {
        if (!throttle.acquire(server.baseUrl())) {
            // Sunucunun hatası değildir: sunucu atlanmaz, sıradaki de denenmez
            logFailure(server, "istek sırası dolu");
            throw new RoutingUnavailableException();
        }
        try {
            OsrmResponse body = restTemplate.exchange(uri(server, points), HttpMethod.GET,
                    externalRequest, OsrmResponse.class).getBody();
            if (body == null) {
                return failure(server, "boş yanıt");
            }
            return isIncomplete(body) ? failure(server, "eksik yanıt") : Optional.of(body);
        } catch (HttpClientErrorException.BadRequest ex) {
            // OSRM "rota yok" durumunu 400 ve gövdede code (NoRoute, NoSegment...) ile bildirir
            OsrmResponse body = errorBody(ex);
            return body != null ? Optional.of(body) : failure(server, "HTTP 400");
        } catch (HttpStatusCodeException ex) {
            return failure(server, "HTTP " + ex.getStatusCode().value());
        } catch (RestClientException ex) {
            return failure(server, ex.getClass().getSimpleName() + ", kök neden "
                    + NestedExceptionUtils.getMostSpecificCause(ex).getClass().getSimpleName());
        }
    }

    private static boolean isIncomplete(OsrmResponse body) {
        if (!OK.equals(body.code()) || body.routes() == null || body.routes().isEmpty()) {
            return false; // rota yok
        }
        OsrmRoute route = body.routes().get(0);
        return route.legs() == null || route.geometry() == null || route.geometry().coordinates() == null;
    }

    /** Hata yanıtındaki OSRM gövdesi; gövde OSRM'in değilse {@code null}. */
    private static OsrmResponse errorBody(HttpClientErrorException ex) {
        try {
            OsrmResponse body = ex.getResponseBodyAs(OsrmResponse.class);
            return body != null && body.code() != null ? body : null;
        } catch (RestClientException notOsrm) {
            return null;
        }
    }

    private static URI uri(Server server, List<GeoPointDto> points) {
        String coordinates = points.stream()
                .map(point -> String.format(Locale.ROOT, "%.6f,%.6f", point.lon(), point.lat()))
                .collect(Collectors.joining(";"));
        return URI.create(server.baseUrl() + "/route/v1/driving/" + coordinates
                + "?steps=true&overview=full&geometries=geojson");
    }

    private static Optional<OsrmResponse> failure(Server server, String reason) {
        logFailure(server, reason);
        return Optional.empty();
    }

    private static void logFailure(Server server, String reason) {
        log.warn("Rota servisi yanıt vermedi ({}): {}", server.host(), reason);
    }
}
