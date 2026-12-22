package com.yolhesaplayici.service;

import org.junit.jupiter.api.Test;

import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;

class GeocodingLinkParsingTest {

    private static void assertCoords(String url, double lat, double lon) {
        Optional<double[]> c = GeocodingService.extractCoordinates(url);
        assertTrue(c.isPresent(), "Koordinat bulunamadı: " + url);
        assertEquals(lat, c.get()[0], 1e-9);
        assertEquals(lon, c.get()[1], 1e-9);
    }

    @Test
    void yerIsaretiBicimi_3d4d() {
        assertCoords("https://www.google.com/maps/place/Anitkabir/@39.925,32.836,17z/data=!3m1!4b1!4m6!3m5!1s0x0:0x0!8m2!3d39.9254!4d32.8369",
                39.9254, 32.8369); // !3d!4d, @ merkezinden önceliklidir
    }

    @Test
    void haritaMerkeziBicimi_at() {
        assertCoords("https://www.google.com/maps/@41.0082,28.9784,15z", 41.0082, 28.9784);
    }

    @Test
    void sorguBicimi_q() {
        assertCoords("https://maps.google.com/?q=38.4237,27.1428", 38.4237, 27.1428);
    }

    @Test
    void negatifVeTamSayiKoordinatlar() {
        assertCoords("https://www.google.com/maps/@-33.8688,151,12z", -33.8688, 151.0);
    }

    @Test
    void koordinatYoksaBosDoner() {
        assertTrue(GeocodingService.extractCoordinates("https://www.google.com/maps/place/Kadikoy/").isEmpty());
    }

    @Test
    void gecersizAraliktakiKoordinatKabulEdilmez() {
        assertTrue(GeocodingService.extractCoordinates("https://www.google.com/maps/@123.0,28.9,15z").isEmpty());
    }

    @Test
    void yalnizcaGoogleHaritalarAdresleriDesteklenir() {
        assertTrue(GeocodingService.isSupportedLink("https://maps.app.goo.gl/AbC123"));
        assertTrue(GeocodingService.isSupportedLink("https://www.google.com/maps/place/Kad%C4%B1k%C3%B6y/"));
        assertTrue(GeocodingService.isSupportedLink("https://google.com/maps?q=41,29"));
        assertTrue(GeocodingService.isSupportedLink("https://maps.google.com/?q=41,29"));

        assertFalse(GeocodingService.isSupportedLink("https://yandex.com.tr/maps/?ll=29,41"));
        assertFalse(GeocodingService.isSupportedLink("https://www.google.com/url?q=https://evil.com/maps"));
        assertFalse(GeocodingService.isSupportedLink("https://maps.google.com.evil.com/?q=41,29"));
        assertFalse(GeocodingService.isSupportedLink("https://maps.google.com@evil.com/?q=41,29"));
    }

    @Test
    void yalnizcaGercekKisaLinkAdresleriKabulEdilir() {
        assertTrue(GeocodingService.isGoogleShortLink("https://maps.app.goo.gl/AbC123"));
        assertTrue(GeocodingService.isGoogleShortLink("https://goo.gl/maps/AbC123"));

        // "goo.gl" geçmesi artık yetmiyor
        assertFalse(GeocodingService.isGoogleShortLink("http://localhost:8080/?goo.gl"));
        assertFalse(GeocodingService.isGoogleShortLink("http://169.254.169.254/latest?x=maps.app.goo.gl"));
        assertFalse(GeocodingService.isGoogleShortLink("https://goo.gl.evil.com/x"));
        assertFalse(GeocodingService.isGoogleShortLink("https://goo.gl@evil.com/x"));
        assertFalse(GeocodingService.isGoogleShortLink("https://goo.gl:8443/x"));
        assertFalse(GeocodingService.isGoogleShortLink("file:///etc/passwd?goo.gl"));
        assertFalse(GeocodingService.isGoogleShortLink("bozuk link goo.gl"));
    }
}
