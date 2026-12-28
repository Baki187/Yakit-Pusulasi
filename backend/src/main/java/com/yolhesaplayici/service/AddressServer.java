package com.yolhesaplayici.service;

import com.yolhesaplayici.dto.GeocodeResultDto;
import com.yolhesaplayici.service.ExternalServerChain.UnusableReplyException;

import java.util.List;
import java.util.Locale;

/** Adres arayan dış sunucu */
interface AddressServer extends ExternalServerChain.Server {

    int MAX_RESULTS = 8;

    /** @return en çok {@link #MAX_RESULTS} sonuç; boş liste geçerli yanıttır */
    List<GeocodeResultDto> search(String text, String language);

    /** @throws com.yolhesaplayici.exception.ResourceNotFoundException konumun adresi yoksa */
    GeocodeResultDto reverse(double lat, double lon, String language);

    static <T> T requireBody(T body) {
        if (body == null) {
            throw new UnusableReplyException("boş yanıt");
        }
        return body;
    }

    /** Üstel gösterim (1.0E-5) olmadan */
    static String decimal(double value) {
        return String.format(Locale.ROOT, "%.7f", value);
    }
}
