package com.yolhesaplayici.filter;

import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;

/**
 * Flutter uygulamasından gelen her istekte "X-User-ID" header'ını okur.
 * Header yoksa istek yine de geçer (public endpoint'ler için).
 * userId'e ihtiyaç duyan endpoint'ler path variable üzerinden alır.
 */
@Component
public class UserIdFilter extends OncePerRequestFilter {

    public static final String USER_ID_HEADER = "X-User-ID";
    public static final String USER_ID_ATTRIBUTE = "userId";

    @Override
    protected void doFilterInternal(HttpServletRequest request,
                                    HttpServletResponse response,
                                    FilterChain filterChain)
            throws ServletException, IOException {

        String userId = request.getHeader(USER_ID_HEADER);
        if (userId != null && !userId.isBlank()) {
            request.setAttribute(USER_ID_ATTRIBUTE, userId);
        }
        filterChain.doFilter(request, response);
    }
}
