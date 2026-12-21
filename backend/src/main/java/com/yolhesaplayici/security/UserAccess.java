package com.yolhesaplayici.security;

import java.util.Set;

/** Bir kullanıcının önbellekte tutulan kimlik, durum ve yetki bilgisi. */
public record UserAccess(
    Long id,
    String email,
    String displayName,
    boolean blocked,
    String role,
    Set<String> permissions
) {}
