package com.yolhesaplayici.it;

import com.sun.net.httpserver.HttpExchange;
import com.sun.net.httpserver.HttpServer;

import java.io.IOException;
import java.io.UncheckedIOException;
import java.net.InetAddress;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.util.List;
import java.util.concurrent.CopyOnWriteArrayList;
import java.util.concurrent.Executors;

/**
 * OSRM ve Nominatim'in yerine geçen yerel HTTP sunucusu. Uygulamanın gerçek HTTP katmanı (adres kurma,
 * yanıt okuma, zaman aşımı) ağa çıkmadan denenir.
 */
class FakeExternalServices {

    /** 100 km: 20 km şehir içi (40 km/sa), 80 km otoyol (100 km/sa) */
    static final String ROUTE = """
            {"code":"Ok","routes":[{"distance":100000,"duration":4680,
              "geometry":{"type":"LineString","coordinates":[[29.0,41.0],[30.0,40.5],[32.8,39.9]]},
              "legs":[{"steps":[{"distance":20000,"duration":1800},{"distance":80000,"duration":2880}]}]}]}""";
    static final String PLACE = """
            {"lat":"40.9903","lon":"29.0275","name":"Kadıköy","display_name":"Kadıköy, İstanbul, Türkiye",
             "address":{"town":"Kadıköy","province":"İstanbul","country":"Türkiye"}}""";

    private record Reply(int status, String body, long delayMs) {}

    private final HttpServer server;
    private final List<String> requests = new CopyOnWriteArrayList<>();
    private volatile Reply route;
    private volatile Reply search;
    private volatile Reply reverse;

    FakeExternalServices() {
        try {
            server = HttpServer.create(new InetSocketAddress(InetAddress.getLoopbackAddress(), 0), 0);
        } catch (IOException ex) {
            throw new UncheckedIOException(ex);
        }
        server.createContext("/route/", exchange -> reply(exchange, route));
        server.createContext("/search", exchange -> reply(exchange, search));
        server.createContext("/reverse", exchange -> reply(exchange, reverse));
        // Yavaş yanıt sonraki isteği bekletmesin; daemon: JVM'in kapanmasını engellemesin
        server.setExecutor(Executors.newCachedThreadPool(task -> {
            Thread thread = new Thread(task, "fake-external");
            thread.setDaemon(true);
            return thread;
        }));
        server.start();
        reset();
    }

    String baseUrl() {
        return "http://127.0.0.1:" + server.getAddress().getPort();
    }

    void reset() {
        requests.clear();
        routeReplies(200, ROUTE, 0);
        geocodingReplies(200, "[" + PLACE + "]", PLACE);
    }

    void routeReplies(int status, String body, long delayMs) {
        route = new Reply(status, body, delayMs);
    }

    void geocodingReplies(int status, String searchBody, String reverseBody) {
        search = new Reply(status, searchBody, 0);
        reverse = new Reply(status, reverseBody, 0);
    }

    /** Gelen isteklerin yolu ve sorgusu, geliş sırasıyla */
    List<String> requests() {
        return List.copyOf(requests);
    }

    private void reply(HttpExchange exchange, Reply reply) throws IOException {
        requests.add(exchange.getRequestURI().toString());
        try (exchange) {
            Thread.sleep(reply.delayMs());
            byte[] body = reply.body().getBytes(StandardCharsets.UTF_8);
            exchange.getResponseHeaders().set("Content-Type", "application/json; charset=utf-8");
            exchange.sendResponseHeaders(reply.status(), body.length);
            exchange.getResponseBody().write(body);
        } catch (InterruptedException ex) {
            Thread.currentThread().interrupt();
        }
    }
}
