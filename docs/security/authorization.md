# Yetkilendirme (Authorization)

Sürüm 1.1 — 31 Aralık 2026. Roller, yetkiler ve hangi uca kimin erişebileceği. Giriş, token ve parola kuralları
`authentication.md` içindedir. İlgili gereksinimler: FR-ROLE-01..07, FR-ADMIN-01, NFR-01..03.
Tablolar: `../04-database-design.md` Bölüm 4.4.

## 1. Roller

| Rol | Kimdir | Hesap |
|---|---|---|
| `GUEST` | Giriş yapmamış kullanıcı. Hesaplama yapabilir, kayıt yapamaz. | Yok (`users` kaydı yoktur) |
| `USER` | Kayıtlı standart kullanıcı. Kayıtta otomatik atanır. | Var |
| `ADMIN` | Yönetim kullanıcısı (katalog, fiyat, tarife, öneri, engelleme). | Var |
| `SUPER_ADMIN` | Sistem sahibi. Rol atar, denetim kaydını ve ayarları yönetir. | Var |

1. Rol hiyerarşisi yetki kümelerinin kapsamasıyla kurulur: `USER ⊃ GUEST`, `ADMIN ⊃ USER`, `SUPER_ADMIN ⊃ ADMIN`. Kapsama seed verisiyle sağlanır; kodda `if (rol == …)` zinciri yazılmaz.
2. Bir kullanıcının efektif yetkisi, `user_roles` ile bağlı tüm rollerin yetkilerinin birleşimidir. Pratikte her kullanıcıya tek rol atanır.
3. `GUEST` yetkileri kimliği doğrulanmamış isteklere uygulanır; hiçbir kullanıcıya atanmaz.
4. Topluluk (C katmanı) içi roller (yönetici / üye) global rollerden ayrıdır ve bu dokümanın kapsamı dışındadır.

### 1.1 Rol–yetki matrisi

Yetki kodları `permissions` tablosundaki başlangıç kodlarıdır (`../04-database-design.md`).

| Yetki | GUEST | USER | ADMIN | SUPER_ADMIN |
|---|:-:|:-:|:-:|:-:|
| `CATALOG_READ` (marka/model/donanım, yakıt fiyatı, geçiş tarifesi okuma) | ✔ | ✔ | ✔ | ✔ |
| `CALC_RUN` (rota maliyeti hesaplama, adres arama) | ✔ | ✔ | ✔ | ✔ |
| `PROFILE_OWN_MANAGE` | | ✔ | ✔ | ✔ |
| `VEHICLE_OWN_MANAGE` | | ✔ | ✔ | ✔ |
| `ROUTE_OWN_MANAGE` | | ✔ | ✔ | ✔ |
| `FUEL_LOG_OWN_MANAGE` | | ✔ | ✔ | ✔ |
| `NOTIFICATION_OWN_READ` | | ✔ | ✔ | ✔ |
| `SUGGESTION_CREATE` | | ✔ | ✔ | ✔ |
| `FUEL_PRICE_UPDATE` | | | ✔ | ✔ |
| `CATALOG_MANAGE` | | | ✔ | ✔ |
| `SUGGESTION_REVIEW` | | | ✔ | ✔ |
| `TOLL_EDIT` | | | ✔ | ✔ |
| `USER_VIEW` | | | ✔ | ✔ |
| `USER_BLOCK` | | | ✔ | ✔ |
| `STATS_VIEW` | | | ✔ | ✔ |
| `ROLE_ASSIGN` | | | | ✔ |
| `AUDIT_VIEW` | | | | ✔ |
| `SETTINGS_EDIT` | | | | ✔ |

### 1.2 Sahiplik kuralı

`*_OWN_MANAGE` yetkisi yalnızca kendi kaynağına işlem izni verir. Kaynak sahibi, istek yolundaki kimlikten değil **token'daki kullanıcıdan** belirlenir. Başkasının kaynağına erişim `404 RESOURCE_NOT_FOUND` döner (varlığı sızdırmamak için `403` değil).

### 1.3 Yönetim kuralları

1. `ADMIN` yalnızca `USER` rolündeki hesapları engelleyebilir. `ADMIN`'i veya `SUPER_ADMIN`'i engelleyemez.
2. `SUPER_ADMIN` `USER` ve `ADMIN` hesaplarını engelleyebilir.
3. Rol atama yalnızca `USER` ↔ `ADMIN` arasındadır. `SUPER_ADMIN` rolü uygulama üzerinden atanamaz ve geri alınamaz.
4. Sistemdeki son `SUPER_ADMIN` engellenemez, silinemez, rolü değiştirilemez.
5. Kullanıcı kendi rolünü değiştiremez, kendini engelleyemez.
6. Engellenen kullanıcının tüm yenileme token'ları iptal edilir; sonraki istek `403 ACCOUNT_BLOCKED` döner.
7. Kural sırası: hedef yoksa `404`; `ADMIN` aktör `USER` olmayan hedefe `403`; hedef son `SUPER_ADMIN` ise `409 LAST_SUPER_ADMIN`; kendisi `403`; diğer `SUPER_ADMIN` hedef `403`.

### 1.4 İlk SUPER_ADMIN

Uygulama açılışında `SUPER_ADMIN` rolüne sahip kullanıcı yoksa, ortam değişkenlerinden bir hesap oluşturulur:

| Ortam değişkeni | Anlam |
|---|---|
| `BOOTSTRAP_ADMIN_EMAIL` | İlk yöneticinin e-postası |
| `BOOTSTRAP_ADMIN_PASSWORD` | İlk yöneticinin parolası (BCrypt özetlenerek saklanır; düz hâli loglanmaz) |

Değişkenler tanımlı değilse hesap oluşturulmaz ve uygulama uyarı logu yazar. `SUPER_ADMIN` zaten varsa değişkenler yok sayılır.

## 2. Uç nokta yetki tablosu

"Kimlik" sütunu: `—` token gerekmez; `Bearer` geçerli erişim token'ı gerekir. Tabloda olmayan her yol varsayılan olarak **reddedilir** (Bölüm 3).

### 2.1 Herkese açık (GUEST dahil)

| Metot ve yol | Yetki | Not |
|---|---|---|
| `POST /api/auth/register`, `/login`, `/refresh`, `/logout` | — | Giriş denemesi sınırlı (`authentication.md` Bölüm 2). `logout` yalnızca gövdedeki yenileme token'ını iptal eder; token'ı elinde tutan herkes çağırabilir, erişim token'ı gerekmez |
| `GET /api/vehicles/**` (marka, model, donanım) | `CATALOG_READ` | |
| `GET /api/fuel/prices`, `/api/fuel/prices/{type}` | `CATALOG_READ` | |
| `GET /api/tolls` | `CATALOG_READ` | Geçiş tarifeleri (köprü, otoyol) |
| `GET /api/geocode/search`, `/reverse`; `POST /api/geocode/resolve-shared-link` | `CALC_RUN` | |
| `POST /api/calculate/route-cost` | `CALC_RUN` | Misafir sonucu kaydedilemez |
| `GET /api/app-config` | `CATALOG_READ` | Araç ve durak sınırları |
| `GET /api/health`, `GET /api/health/live` | — | İzleme ve uyandırma |

Misafir isteklerine IP başına dakikada 30 istek sınırı uygulanır (aşılırsa `429 TOO_MANY_REQUESTS`). Sınırlayıcı bellek içi çalışır; dış servis (OSRM, Nominatim) kotasını korur. İstemci IP'si yalnızca güvenilen vekil sayısına göre `X-Forwarded-For` listesinin sağından okunur; istemcinin yazdığı değerlere güvenilmez (`../modules/calculation.md` Bölüm 5 kural 13).

### 2.2 Kayıtlı kullanıcı (`Bearer`)

| Metot ve yol | Yetki |
|---|---|
| `GET /api/me`, `PUT /api/me` | `PROFILE_OWN_MANAGE` |
| `PUT /api/me/password` | `PROFILE_OWN_MANAGE` |
| `DELETE /api/me` | `PROFILE_OWN_MANAGE` |
| `GET/POST /api/me/vehicles`, `PUT/DELETE /api/me/vehicles/{vehicleId}`, `PATCH /api/me/vehicles/{vehicleId}/primary` | `VEHICLE_OWN_MANAGE` |
| `POST /api/vehicles/suggestions` | `SUGGESTION_CREATE` |
| `GET /api/me/suggestions` | `SUGGESTION_CREATE` |
| `GET/POST /api/me/routes`, `GET/PUT/DELETE /api/me/routes/{routeId}` | `ROUTE_OWN_MANAGE` |
| `GET/POST /api/me/fuel-logs`, `PUT/DELETE /api/me/fuel-logs/{logId}`, `GET /api/me/vehicles/{vehicleId}/fuel-stats` | `FUEL_LOG_OWN_MANAGE` |
| `GET /api/me/notifications`, `GET .../unread-count`, `PATCH .../{id}/read`, `PATCH .../read-all`, `DELETE .../{id}` | `NOTIFICATION_OWN_READ` |
| `GET/PUT /api/me/notification-preferences` | `NOTIFICATION_OWN_READ` |
| `POST/DELETE /api/me/devices` (push bildirimle birlikte) | `NOTIFICATION_OWN_READ` |
| `PUT /api/me/settings` (dil, rota saklama süresi) | `PROFILE_OWN_MANAGE` |

Kullanıcı kimliği yolda taşınmaz; her zaman token'dan alınır.

### 2.3 Yönetim (`Bearer`)

| Metot ve yol | Yetki |
|---|---|
| `GET /api/admin/suggestions`, `PUT /api/admin/suggestions/{id}/approve`, `/reject` | `SUGGESTION_REVIEW` |
| `POST/PUT/DELETE /api/admin/catalog/**` (marka, model, donanım) | `CATALOG_MANAGE` |
| `PUT /api/admin/fuel/prices`, `POST /api/admin/fuel/prices/sync` | `FUEL_PRICE_UPDATE` |
| `GET /api/admin/tolls`, `POST/PUT/DELETE /api/admin/tolls/**` | `TOLL_EDIT` |
| `GET /api/admin/users`, `GET /api/admin/users/{id}` | `USER_VIEW` |
| `PUT /api/admin/users/{id}/block`, `/unblock` | `USER_BLOCK` |
| `GET /api/admin/stats` | `STATS_VIEW` |
| `PUT /api/admin/users/{id}/role` | `ROLE_ASSIGN` |
| `GET /api/admin/audit-logs` | `AUDIT_VIEW` |
| `GET/PUT /api/admin/settings` | `SETTINGS_EDIT` |

Zamanlanmış temizlik görevi (`POST /api/internal/maintenance/cleanup`) kullanıcı token'ı değil, `MAINTENANCE_TOKEN` ortam değişkenindeki gizli değerle çağrılır (`X-Maintenance-Token` başlığı). Bu değer yalnızca bu yolda geçerlidir ve hiçbir rol yetkisi vermez.

## 3. Backend uygulaması

1. **Metot düzeyinde denetim:** `@PreAuthorize("hasAuthority('FUEL_PRICE_UPDATE')")`. URL kuralları ikinci katman olarak Bölüm 2 tablosuna uygun tanımlanır; ikisi birlikte çalışır.
2. **Varsayılan ret:** kuralı olmayan her yol `authenticated()` ister; tabloda `—` olarak listelenmeyen yola token'sız erişilemez.
3. **Yol eşleştirme:** `requestMatchers` (MVC eşleştirici) kullanılır; elle yazılmış `startsWith` veya ham URI (`getRequestURI()`) karşılaştırması yazılmaz. Böylece kodlanmış veya çift eğik çizgili yollar (`/api/%61dmin`, `/api//admin`) denetimi atlatamaz.
4. `AccessDeniedHandler` → `403 FORBIDDEN`; standart hata JSON'unu döner (Bölüm 5).
5. Yetki denetimi hiçbir zaman istemciden gelen rol bilgisine dayanmaz.

## 4. Denetim kaydı olayları (`audit_logs.action`)

`REGISTER`, `LOGIN`, `LOGIN_FAILED` (hedef: yalnızca kullanıcı id'si varsa), `LOGOUT`, `PASSWORD_CHANGED`, `ACCOUNT_DELETED`, `ROLE_ASSIGNED`, `USER_BLOCKED`, `USER_UNBLOCKED`, `FUEL_PRICE_UPDATED`, `TOLL_UPDATED`, `CATALOG_CHANGED`, `SUGGESTION_APPROVED`, `SUGGESTION_REJECTED`, `SETTING_CHANGED`, `TOKEN_REUSE_DETECTED`.

Kayda parola, token, konum, e-posta ve mesaj içeriği yazılmaz. `LOGIN_FAILED` olayında girilen e-posta saklanmaz.

## 5. Hata kodları

Biçim `../07-coding-standards.md` ile aynıdır: `{error, message, timestamp}`. Mobil `error` koduna göre kendi çevirisini gösterir. Kimlik hataları: `authentication.md` Bölüm 5.

| HTTP | `error` | Durum |
|---|---|---|
| 403 | `FORBIDDEN` | Yetki yok |
| 404 | `RESOURCE_NOT_FOUND` | Kaynak yok veya başkasına ait |
| 409 | `LAST_SUPER_ADMIN` | Son `SUPER_ADMIN` üzerinde yasak işlem |
| 429 | `TOO_MANY_REQUESTS` | Misafir istek sınırı aşıldı (Bölüm 2.1) |

## 6. Mobil uygulama

1. **Yetki bilgisi:** `GET /api/me` yanıtındaki yetki listesi bellekte tutulur (Riverpod). Menü ve ekranlar **yetkiye** göre gösterilir (`hasPermission('FUEL_PRICE_UPDATE')`), rol adına göre değil. Gizleme yalnızca kullanım kolaylığıdır; asıl denetim backend'dedir (NFR-01).
2. **Misafir:** kayıt gerektiren eylemler (araç ekleme, rota kaydetme, yakıt defteri) tıklanınca "Giriş yap veya kayıt ol" yönlendirmesi gösterir; misafirin yaptığı hesaplama sunucuda kullanıcıya bağlanmaz.

## 7. Test senaryoları

Backend entegrasyon testleri (`MockMvc`, gerçek `SecurityFilterChain` ile). Numaralar `authentication.md` Bölüm 8 ile
ortak dizidedir; burada olmayan numaralar oradadır.

| # | Senaryo | Beklenen |
|---|---|---|
| T10 | Token'sız korumalı uç nokta | 401 |
| T11 | `USER` ile `/api/admin/**` her uç noktası | 403 |
| T12 | `ADMIN` ile `ROLE_ASSIGN`, `AUDIT_VIEW`, `SETTINGS_EDIT` uç noktaları | 403 |
| T13 | Kullanıcı A, B'nin aracını / rotasını / yakıt kaydını okur, günceller, siler | 404 |
| T14 | `ADMIN`, başka `ADMIN`'i veya `SUPER_ADMIN`'i engeller | 403 |
| T15 | Son `SUPER_ADMIN`'i engelle / sil / rolünü düşür | 409 `LAST_SUPER_ADMIN` |
| T16 | Rol değişikliği sonrası ilk istek | Yeni yetkiler hemen geçerli |
| T18 | Misafir: katalog ve hesaplama | 200; araç ekleme 401 |
| T19 | Eski başlıklar: `X-Admin-Key`, `X-User-ID` ile istek | Etkisiz; korumalı yol 401 |
| T20 | Yol atlatma denemeleri: `/api/%61dmin/users`, `/api//admin/users`, `/api/admin/users/`, `/api/admin;x=1/users`, `/API/ADMIN/users` (token'sız ve `USER` token'ı ile) | Hiçbiri 200 dönmez (400/401/403/404; Spring Security bazı biçimleri 400 ile reddeder) |
| T22 | Bakım uç noktası: tokensız / yanlış token / doğru token | 401 / 401 / 200 |

Mobil widget testleri: misafir kısıtlı eylem yönlendirmesi, yetkiye göre menü.
