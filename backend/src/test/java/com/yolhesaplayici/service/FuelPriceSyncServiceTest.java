package com.yolhesaplayici.service;

import com.yolhesaplayici.config.RestTemplateConfig;
import com.yolhesaplayici.dto.FuelPriceUpdateItemDto;
import com.yolhesaplayici.exception.FuelSyncUnavailableException;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;
import org.springframework.http.MediaType;
import org.springframework.test.web.client.MockRestServiceServer;
import org.springframework.web.client.RestTemplate;

import java.math.BigDecimal;
import java.net.SocketTimeoutException;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertDoesNotThrow;
import static org.junit.jupiter.api.Assertions.assertFalse;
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
import static org.springframework.test.web.client.response.MockRestResponseCreators.withSuccess;

class FuelPriceSyncServiceTest {

    private static final String URL = "http://collect.test/gasPrice/turkeyPrice";
    private static final String BRANDS = """
            {"success":true,"result":[
              {"marka":"Aytemiz","benzin":1,"motorin":2,"lpg":3},
              {"marka":"Opet","benzin":"52,4567","motorin":54.1,"lpg":"28.90","elektrik":9,"katkili":"-"}]}""";

    private final RestTemplate restTemplate = new RestTemplate();
    private final MockRestServiceServer server = MockRestServiceServer.bindTo(restTemplate).build();
    private final FuelPriceService fuelPriceService = mock(FuelPriceService.class);

    @Test
    void readsReferenceBrandWithoutElectricity() {
        server.expect(requestTo(URL))
                .andExpect(header("Authorization", "apikey deneme"))
                .andExpect(header("User-Agent", "YakitPusulasi/1.0"))
                .andRespond(withSuccess(BRANDS, MediaType.APPLICATION_JSON));

        service("deneme").sync(9L);

        server.verify();
        verify(fuelPriceService).updateFromSource(9L,
                List.of(item("petrol", "52.457"), item("diesel", "54.100"), item("lpg", "28.900")));
    }

    @Test
    void unusablePriceIsSkippedAndFirstBrandIsFallback() {
        respond("""
                {"success":true,"result":[{"marka":"Aytemiz","benzin":"-","motorin":0,"lpg":30}]}""");

        service("deneme").sync(null);

        verify(fuelPriceService).updateFromSource(null, List.of(item("lpg", "30.000")));
    }

    @ParameterizedTest
    @ValueSource(strings = {
            "{\"success\":false,\"result\":null}", "{\"success\":true,\"result\":[]}", "{\"success\":true}",
            "{\"success\":true,\"result\":[{\"marka\":\"Opet\",\"benzin\":\"-\",\"motorin\":1e999999999}]}",
            "bozuk"})
    void unusableResponseIsUnavailable(String body) {
        respond(body);
        assertUnavailable();
    }

    @Test
    void serverErrorIsUnavailable() {
        server.expect(requestTo(URL)).andRespond(withServerError());
        assertUnavailable();
    }

    @Test
    void timeoutIsUnavailable() {
        server.expect(requestTo(URL)).andRespond(withException(new SocketTimeoutException()));
        assertUnavailable();
    }

    @Test
    void withoutKeyNoRequestIsSent() {
        when(fuelPriceService.hasStalePrice()).thenReturn(true);
        FuelPriceSyncService service = service(" ");

        assertFalse(service.isEnabled());
        assertThrows(FuelSyncUnavailableException.class, () -> service.sync(9L));
        service.syncOnStartup();
        service.syncDaily();

        // Beklenmeyen istek sunucuda AssertionError fırlatırdı
        verify(fuelPriceService, never()).updateFromSource(any(), any());
    }

    @Test
    void startupSyncsOnlyWhenAPriceIsStale() {
        FuelPriceSyncService service = service("deneme");
        assertTrue(service.isEnabled());

        service.syncOnStartup();
        verify(fuelPriceService, never()).updateFromSource(any(), any());

        when(fuelPriceService.hasStalePrice()).thenReturn(true);
        respond(BRANDS);
        service.syncOnStartup();
        verify(fuelPriceService).updateFromSource(any(), any());
    }

    @Test
    void scheduledFailureDoesNotPropagate() {
        server.expect(requestTo(URL)).andRespond(withServerError());
        assertDoesNotThrow(() -> service("deneme").syncDaily());
    }

    private void assertUnavailable() {
        assertThrows(FuelSyncUnavailableException.class, () -> service("deneme").sync(9L));
        verify(fuelPriceService, never()).updateFromSource(any(), any());
    }

    private void respond(String body) {
        server.expect(requestTo(URL)).andRespond(withSuccess(body, MediaType.APPLICATION_JSON));
    }

    private FuelPriceSyncService service(String key) {
        return new FuelPriceSyncService(restTemplate, new RestTemplateConfig().externalRequest(""),
                fuelPriceService, "http://collect.test", key);
    }

    private static FuelPriceUpdateItemDto item(String fuelType, String price) {
        return new FuelPriceUpdateItemDto(fuelType, new BigDecimal(price));
    }
}
