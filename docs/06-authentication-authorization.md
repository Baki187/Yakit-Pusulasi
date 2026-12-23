# 06 — Kimlik Doğrulama ve Yetkilendirme

Sürüm 1.0 — 19 Aralık 2026. İlgili gereksinimler: FR-AUTH-01..09, FR-ROLE-01..07,
FR-ADMIN-01, NFR-01..03. Tablolar: `04-database-design.md` Bölüm 4.4.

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

Yetki kodları `permissions` tablosundaki başlangıç kodlarıdır (`04-database-design.md`).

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

## 2. Kimlik doğrulama akışı

### 2.1 Token modeli

| | Erişim token'ı (access) | Yenileme token'ı (refresh) |
|---|---|---|
| Biçim | JWT (HS256) | Rastgele 256 bit değer (opak) |
| Ömür | 15 dakika | 30 gün |
| İçerik | `sub` (kullanıcı id), `iat`, `exp` | Yok; sunucuda yalnızca özeti saklanır |
| Saklama (sunucu) | Saklanmaz | `refresh_tokens.token_hash` (SHA-256 özeti) |
| Saklama (mobil) | `flutter_secure_storage` | `flutter_secure_storage` |
| Gönderim | `Authorization: Bearer <token>` | Yalnızca `/api/auth/refresh` ve `/api/auth/logout` gövdesinde |

1. JWT imza anahtarı `JWT_SECRET` ortam değişkeninden okunur (en az 32 bayt). Tanımsızsa uygulama başlamaz.
2. Token'a rol veya yetki **yazılmaz**. Yetkiler her istekte kullanıcı kimliğinden yüklenir (Caffeine önbelleği, 60 sn). Rol değişikliği, engelleme ve hesap silme bu önbelleği anında temizler; böylece rol değişikliği 15 dakika beklemeden etkili olur.
3. Yenileme token'ı **döner (rotation)**: her `refresh` çağrısında eskisi iptal edilir, yenisi verilir. İptal edilmiş bir token tekrar kullanılırsa kullanıcının tüm yenileme token'ları iptal edilir (çalıntı token varsayımı).

### 2.2 Akışlar

**Kayıt** — `POST /api/auth/register` `{email, password, displayName}`
1. Doğrulama (bölüm 2.3). E-posta küçük harfe çevrilir.
2. E-posta mevcutsa `409 EMAIL_ALREADY_EXISTS`.
3. `users` kaydı ve `USER` rolü oluşturulur (tek işlemde).
4. Yanıt `201`: token çifti ve kullanıcı özeti.

**Giriş** — `POST /api/auth/login` `{email, password}`
1. Kullanıcı yok veya parola yanlışsa aynı hata: `401 INVALID_CREDENTIALS` (hangisi olduğu belli edilmez).
2. Kullanıcı `blocked` ise `403 ACCOUNT_BLOCKED`.
3. Başarılıysa `last_login_at` güncellenir, token çifti döner, denetim kaydı yazılır.
4. Aynı e-posta için (IP'den bağımsız) 5 başarısız denemeden sonra 15 dakika `429 TOO_MANY_REQUESTS` (bellek içi sayaç, Caffeine).

**Yenileme** — `POST /api/auth/refresh` `{refreshToken}`
Token özeti `refresh_tokens`'ta aranır; yoksa, iptalliyse veya süresi dolmuşsa `401 REFRESH_TOKEN_INVALID`. Geçerliyse rotation uygulanır ve yeni çift döner. Kullanıcı engelliyse `403 ACCOUNT_BLOCKED`.

**Çıkış** — `POST /api/auth/logout` `{refreshToken}`
İlgili token `revoked_at` ile iptal edilir. Token zaten geçersizse de `204` döner.

**Parola değiştirme** — `PUT /api/me/password` `{currentPassword, newPassword}`
Mevcut parola yanlışsa `400 INVALID_REQUEST` (alan: `currentPassword`) ve deneme sayacı artar; yeni parola bölüm 2.3 kurallarına uyar ve mevcut paroladan farklıdır. Başarıda kullanıcının tüm yenileme token'ları iptal edilir ve yanıt `200` ile yeni token çifti döner; işlemi yapan cihaz oturumda kalır, diğer cihazlar çıkar.

**Hesap silme** — `DELETE /api/me` `{password}`
Parola yeniden doğrulanır (yanlışsa `400 INVALID_REQUEST`, alan: `password`). Doğruysa kullanıcı ve bağlı veriler silinir (`04-database-design.md` Bölüm 6), tüm token'lar geçersiz olur. Son `SUPER_ADMIN` silinemez (bölüm 1.3). Denetim kaydı yazılır; kaydın `actor_user_id` alanı silme sonrası boşalır, e-posta gibi kişisel veri `details` içine yazılmaz.

### 2.3 Doğrulama kuralları

| Alan | Kural |
|---|---|
| `email` | Geçerli biçim, en çok 254 karakter, küçük harfe çevrilir, benzersiz |
| `password` | 8–72 karakter (BCrypt sınırı), en az bir harf ve bir rakam |
| `displayName` | 2–80 karakter, baştaki/sondaki boşluklar kırpılır |

Parola özeti BCrypt (maliyet 10) ile üretilir. Parola ve özeti hiçbir yanıtta, logda veya denetim kaydında yer almaz.

## 3. Uç nokta yetki tablosu

"Kimlik" sütunu: `—` token gerekmez; `Bearer` geçerli erişim token'ı gerekir. Tabloda olmayan her yol varsayılan olarak **reddedilir** (bölüm 4.2).

### 3.1 Herkese açık (GUEST dahil)

| Metot ve yol | Yetki | Not |
|---|---|---|
| `POST /api/auth/register`, `/login`, `/refresh`, `/logout` | — | Giriş denemesi sınırlı (bölüm 2.2). `logout` yalnızca gövdedeki yenileme token'ını iptal eder; token'ı elinde tutan herkes çağırabilir, erişim token'ı gerekmez |
| `GET /api/vehicles/**` (marka, model, donanım) | `CATALOG_READ` | |
| `GET /api/fuel/prices`, `/api/fuel/prices/{type}` | `CATALOG_READ` | |
| `GET /api/tolls` | `CATALOG_READ` | Geçiş tarifeleri (köprü, otoyol) |
| `GET /api/geocode/search`, `/reverse`; `POST /api/geocode/resolve-shared-link` | `CALC_RUN` | |
| `POST /api/calculate/route-cost` | `CALC_RUN` | Misafir sonucu kaydedilemez |
| `GET /api/app-config` | `CATALOG_READ` | Araç ve durak sınırları |
| `GET /api/health`, `GET /api/health/live` | — | İzleme ve uyandırma |

Misafir isteklerine IP başına dakikada 30 istek sınırı uygulanır (aşılırsa `429 TOO_MANY_REQUESTS`). Sınırlayıcı bellek içi çalışır; dış servis (OSRM, Nominatim) kotasını korur. İstemci IP'si yalnızca güvenilen vekil sayısına göre `X-Forwarded-For` listesinin sağından okunur; istemcinin yazdığı değerlere güvenilmez (`modules/calculation.md` Bölüm 5 kural 13).

### 3.2 Kayıtlı kullanıcı (`Bearer`)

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

Eski `/api/users/{userId}/vehicles` yolu kaldırılır; kullanıcı kimliği artık yolda taşınmaz.

### 3.3 Yönetim (`Bearer`)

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

## 4. Backend uygulaması

### 4.1 Bileşenler

1. **Spring Security** `SecurityFilterChain`: oturumsuz (`STATELESS`), CSRF kapalı (tarayıcı çerezi kullanılmaz).
2. `JwtAuthenticationFilter`: `Authorization` başlığındaki JWT'yi doğrular, kullanıcıyı ve yetkilerini önbellekli yükler, `SecurityContext`'e koyar. Engelli veya silinmiş kullanıcı kimlik doğrulanmış sayılmaz.
3. Yetki denetimi **metot düzeyinde**: `@PreAuthorize("hasAuthority('FUEL_PRICE_UPDATE')")`. URL kuralları ikinci katman olarak tabloya uygun tanımlanır; ikisi birlikte çalışır.
4. `AuthenticationEntryPoint` → `401 UNAUTHORIZED`, `AccessDeniedHandler` → `403 FORBIDDEN`. İkisi de standart hata JSON'unu döner (bölüm 5).
5. Parola için `BCryptPasswordEncoder(10)`.

### 4.2 Kurallar

1. **Varsayılan ret:** kuralı olmayan her yol `authenticated()` ister; tabloda `—` olarak listelenmeyen yola token'sız erişilemez.
2. Mevcut `AdminKeyFilter` ve `UserIdFilter` **kaldırılır**; `X-Admin-Key` ve `X-User-ID` başlıkları artık yok sayılır. Bu filtreler ham istek yoluna (`getRequestURI()`) bakıyordu; kodlanmış veya çift eğik çizgili yollar (`/api/%61dmin`, `/api//admin`) filtreyi atlatabiliyordu. Spring Security Spring'in normalleştirilmiş yol eşleştirmesini kullandığı için bu açık kapanır.
3. Yol eşleştirmesi için `requestMatchers` (MVC eşleştirici) kullanılır; elle yazılmış `startsWith` / ham URI karşılaştırması yazılmaz.
4. `ADMIN_DISABLED` hata kodu ve `admin.api-key` yapılandırması kaldırılır.
5. Yetki denetimi hiçbir zaman istemciden gelen rol bilgisine dayanmaz.

### 4.3 Denetim kaydı olayları (`audit_logs.action`)

`REGISTER`, `LOGIN`, `LOGIN_FAILED` (hedef: yalnızca kullanıcı id'si varsa), `LOGOUT`, `PASSWORD_CHANGED`, `ACCOUNT_DELETED`, `ROLE_ASSIGNED`, `USER_BLOCKED`, `USER_UNBLOCKED`, `FUEL_PRICE_UPDATED`, `TOLL_UPDATED`, `CATALOG_CHANGED`, `SUGGESTION_APPROVED`, `SUGGESTION_REJECTED`, `SETTING_CHANGED`, `TOKEN_REUSE_DETECTED`.

Kayda parola, token, konum, e-posta ve mesaj içeriği yazılmaz. `LOGIN_FAILED` olayında girilen e-posta saklanmaz.

## 5. Hata kodları

Format `07-coding-standards.md` ile aynı: `{error, message, timestamp}`. Mobil `error` koduna göre kendi çevirisini gösterir.

| HTTP | `error` | Durum |
|---|---|---|
| 400 | `INVALID_REQUEST` | Doğrulama hatası (zayıf parola, geçersiz e-posta …) |
| 401 | `UNAUTHORIZED` | Token yok veya geçersiz |
| 401 | `TOKEN_EXPIRED` | Erişim token'ının süresi doldu; mobil `refresh` dener |
| 401 | `INVALID_CREDENTIALS` | E-posta veya parola hatalı |
| 401 | `REFRESH_TOKEN_INVALID` | Yenileme token'ı geçersiz, iptal veya süresi dolmuş; mobil çıkış yapar |
| 403 | `FORBIDDEN` | Yetki yok |
| 403 | `ACCOUNT_BLOCKED` | Hesap engelli |
| 404 | `RESOURCE_NOT_FOUND` | Kaynak yok veya başkasına ait |
| 409 | `EMAIL_ALREADY_EXISTS` | E-posta kayıtlı |
| 409 | `LAST_SUPER_ADMIN` | Son `SUPER_ADMIN` üzerinde yasak işlem |
| 429 | `TOO_MANY_REQUESTS` | Deneme veya istek sınırı aşıldı |

## 6. Mobil uygulama

1. **Başlangıç:** `flutter_secure_storage`'da yenileme token'ı varsa sessizce `refresh` denenir; başarılıysa ana ekran, değilse giriş ekranı. Token yoksa giriş ekranı; "Misafir olarak devam et" seçeneği ana ekrana götürür ve bu seçim cihazda hatırlanır (sonraki açılışlarda token yoksa doğrudan ana ekran). Giriş, kayıt veya çıkışta bu seçim silinir.
2. **Dio interceptor:** her isteğe `Authorization: Bearer` ekler. `401 TOKEN_EXPIRED` alırsa **tek seferlik** `refresh` çağrılır, eşzamanlı istekler bu çağrıyı bekler, sonra istek yinelenir. `REFRESH_TOKEN_INVALID` veya `ACCOUNT_BLOCKED` → depolanan token'lar silinir, giriş ekranına dönülür. Eski `X-User-ID` interceptor'ı ve `UserIdentityService` kaldırılır.
3. **Rol bilgisi:** `GET /api/me` yanıtındaki yetki listesi bellekte tutulur (Riverpod). Menü ve ekranlar **yetkiye** göre gösterilir (`hasPermission('FUEL_PRICE_UPDATE')`), rol adına göre değil. Gizleme yalnızca kullanım kolaylığıdır; asıl denetim backend'dedir (NFR-01).
4. **Misafir:** kayıt gerektiren eylemler (araç ekleme, rota kaydetme, yakıt defteri) tıklanınca "Giriş yap veya kayıt ol" yönlendirmesi gösterir; misafirin yaptığı hesaplama sunucuda kullanıcıya bağlanmaz.
5. **Uyku modu (NFR-05):** ilk istek için zaman aşımı uzun tutulur; yanıt gecikirse "Sunucu uyanıyor…" gösterilir.
6. **Çıkış:** önce `POST /api/auth/logout`; ağ hatası olsa da yerel token'lar silinir.
7. Ekranlar ve akışlar: kayıt, giriş, profil, parola değiştirme, hesap silme, gizlilik politikası (`05-ui-ux-guidelines.md`).

## 7. Güvenlik gereklilikleri

1. Tüm iletişim canlıda HTTPS (NFR-03). Yerel geliştirmede `http` yalnızca emülatör/yerel ağ için izinlidir.
2. `JWT_SECRET`, `BOOTSTRAP_ADMIN_*`, `MAINTENANCE_TOKEN` ve veritabanı parolası yalnızca ortam değişkeninden okunur; repoda varsayılan değeri yoktur (NFR-02).
3. Loglara parola, token, `Authorization` başlığı yazılmaz.
4. Parola değiştirildiğinde kullanıcının diğer tüm yenileme token'ları iptal edilir.
5. Hesap silme ve parola değiştirme, mevcut parolanın yeniden girilmesini ister.
6. Kayıt yanıtı e-postanın kayıtlı olduğunu açıkça söyler (`EMAIL_ALREADY_EXISTS`); bu bilinçli bir kullanılabilirlik tercihidir, giriş yanıtı ise kullanıcı varlığını sızdırmaz.

## 8. Test senaryoları

Backend entegrasyon testleri (`MockMvc`, gerçek `SecurityFilterChain` ile):

| # | Senaryo | Beklenen |
|---|---|---|
| T1 | Geçerli kayıt | 201, `USER` rolü, parola özeti düz parolayla aynı değil |
| T2 | Aynı e-posta farklı büyük/küçük harfle ikinci kayıt | 409 `EMAIL_ALREADY_EXISTS` |
| T3 | Zayıf parola (7 karakter / rakamsız / 73 bayt) | 400 `INVALID_REQUEST` |
| T4 | Doğru giriş / yanlış parola / olmayan e-posta | 200 / 401 `INVALID_CREDENTIALS` / aynı 401 |
| T5 | 5 yanlış girişten sonra doğru parola | 429 |
| T6 | Engelli kullanıcı girişi ve eski token ile istek | 403 `ACCOUNT_BLOCKED` |
| T7 | Süresi dolmuş erişim token'ı | 401 `TOKEN_EXPIRED` |
| T8 | `refresh`: geçerli, tekrar kullanılan eski token | Yeni çift; eskisi 401, kullanıcının tüm token'ları iptal |
| T9 | `logout` sonrası aynı refresh token | 401 `REFRESH_TOKEN_INVALID` |
| T10 | Token'sız korumalı uç nokta | 401 |
| T11 | `USER` ile `/api/admin/**` her uç noktası | 403 |
| T12 | `ADMIN` ile `ROLE_ASSIGN`, `AUDIT_VIEW`, `SETTINGS_EDIT` uç noktaları | 403 |
| T13 | Kullanıcı A, B'nin aracını / rotasını / yakıt kaydını okur, günceller, siler | 404 |
| T14 | `ADMIN`, başka `ADMIN`'i veya `SUPER_ADMIN`'i engeller | 403 |
| T15 | Son `SUPER_ADMIN`'i engelle / sil / rolünü düşür | 409 `LAST_SUPER_ADMIN` |
| T16 | Rol değişikliği sonrası ilk istek | Yeni yetkiler hemen geçerli |
| T17 | Hesap silme | İlgili tüm tablolarda kullanıcı verisi yok; token'lar geçersiz |
| T18 | Misafir: katalog ve hesaplama | 200; araç ekleme 401 |
| T19 | Eski başlıklar: `X-Admin-Key`, `X-User-ID` ile istek | Etkisiz; korumalı yol 401 |
| T20 | Yol atlatma denemeleri: `/api/%61dmin/users`, `/api//admin/users`, `/api/admin/users/`, `/api/admin;x=1/users`, `/API/ADMIN/users` (token'sız ve `USER` token'ı ile) | Hiçbiri 200 dönmez (400/401/403/404; Spring Security bazı biçimleri 400 ile reddeder) |
| T21 | Yanıtlarda ve loglarda parola/token izi | Bulunmaz |
| T22 | Bakım uç noktası: tokensız / yanlış token / doğru token | 401 / 401 / 200 |

Mobil widget testleri: giriş formu doğrulaması ve hata durumu, misafir kısıtlı eylem yönlendirmesi, yetkiye göre menü, interceptor'ın tek seferlik yenileme davranışı (birim testi).
