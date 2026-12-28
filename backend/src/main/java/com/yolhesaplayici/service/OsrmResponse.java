package com.yolhesaplayici.service;

import com.fasterxml.jackson.annotation.JsonCreator;
import com.yolhesaplayici.exception.RouteNotFoundException;
import com.yolhesaplayici.service.ExternalServerChain.UnusableReplyException;
import org.springframework.web.client.HttpClientErrorException;
import org.springframework.web.client.RestClientException;

import java.util.ArrayList;
import java.util.List;
import java.util.function.Supplier;

/** OSRM biçimindeki rota yanıtının kullanılan alanları; OSRM ve Stadia Maps aynı biçimi döndürür. */
record OsrmResponse(String code, List<Route> routes) {

    private static final String OK = "Ok";

    record Route(double distance, double duration, Geometry geometry, List<Leg> legs) {}

    record Leg(List<Step> steps) {}

    record Step(double distance, double duration, String name, String ref, Geometry geometry) {}

    /** GeoJSON nesnesi veya kodlanmış çizgi (polyline6) metni olarak gelir. */
    record Geometry(List<double[]> coordinates) {

        @JsonCreator(mode = JsonCreator.Mode.PROPERTIES)
        Geometry {}

        @JsonCreator(mode = JsonCreator.Mode.DELEGATING)
        static Geometry fromPolyline6(String encoded) {
            return new Geometry(decodePolyline6(encoded));
        }
    }

    /** İsteği gönderir ve yanıtı çevirir. */
    static RoutingResult read(Supplier<OsrmResponse> request) {
        OsrmResponse body;
        try {
            body = request.get();
        } catch (HttpClientErrorException.BadRequest ex) {
            // "Rota yok" durumu 400 ve gövdede code (NoRoute, NoSegment...) ile bildirilir
            body = errorBody(ex);
            if (body == null) {
                throw ex;
            }
        }
        if (body == null) {
            throw new UnusableReplyException("boş yanıt");
        }
        return body.toResult();
    }

    /** Hata yanıtındaki OSRM gövdesi; gövde OSRM biçiminde değilse {@code null}. */
    private static OsrmResponse errorBody(HttpClientErrorException ex) {
        try {
            OsrmResponse body = ex.getResponseBodyAs(OsrmResponse.class);
            return body != null && body.code() != null ? body : null;
        } catch (RestClientException notOsrm) {
            return null;
        }
    }

    private RoutingResult toResult() {
        if (!OK.equals(code) || routes == null || routes.isEmpty()) {
            throw new RouteNotFoundException();
        }
        Route route = routes.get(0);
        if (route.legs() == null || route.geometry() == null || route.geometry().coordinates() == null) {
            throw new UnusableReplyException("eksik yanıt");
        }
        List<RoutingResult.Step> steps = route.legs().stream()
                .filter(leg -> leg.steps() != null)
                .flatMap(leg -> leg.steps().stream())
                .map(step -> new RoutingResult.Step(step.distance(), step.duration(), step.name(), step.ref(),
                        step.geometry() == null ? null : step.geometry().coordinates()))
                .toList();
        return new RoutingResult(route.distance(), route.duration(), steps, route.geometry().coordinates());
    }

    /** Google çizgi biçimi, 6 ondalık basamak: önce enlem, sonra boylam farkı. Sonuç [boylam, enlem]. */
    static List<double[]> decodePolyline6(String encoded) {
        List<double[]> points = new ArrayList<>();
        long[] latLon = new long[2];
        int index = 0;
        while (index < encoded.length()) {
            for (int axis = 0; axis < 2; axis++) {
                long value = 0;
                int shift = 0;
                int chunk;
                do {
                    if (index == encoded.length()) {
                        throw new IllegalArgumentException("Çizgi yarım kalmış");
                    }
                    chunk = encoded.charAt(index++) - 63;
                    value |= (long) (chunk & 0x1f) << shift;
                    shift += 5;
                } while (chunk >= 0x20);
                latLon[axis] += (value & 1) == 0 ? value >> 1 : ~(value >> 1);
            }
            points.add(new double[]{latLon[1] / 1e6, latLon[0] / 1e6});
        }
        return points;
    }
}
