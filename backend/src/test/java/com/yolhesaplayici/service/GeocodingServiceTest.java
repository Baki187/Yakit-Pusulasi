package com.yolhesaplayici.service;

import com.yolhesaplayici.config.RestTemplateConfig;
import com.yolhesaplayici.dto.GeocodeResultDto;
import com.yolhesaplayici.exception.GeocodingUnavailableException;
import com.yolhesaplayici.exception.ResourceNotFoundException;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;
import org.springframework.boot.test.system.CapturedOutput;
import org.springframework.boot.test.system.OutputCaptureExtension;
import org.springframework.cache.concurrent.ConcurrentMapCacheManager;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.test.web.client.ExpectedCount;
import org.springframework.test.web.client.MockRestServiceServer;
import org.springframework.test.web.client.ResponseCreator;
import org.springframework.web.client.RestTemplate;

import java.net.SocketTimeoutException;
import java.time.Duration;
import java.util.List;
import java.util.concurrent.atomic.AtomicLong;

import static org.hamcrest.Matchers.allOf;
import static org.hamcrest.Matchers.containsString;
import static org.hamcrest.Matchers.startsWith;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.header;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.requestTo;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withException;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withServerError;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withStatus;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withSuccess;

@ExtendWith(OutputCaptureExtension.class)
class GeocodingServiceTest {

    private static final String NOMINATIM = "http://nominatim.test";
    private static final String PHOTON = "http://photon.test";
    private static final String PHOTON_PLACE = """
            {"type":"FeatureCollection","features":[{"type":"Feature",
              "geometry":{"type":"Point","coordinates":[29.0275,40.9903]},
              "properties":{"osm_id":1,"name":"Kadıköy","state":"İstanbul","country":"Türkiye","countrycode":"TR"}}]}""";

    private static final String PLACE = """
            {"lat":"40.9903","lon":"29.0275","name":"Kadıköy","display_name":"Kadıköy, İstanbul, Türkiye",
             "address":{"town":"Kadıköy","province":"İstanbul","country":"Türkiye"},"extra":1}""";
    private static final GeocodeResultDto KADIKOY = new GeocodeResultDto(40.9903, 29.0275, "Kadıköy",
            "Kadıköy, İstanbul, Türkiye", "İstanbul", "Türkiye");

    private ExternalCallThrottle throttle;
    private final AtomicLong nanos = new AtomicLong();
    private MockRestServiceServer server;
    private MockRestServiceServer shortLinks;
    private GeocodingService service;

    @BeforeEach
    void setUp() {
        RestTemplate restTemplate = new RestTemplate();
        RestTemplate noRedirectRestTemplate = new RestTemplate();
        server = MockRestServiceServer.bindTo(restTemplate).build();
        shortLinks = MockRestServiceServer.bindTo(noRedirectRestTemplate).build();
        throttle = mock(ExternalCallThrottle.class);
        when(throttle.acquire(any())).thenReturn(true);
        service = new GeocodingService(restTemplate, noRedirectRestTemplate,
                new RestTemplateConfig().externalRequest(""), throttle,
                new ConcurrentMapCacheManager(), NOMINATIM, PHOTON, nanos::get);
    }

    @Test
    void searchMapsResultsAndCachesByQueryAndLanguage() {
        expectSearch("accept-language=tr", "[" + PLACE + "]");
        expectSearch("accept-language=en", "[]");

        assertEquals(List.of(KADIKOY), service.search(" kadikoy ", null));
        assertEquals(List.of(KADIKOY), service.search("kadikoy", "tr")); // önbellekten
        assertEquals(List.of(), service.search("kadikoy", "EN"));
        server.verify();
    }

    @Test
    void unusableNominatimReplyFallsBackToPhoton() {
        for (ResponseCreator failure : List.of(
                withSuccess("<html>engellendi</html>", MediaType.TEXT_HTML),
                withSuccess("<html>engellendi</html>", MediaType.APPLICATION_JSON),
                withSuccess(), withStatus(HttpStatus.FORBIDDEN), withStatus(HttpStatus.TOO_MANY_REQUESTS),
                withException(new SocketTimeoutException("Read timed out")))) {
            setUp();
            expect(NOMINATIM + "/search", failure);
            server.expect(requestTo(PHOTON + "/api/?q=kad%C4%B1k%C3%B6y&limit=8&lat=39&lon=35"))
                    .andExpect(header("User-Agent", "YakitPusulasi/1.0"))
                    .andRespond(withSuccess(PHOTON_PLACE, MediaType.APPLICATION_JSON));

            assertEquals(List.of(KADIKOY), service.search("kadıköy", "tr"));
            assertEquals(List.of(KADIKOY), service.search("kadıköy", "tr")); // önbellekten
            server.verify();
        }
    }

    @Test
    void emptyNominatimResultDoesNotTryPhoton() {
        expectSearch("q=kadikoy", "[]");
        assertEquals(List.of(), service.search("kadikoy", null));

        nextRequests();
        expectReverse("{\"error\":\"Unable to geocode\"}");
        assertThrows(ResourceNotFoundException.class, () -> service.reverse(43.5, 34, null));
        server.verify();
        verify(throttle, never()).acquire(PHOTON);
    }

    @Test
    void reverseFallsBackToPhoton() {
        expect(NOMINATIM + "/reverse", withServerError());
        server.expect(requestTo(PHOTON + "/reverse?lat=40.9900000&lon=29.0200000"))
                .andRespond(withSuccess(PHOTON_PLACE, MediaType.APPLICATION_JSON));
        assertEquals(KADIKOY, service.reverse(40.99, 29.02, "tr"));

        nextRequests();
        expect(PHOTON + "/reverse", withSuccess("{\"features\":[]}", MediaType.APPLICATION_JSON));
        assertThrows(ResourceNotFoundException.class, () -> service.reverse(43.5, 34, null));
        server.verify();
    }

    @Test
    void failedNominatimIsSkippedForTenMinutesInSearchAndReverse() {
        expect(NOMINATIM + "/search", withServerError());
        expect(PHOTON + "/api/", withSuccess(PHOTON_PLACE, MediaType.APPLICATION_JSON));
        service.search("kadikoy", null);

        nanos.addAndGet(Duration.ofMinutes(10).toNanos() - 1);
        nextRequests();
        expect(PHOTON + "/reverse", withSuccess(PHOTON_PLACE, MediaType.APPLICATION_JSON));
        service.reverse(40.99, 29.02, null);

        nanos.incrementAndGet();
        nextRequests();
        expectReverse(PLACE);
        service.reverse(40.98, 29.02, null);
        server.verify();
    }

    @Test
    void photonPlaceWithoutNameUsesStreetThenCity() {
        expect(NOMINATIM + "/search", withServerError());
        expect(PHOTON + "/api/", withSuccess("""
                {"features":[
                  {"geometry":{"coordinates":[29,41]},"properties":{"street":"Moda Caddesi","housenumber":"5",
                    "district":"Moda","city":"Kadıköy","state":"İstanbul","country":"Türkiye","countrycode":"TR"}},
                  {"geometry":{"coordinates":[30,40]},"properties":{"name":" ","housenumber":"5","city":"Berlin","state":"Eyalet"}},
                  {"geometry":null,"properties":{"name":"konumsuz"}}]}""", MediaType.APPLICATION_JSON));

        assertEquals(List.of(
                new GeocodeResultDto(41, 29, "Moda Caddesi 5",
                        "Moda Caddesi 5, Moda, Kadıköy, İstanbul, Türkiye", "İstanbul", "Türkiye"),
                new GeocodeResultDto(40, 30, "Berlin", "5, Berlin, Eyalet", "Berlin", null)), service.search("moda", null));
    }

    @Test
    void logNamesHostWithoutQueryOrCoordinates(CapturedOutput output) {
        expect(NOMINATIM + "/search", withSuccess("<html>gizli</html>", MediaType.TEXT_HTML));
        expect(PHOTON + "/api/", withStatus(HttpStatus.BAD_GATEWAY));
        assertThrows(GeocodingUnavailableException.class, () -> service.search("gizliadres", null));
        nextRequests();
        expect(NOMINATIM + "/reverse", withServerError());
        expect(PHOTON + "/reverse", withServerError());
        assertThrows(GeocodingUnavailableException.class, () -> service.reverse(40.99, 29.02, null));

        String log = output.getAll();
        assertTrue(log.contains("Adres servisi yanıt vermedi (nominatim.test): UnknownContentTypeException"), log);
        assertTrue(log.contains("Adres servisi yanıt vermedi (photon.test): HTTP 502"), log);
        for (String secret : List.of("gizli", "40.99", "29.02", "/search", "/reverse", "/api")) {
            assertFalse(log.contains(secret), secret);
        }
    }

    @Test
    void searchRejectsInvalidLength() {
        for (String query : List.of("", " a ", "a".repeat(201))) {
            assertThrows(IllegalArgumentException.class, () -> service.search(query, null));
        }
    }

    @Test
    void failuresAreUnavailableAndNotCached() {
        expect(NOMINATIM + "/search", withServerError());
        expect(PHOTON + "/api/", withServerError());
        expectSearch("q=kadikoy", "[" + PLACE + "]");

        assertThrows(GeocodingUnavailableException.class, () -> service.search("kadikoy", null));
        assertEquals(1, service.search("kadikoy", null).size()); // ikisi de atlanmışsa sıra baştan denenir

        when(throttle.acquire(NOMINATIM)).thenReturn(false);
        assertThrows(GeocodingUnavailableException.class, () -> service.reverse(41, 29, null));
    }

    @Test
    void reverseReturnsAddressOrNotFound() {
        expectReverse(PLACE);
        assertEquals(KADIKOY, service.reverse(40.99, 29.02, "tr"));
        assertEquals(KADIKOY, service.reverse(40.99, 29.02, null)); // önbellekten

        server.reset();
        expectReverse("{\"error\":\"Unable to geocode\"}");
        assertThrows(ResourceNotFoundException.class, () -> service.reverse(43.5, 34, null));
    }

    @Test
    void reverseRejectsInvalidCoordinates() {
        assertThrows(IllegalArgumentException.class, () -> service.reverse(91, 0, null));
        assertThrows(IllegalArgumentException.class, () -> service.reverse(0, -180.1, null));
        assertThrows(IllegalArgumentException.class, () -> service.reverse(Double.NaN, 0, null));
    }

    @Test
    void sharedLinkKeepsItsOwnCoordinates() {
        expectReverse(PLACE);

        GeocodeResultDto result = service.resolveSharedLink("https://www.google.com/maps/@40.99,29.02,15z");

        assertEquals(40.99, result.lat());
        assertEquals(29.02, result.lon());
        assertEquals("Kadıköy", result.name());
    }

    @Test
    void sharedLinkWorksWithoutAddressService() {
        expect(NOMINATIM + "/reverse", withServerError());
        expect(PHOTON + "/reverse", withServerError());

        GeocodeResultDto result = service.resolveSharedLink("https://maps.google.com/?q=40.99,29.02");

        assertEquals(40.99, result.lat());
        assertEquals("Paylaşılan Konum", result.name());
        assertNull(result.city());
    }

    @Test
    void sharedLinkWithoutCoordinatesSearchesPlaceName() {
        server.expect(requestTo(containsString("/search?q=Kadikoy%20Moda&")))
                .andRespond(withSuccess("[" + PLACE + "]", MediaType.APPLICATION_JSON));

        assertEquals(KADIKOY, service.resolveSharedLink("https://www.google.com/maps/place/Kadikoy+Moda/"));
        assertThrows(ResourceNotFoundException.class,
                () -> service.resolveSharedLink("https://www.google.com/maps"));
    }

    @Test
    void shortLinkIsFollowedToGoogleMaps() {
        redirect("https://goo.gl/maps/a", "https://maps.app.goo.gl/b");
        redirect("https://maps.app.goo.gl/b", "https://www.google.com/maps/@40.99,29.02,15z");
        expectReverse(PLACE);

        assertEquals("Kadıköy", service.resolveSharedLink("https://goo.gl/maps/a").name());
        shortLinks.verify();
    }

    @Test
    void shortLinkToForeignHostIsNotFollowed() {
        redirect("https://goo.gl/a", "http://169.254.169.254/@40.99,29.02");
        assertThrows(ResourceNotFoundException.class, () -> service.resolveSharedLink("https://goo.gl/a"));
        shortLinks.verify(); // ikinci istek gönderilmedi
    }

    @Test
    void shortLinkStopsAfterThreeRedirects() {
        shortLinks.expect(ExpectedCount.times(3), requestTo("https://goo.gl/a"))
                .andRespond(withStatus(HttpStatus.FOUND).header("Location", "https://goo.gl/a"));
        assertThrows(ResourceNotFoundException.class, () -> service.resolveSharedLink("https://goo.gl/a"));
        shortLinks.verify();
    }

    @Test
    void deletedShortLinkIsNotFoundAndServerErrorIsUnavailable() {
        shortLinks.expect(requestTo("https://goo.gl/a")).andRespond(withStatus(HttpStatus.NOT_FOUND));
        shortLinks.expect(requestTo("https://goo.gl/b")).andRespond(withServerError());

        assertThrows(ResourceNotFoundException.class, () -> service.resolveSharedLink("https://goo.gl/a"));
        assertThrows(GeocodingUnavailableException.class, () -> service.resolveSharedLink("https://goo.gl/b"));
    }

    @ParameterizedTest
    @ValueSource(strings = {"https://example.com/maps/@41,29,15z", "https://www.google.com/search?q=41,29",
            "https://google.com.evil.com/maps/@41,29", "https://www.google.com/mapsx/@41,29", "bozuk"})
    void foreignLinksAreRejected(String url) {
        assertThrows(IllegalArgumentException.class, () -> service.resolveSharedLink(url));
    }

    /** Önceki beklentiler karşılandı mı bakar; yenileri eklenebilir. */
    private void nextRequests() {
        server.verify();
        server.reset();
    }

    private void expect(String addressPrefix, ResponseCreator response) {
        server.expect(requestTo(startsWith(addressPrefix))).andRespond(response);
    }

    private void redirect(String from, String to) {
        shortLinks.expect(requestTo(from)).andRespond(withStatus(HttpStatus.FOUND).header("Location", to));
    }

    private void expectSearch(String queryPart, String body) {
        server.expect(requestTo(allOf(startsWith("http://nominatim.test/search?q=kadikoy&format=jsonv2"),
                        containsString("limit=8"), containsString("viewbox="), containsString(queryPart))))
                .andExpect(header("User-Agent", "YakitPusulasi/1.0"))
                .andRespond(withSuccess(body, MediaType.APPLICATION_JSON));
    }

    private void expectReverse(String body) {
        server.expect(requestTo(startsWith("http://nominatim.test/reverse?lat=")))
                .andRespond(withSuccess(body, MediaType.APPLICATION_JSON));
    }
}
