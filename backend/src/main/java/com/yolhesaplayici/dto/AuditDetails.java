package com.yolhesaplayici.dto;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import com.fasterxml.jackson.annotation.JsonInclude;

/**
 * Denetim kaydının ayrıntısı; {@code audit_logs.details} sütununda ve yanıtta aynı biçimdedir. Boş alanlar yazılmaz.
 * Parola, token, e-posta, konum ve yönetici notu verilmez.
 */
@JsonInclude(JsonInclude.Include.NON_NULL)
@JsonIgnoreProperties(ignoreUnknown = true)
public record AuditDetails(
    /** 'create' | 'update' | 'delete' */
    String operation,
    String name,
    String from,
    String to
) {
    public static AuditDetails created(String name) {
        return new AuditDetails("create", name, null, null);
    }

    public static AuditDetails updated(String name) {
        return new AuditDetails("update", name, null, null);
    }

    public static AuditDetails deleted(String name) {
        return new AuditDetails("delete", name, null, null);
    }

    public static AuditDetails named(String name) {
        return new AuditDetails(null, name, null, null);
    }

    public static AuditDetails changed(String from, String to) {
        return new AuditDetails(null, null, from, to);
    }
}
