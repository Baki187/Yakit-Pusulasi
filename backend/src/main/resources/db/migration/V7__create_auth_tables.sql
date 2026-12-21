-- V7: Kimlik ve yetki tabloları

CREATE TABLE users (
    id                 BIGSERIAL PRIMARY KEY,
    -- Küçük harfe çevrilerek saklanır
    email              VARCHAR(254) NOT NULL,
    -- BCrypt özeti; düz parola hiçbir yerde saklanmaz
    password_hash      VARCHAR(100) NOT NULL,
    display_name       VARCHAR(80)  NOT NULL,
    status             VARCHAR(20)  NOT NULL DEFAULT 'active'
                       CHECK (status IN ('active', 'blocked')),
    preferred_language VARCHAR(5)   NOT NULL DEFAULT 'tr'
                       CHECK (preferred_language IN ('tr', 'en')),
    -- Kayıtlı rotaların saklama süresi
    route_retention    VARCHAR(10)  NOT NULL DEFAULT 'unlimited'
                       CHECK (route_retention IN ('1m', '3m', '12m', 'unlimited')),
    created_at         TIMESTAMP DEFAULT NOW(),
    updated_at         TIMESTAMP DEFAULT NOW(),
    last_login_at      TIMESTAMP
);

-- Büyük/küçük harf farkıyla ikinci hesap açılamaz
CREATE UNIQUE INDEX uq_users_email_lower ON users (LOWER(email));

CREATE TABLE roles (
    id          BIGSERIAL PRIMARY KEY,
    code        VARCHAR(30) NOT NULL UNIQUE,
    name        VARCHAR(60) NOT NULL,
    description VARCHAR(200)
);

CREATE TABLE permissions (
    id          BIGSERIAL PRIMARY KEY,
    code        VARCHAR(50) NOT NULL UNIQUE,
    description VARCHAR(200)
);

CREATE TABLE role_permissions (
    role_id       BIGINT NOT NULL REFERENCES roles(id) ON DELETE CASCADE,
    permission_id BIGINT NOT NULL REFERENCES permissions(id) ON DELETE CASCADE,
    PRIMARY KEY (role_id, permission_id)
);

CREATE TABLE user_roles (
    user_id     BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    role_id     BIGINT NOT NULL REFERENCES roles(id) ON DELETE RESTRICT,
    assigned_by BIGINT REFERENCES users(id) ON DELETE SET NULL,
    assigned_at TIMESTAMP DEFAULT NOW(),
    PRIMARY KEY (user_id, role_id)
);

CREATE TABLE refresh_tokens (
    id         BIGSERIAL PRIMARY KEY,
    user_id    BIGINT       NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    -- SHA-256 özeti; düz token saklanmaz
    token_hash VARCHAR(100) NOT NULL UNIQUE,
    expires_at TIMESTAMP    NOT NULL,
    -- Doluysa token geçersizdir
    revoked_at TIMESTAMP,
    created_at TIMESTAMP DEFAULT NOW()
);

CREATE INDEX idx_refresh_tokens_user_id ON refresh_tokens(user_id);

-- ---- Roller ----
INSERT INTO roles (code, name, description) VALUES
    ('GUEST',       'Misafir',       'Giriş yapmamış ziyaretçiye uygulanan yetkileri tanımlar, hiçbir hesaba atanmaz.'),
    ('USER',        'Kullanıcı',     'Kayıtta otomatik atanan standart kullanıcı rolüdür.'),
    ('ADMIN',       'Yönetici',      'Katalog, fiyat, tarife, öneri ve kullanıcı engelleme işlemlerini yönetir.'),
    ('SUPER_ADMIN', 'Sistem sahibi', 'Rol atar, denetim kaydını ve uygulama ayarlarını yönetir.');

-- ---- Yetkiler ----
INSERT INTO permissions (code, description) VALUES
    ('CATALOG_READ',          'Araç kataloğunu, yakıt fiyatlarını ve geçiş tarifelerini okuyabilir.'),
    ('CALC_RUN',              'Rota maliyeti hesaplayabilir ve adres arayabilir.'),
    ('PROFILE_OWN_MANAGE',    'Kendi profilini ve hesabını yönetebilir.'),
    ('VEHICLE_OWN_MANAGE',    'Kendi araçlarını yönetebilir.'),
    ('ROUTE_OWN_MANAGE',      'Kendi kayıtlı rotalarını yönetebilir.'),
    ('FUEL_LOG_OWN_MANAGE',   'Kendi yakıt defterini yönetebilir.'),
    ('NOTIFICATION_OWN_READ', 'Kendi bildirimlerini ve bildirim tercihlerini yönetebilir.'),
    ('SUGGESTION_CREATE',     'Katalogda olmayan araç için öneri gönderebilir.'),
    ('FUEL_PRICE_UPDATE',     'Yakıt fiyatlarını güncelleyebilir.'),
    ('CATALOG_MANAGE',        'Marka, model ve donanım kayıtlarını yönetebilir.'),
    ('SUGGESTION_REVIEW',     'Araç önerilerini onaylayabilir veya reddedebilir.'),
    ('TOLL_EDIT',             'Köprü, tünel ve otoyol tarifelerini düzenleyebilir.'),
    ('USER_VIEW',             'Kullanıcı listesini ve ayrıntılarını görebilir.'),
    ('USER_BLOCK',            'Kullanıcıları engelleyebilir ve engeli kaldırabilir.'),
    ('STATS_VIEW',            'Kullanım istatistiklerini görebilir.'),
    ('ROLE_ASSIGN',           'Kullanıcılara rol atayabilir.'),
    ('AUDIT_VIEW',            'Denetim kaydını görebilir.'),
    ('SETTINGS_EDIT',         'Uygulama ayarlarını düzenleyebilir.');

-- ---- Rol–yetki matrisi (43 satır: 2 + 8 + 15 + 18) ----
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM roles r
JOIN permissions p ON p.code IN ('CATALOG_READ', 'CALC_RUN')
WHERE r.code IN ('GUEST', 'USER', 'ADMIN', 'SUPER_ADMIN');

INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM roles r
JOIN permissions p ON p.code IN ('PROFILE_OWN_MANAGE', 'VEHICLE_OWN_MANAGE', 'ROUTE_OWN_MANAGE',
                                 'FUEL_LOG_OWN_MANAGE', 'NOTIFICATION_OWN_READ', 'SUGGESTION_CREATE')
WHERE r.code IN ('USER', 'ADMIN', 'SUPER_ADMIN');

INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM roles r
JOIN permissions p ON p.code IN ('FUEL_PRICE_UPDATE', 'CATALOG_MANAGE', 'SUGGESTION_REVIEW', 'TOLL_EDIT',
                                 'USER_VIEW', 'USER_BLOCK', 'STATS_VIEW')
WHERE r.code IN ('ADMIN', 'SUPER_ADMIN');

INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM roles r
JOIN permissions p ON p.code IN ('ROLE_ASSIGN', 'AUDIT_VIEW', 'SETTINGS_EDIT')
WHERE r.code = 'SUPER_ADMIN';
