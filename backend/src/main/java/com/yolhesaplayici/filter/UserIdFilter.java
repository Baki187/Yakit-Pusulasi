package com.yolhesaplayici.filter;

import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * Flutter uygulamasından gelen her istekte "X-User-ID" header'ını okur.
 * Header yoksa public endpoint'ler için istek yine de geçer.
 *
 * /api/users/{userId}/... altındaki isteklerde ise header zorunludur ve
 * path'teki userId ile aynı olmalıdır. Böylece bir kullanıcı başkasının
 * araçlarını göremez, değiştiremez veya silemez.
 */
@Component
public class UserIdFilter extends OncePerRequestFilter {

    public static final String USER_ID_HEADER = "X-User-ID";
    public static final String USER_ID_ATTRIBUTE = "userId";

    private static final Pattern USER_PATH = Pattern.compile("^/api/users/([^/]+)(/.*)?$");

    @Override
    protected void doFilterInternal(HttpServletRequest request,
                                    HttpServletResponse response,
                                    FilterChain filterChain)
            throws ServletException, IOException {

        String userId = request.getHeader(USER_ID_HEADER);
        boolean hasUserId = userId != null && !userId.isBlank();
        if (hasUserId) {
            userId = userId.trim();
            request.setAttribute(USER_ID_ATTRIBUTE, userId);
        }

        Matcher m = USER_PATH.matcher(request.getRequestURI());
        if (m.matches() && !"OPTIONS".equalsIgnoreCase(request.getMethod())) {
            if (!hasUserId) {
                FilterErrors.write(response, HttpServletResponse.SC_UNAUTHORIZED,
                        "UNAUTHORIZED", "X-User-ID header'ı eksik");
                return;
            }
            if (!m.group(1).equals(userId)) {
                FilterErrors.write(response, HttpServletResponse.SC_FORBIDDEN,
                        "FORBIDDEN", "Bu kullanıcının verilerine erişim izniniz yok");
                return;
            }
        }

        filterChain.doFilter(request, response);
    }
}
