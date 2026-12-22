package com.yolhesaplayici.service;

import java.util.Set;

/** Denetim kaydı olay adları. Yazanlar ve liste filtresi aynı sabitleri kullanır. */
public final class AuditActions {

    public static final String REGISTER = "REGISTER";
    public static final String LOGIN = "LOGIN";
    public static final String LOGIN_FAILED = "LOGIN_FAILED";
    public static final String LOGOUT = "LOGOUT";
    public static final String PASSWORD_CHANGED = "PASSWORD_CHANGED";
    public static final String ACCOUNT_DELETED = "ACCOUNT_DELETED";
    public static final String ROLE_ASSIGNED = "ROLE_ASSIGNED";
    public static final String USER_BLOCKED = "USER_BLOCKED";
    public static final String USER_UNBLOCKED = "USER_UNBLOCKED";
    public static final String FUEL_PRICE_UPDATED = "FUEL_PRICE_UPDATED";
    public static final String TOLL_UPDATED = "TOLL_UPDATED";
    public static final String CATALOG_CHANGED = "CATALOG_CHANGED";
    public static final String SUGGESTION_APPROVED = "SUGGESTION_APPROVED";
    public static final String SUGGESTION_REJECTED = "SUGGESTION_REJECTED";
    public static final String SETTING_CHANGED = "SETTING_CHANGED";
    public static final String TOKEN_REUSE_DETECTED = "TOKEN_REUSE_DETECTED";

    public static final Set<String> ALL = Set.of(REGISTER, LOGIN, LOGIN_FAILED, LOGOUT, PASSWORD_CHANGED,
            ACCOUNT_DELETED, ROLE_ASSIGNED, USER_BLOCKED, USER_UNBLOCKED, FUEL_PRICE_UPDATED, TOLL_UPDATED,
            CATALOG_CHANGED, SUGGESTION_APPROVED, SUGGESTION_REJECTED, SETTING_CHANGED, TOKEN_REUSE_DETECTED);

    private AuditActions() {
    }
}
