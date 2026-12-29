package com.yolhesaplayici.service;

import org.junit.jupiter.api.Test;

import java.io.IOException;
import java.util.Collections;
import java.util.List;
import java.util.stream.IntStream;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

class ProvinceCentersTest {

    @Test
    void fileHasAllProvincesAndNamesMatchLoosely() throws IOException {
        ProvinceCenters centers = new ProvinceCenters(); // 81 il yoksa hata verir

        for (String name : List.of("Iğdır", "IĞDIR", "iğdır", "igdir")) {
            assertEquals(centers.find("Iğdır"), centers.find(name), name);
        }
        assertTrue(centers.find("İSTANBUL").isPresent());
        assertTrue(centers.find("istanbul").isPresent());
        assertTrue(centers.find("Hakkâri").isPresent());
        assertTrue(centers.find("Tarsus").isEmpty());
    }

    @Test
    void wrongProvinceCountIsRejected() {
        List<String> rows = IntStream.rangeClosed(1, 80).mapToObj(i -> i + ",il" + i + ",39,35").toList();
        assertThrows(IllegalStateException.class, () -> new ProvinceCenters(rows));
        assertThrows(IllegalStateException.class,
                () -> new ProvinceCenters(Collections.nCopies(81, "1,Adana,37,35")));
    }
}
