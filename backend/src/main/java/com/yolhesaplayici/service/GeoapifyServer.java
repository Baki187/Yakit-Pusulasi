package com.yolhesaplayici.service;

import com.fasterxml.jackson.annotation.JsonProperty;
import com.yolhesaplayici.dto.GeocodeResultDto;
import com.yolhesaplayici.exception.ResourceNotFoundException;
import com.yolhesaplayici.service.ExternalServerChain.UnusableReplyException;
import org.springframework.http.HttpEntity;
import org.springframework.http.HttpMethod;
import org.springframework.util.StringUtils;
import org.springframework.web.client.RestTemplate;

import java.util.ArrayList;
import java.util.List;
import java.util.regex.Pattern;
import java.util.stream.Stream;

/**
 * Geoapify adres servisi. Anahtarı yalnızca istek adresinde kabul eder; bu yüzden istek adresi ve istisna iletisi
 * loglanmaz. Anahtar {@code toString} çıktısına girmesin diye record değildir.
 */
class GeoapifyServer implements AddressServer {

    private static final String TURKEY = "tr";
    /** Türkiye'de ilin kendisi olan sonucun türü */
    private static final String PROVINCE_TYPE = "county";
    /** İlin önüne yazılan posta kodu (ör. "06420 Ankara") */
    private static final Pattern POSTCODE = Pattern.compile("^\\d{5}\\s+");

    private final String baseUrl;
    private final String apiKey;
    private final RestTemplate restTemplate;
    private final HttpEntity<Void> externalRequest;
    private final ProvinceCenters provinceCenters;

    GeoapifyServer(String baseUrl, String apiKey, RestTemplate restTemplate, HttpEntity<Void> externalRequest,
                   ProvinceCenters provinceCenters) {
        this.baseUrl = baseUrl;
        this.apiKey = apiKey;
        this.restTemplate = restTemplate;
        this.externalRequest = externalRequest;
        this.provinceCenters = provinceCenters;
    }

    // Yanıtın kullanılan alanları
    private record Reply(List<Place> results) {}

    private record Place(Double lat, Double lon, String name, @JsonProperty("address_line1") String addressLine1,
                         String formatted, String city, String county, String state, String country,
                         @JsonProperty("country_code") String countryCode,
                         @JsonProperty("result_type") String resultType) {}

    @Override
    public String baseUrl() {
        return baseUrl;
    }

    @Override
    public List<GeocodeResultDto> search(String text, String language) {
        return get("/v1/geocode/search?text={text}&lang={lang}&limit={limit}&format=json&bias=countrycode:tr"
                + "&apiKey={key}", text, language, MAX_RESULTS, apiKey);
    }

    @Override
    public GeocodeResultDto reverse(double lat, double lon, String language) {
        return get("/v1/geocode/reverse?lat={lat}&lon={lon}&lang={lang}&limit=1&format=json&apiKey={key}",
                AddressServer.decimal(lat), AddressServer.decimal(lon), language, apiKey).stream()
                .findFirst()
                .orElseThrow(() -> new ResourceNotFoundException("Bu konum için adres bulunamadı"));
    }

    private List<GeocodeResultDto> get(String pathAndQuery, Object... variables) {
        Reply reply = AddressServer.requireBody(restTemplate.exchange(baseUrl + pathAndQuery, HttpMethod.GET,
                externalRequest, Reply.class, variables).getBody());
        if (reply.results() == null) {
            throw new UnusableReplyException("eksik yanıt");
        }
        return reply.results().stream()
                .filter(place -> place.lat() != null && place.lon() != null)
                .map(this::toResult)
                .toList();
    }

    private GeocodeResultDto toResult(Place place) {
        boolean inTurkey = TURKEY.equalsIgnoreCase(place.countryCode());
        // Türkiye'de il "county" alanındadır; "state" coğrafi bölgedir (ör. İç Anadolu Bölgesi)
        String city = inTurkey ? firstText(place.county(), place.city()) : firstText(place.city(), place.state());
        String address = place.formatted() == null ? "" : place.formatted();
        if (inTurkey && city != null && !address.isBlank()) {
            address = withProvince(address, place.state(), city, place.country());
        }
        String name = firstText(place.name(), place.addressLine1(), address.split(",", 2)[0].strip());
        ProvinceCenters.Center location = inTurkey ? centerOf(place, name)
                : new ProvinceCenters.Center(place.lat(), place.lon());
        return new GeocodeResultDto(location.lat(), location.lon(), name == null ? "" : name, address, city,
                place.country());
    }

    /** İlin kendisinde Geoapify il sınırının ortasını verir; şehir merkezi onlarca km uzakta olabilir. */
    private ProvinceCenters.Center centerOf(Place place, String name) {
        ProvinceCenters.Center own = new ProvinceCenters.Center(place.lat(), place.lon());
        return PROVINCE_TYPE.equals(place.resultType()) && name != null
                ? provinceCenters.find(name).orElse(own) : own;
    }

    /** Adresteki bölge adı yerine il; il zaten yazılıysa bölge silinir, ikisi de yoksa il ülkeden önce eklenir. */
    private static String withProvince(String address, String region, String province, String country) {
        List<String> parts = new ArrayList<>(List.of(address.split(",\\s*")));
        boolean hasProvince = parts.stream()
                .anyMatch(part -> same(POSTCODE.matcher(part).replaceFirst(""), province));
        int regionIndex = same(region, province) ? -1 : indexOf(parts, region);
        if (regionIndex >= 0) {
            parts.remove(regionIndex);
        }
        if (!hasProvince) {
            int countryIndex = indexOf(parts, country);
            parts.add(regionIndex >= 0 ? regionIndex : countryIndex >= 0 ? countryIndex : parts.size(), province);
        }
        return String.join(", ", parts);
    }

    private static int indexOf(List<String> parts, String text) {
        for (int i = parts.size() - 1; i >= 0; i--) {
            if (same(parts.get(i), text)) {
                return i;
            }
        }
        return -1;
    }

    private static boolean same(String a, String b) {
        return a != null && b != null && ProvinceCenters.normalize(a).equals(ProvinceCenters.normalize(b));
    }

    private static String firstText(String... values) {
        return Stream.of(values).filter(StringUtils::hasText).findFirst().orElse(null);
    }
}
