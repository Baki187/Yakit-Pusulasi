package com.yolhesaplayici.service;

import com.yolhesaplayici.dto.GeocodeResultDto;
import com.yolhesaplayici.exception.ResourceNotFoundException;
import com.yolhesaplayici.service.ExternalServerChain.UnusableReplyException;
import org.springframework.http.HttpEntity;
import org.springframework.http.HttpMethod;
import org.springframework.util.StringUtils;
import org.springframework.web.client.RestTemplate;

import java.util.List;
import java.util.stream.Collectors;
import java.util.stream.Stream;

/** Photon adres servisi. Türkçe dil seçeneği olmadığı için dil gönderilmez, yerel adlar gelir. */
record PhotonServer(String baseUrl, RestTemplate restTemplate, HttpEntity<Void> externalRequest)
        implements AddressServer {

    /** Türkiye'nin ortası: yakınındaki sonuçlar öne alınır, uzaktakiler elenmez. */
    private static final int BIAS_LAT = 39;
    private static final int BIAS_LON = 35;
    private static final String TURKEY = "TR";

    // GeoJSON yanıtının kullanılan alanları
    private record Reply(List<Feature> features) {}

    private record Feature(Geometry geometry, Properties properties) {}

    private record Geometry(double[] coordinates) {}

    private record Properties(String name, String street, String housenumber, String district, String city,
                              String county, String state, String country, String countrycode) {}

    @Override
    public List<GeocodeResultDto> search(String text, String language) {
        return get("/api/?q={q}&limit={limit}&lat={lat}&lon={lon}", text, MAX_RESULTS, BIAS_LAT, BIAS_LON);
    }

    @Override
    public GeocodeResultDto reverse(double lat, double lon, String language) {
        return get("/reverse?lat={lat}&lon={lon}", AddressServer.decimal(lat), AddressServer.decimal(lon)).stream()
                .findFirst()
                .orElseThrow(() -> new ResourceNotFoundException("Bu konum için adres bulunamadı"));
    }

    private List<GeocodeResultDto> get(String pathAndQuery, Object... variables) {
        Reply reply = AddressServer.requireBody(restTemplate.exchange(baseUrl + pathAndQuery, HttpMethod.GET,
                externalRequest, Reply.class, variables).getBody());
        if (reply.features() == null) {
            throw new UnusableReplyException("eksik yanıt");
        }
        return reply.features().stream()
                .filter(PhotonServer::hasLocation)
                .map(PhotonServer::toResult)
                .toList();
    }

    private static boolean hasLocation(Feature feature) {
        return feature.properties() != null && feature.geometry() != null
                && feature.geometry().coordinates() != null && feature.geometry().coordinates().length >= 2;
    }

    private static GeocodeResultDto toResult(Feature feature) {
        Properties place = feature.properties();
        double[] lonLat = feature.geometry().coordinates();
        String street = Stream.of(place.street(), place.housenumber())
                .filter(StringUtils::hasText)
                .collect(Collectors.joining(" "));
        String address = Stream.of(place.name(), street, place.district(), place.city(), place.county(),
                        place.state(), place.country())
                .filter(StringUtils::hasText)
                .distinct()
                .collect(Collectors.joining(", "));
        // Yalnızca sokağı veya şehri bilinen yerin adı boştur
        String name = firstText(place.name(), StringUtils.hasText(place.street()) ? street : null, place.city(),
                address.split(",", 2)[0]);
        return new GeocodeResultDto(lonLat[1], lonLat[0], name, address,
                cityOf(place), place.country());
    }

    /** Türkiye'de il "state" alanındadır, "city" ilçedir; Nominatim sonucuyla aynı olsun diye il seçilir. */
    private static String cityOf(Properties place) {
        return TURKEY.equalsIgnoreCase(place.countrycode())
                ? firstText(place.state(), place.city()) : firstText(place.city(), place.state());
    }

    private static String firstText(String... values) {
        return Stream.of(values).filter(StringUtils::hasText).findFirst().orElse(null);
    }
}
