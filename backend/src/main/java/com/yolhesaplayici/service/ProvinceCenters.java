package com.yolhesaplayici.service;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.core.io.ClassPathResource;
import org.springframework.stereotype.Component;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.text.Normalizer;
import java.util.HashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Optional;
import java.util.regex.Pattern;

/** Türkiye'deki il merkezlerinin koordinatları (GeoNames, CC BY 4.0). Açılışta okunur; dosya eksikse uygulama başlamaz. */
@Component
class ProvinceCenters {

    record Center(double lat, double lon) {}

    private static final String FILE = "data/il_merkezleri.csv";
    private static final int PROVINCE_COUNT = 81;
    private static final Pattern MARKS = Pattern.compile("\\p{M}+");

    private final Map<String, Center> centers = new HashMap<>();

    @Autowired
    ProvinceCenters() throws IOException {
        this(new ClassPathResource(FILE).getContentAsString(StandardCharsets.UTF_8).lines().toList());
    }

    /** @param lines {@code plaka,il,enlem,boylam}; {@code #} ile başlayan satır açıklamadır */
    ProvinceCenters(List<String> lines) {
        List<String> rows = lines.stream().filter(line -> !line.isBlank() && !line.startsWith("#")).toList();
        for (String row : rows) {
            String[] columns = row.split(",");
            centers.put(normalize(columns[1]),
                    new Center(Double.parseDouble(columns[2]), Double.parseDouble(columns[3])));
        }
        if (rows.size() != PROVINCE_COUNT || centers.size() != PROVINCE_COUNT) {
            throw new IllegalStateException(FILE + " içinde " + PROVINCE_COUNT + " farklı il olmalı");
        }
    }

    Optional<Center> find(String province) {
        return Optional.ofNullable(centers.get(normalize(province)));
    }

    /** Büyük-küçük harf ve Türkçe karakter farkını kaldırır: "IĞDIR", "Iğdır" ve "igdir" aynıdır. */
    static String normalize(String name) {
        String plain = MARKS.matcher(Normalizer.normalize(name, Normalizer.Form.NFD)).replaceAll("");
        return plain.replace('ı', 'i').toLowerCase(Locale.ROOT).strip();
    }
}
