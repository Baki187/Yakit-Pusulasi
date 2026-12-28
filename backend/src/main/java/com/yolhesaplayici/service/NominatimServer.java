package com.yolhesaplayici.service;

import com.yolhesaplayici.dto.GeocodeResultDto;
import com.yolhesaplayici.exception.ResourceNotFoundException;
import org.springframework.http.HttpEntity;
import org.springframework.http.HttpMethod;
import org.springframework.web.client.RestTemplate;

import java.util.Arrays;
import java.util.List;
import java.util.Objects;
import java.util.stream.Stream;

/** Nominatim adres servisi */
record NominatimServer(String baseUrl, RestTemplate restTemplate, HttpEntity<Void> externalRequest)
        implements AddressServer {

    /** Türkiye'nin sınır kutusu: içindeki sonuçlar öne alınır, dışındakiler elenmez. */
    private static final String TURKEY_VIEWBOX = "25.6,42.2,44.9,35.8";

    // Yanıtın kullanılan alanları (JSON adlarıyla). Sonuç yoksa yalnızca error doludur.
    private record Place(Double lat, Double lon, String name, String display_name, Address address, String error) {}

    private record Address(String city, String province, String town, String municipality, String village,
                           String country) {}

    @Override
    public List<GeocodeResultDto> search(String text, String language) {
        Place[] places = get(Place[].class,
                "/search?q={q}&format=jsonv2&addressdetails=1&limit={limit}&accept-language={lang}&viewbox={viewbox}",
                text, MAX_RESULTS, language, TURKEY_VIEWBOX);
        return Arrays.stream(places)
                .filter(place -> place.lat() != null && place.lon() != null)
                .map(NominatimServer::toResult)
                .toList();
    }

    @Override
    public GeocodeResultDto reverse(double lat, double lon, String language) {
        Place place = get(Place.class,
                "/reverse?lat={lat}&lon={lon}&format=jsonv2&addressdetails=1&accept-language={lang}",
                AddressServer.decimal(lat), AddressServer.decimal(lon), language);
        if (place.error() != null || place.lat() == null || place.lon() == null) {
            throw new ResourceNotFoundException("Bu konum için adres bulunamadı"); // ör. açık deniz
        }
        return toResult(place);
    }

    private <T> T get(Class<T> type, String pathAndQuery, Object... variables) {
        return AddressServer.requireBody(restTemplate.exchange(baseUrl + pathAndQuery, HttpMethod.GET,
                externalRequest, type, variables).getBody());
    }

    private static GeocodeResultDto toResult(Place place) {
        String address = place.display_name() == null ? "" : place.display_name();
        String name = place.name() != null && !place.name().isBlank()
                ? place.name() : address.split(",", 2)[0].strip();
        Address details = place.address();
        return new GeocodeResultDto(place.lat(), place.lon(), name, address,
                details == null ? null : cityOf(details),
                details == null ? null : details.country());
    }

    /** Türkiye'de il, "province" alanındadır; ilçe ve köyden önce gelir. */
    private static String cityOf(Address address) {
        return Stream.of(address.city(), address.province(), address.town(), address.municipality(),
                        address.village())
                .filter(Objects::nonNull)
                .findFirst()
                .orElse(null);
    }
}
