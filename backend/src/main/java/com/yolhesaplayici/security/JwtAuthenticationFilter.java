package com.yolhesaplayici.security;

import com.fasterxml.jackson.databind.ObjectMapper;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.security.authentication.AnonymousAuthenticationToken;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.AuthenticationException;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.context.SecurityContext;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.web.util.matcher.RequestMatcher;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;
import java.util.List;
import java.util.Set;

/**
 * İsteğin kimliğini belirler: token yoksa misafir (GUEST yetkileri), geçerli token varsa kullanıcı.
 * Token ve Authorization başlığı loglanmaz.
 *
 * {@code @Component} değildir: bean olsaydı servlet kapsayıcısı filtreyi güvenlik zinciri dışında da
 * kaydederdi. SecurityConfig içinde oluşturulur.
 */
@Slf4j
@RequiredArgsConstructor
public class JwtAuthenticationFilter extends OncePerRequestFilter {

    private static final String BEARER_PREFIX = "Bearer ";
    private static final String ANONYMOUS_KEY = "yakit-pusulasi-guest";
    private static final String GUEST_PRINCIPAL = "guest";

    private final JwtService jwtService;
    private final PermissionCache permissionCache;
    private final RestAuthenticationEntryPoint authenticationEntryPoint;
    private final ObjectMapper objectMapper;
    /**
     * Filtrenin karışmadığı yollar: süresi dolmuş erişim token'ı refresh veya logout'u engellememelidir;
     * {@code /api/health/live} token gönderilse de veritabanına dokunmamalıdır.
     */
    private final RequestMatcher skippedPaths;
    /** Misafir yetkisi yüklenmeyen yol: sağlık kontrolü, veritabanı kapalıyken de yanıt verebilmelidir. */
    private final RequestMatcher healthCheck;

    @Override
    protected boolean shouldNotFilter(HttpServletRequest request) {
        return skippedPaths.matches(request);
    }

    @Override
    protected void doFilterInternal(HttpServletRequest request,
                                    HttpServletResponse response,
                                    FilterChain filterChain)
            throws ServletException, IOException {

        String header = request.getHeader(HttpHeaders.AUTHORIZATION);
        try {
            if (header != null) {
                UserAccess access = permissionCache.find(parseHeader(header))
                        .orElseThrow(InvalidTokenAuthException::new);
                if (access.blocked()) {
                    writeError(response, HttpStatus.FORBIDDEN, "ACCOUNT_BLOCKED", "Hesap erişime kapatılmış");
                    return;
                }
                setAuthentication(toAuthentication(access));
            } else if (!healthCheck.matches(request)) {
                setAuthentication(guestAuthentication());
            }
        } catch (AuthenticationException ex) {
            authenticationEntryPoint.commence(request, response, ex);
            return;
        } catch (RuntimeException ex) {
            // Ör. veritabanı kapalı: GlobalExceptionHandler filtreleri kapsamaz, yanıt burada yazılır
            log.error("Kimlik bilgisi yüklenemedi", ex);
            writeError(response, HttpStatus.INTERNAL_SERVER_ERROR, "INTERNAL_ERROR", "Beklenmeyen bir hata oluştu");
            return;
        }
        // try dışında: controller hataları burada yakalanmamalıdır
        filterChain.doFilter(request, response);
    }

    private void writeError(HttpServletResponse response, HttpStatus status, String error, String message)
            throws IOException {
        RestAccessDeniedHandler.writeError(objectMapper, response, status, error, message);
    }

    private Authentication guestAuthentication() {
        return new AnonymousAuthenticationToken(ANONYMOUS_KEY, GUEST_PRINCIPAL,
                toAuthorities(permissionCache.guestPermissions()));
    }

    private Long parseHeader(String header) {
        if (!header.startsWith(BEARER_PREFIX)) {
            throw new InvalidTokenAuthException();
        }
        return jwtService.parse(header.substring(BEARER_PREFIX.length()));
    }

    private static Authentication toAuthentication(UserAccess access) {
        AuthenticatedUser user = new AuthenticatedUser(access.id(), access.email(), access.displayName(),
                access.role(), access.permissions());
        return UsernamePasswordAuthenticationToken.authenticated(user, null, toAuthorities(access.permissions()));
    }

    private static List<GrantedAuthority> toAuthorities(Set<String> permissions) {
        return permissions.stream().<GrantedAuthority>map(SimpleGrantedAuthority::new).toList();
    }

    private static void setAuthentication(Authentication authentication) {
        SecurityContext context = SecurityContextHolder.createEmptyContext();
        context.setAuthentication(authentication);
        SecurityContextHolder.setContext(context);
    }
}
