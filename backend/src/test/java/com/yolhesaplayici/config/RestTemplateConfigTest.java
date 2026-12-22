package com.yolhesaplayici.config;

import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertEquals;

class RestTemplateConfigTest {

    @Test
    void userAgentContainsContactOnlyWhenDefined() {
        assertEquals("YakitPusulasi/1.0", userAgent(""));
        assertEquals("YakitPusulasi/1.0", userAgent("  "));
        assertEquals("YakitPusulasi/1.0 (+destek@example.com)", userAgent(" destek@example.com "));
    }

    private static String userAgent(String contact) {
        return new RestTemplateConfig().externalRequest(contact).getHeaders().getFirst("User-Agent");
    }
}
