package com.yolhesaplayici.service;

import java.nio.charset.StandardCharsets;
import java.util.Locale;
import java.util.regex.Pattern;

/** Parola, e-posta ve görünen ad kuralları; kayıt, profil ve ilk yönetici aynı kuralı kullanır. */
public final class PasswordPolicy {

    public static final int MIN_LENGTH = 8;
    public static final int MAX_LENGTH = 72;
    /** En az bir harf ve bir rakam */
    public static final String PATTERN = "(?s)(?=.*\\p{L})(?=.*\\d).*";
    public static final String LENGTH_MESSAGE = "Parola 8-72 karakter olmalıdır";
    public static final String PATTERN_MESSAGE = "Parola en az bir harf ve bir rakam içermelidir";

    /** BCrypt parolanın yalnızca ilk 72 baytını kullanır. */
    private static final int MAX_BYTES = 72;
    private static final Pattern COMPILED_PATTERN = Pattern.compile(PATTERN);
    private static final int MIN_DISPLAY_NAME_LENGTH = 2;
    private static final int MAX_DISPLAY_NAME_LENGTH = 80;

    private PasswordPolicy() {
    }

    /** Locale.ROOT: Türkçe yerel ayarda "I" harfi "ı" olurdu. */
    public static String normalizeEmail(String email) {
        return email.trim().toLowerCase(Locale.ROOT);
    }

    public static void validateNewPassword(String password) {
        if (password == null || password.length() < MIN_LENGTH || password.length() > MAX_LENGTH) {
            throw new IllegalArgumentException(LENGTH_MESSAGE);
        }
        if (password.getBytes(StandardCharsets.UTF_8).length > MAX_BYTES) {
            throw new IllegalArgumentException("Parola en fazla 72 bayt olabilir");
        }
        if (!COMPILED_PATTERN.matcher(password).matches()) {
            throw new IllegalArgumentException(PATTERN_MESSAGE);
        }
    }

    /** Kırpılmış görünen adı döndürür. */
    public static String validateDisplayName(String displayName) {
        String trimmed = displayName == null ? "" : displayName.trim();
        if (trimmed.length() < MIN_DISPLAY_NAME_LENGTH || trimmed.length() > MAX_DISPLAY_NAME_LENGTH) {
            throw new IllegalArgumentException("Görünen ad 2-80 karakter olmalıdır");
        }
        return trimmed;
    }
}
