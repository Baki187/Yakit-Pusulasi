package com.yolhesaplayici.service;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.NullSource;
import org.junit.jupiter.params.provider.ValueSource;

import java.util.Locale;

import static org.junit.jupiter.api.Assertions.assertDoesNotThrow;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

class PasswordPolicyTest {

    @Test
    void normalizeEmailTrimsAndLowercasesIndependentOfLocale() {
        Locale previous = Locale.getDefault();
        try {
            Locale.setDefault(Locale.forLanguageTag("tr-TR"));
            assertEquals("ali@example.com", PasswordPolicy.normalizeEmail("  ALI@Example.COM "));
        } finally {
            Locale.setDefault(previous);
        }
    }

    @Test
    void acceptsPasswordsAtLengthLimits() {
        assertDoesNotThrow(() -> PasswordPolicy.validateNewPassword("abcdefg1"));
        assertDoesNotThrow(() -> PasswordPolicy.validateNewPassword("a".repeat(71) + "1"));
        assertDoesNotThrow(() -> PasswordPolicy.validateNewPassword("şifreçok1"));
    }

    @ParameterizedTest
    @NullSource
    @ValueSource(strings = {"", "abcdef1", "abcdefgh", "90817263"})
    void rejectsShortOrSimplePasswords(String password) {
        assertThrows(IllegalArgumentException.class, () -> PasswordPolicy.validateNewPassword(password));
    }

    @Test
    void rejectsPasswordsOver72CharactersOrBytes() {
        assertThrows(IllegalArgumentException.class,
                () -> PasswordPolicy.validateNewPassword("a".repeat(72) + "1"));
        assertThrows(IllegalArgumentException.class,
                () -> PasswordPolicy.validateNewPassword("ş".repeat(36) + "1")); // 37 karakter, 73 bayt
    }

    @Test
    void validateDisplayNameReturnsTrimmedValue() {
        assertEquals("Al", PasswordPolicy.validateDisplayName("  Al  "));
        assertEquals("a".repeat(80), PasswordPolicy.validateDisplayName("a".repeat(80)));
    }

    @Test
    void validateDisplayNameChecksTrimmedLength() {
        assertThrows(IllegalArgumentException.class, () -> PasswordPolicy.validateDisplayName("  a  "));
        assertThrows(IllegalArgumentException.class, () -> PasswordPolicy.validateDisplayName("a".repeat(81)));
        assertThrows(IllegalArgumentException.class, () -> PasswordPolicy.validateDisplayName(null));
    }
}
