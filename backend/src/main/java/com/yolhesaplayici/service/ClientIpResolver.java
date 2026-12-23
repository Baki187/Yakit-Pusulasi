package com.yolhesaplayici.service;

import jakarta.servlet.http.HttpServletRequest;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import java.util.Collections;
import java.util.List;

/**
 * İstemcinin IP adresini bulur. {@code X-Forwarded-For}'a her vekil, bağlandığı adresi sağa ekler;
 * soldaki değerleri istemci yazabildiği için yalnızca sağdan, güvenilen vekil sayısı kadar içeri bakılır.
 */
@Component
public class ClientIpResolver {

    private static final String FORWARDED_FOR = "X-Forwarded-For";

    private final int trustedProxyHops;

    public ClientIpResolver(@Value("${app.trusted-proxy-hops}") int trustedProxyHops) {
        this.trustedProxyHops = trustedProxyHops;
    }

    public String resolve(HttpServletRequest request) {
        if (trustedProxyHops <= 0) {
            return request.getRemoteAddr();
        }
        String[] addresses = forwardedAddresses(request);
        int index = addresses.length - trustedProxyHops;
        if (index < 0 || addresses[index].isBlank()) {
            return request.getRemoteAddr(); // istek beklenen vekillerden geçmemiş
        }
        return addresses[index].strip();
    }

    /** {@code X-Forwarded-For} öğe sayısı; sahte değer yoksa uygulamanın önündeki vekil sayısına eşittir. */
    public int forwardedCount(HttpServletRequest request) {
        return forwardedAddresses(request).length;
    }

    /** Başlık birden çok satırda gelebilir; satırlar sırayla tek listedir. */
    private static String[] forwardedAddresses(HttpServletRequest request) {
        List<String> lines = Collections.list(request.getHeaders(FORWARDED_FOR));
        return lines.isEmpty() ? new String[0] : String.join(",", lines).split(",", -1);
    }
}
