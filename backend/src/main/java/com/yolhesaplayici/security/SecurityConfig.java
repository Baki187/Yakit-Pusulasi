package com.yolhesaplayici.security;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.yolhesaplayici.service.ClientIpResolver;
import com.yolhesaplayici.service.GuestRateLimiter;
import jakarta.servlet.DispatcherType;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.annotation.Order;
import org.springframework.http.HttpMethod;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.annotation.method.configuration.EnableMethodSecurity;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configuration.EnableWebSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.authentication.UsernamePasswordAuthenticationFilter;
import org.springframework.security.web.util.matcher.AntPathRequestMatcher;
import org.springframework.security.web.util.matcher.OrRequestMatcher;
import org.springframework.security.web.util.matcher.RequestMatcher;

import java.time.Clock;

/**
 * Güvenlik zinciri. Varsayılan ret: burada açılmayan her yol geçerli token ister.
 * Yetkinin asıl denetimi controller metotlarındaki {@code @PreAuthorize} ile yapılır;
 * buradaki yol kuralları ikinci katmandır.
 */
@Configuration
@EnableWebSecurity
@EnableMethodSecurity
public class SecurityConfig {

    private static final int BCRYPT_STRENGTH = 10;

    @Bean
    public PasswordEncoder passwordEncoder() {
        return new BCryptPasswordEncoder(BCRYPT_STRENGTH);
    }

    @Bean
    public JwtService jwtService(@Value("${jwt.secret}") String secret,
                                 @Value("${jwt.access-ttl-minutes}") long accessTtlMinutes) {
        return new JwtService(secret, accessTtlMinutes, Clock.systemUTC());
    }

    /** Bakım yolu JWT kurallarının dışındadır: yalnızca bakım token'ı açar, kullanıcı token'ı etkisizdir. */
    @Bean
    @Order(1)
    public SecurityFilterChain maintenanceFilterChain(HttpSecurity http,
                                                      @Value("${app.maintenance-token}") String maintenanceToken,
                                                      ObjectMapper objectMapper) throws Exception {
        return http
                .securityMatcher(AntPathRequestMatcher.antMatcher("/api/internal/maintenance/**"))
                .csrf(AbstractHttpConfigurer::disable)
                .logout(AbstractHttpConfigurer::disable)
                .sessionManagement(session -> session.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
                .addFilterBefore(new MaintenanceTokenFilter(maintenanceToken, objectMapper),
                        UsernamePasswordAuthenticationFilter.class)
                .authorizeHttpRequests(auth -> auth.anyRequest().permitAll()) // filtreyi geçen istek yetkilidir
                .build();
    }

    @Bean
    public SecurityFilterChain securityFilterChain(HttpSecurity http,
                                                   JwtService jwtService,
                                                   PermissionCache permissionCache,
                                                   RestAuthenticationEntryPoint authenticationEntryPoint,
                                                   RestAccessDeniedHandler accessDeniedHandler,
                                                   ClientIpResolver clientIpResolver,
                                                   @Value("${app.guest-rate-limit-per-minute}") int guestLimit,
                                                   ObjectMapper objectMapper) throws Exception {
        RequestMatcher authPaths = AntPathRequestMatcher.antMatcher("/api/auth/**");
        RequestMatcher healthCheck = AntPathRequestMatcher.antMatcher(HttpMethod.GET, "/api/health");
        RequestMatcher liveCheck = AntPathRequestMatcher.antMatcher(HttpMethod.GET, "/api/health/live");
        JwtAuthenticationFilter jwtFilter = new JwtAuthenticationFilter(
                jwtService, permissionCache, authenticationEntryPoint, objectMapper,
                new OrRequestMatcher(authPaths, liveCheck), healthCheck);
        RequestMatcher guestLimitedPaths = new OrRequestMatcher(
                AntPathRequestMatcher.antMatcher("/api/calculate/**"),
                AntPathRequestMatcher.antMatcher("/api/geocode/**"));
        GuestRateLimiter guestRateLimiter =
                new GuestRateLimiter(guestLimit, guestLimitedPaths, clientIpResolver, objectMapper);

        return http
                .csrf(AbstractHttpConfigurer::disable) // tarayıcı çerezi kullanılmaz
                .logout(AbstractHttpConfigurer::disable) // hazır /logout yolu kapalı; çıkış /api/auth/logout
                .cors(Customizer.withDefaults()) // CorsConfig içindeki "corsFilter" bean'i
                .sessionManagement(session -> session.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
                .addFilterBefore(jwtFilter, UsernamePasswordAuthenticationFilter.class)
                .addFilterAfter(guestRateLimiter, JwtAuthenticationFilter.class)
                .exceptionHandling(handling -> handling
                        .authenticationEntryPoint(authenticationEntryPoint)
                        .accessDeniedHandler(accessDeniedHandler))
                .authorizeHttpRequests(auth -> auth
                        // Kapsayıcının iç hata yönlendirmesi: engellenirse gerçek 500, istemciye 401 görünür
                        .dispatcherTypeMatchers(DispatcherType.ERROR).permitAll()
                        .requestMatchers(HttpMethod.OPTIONS, "/**").permitAll()
                        .requestMatchers(HttpMethod.POST, "/api/auth/register", "/api/auth/login",
                                "/api/auth/refresh", "/api/auth/logout").permitAll()
                        .requestMatchers(healthCheck, liveCheck).permitAll()
                        .requestMatchers(HttpMethod.GET, "/api/vehicles/**",
                                "/api/fuel/prices", "/api/fuel/prices/{type}", "/api/tolls",
                                "/api/app-config").hasAuthority("CATALOG_READ")
                        .requestMatchers(HttpMethod.GET, "/api/geocode/search",
                                "/api/geocode/reverse").hasAuthority("CALC_RUN")
                        .requestMatchers(HttpMethod.POST, "/api/geocode/resolve-shared-link",
                                "/api/calculate/route-cost").hasAuthority("CALC_RUN")
                        .requestMatchers("/api/admin/**").authenticated()
                        .anyRequest().authenticated())
                .build();
    }
}
