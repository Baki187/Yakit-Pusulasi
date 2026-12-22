package com.yolhesaplayici.service;

import com.yolhesaplayici.config.RestTemplateConfig;
import com.yolhesaplayici.dto.GeocodeResultDto;
import com.yolhesaplayici.exception.GeocodingUnavailableException;
import com.yolhesaplayici.exception.ResourceNotFoundException;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;
import org.springframework.cache.concurrent.ConcurrentMapCacheManager;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.test.web.client.ExpectedCount;
import org.springframework.test.web.client.MockRestServiceServer;
import org.springframework.web.client.RestTemplate;

import java.util.List;

import static org.hamcrest.Matchers.allOf;
import static org.hamcrest.Matchers.containsString;
import static org.hamcrest.Matchers.startsWith;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.header;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.requestTo;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withServerError;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withStatus;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withSuccess;

class GeocodingServiceTest {

    private static final String PLACE = """
            {"lat":"40.9903","lon":"29.0275","name":"Kadıköy","display_name":"Kadıköy, İstanbul, Türkiye",
             "address":{"town":"Kadıköy","province":"İstanbul","country":"Türkiye"},"extra":1}""";
    private static final GeocodeResultDto KADIKOY = new GeocodeResultDto(40.9903, 29.0275, "Kadıköy",
            "Kadıköy, İstanbul, Türkiye", "İstanbul", "Türkiye");

    private ExternalCallThrottle throttle;
    private MockRestServiceServer nominatim;
    private MockRestServiceServer shortLinks;
    private GeocodingService service;

    @BeforeEach
    void setUp() {
        RestTemplate restTemplate = new RestTemplate();
        RestTemplate noRedirectRestTemplate = new RestTemplate();
        nominatim = MockRestServiceServer.bindTo(restTemplate).build();
        shortLinks = MockRestServiceServer.bindTo(noRedirectRestTemplate).build();
        throttle = mock(ExternalCallThrottle.class);
        when(throttle.acquire(any())).thenReturn(true);
        service = new GeocodingService(restTemplate, noRedirectRestTemplate,
                new RestTemplateConfig().externalRequest(""), throttle,
                new ConcurrentMapCacheManager(), "http://nominatim.test");
    }

    @Test
    void searchMapsResultsAndCachesByQueryAndLanguage() {
        expectSearch("accept-language=tr", "[" + PLACE + "]");
        expectSearch("accept-language=en", "[]");

        assertEquals(List.of(KADIKOY), service.search(" kadikoy ", null));
        assertEquals(List.of(KADIKOY), service.search("kadikoy", "tr")); // önbellekten
        assertEquals(List.of(), service.search("kadikoy", "EN"));
        nominatim.verify();
    }

    @Test
    void searchRejectsInvalidLength() {
        for (String query : List.of("", " a ", "a".repeat(201))) {
            assertThrows(IllegalArgumentException.class, () -> service.search(query, null));
        }
    }

    @Test
    void failuresAreUnavailableAndNotCached() {
        nominatim.expect(requestTo(containsString("/search"))).andRespond(withServerError());
        expectSearch("q=kadikoy", "[" + PLACE + "]");

        assertThrows(GeocodingUnavailableException.class, () -> service.search("kadikoy", null));
        assertEquals(1, service.search("kadikoy", null).size());

        when(throttle.acquire("nominatim")).thenReturn(false);
        assertThrows(GeocodingUnavailableException.class, () -> service.reverse(41, 29, null));
    }

    @Test
    void reverseReturnsAddressOrNotFound() {
        expectReverse(PLACE);
        assertEquals(KADIKOY, service.reverse(40.99, 29.02, "tr"));
        assertEquals(KADIKOY, service.reverse(40.99, 29.02, null)); // önbellekten

        nominatim.reset();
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
        nominatim.expect(requestTo(containsString("/reverse"))).andRespond(withServerError());

        GeocodeResultDto result = service.resolveSharedLink("https://maps.google.com/?q=40.99,29.02");

        assertEquals(40.99, result.lat());
        assertEquals("Paylaşılan Konum", result.name());
        assertNull(result.city());
    }

    @Test
    void sharedLinkWithoutCoordinatesSearchesPlaceName() {
        nominatim.expect(requestTo(containsString("/search?q=Kadikoy%20Moda&")))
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

    private void redirect(String from, String to) {
        shortLinks.expect(requestTo(from)).andRespond(withStatus(HttpStatus.FOUND).header("Location", to));
    }

    private void expectSearch(String queryPart, String body) {
        nominatim.expect(requestTo(allOf(startsWith("http://nominatim.test/search?q=kadikoy&format=jsonv2"),
                        containsString("limit=8"), containsString("viewbox="), containsString(queryPart))))
                .andExpect(header("User-Agent", "YakitPusulasi/1.0"))
                .andRespond(withSuccess(body, MediaType.APPLICATION_JSON));
    }

    private void expectReverse(String body) {
        nominatim.expect(requestTo(startsWith("http://nominatim.test/reverse?lat=")))
                .andRespond(withSuccess(body, MediaType.APPLICATION_JSON));
    }
}
