package com.yolhesaplayici.service;

/**
 * Denetim kaydının hedefi. Türler V15'teki {@code chk_audit_logs_target_type} kısıtıyla aynıdır.
 *
 * @param id kimlik, yakıt türü veya ayar anahtarı
 */
public record AuditTarget(String type, String id) {

    static final String USER = "user";

    public static AuditTarget user(Long id) {
        return new AuditTarget(USER, id.toString());
    }

    public static AuditTarget brand(Long id) {
        return new AuditTarget("brand", id.toString());
    }

    public static AuditTarget model(Long id) {
        return new AuditTarget("model", id.toString());
    }

    public static AuditTarget trim(Long id) {
        return new AuditTarget("trim", id.toString());
    }

    public static AuditTarget vehicleSuggestion(Long id) {
        return new AuditTarget("vehicle_suggestion", id.toString());
    }

    public static AuditTarget fuelPrice(String fuelType) {
        return new AuditTarget("fuel_price", fuelType);
    }

    public static AuditTarget tollPoint(Long id) {
        return new AuditTarget("toll_point", id.toString());
    }

    public static AuditTarget tollRoad(Long id) {
        return new AuditTarget("toll_road", id.toString());
    }

    public static AuditTarget setting(String key) {
        return new AuditTarget("setting", key);
    }
}
