package com.yolhesaplayici.service;

import com.yolhesaplayici.config.RestTemplateConfig;
import com.yolhesaplayici.dto.GeoPointDto;
import com.yolhesaplayici.exception.RouteNotFoundException;
import com.yolhesaplayici.exception.RoutingUnavailableException;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;
import org.springframework.boot.test.system.CapturedOutput;
import org.springframework.boot.test.system.OutputCaptureExtension;
import org.springframework.http.HttpMethod;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.test.web.client.MockRestServiceServer;
import org.springframework.test.web.client.ResponseCreator;
import org.springframework.web.client.RestTemplate;

import java.io.IOException;
import java.net.ConnectException;
import java.net.SocketTimeoutException;
import java.time.Duration;
import java.util.List;
import java.util.concurrent.atomic.AtomicLong;

import static org.hamcrest.Matchers.startsWith;
import static org.junit.jupiter.api.Assertions.assertArrayEquals;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.anything;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.content;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.header;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.method;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.requestTo;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withException;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withStatus;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withSuccess;

@ExtendWith(OutputCaptureExtension.class)
class RoutingServiceTest {

    private static final List<GeoPointDto> POINTS = List.of(
            new GeoPointDto(41.0, 29.0, null), new GeoPointDto(40.5, 30.25, null), new GeoPointDto(39.9, 32.8, null));

    private static final String FIRST = "http://osrm.test";
    private static final String SECOND = "http://yedek.test/routed-car";
    private static final String STADIA = "http://stadia.test";
    private static final String KEY = "ornek-anahtar";
    private static final String ROUTE = """
            {"code":"Ok","routes":[{"distance":100,"duration":10,
              "geometry":{"coordinates":[[29.0,41.0],[32.8,39.9]]},"legs":[]}]}""";

    private final AtomicLong nanos = new AtomicLong();
    private RestTemplate restTemplate;
    private ExternalCallThrottle throttle;
    private MockRestServiceServer server;
    private RoutingService service;

    @BeforeEach
    void setUp() {
        restTemplate = new RestTemplate();
        server = MockRestServiceServer.bindTo(restTemplate).build();
        throttle = mock(ExternalCallThrottle.class);
        when(throttle.acquire(any())).thenReturn(true);
        service = service(FIRST);
    }

    @Test
    void readsSingleRouteThroughAllPoints() {
        server.expect(requestTo("http://osrm.test/route/v1/driving/"
                        + "29.000000,41.000000;30.250000,40.500000;32.800000,39.900000"
                        + "?steps=true&overview=full&geometries=geojson"))
                .andExpect(header("User-Agent", "YakitPusulasi/1.0"))
                .andRespond(withSuccess("""
                        {"code":"Ok","waypoints":[],"routes":[{"distance":3500.5,"duration":240,"weight":1,
                          "geometry":{"type":"LineString","coordinates":[[29.0,41.0],[32.8,39.9]]},
                          "legs":[{"steps":[{"distance":1000,"duration":100,"name":"Otoyol","ref":"O-4;E80",
                                     "geometry":{"type":"LineString","coordinates":[[29.0,41.0],[29.1,41.0]]}}]},
                                  {"steps":[{"distance":2500.5,"duration":140}]}]}]}""", MediaType.APPLICATION_JSON));

        RoutingResult result = service.route(POINTS);

        server.verify();
        assertEquals(3500.5, result.distanceMeters());
        assertEquals(240, result.durationSeconds());
        assertEquals(2, result.steps().size());
        RoutingResult.Step first = result.steps().get(0);
        assertEquals(1000, first.distanceMeters());
        assertEquals(100, first.durationSeconds());
        assertEquals("Otoyol", first.name());
        assertEquals("O-4;E80", first.ref());
        assertArrayEquals(new double[]{29.1, 41.0}, first.geometry().get(1));
        assertEquals(new RoutingResult.Step(2500.5, 140, null, null, null), result.steps().get(1));
        assertArrayEquals(new double[]{32.8, 39.9}, result.geometry().get(1));
    }

    @Test
    void missingRouteIsReported() {
        // OSRM rota bulamayınca 400 ve NoRoute döner
        respond(withStatus(HttpStatus.BAD_REQUEST).contentType(MediaType.APPLICATION_JSON)
                .body("{\"code\":\"NoRoute\",\"message\":\"Impossible route\"}"));
        assertThrows(RouteNotFoundException.class, () -> service.route(POINTS));

        respond(withSuccess("{\"code\":\"Ok\",\"routes\":[]}", MediaType.APPLICATION_JSON));
        assertThrows(RouteNotFoundException.class, () -> service.route(POINTS));
    }

    @ParameterizedTest
    @ValueSource(ints = {400, 403, 429, 500, 503})
    void httpErrorsMeanUnavailable(int status) {
        respond(withStatus(HttpStatus.valueOf(status)).contentType(MediaType.TEXT_HTML).body("<html>hata</html>"));
        assertThrows(RoutingUnavailableException.class, () -> service.route(POINTS));
    }

    @Test
    void timeoutAndUnreadableBodyMeanUnavailableWithoutLeakingAddress() {
        respond(withException(new SocketTimeoutException("Read timed out")));
        RoutingUnavailableException ex =
                assertThrows(RoutingUnavailableException.class, () -> service.route(POINTS));
        assertNull(ex.getCause()); // istisna zinciri koordinatlı adresi taşımaz

        respond(withSuccess("bozuk", MediaType.APPLICATION_JSON));
        assertThrows(RoutingUnavailableException.class, () -> service.route(POINTS));
        respond(withSuccess());
        assertThrows(RoutingUnavailableException.class, () -> service.route(POINTS));
    }

    @Test
    void fullQueueMeansUnavailableAndSendsNothing() {
        service = service(FIRST + "," + SECOND);
        when(throttle.acquire(FIRST)).thenReturn(false);
        assertThrows(RoutingUnavailableException.class, () -> service.route(POINTS));
        server.verify();
    }

    @Test
    void unreachableOrFailingServerFallsBackToNext() {
        for (ResponseCreator failure : List.of(withException(new ConnectException("Connection refused")),
                withException(new SocketTimeoutException("Read timed out")),
                withStatus(HttpStatus.SERVICE_UNAVAILABLE), withStatus(HttpStatus.FORBIDDEN),
                withStatus(HttpStatus.BAD_REQUEST).contentType(MediaType.TEXT_HTML).body("<html>hata</html>"))) {
            service = service(FIRST + " , " + SECOND); // boşluk ayıklanır
            server.reset();
            expect(FIRST, failure);
            expect(SECOND, withSuccess(ROUTE, MediaType.APPLICATION_JSON));

            assertEquals(100, service.route(POINTS).distanceMeters());
            server.verify();
        }
        verify(throttle, times(5)).acquire(FIRST); // sıra her sunucu için ayrıdır
        verify(throttle, times(5)).acquire(SECOND);
    }

    @Test
    void missingRouteDoesNotTryNextServer() {
        service = service(FIRST + "," + SECOND);
        for (int i = 0; i < 2; i++) { // sunucu yanıt verdi: ikinci istekte de atlanmaz
            server.reset();
            expect(FIRST, withStatus(HttpStatus.BAD_REQUEST).contentType(MediaType.APPLICATION_JSON)
                    .body("{\"code\":\"NoRoute\"}"));
            assertThrows(RouteNotFoundException.class, () -> service.route(POINTS));
            server.verify();
        }
    }

    @Test
    void allServersFailingMeansUnavailableAndAllAreTriedAgain() {
        service = service(FIRST + "," + SECOND);
        for (int i = 0; i < 2; i++) { // ikinci istekte ikisi de atlanmış durumdadır
            server.reset();
            expect(FIRST, withException(new ConnectException()));
            expect(SECOND, withStatus(HttpStatus.BAD_GATEWAY));
            assertThrows(RoutingUnavailableException.class, () -> service.route(POINTS));
            server.verify();
        }
    }

    @Test
    void failedServerIsSkippedForTenMinutes() {
        service = service(FIRST + "," + SECOND);
        expect(FIRST, withException(new ConnectException()));
        expect(SECOND, withSuccess(ROUTE, MediaType.APPLICATION_JSON));
        service.route(POINTS);
        server.verify();

        nanos.addAndGet(Duration.ofMinutes(10).toNanos() - 1);
        server.reset();
        expect(SECOND, withSuccess(ROUTE, MediaType.APPLICATION_JSON));
        service.route(POINTS);
        server.verify();

        nanos.incrementAndGet();
        server.reset();
        expect(FIRST, withSuccess(ROUTE, MediaType.APPLICATION_JSON));
        service.route(POINTS);
        server.verify();
    }

    @Test
    void logNamesHostAndRootCauseWithoutCoordinates(CapturedOutput output) {
        service = service(FIRST + "," + SECOND);
        expect(FIRST, withException(new IOException("gizli-ileti", new ConnectException("gizli-kök"))));
        expect(SECOND, withStatus(HttpStatus.BAD_GATEWAY));
        assertThrows(RoutingUnavailableException.class, () -> service.route(POINTS));

        String log = output.getAll();
        assertTrue(log.contains("Rota servisi yanıt vermedi (osrm.test): "
                + "ResourceAccessException, kök neden ConnectException"), log);
        assertTrue(log.contains("Rota servisi yanıt vermedi (yedek.test): HTTP 502"), log);
        for (String secret : List.of("41.0", "29.0", "/route/v1", "routed-car", "gizli")) {
            assertFalse(log.contains(secret), secret);
        }
    }

    @Test
    void stadiaIsUsedWhenAllOsrmServersFail() {
        service = service(FIRST + "," + SECOND, " " + KEY + " ");
        expect(FIRST, withException(new ConnectException()));
        expect(SECOND, withStatus(HttpStatus.BAD_GATEWAY));
        server.expect(requestTo(STADIA + "/route/v1")) // anahtar adreste değildir
                .andExpect(method(HttpMethod.POST))
                .andExpect(header("Authorization", "Stadia-Auth " + KEY))
                .andExpect(header("User-Agent", "YakitPusulasi/1.0"))
                .andExpect(content().contentType(MediaType.APPLICATION_JSON))
                .andExpect(content().json("""
                        {"locations":[{"lat":41.0,"lon":29.0,"type":"break"},{"lat":40.5,"lon":30.25,"type":"break"},
                          {"lat":39.9,"lon":32.8,"type":"break"}],
                         "costing":"auto","format":"osrm","shape_format":"polyline6","units":"kilometers"}""", true))
                .andRespond(withSuccess("""
                        {"code":"Ok","routes":[{"distance":3500,"duration":240,
                          "geometry":{"type":"LineString","coordinates":[[29.0,41.0],[32.8,39.9]]},
                          "legs":[{"steps":[
                            {"distance":3000,"duration":100,"name":"Otoyol","ref":"O-4; E 80",
                             "geometry":{"type":"LineString","coordinates":[[29.0,41.0],[29.1,41.0]]}},
                            {"distance":500,"duration":140,"geometry":"_izlhA~rlgdF_{geC~ywl@"}]}]}]}""",
                        MediaType.APPLICATION_JSON));

        RoutingResult result = service.route(POINTS);

        server.verify();
        assertEquals(3500, result.distanceMeters());
        assertArrayEquals(new double[]{32.8, 39.9}, result.geometry().get(1));
        assertEquals("O-4; E 80", result.steps().get(0).ref());
        assertArrayEquals(new double[]{29.1, 41.0}, result.steps().get(0).geometry().get(1));
        // Kodlanmış çizgi de [boylam, enlem] olur
        assertArrayEquals(new double[]{-120.2, 38.5}, result.steps().get(1).geometry().get(0), 1e-9);
        assertArrayEquals(new double[]{-120.95, 40.7}, result.steps().get(1).geometry().get(1), 1e-9);
    }

    @Test
    void encodedRouteGeometryIsDecodedAndBrokenOneMeansUnavailable() {
        service = service(FIRST, KEY);
        expect(FIRST, withException(new ConnectException()));
        expectStadia(withSuccess(ROUTE.replace("{\"coordinates\":[[29.0,41.0],[32.8,39.9]]}",
                "\"_izlhA~rlgdF_{geC~ywl@\""), MediaType.APPLICATION_JSON));
        assertArrayEquals(new double[]{-120.95, 40.7}, service.route(POINTS).geometry().get(1), 1e-9);

        nextRequests();
        expectStadia(withSuccess(ROUTE.replace("{\"coordinates\":[[29.0,41.0],[32.8,39.9]]}", "\"_izlhA\""),
                MediaType.APPLICATION_JSON));
        assertThrows(RoutingUnavailableException.class, () -> service.route(POINTS));
        server.verify();
    }

    @Test
    void stadiaIsNotUsedWithoutKeyOrWhenOsrmAnswers() {
        for (String blank : List.of("", "  ")) {
            service = service(FIRST, blank);
            server.reset();
            expect(FIRST, withException(new ConnectException()));
            assertThrows(RoutingUnavailableException.class, () -> service.route(POINTS));
            server.verify();
        }
        service = service(FIRST, KEY);
        server.reset();
        expect(FIRST, withStatus(HttpStatus.BAD_REQUEST).contentType(MediaType.APPLICATION_JSON)
                .body("{\"code\":\"NoRoute\"}"));
        assertThrows(RouteNotFoundException.class, () -> service.route(POINTS));
        server.verify();
        verify(throttle, never()).acquire(STADIA);
    }

    @Test
    void stadiaReportsMissingRoute() {
        service = service(FIRST, KEY);
        expect(FIRST, withException(new ConnectException()));
        expectStadia(withStatus(HttpStatus.BAD_REQUEST).contentType(MediaType.APPLICATION_JSON)
                .body("{\"code\":\"NoRoute\",\"message\":\"Impossible route between points\"}"));
        assertThrows(RouteNotFoundException.class, () -> service.route(POINTS));
        server.verify();
    }

    @Test
    void stadiaFailureMeansUnavailableAndLogHasNoKeyOrCoordinates(CapturedOutput output) {
        service = service(FIRST, KEY);
        for (ResponseCreator failure : List.of(withStatus(HttpStatus.UNAUTHORIZED),
                withStatus(HttpStatus.TOO_MANY_REQUESTS), withException(new IOException(KEY)),
                withStatus(HttpStatus.BAD_REQUEST).contentType(MediaType.APPLICATION_JSON).body("{\"error\":\"x\"}"))) {
            server.reset();
            expect(FIRST, withException(new ConnectException()));
            expectStadia(failure);
            assertThrows(RoutingUnavailableException.class, () -> service.route(POINTS));
            server.verify();
        }
        String log = output.getAll();
        assertTrue(log.contains("Rota servisi yanıt vermedi (stadia.test): HTTP 401"), log);
        assertTrue(log.contains("Rota servisi yanıt vermedi (stadia.test): HTTP 400"), log);
        for (String secret : List.of(KEY, "Stadia-Auth", "41.0", "29.0", "/route/v1")) {
            assertFalse(log.contains(secret), secret);
        }
    }

    @Test
    void emptyServerListIsRejected() {
        assertThrows(IllegalStateException.class, () -> service(" , "));
    }

    private RoutingService service(String baseUrls) {
        return service(baseUrls, "");
    }

    private RoutingService service(String baseUrls, String stadiaKey) {
        return new RoutingService(restTemplate, new RestTemplateConfig().externalRequest(""),
                throttle, baseUrls, STADIA, stadiaKey, nanos::get);
    }

    private void expect(String baseUrl, ResponseCreator response) {
        server.expect(requestTo(startsWith(baseUrl + "/route/v1/driving/"))).andRespond(response);
    }

    /** Önceki beklentiler karşılandı mı bakar; yenileri eklenebilir. */
    private void nextRequests() {
        server.verify();
        server.reset();
    }

    private void expectStadia(ResponseCreator response) {
        server.expect(requestTo(STADIA + "/route/v1")).andRespond(response);
    }

    private void respond(ResponseCreator response) {
        server.reset();
        server.expect(anything()).andRespond(response);
    }
}
