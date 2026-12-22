package com.yolhesaplayici.it;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.test.web.servlet.ResultActions;

import java.util.List;
import java.util.Map;

import static org.hamcrest.Matchers.containsString;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class GeocodingIT extends AbstractIntegrationTest {

    @Test
    @DisplayName("Misafir adres arar; ikinci aynı arama önbellekten gelir")
    void guestSearchesAddress() throws Exception {
        for (int i = 0; i < 2; i++) {
            search("Kadıköy").andExpect(status().isOk())
                    .andExpect(jsonPath("$.length()").value(1))
                    .andExpect(jsonPath("$[0].lat").value(40.9903))
                    .andExpect(jsonPath("$[0].lon").value(29.0275))
                    .andExpect(jsonPath("$[0].name").value("Kadıköy"))
                    .andExpect(jsonPath("$[0].displayAddress").value("Kadıköy, İstanbul, Türkiye"))
                    .andExpect(jsonPath("$[0].city").value("İstanbul"))
                    .andExpect(jsonPath("$[0].country").value("Türkiye"));
        }
        assertEquals(1, EXTERNAL.requests().size());
    }

    @Test
    @DisplayName("Arama metni 2-200 karakter değilse 400")
    void invalidQueryIsRejected() throws Exception {
        for (String q : List.of("", "a", "a".repeat(201))) {
            search(q).andExpect(status().isBadRequest()).andExpect(jsonPath("$.error").value("INVALID_REQUEST"));
        }
        assertTrue(EXTERNAL.requests().isEmpty());
    }

    @Test
    @DisplayName("Koordinattan adres bulunur; aralık dışı ve sayı olmayan koordinat 400, adres yoksa 404")
    void reverseGeocoding() throws Exception {
        reverse("40.99", "29.02").andExpect(status().isOk()).andExpect(jsonPath("$.name").value("Kadıköy"));
        for (String lat : List.of("90.1", "NaN", "abc")) {
            reverse(lat, "29").andExpect(status().isBadRequest())
                    .andExpect(jsonPath("$.error").value("INVALID_REQUEST"));
        }

        EXTERNAL.geocodingReplies(200, "[]", "{\"error\":\"Unable to geocode\"}");
        reverse("43.5", "34").andExpect(status().isNotFound())
                .andExpect(jsonPath("$.error").value("RESOURCE_NOT_FOUND"));
    }

    @Test
    @DisplayName("Paylaşılan bağlantı çözülür; konum yoksa 404, yabancı alan adı ve boş adres 400")
    void sharedLink() throws Exception {
        resolve("https://www.google.com/maps/@40.99,29.02,15z").andExpect(status().isOk())
                .andExpect(jsonPath("$.lat").value(40.99))
                .andExpect(jsonPath("$.lon").value(29.02))
                .andExpect(jsonPath("$.name").value("Kadıköy"));
        resolve("https://www.google.com/maps/dir/").andExpect(status().isNotFound())
                .andExpect(jsonPath("$.error").value("RESOURCE_NOT_FOUND"));
        for (String url : List.of("https://example.com/maps/@41,29", "", "https://goo.gl/" + "a".repeat(2000))) {
            resolve(url).andExpect(status().isBadRequest())
                    .andExpect(jsonPath("$.error").value("INVALID_REQUEST"));
        }
    }

    @Test
    @DisplayName("C8: Nominatim hatası 503 GEOCODING_UNAVAILABLE (JSON); hata önbelleğe alınmaz")
    void c8NominatimFailureIsUnavailable() throws Exception {
        EXTERNAL.geocodingReplies(500, "hata", "hata");
        expectUnavailable(search("Kadıköy"));
        expectUnavailable(reverse("40.99", "29.02"));

        EXTERNAL.reset();
        search("Kadıköy").andExpect(status().isOk());
    }

    private static void expectUnavailable(ResultActions result) throws Exception {
        result.andExpect(status().isServiceUnavailable())
                .andExpect(content().contentTypeCompatibleWith("application/json"))
                .andExpect(jsonPath("$.error").value("GEOCODING_UNAVAILABLE"))
                .andExpect(jsonPath("$.message").value(containsString("Adres servisi")))
                .andExpect(jsonPath("$.timestamp").isNotEmpty());
    }

    private ResultActions search(String q) throws Exception {
        return mockMvc.perform(get("/api/geocode/search").param("q", q).with(from(uniqueIp())));
    }

    private ResultActions reverse(String lat, String lon) throws Exception {
        return mockMvc.perform(get("/api/geocode/reverse").param("lat", lat).param("lon", lon)
                .with(from(uniqueIp())));
    }

    private ResultActions resolve(String url) throws Exception {
        return mockMvc.perform(withJson(post("/api/geocode/resolve-shared-link"), Map.of("url", url))
                .with(from(uniqueIp())));
    }
}
