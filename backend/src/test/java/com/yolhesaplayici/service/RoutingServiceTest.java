package com.yolhesaplayici.service;

import com.yolhesaplayici.config.RestTemplateConfig;
import com.yolhesaplayici.dto.GeoPointDto;
import com.yolhesaplayici.exception.RouteNotFoundException;
import com.yolhesaplayici.exception.RoutingUnavailableException;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.test.web.client.MockRestServiceServer;
import org.springframework.test.web.client.ResponseCreator;
import org.springframework.web.client.RestTemplate;

import java.net.SocketTimeoutException;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertArrayEquals;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.anything;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.header;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.requestTo;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withException;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withStatus;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withSuccess;

class RoutingServiceTest {

    private static final List<GeoPointDto> POINTS = List.of(
            new GeoPointDto(41.0, 29.0, null), new GeoPointDto(40.5, 30.25, null), new GeoPointDto(39.9, 32.8, null));

    private ExternalCallThrottle throttle;
    private MockRestServiceServer server;
    private RoutingService service;

    @BeforeEach
    void setUp() {
        RestTemplate restTemplate = new RestTemplate();
        server = MockRestServiceServer.bindTo(restTemplate).build();
        throttle = mock(ExternalCallThrottle.class);
        when(throttle.acquire(any())).thenReturn(true);
        service = new RoutingService(restTemplate, new RestTemplateConfig().externalRequest(""),
                throttle, "http://osrm.test");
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
        when(throttle.acquire("osrm")).thenReturn(false);
        assertThrows(RoutingUnavailableException.class, () -> service.route(POINTS));
        server.verify();
    }

    private void respond(ResponseCreator response) {
        server.reset();
        server.expect(anything()).andRespond(response);
    }
}
