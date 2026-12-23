package com.yolhesaplayici.service;

import org.junit.jupiter.api.Test;
import org.springframework.mock.web.MockHttpServletRequest;

import static org.junit.jupiter.api.Assertions.assertEquals;

class ClientIpResolverTest {

    private static final String CONNECTION = "10.0.0.1";

    @Test
    void withoutTrustedProxyHeaderIsIgnored() {
        assertEquals(CONNECTION, resolve(0, "1.2.3.4"));
        assertEquals(CONNECTION, resolve(0));
    }

    @Test
    void oneHopReadsRightmostValueNotClientSuppliedOnes() {
        assertEquals("203.0.113.7", resolve(1, "203.0.113.7"));
        assertEquals("203.0.113.7", resolve(1, "1.1.1.1, 2.2.2.2, 203.0.113.7"));
    }

    @Test
    void twoHopsReadSecondFromRight() {
        assertEquals("203.0.113.7", resolve(2, "1.1.1.1, 203.0.113.7, 10.0.0.9"));
    }

    @Test
    void repeatedHeaderLinesAreOneList() {
        assertEquals("203.0.113.7", resolve(1, "1.1.1.1", "203.0.113.7"));
    }

    @Test
    void missingOrShortHeaderFallsBackToConnection() {
        assertEquals(CONNECTION, resolve(1));
        assertEquals(CONNECTION, resolve(1, ""));
        assertEquals(CONNECTION, resolve(2, "1.1.1.1"));
        assertEquals(CONNECTION, resolve(1, "1.1.1.1, "));
    }

    @Test
    void forwardedCountIsChainLength() {
        ClientIpResolver resolver = new ClientIpResolver(0);

        assertEquals(0, resolver.forwardedCount(request()));
        assertEquals(1, resolver.forwardedCount(request("203.0.113.7")));
        assertEquals(3, resolver.forwardedCount(request("1.1.1.1, 2.2.2.2", "203.0.113.7")));
    }

    private static String resolve(int hops, String... forwardedFor) {
        return new ClientIpResolver(hops).resolve(request(forwardedFor));
    }

    private static MockHttpServletRequest request(String... forwardedFor) {
        MockHttpServletRequest request = new MockHttpServletRequest();
        request.setRemoteAddr(CONNECTION);
        for (String value : forwardedFor) {
            request.addHeader("X-Forwarded-For", value);
        }
        return request;
    }
}
