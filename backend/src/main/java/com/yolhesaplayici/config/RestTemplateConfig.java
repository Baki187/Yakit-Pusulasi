package com.yolhesaplayici.config;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpEntity;
import org.springframework.http.HttpHeaders;
import org.springframework.http.client.SimpleClientHttpRequestFactory;
import org.springframework.web.client.RestTemplate;

import java.io.IOException;
import java.net.HttpURLConnection;

@Configuration
public class RestTemplateConfig {

    private static final String USER_AGENT = "YakitPusulasi/1.0";

    @Bean
    public RestTemplate restTemplate(@Value("${app.external-call.timeout-ms}") int timeoutMs) {
        return new RestTemplate(withTimeout(new SimpleClientHttpRequestFactory(), timeoutMs));
    }

    /** Yönlendirmeyi izlemez: paylaşılan kısa bağlantının hedefi istek atılmadan önce denetlenir. */
    @Bean
    public RestTemplate noRedirectRestTemplate(@Value("${app.external-call.timeout-ms}") int timeoutMs) {
        SimpleClientHttpRequestFactory factory = new SimpleClientHttpRequestFactory() {
            @Override
            protected void prepareConnection(HttpURLConnection connection, String httpMethod) throws IOException {
                super.prepareConnection(connection, httpMethod);
                connection.setInstanceFollowRedirects(false);
            }
        };
        return new RestTemplate(withTimeout(factory, timeoutMs));
    }

    /** Dış servislere giden gövdesiz istek; uygulamayı ve varsa iletişim bilgisini {@code User-Agent} ile tanıtır. */
    @Bean
    public HttpEntity<Void> externalRequest(@Value("${app.contact}") String contact) {
        HttpHeaders headers = new HttpHeaders();
        headers.set(HttpHeaders.USER_AGENT,
                contact.isBlank() ? USER_AGENT : USER_AGENT + " (+" + contact.strip() + ")");
        return new HttpEntity<>(headers);
    }

    private static SimpleClientHttpRequestFactory withTimeout(SimpleClientHttpRequestFactory factory, int timeoutMs) {
        factory.setConnectTimeout(timeoutMs);
        factory.setReadTimeout(timeoutMs);
        return factory;
    }
}
