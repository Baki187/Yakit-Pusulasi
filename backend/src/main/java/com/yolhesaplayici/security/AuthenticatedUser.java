package com.yolhesaplayici.security;

import java.util.Set;

/** Geçerli erişim token'ıyla gelen isteğin sahibi (SecurityContext'teki principal). */
public record AuthenticatedUser(
    Long id,
    String email,
    String displayName,
    String role,
    Set<String> permissions
) {}
