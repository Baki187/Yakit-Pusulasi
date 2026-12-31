# P05 — Backend Kullanıcı Yönetimi, İlk Yönetici ve Entegrasyon Testleri

| Alan | Değer |
|---|---|
| ID | P05 |
| Modül | Kimlik ve yetki (backend, 2/3) |
| Bağımlılık | P04 |
| Girdi dokümanları | docs/modules/auth.md, docs/security/authentication.md, docs/security/authorization.md, docs/04-database-design.md (Bölüm 4.4, 6), docs/07-coding-standards.md |
| Hedef | Profil, parola değiştirme, ayarlar ve hesap silme uçları (`/api/me`); kullanıcı listeleme, engelleme ve rol atama uçları (`/api/admin/users`); ilk `SUPER_ADMIN` hesabının ortam değişkenlerinden oluşturulması; gerçek güvenlik zinciriyle çalışan entegrasyon testleri (`authentication.md` Bölüm 8, `authorization.md` Bölüm 7) |

## 1. Amaç ve kapsam

Bu prompt, P04'ün kurduğu kimlik çekirdeğinin (kayıt, giriş, yenileme, çıkış) üzerine backend kimlik
modülünü tamamlar:

1. Kullanıcının kendi hesabı: profil görüntüleme ve görünen ad değiştirme, parola değiştirme, dil ve rota saklama
   süresi ayarı, hesap silme.
2. Yönetim: kullanıcı listesi ve detayı, engelleme ve engel kaldırma, `USER` ↔ `ADMIN` rol atama, son
   `SUPER_ADMIN` koruması (`authorization.md` Bölüm 1.3).
3. İlk `SUPER_ADMIN` hesabı (`authorization.md` Bölüm 1.4).
4. Gerçek `SecurityFilterChain` ve test veritabanıyla çalışan entegrasyon testleri. Bunlar `mvn test`'ten ayrı
   çalışır, böylece `mvn test` ortam değişkeni ve veritabanı olmadan geçmeye devam eder.

**Bu prompt'ta yoktur:** mobil taraf (P06), `audit_logs` tablosu ve gerçek denetim kaydı (V12, yönetim
modülü), `GET /api/admin/audit-logs`, `/api/admin/settings`, `/api/admin/stats`, bakım uç noktası
(`/api/internal/maintenance/cleanup`), misafir istek sınırı, yeni migration. `authentication.md` Bölüm 8 ve `authorization.md` Bölüm 7'deki testlerden
bu uçlara bağlı olanlar (T12'nin `AUDIT_VIEW` ve `SETTINGS_EDIT` kısmı, T13'ün rota ve yakıt defteri kısmı,
T22) ilgili modül prompt'unda eklenir.

Bu prompt hedef durumu tarif eder. Hedefin bir parçası `backend/` içinde zaten varsa yeniden yazma;
kabul kriterini çalıştır, uyuyorsa "zaten sağlanıyordu" yaz, uymuyorsa yalnızca farkı düzelt.
`V1`–`V8` migration dosyalarına dokunulmaz.

## 2. Girdi dokümanları

1. `docs/modules/auth.md` (sınıf adları, Bölüm 5 iş kuralları, Bölüm 6 API tablosu)
2. `docs/security/authentication.md` (Bölüm 2 akışlar, 5 hata kodları, 8 test senaryoları) ve `docs/security/authorization.md` (Bölüm 1.3 yönetim kuralları, 1.4 ilk yönetici, 2.2–2.3 uç nokta yetkileri, 5 hata kodları, 7 test senaryoları)
3. `docs/04-database-design.md` Bölüm 4.4 (tablolar) ve 6 (silme davranışı)
4. `docs/07-coding-standards.md` ve `docs/prompts/README.md`
5. P04'ün ürettiği kod: `security/`, `AuthService`, `RefreshTokenService`, `LoginThrottleService`, `PermissionCache`, `UserMapper`, `GlobalExceptionHandler`

## 3. Kısıtlar

### 3.1 Sabit sürümler ve ayarlar

| Öğe | Değer |
|---|---|
| Yeni bağımlılık | Yok. `maven-failsafe-plugin` yalnızca `it` profilinde, Spring Boot 3.3.1'in yönettiği sürümle |
| Entegrasyon testi adı | `*IT.java`, paket `com.yolhesaplayici.it` |
| Entegrasyon testi komutu | `mvn verify -Pit` (profil yoksa entegrasyon testi çalışmaz) |
| Test veritabanı | `yolhesaplayici_test` (yerel PostgreSQL, kalıcıdır, sonraki prompt'lar da kullanır) |
| Test ortam değişkenleri | `TEST_DB_URL`, `TEST_DB_USERNAME`, `TEST_DB_PASSWORD`, `TEST_JWT_SECRET` |
| İlk yönetici değişkenleri | `BOOTSTRAP_ADMIN_EMAIL`, `BOOTSTRAP_ADMIN_PASSWORD` (isteğe bağlı) |
| İlk yöneticinin görünen adı | `Sistem Yöneticisi` |
| Kullanıcı listesi sayfa boyutu | Varsayılan 20, en çok 100; sıralama `created_at` azalan, eşitlikte `id` azalan |

### 3.2 Kararlar (dokümanlarda tanımlı, uygulamada birebir)

| Konu | Karar |
|---|---|
| Parola değiştirme yanıtı | `200` ve yeni token çifti (`AuthResponseDto`). Kullanıcının tüm yenileme token'ları iptal edilir, sonra yeni çift verilir; böylece işlemi yapan cihaz oturumda kalır, diğer cihazlar çıkar |
| Yanlış mevcut parola (parola değiştirme, hesap silme) | `400 INVALID_REQUEST`, `fields` içinde alan adı (`currentPassword` veya `password`). `401` kullanılmaz; mobil 401'i oturum sorunu sayar |
| Parola doğrulamalarında deneme sınırı | Yanlış mevcut parola, girişle aynı `LoginThrottleService` sayacına (kullanıcının e-postası) işlenir; kilitliyken `429 TOO_MANY_REQUESTS` |
| Yönetim kuralı sırası | 1) Hedef yoksa `404`. 2) Aktörün yetki sınırı: aktör `ADMIN` ise hedef `USER` değilse `403` (hedef son `SUPER_ADMIN` olsa da). 3) Hedef sistemdeki son `SUPER_ADMIN` ise `409 LAST_SUPER_ADMIN` (yalnızca `SUPER_ADMIN` aktör buraya ulaşır; kendi hesabı dahil). 4) Hedef kendisiyse `403`. 5) Hedef `SUPER_ADMIN` ise (son değil) `403` |
| Engelleme ve rol atama tekrarı | Hedef zaten istenen durumdaysa işlem yapılmaz, `200` ve güncel detay döner, denetim olayı yazılmaz |
| Son `SUPER_ADMIN` sayımı | `SUPER_ADMIN` rolüne sahip kullanıcı sayısı (durumdan bağımsız) |
| İlk yönetici e-postası zaten kayıtlıysa | Hesap oluşturulmaz, mevcut hesaba rol verilmez; uyarı logu yazılır (e-posta loglanmaz) |
| İlk yönetici değişkenlerinden yalnızca biri tanımlı veya değerler kurala uymuyor | Uygulama başlamaz; mesaj değişkenin **adını** söyler, değerini yazmaz |
| Failsafe raporu | `disableXmlReport` açık; `target/` altına ortam değişkeni değeri yazan rapor üretilmez |
| Sayfalı yanıt | `PageResponseDto<T>(content, page, size, totalElements, totalPages)`; Spring'in `Page` nesnesi doğrudan döndürülmez |

### 3.3 YAPMA listesi

1. Parola, parola özeti, token, `BOOTSTRAP_ADMIN_*` değerini veya kullanıcı e-postasını loga, hata yanıtına ya da rapora yazma (yönetim uçlarının JSON yanıtındaki `email` alanı hariç).
2. Kodda `if (rol == ...)` ile yetki denetimi yazma; uç noktalar `@PreAuthorize("hasAuthority('...')")` ile korunur. Hiyerarşi kuralları (`authorization.md` Bölüm 1.3) servis katmanında rol koduna göre uygulanır; bu bir yetki denetimi değil, hedef hesap kuralıdır.
3. `SUPER_ADMIN` rolünü uygulama üzerinden atayan veya geri alan bir yol açma.
4. Yeni migration yazma; `V1`–`V8` dosyalarını değiştirme.
5. Entegrasyon testlerini `mvn test`'e dahil etme; `mvn test` ortam değişkeni ve veritabanı olmadan geçmeye devam etmeli.
6. Entegrasyon testlerini gerçek geliştirme veritabanında (`yolhesaplayici`) çalıştırma; testler veriyi siler.
7. Entegrasyon testlerinde ağ çağrısı yapma (OSRM, Nominatim, CollectAPI).
8. P04'te doğrulanmış davranışı (K1–K16) bozma; token üretimi ve parola kuralı kodunu kopyalama, ortak yere taşı.
9. Test veritabanı parolasını veya `TEST_JWT_SECRET` değerini `pom.xml`'e, bir dosyaya veya rapora yazma.

## 4. Adımlar

1. **[AJAN] Ortak parola ve e-posta kuralı**: `service/PasswordPolicy` (final sınıf, statik metotlar): `normalizeEmail(String)` (`trim` + `toLowerCase(Locale.ROOT)`), `validateNewPassword(String)` (8–72 karakter, en çok 72 bayt, en az bir harf ve bir rakam; uymazsa `IllegalArgumentException`, Türkçe mesaj), `validateDisplayName(String)` (kırpılmış 2–80 karakter, kırpılmış değeri döndürür). `AuthService` bu sınıfı kullanacak şekilde değiştirilir, davranışı aynı kalır (`AuthServiceTest` değişmeden geçer). `PasswordPolicyTest` (birim) eklenir.

2. **[AJAN] Token çifti üretimi**: `AuthService` içindeki token çifti üretimini `public AuthResponseDto issueTokens(User user)` olarak aç; `UserService` bunu kullanır, kod kopyalanmaz.

3. **[AJAN] Repository eklemeleri**:
   3.1. `UserRepository`: `long countByRoles_Code(String code)`; `Page<User> search(String q, String status, Pageable)` (JPQL; `q` boşsa filtre yok, doluysa e-posta veya görünen adda büyük/küçük harf duyarsız `LIKE`; `status` boşsa filtre yok).
   3.2. Rol değiştirme, `user_roles.assigned_by` alanını da yazmalı: `user_roles` satırlarını silip tek satır ekleyen `@Modifying` native sorgular (`deleteRolesOf(userId)`, `insertRole(userId, roleId, assignedBy)`). İşlem tek transaction'dadır.
   3.3. `UserVehicleRepository`: `long countByUserId(Long userId)` (yoksa ekle; kullanıcı detayındaki araç sayısı için).

4. **[AJAN] DTO'lar** (`dto/`, Türkçe doğrulama mesajları):
   - `MeResponseDto(id, email, displayName, preferredLanguage, routeRetention, role, permissions)`; `permissions` alfabetik sıralı `List<String>`.
   - `UpdateProfileRequestDto(displayName)`: `@NotBlank`, `@Size(max = 80)`; kırpılmış uzunluk kontrolü servis katmanında (`PasswordPolicy.validateDisplayName`).
   - `ChangePasswordRequestDto(currentPassword, newPassword)`: `currentPassword` `@NotBlank @Size(max = 200)` (biçim kuralı yok); `newPassword` kayıttaki parola kurallarıyla aynı anotasyonlar.
   - `UpdateSettingsRequestDto(preferredLanguage, routeRetention)`: ikisi de isteğe bağlı; doluysa `@Pattern` ile `tr|en` ve `1m|3m|12m|unlimited`. İkisi de boşsa servis `400` döner ("En az bir ayar gönderilmelidir").
   - `DeleteAccountRequestDto(password)`: `@NotBlank @Size(max = 200)`.
   - `AdminUserSummaryDto(id, email, displayName, role, status, createdAt, lastLoginAt)`.
   - `AdminUserDetailDto(id, email, displayName, role, status, preferredLanguage, routeRetention, createdAt, updatedAt, lastLoginAt, vehicleCount)`.
   - `AssignRoleRequestDto(role)`: `@NotBlank`, `@Pattern(regexp = "USER|ADMIN")`.
   - `PageResponseDto<T>(content, page, size, totalElements, totalPages)` ve `static <T> PageResponseDto<T> of(Page<T>)`.

5. **[AJAN] `UserMapper` eklemeleri**: `toMeDto(User, Set<String> permissions)`, `toAdminSummaryDto(User)`, `toAdminDetailDto(User, long vehicleCount)`; `role` alanı mevcut `highestRole` ile.

6. **[AJAN] İstisnalar ve hata eşlemesi**:
   6.1. `exception/LastSuperAdminException` → `409 LAST_SUPER_ADMIN`, mesaj "Sistemdeki son sistem sahibi hesabı üzerinde bu işlem yapılamaz".
   6.2. `exception/WrongPasswordException(String field)` → `400 INVALID_REQUEST`, mesaj "Parola hatalı", `fields` = `["<field>"]` (mevcut `fields` biçimi: yalnızca alan adları).
   6.3. Hiyerarşi ihlallerinde servis `org.springframework.security.access.AccessDeniedException` fırlatır; mevcut eşleme `403 FORBIDDEN` döner.
   6.4. `GlobalExceptionHandlerTest`'e iki yeni eşleme için test eklenir.

7. **[AJAN] `service/UserService`** (kendi hesabı; kullanıcı kimliği her zaman parametre olarak principal'dan gelir):
   - `getMe(userId)`: kullanıcı ve yetkileri veritabanından (önbellekten değil) okunur.
   - `updateProfile(userId, dto)`: görünen ad kırpılır ve doğrulanır, `updated_at` güncellenir, önbellek temizlenir.
   - `changePassword(userId, dto)`: kilit kontrolü (`assertNotLocked`); mevcut parola yanlışsa `recordFailure` + `WrongPasswordException("currentPassword")`; yeni parola mevcut parolayla aynıysa `400` ("Yeni parola mevcut paroladan farklı olmalıdır"); başarıda yeni özet yazılır, `refresh_tokens` tümü iptal edilir, sayaç sıfırlanır, `PASSWORD_CHANGED` denetim olayı, yanıt `issueTokens(user)`.
   - `updateSettings(userId, dto)`: gönderilen alanlar güncellenir, `updated_at` güncellenir.
   - `deleteAccount(userId, dto)`: kilit kontrolü; parola yanlışsa `recordFailure` + `WrongPasswordException("password")`; kullanıcı `SUPER_ADMIN` ve son `SUPER_ADMIN` ise `LastSuperAdminException`; `ACCOUNT_DELETED` denetim olayı (aktör ve hedef kullanıcı id'si, e-posta yok); kullanıcı silinir (bağlı tablolar `04` Bölüm 6'ya göre veritabanında silinir veya boşalır); önbellek temizlenir. Tümü tek transaction'da.
   - Kullanıcı bulunamazsa (ör. silinmiş) `ResourceNotFoundException`.

8. **[AJAN] `service/AdminUserService`** (aktör principal'dan gelir):
   - `list(q, status, page, size)`: `status` yalnızca `active`, `blocked` veya boş; `size` 1–100 dışındaysa `400`; `page` negatifse `400`.
   - `get(id)`: `AdminUserDetailDto` (araç sayısıyla).
   - `block(actor, id)` / `unblock(actor, id)`: Bölüm 3.2'deki kural sırası (aktör `ADMIN` ise hedef yalnızca `USER`; aktör `SUPER_ADMIN` ise hedef `USER` veya `ADMIN`). Engellemede hedefin tüm yenileme token'ları iptal edilir. Her iki işlemde önbellek temizlenir, `updated_at` güncellenir, `USER_BLOCKED` / `USER_UNBLOCKED` denetim olayı.
   - `assignRole(actor, id, dto)`: kural sırası Bölüm 3.2; hedef `SUPER_ADMIN` ise (son değilse) `403`; hedef rolü zaten istenen rolse işlem yok; aksi hâlde rol değiştirilir (`assigned_by` = aktör), önbellek temizlenir, `ROLE_ASSIGNED` denetim olayı. Rol değişikliği önbellek temizlendiği için bir sonraki istekte geçerlidir (T16).

9. **[AJAN] Controller'lar** (her metot `@PreAuthorize` taşır; `PreAuthorizeCoverageTest` değişmeden geçer):
   9.1. `controller/MeController`, `@RequestMapping("/api/me")`, `PROFILE_OWN_MANAGE`: `GET` → 200 `MeResponseDto`; `PUT` → 200 `MeResponseDto`; `PUT /password` → 200 `AuthResponseDto`; `PUT /settings` → 200 `MeResponseDto`; `DELETE` (gövdeli) → 204. Kimlik `@AuthenticationPrincipal AuthenticatedUser` ile alınır. Mevcut `/api/me/vehicles` uçlarıyla çakışmaz.
   9.2. `controller/AdminUserController`, `@RequestMapping("/api/admin/users")`: `GET` (`q`, `status`, `page` = 0, `size` = 20) ve `GET /{id}` → `USER_VIEW`; `PUT /{id}/block`, `PUT /{id}/unblock` → `USER_BLOCK`; `PUT /{id}/role` → `ROLE_ASSIGN`. Yanıtlar `PageResponseDto<AdminUserSummaryDto>` ve `AdminUserDetailDto`.
   9.3. `SecurityConfig` URL kurallarına dokunma gerekmez (`/api/admin/**` ve diğer yollar zaten `authenticated()`); gerekiyorsa yalnızca farkı düzelt.

10. **[AJAN] İlk yönetici: `config/BootstrapAdminInitializer`** (`ApplicationRunner`, `@Transactional`):
    10.1. `application.properties` yeni bölüm "İLK YÖNETİCİ": `bootstrap.admin.email=${BOOTSTRAP_ADMIN_EMAIL:}` ve `bootstrap.admin.password=${BOOTSTRAP_ADMIN_PASSWORD:}` (boş varsayılan; gizli değer değildir, değişken tanımsız demektir). Türkçe yorumla açıkla.
    10.2. `SUPER_ADMIN` rolünde kullanıcı varsa: hiçbir şey yapma, değişkenleri yok say (log: `İlk yönetici adımı atlandı: SUPER_ADMIN zaten var`).
    10.3. Yoksa ve iki değişken de boşsa: `WARN` log (`SUPER_ADMIN hesabı yok; BOOTSTRAP_ADMIN_EMAIL ve BOOTSTRAP_ADMIN_PASSWORD tanımlanırsa ilk açılışta oluşturulur`), uygulama devam eder.
    10.4. Yalnızca biri doluysa veya e-posta biçimi (`@` içerir, en çok 254) ya da parola kuralı (`PasswordPolicy.validateNewPassword`) uymuyorsa: `IllegalStateException`, mesaj ilgili değişkenin adını içerir, değeri içermez. Uygulama başlamaz.
    10.5. E-posta zaten kayıtlıysa: `WARN` log (`İlk yönetici oluşturulmadı: BOOTSTRAP_ADMIN_EMAIL adresi başka bir hesapta kayıtlı`), hesap oluşturulmaz.
    10.6. Aksi hâlde: e-posta normalleştirilir, BCrypt özetiyle `users` satırı (`display_name` = `Sistem Yöneticisi`) ve `SUPER_ADMIN` rolü oluşturulur, `INFO` log `İlk SUPER_ADMIN hesabı oluşturuldu (id=<id>)`. E-posta ve parola loglanmaz.
    10.7. `BOOTSTRAP_ADMIN_*` `RequiredEnvironmentCheck` listesine **eklenmez** (isteğe bağlıdır).
    10.8. `BootstrapAdminInitializerTest` (Mockito, Spring bağlamı yok): SUPER_ADMIN varken atlar; değişkenler boşken uyarır ve kaydetmez; yalnızca biri doluyken hata ve mesajda değer yok; zayıf parolada hata; kayıtlı e-postada kaydetmez; geçerli değerlerle tek kullanıcı ve `SUPER_ADMIN` rolüyle kaydeder, kaydedilen özet düz parolaya eşit değil.

11. **[AJAN] Ortam ve dokümantasyon dosyaları**: kök `.env.example`'a `BOOTSTRAP_ADMIN_EMAIL=` ve `BOOTSTRAP_ADMIN_PASSWORD=` (boş, açıklama yorumuyla) ekle. `backend/README.md`'ye iki bölüm ekle: "İlk yönetici hesabı" (IntelliJ Run Configuration'a iki değişkeni ekle, bir kez çalıştır, logda oluşturuldu satırını gör, sonra değişkenleri kaldırabilirsin) ve "Entegrasyon testleri" (test veritabanı oluşturma `CREATE DATABASE yolhesaplayici_test;`, dört `TEST_*` değişkeni, komut `mvn verify -Pit`, testlerin veriyi sildiği uyarısı). Gerçek değer yazılmaz.

12. **[AJAN] Entegrasyon testi altyapısı**:
    12.1. `pom.xml`: `it` id'li Maven profili. İçinde `maven-failsafe-plugin` (`integration-test` ve `verify` hedefleri), surefire ile aynı `argLine`, ve `systemPropertyVariables`: `DB_URL=${env.TEST_DB_URL}`, `DB_USERNAME=${env.TEST_DB_USERNAME}`, `DB_PASSWORD=${env.TEST_DB_PASSWORD}`, `JWT_SECRET=${env.TEST_JWT_SECRET}`. Surefire yapılandırması `*IT` sınıflarını çalıştırmamalı (varsayılan desen zaten çalıştırmaz; doğrula).
    12.2. `it/AbstractIntegrationTest`: `@SpringBootTest` + `@AutoConfigureMockMvc`; ağ çağrısı yapan servisler (en az `OsrmService`, `GeocodingService`, `CalculationEngineService`, `FuelPriceService`) yalnızca bu sınıfta `@MockBean` (tüm IT sınıfları aynı bağlamı paylaşsın). 
    12.3. **Güvenlik kilidi**: `@BeforeAll` statik metot, `DB_URL` sistem özelliğinin veritabanı adı `_test` ile bitmiyorsa (veya `${env.` ile başlıyorsa) testleri açık bir mesajla durdurur: `TEST_DB_URL bir test veritabanını (adı _test ile biten) göstermeli`. Bu kontrol veri silinmeden önce çalışır.
    12.4. `@BeforeEach`: `TRUNCATE users RESTART IDENTITY CASCADE` (JdbcTemplate) ve `PermissionCache.evictAll()`. Katalog ve yakıt fiyatı seed verilerine dokunulmaz.
    12.5. Yardımcılar: benzersiz e-posta üretimi (her test kendi e-postası; giriş kilidi testler arasında taşmaz), `register(...)` → token çifti, `createUserWithRole(roleCode)` (kayıt + rol değiştirme, `SUPER_ADMIN` dahil; yalnızca test kodunda), `bearer(token)`, süresi dolmuş erişim token'ı üretimi (aynı `JWT_SECRET` ve geçmiş bir `Clock` ile `JwtService`).

13. **[AJAN] Entegrasyon testleri** (`authentication.md` Bölüm 8 ve `authorization.md` Bölüm 7 numaralarıyla; her test metodunun adı veya `@DisplayName`'i T numarasını içerir):

    | Sınıf | Senaryolar |
    |---|---|
    | `AuthFlowIT` | T1, T2, T3, T4, T5, T7, T8, T9, T10, T19, T20 (beş biçim; tokensız ve `USER` token'ıyla; beklenen `200` olmayan herhangi biri), T21 (`OutputCaptureExtension`: kayıt, giriş, yenileme, parola değiştirme sırasında kullanılan parola ve token değerleri çıktıda yok) |
    | `MeIT` | `GET /api/me` (rol `USER`, 8 yetki, alfabetik); `PUT /api/me` kırpma ve `400`; parola değiştirme: yanlış mevcut parola `400` + `fields`, aynı parola `400`, başarı `200` yeni çift, eski refresh `401`, eski parolayla giriş `401`, yeni parolayla `200`; ayarlar: geçerli `200`, geçersiz değer `400`, boş gövde `400`; T17 hesap silme (yanlış parola `400`; doğru parola `204`; `users`, `user_roles`, `refresh_tokens`, `user_vehicles` satırı kalmaz; kullanıcının önerisi varsa `vehicle_suggestions.user_id` `NULL`; eski erişim token'ı `401`; eski refresh `401`); yanlış mevcut parolayla 5 deneme sonra `429` |
    | `AdminUserIT` | T6 (engelle → giriş `403 ACCOUNT_BLOCKED`, eski erişim token'ıyla istek `403 ACCOUNT_BLOCKED`, refresh `401 REFRESH_TOKEN_INVALID`, çünkü engelleme tüm yenileme token'larını iptal eder); T11 (`USER` token'ıyla şu anki tüm `/api/admin/**` uçları `403`: öneri listesi/onay/ret, yakıt fiyatı güncelleme ve senkron, kullanıcı listesi/detay/engel/engel kaldırma/rol); T12 (`ADMIN` ile `PUT /api/admin/users/{id}/role` → `403`); T14 (`ADMIN` başka `ADMIN`'i veya `SUPER_ADMIN`'i engeller → `403`); T15 (tek `SUPER_ADMIN`: engelle, rol değiştir, kendi hesabını sil → `409 LAST_SUPER_ADMIN`); T16 (`USER` → `ADMIN` atandıktan sonraki ilk istekte `GET /api/admin/users` `200`; geri `USER` yapılınca `403`); liste: `q` ile arama, `status=blocked` filtresi, `size=101` → `400`, sıralama; engelleme ve rol atamanın tekrarı `200`; olmayan id `404`; kendini engelleme `403`; gövdede `SUPER_ADMIN` rolü `400` |
    | `OwnershipIT` | T13 (araçlar): kullanıcı A, B'nin aracını `PUT`, `DELETE`, `PATCH .../primary` ile değiştiremez → `404`; B'nin listesi A'nın aracını içermez |
    | `GuestAccessIT` | T18: tokensız `GET /api/vehicles/brands` `200`; tokensız `POST /api/calculate/route-cost` (servis mock'lu) `401` veya `403` dönmez; tokensız `GET /api/me/vehicles` ve `POST /api/me/vehicles` `401` |

14. **[AJAN] Test veritabanı ve doğrulama**: Bölüm 5'teki komutları sırayla çalıştır, gerçek çıktıyı rapora işle.
    14.1. DB parolasını kullanıcıdan iste; hiçbir dosyaya, loga veya rapora yazma. `TEST_JWT_SECRET` değerini yalnızca komut oturumunda geçici üret (en az 48 rastgele karakter).
    14.2. `yolhesaplayici_test` yoksa oluştur (`CREATE DATABASE`); varsa yeniden kullan. İşin sonunda **silme** (sonraki prompt'lar kullanır).
    14.3. Gerçek `yolhesaplayici` veritabanında başta ve sonda `SELECT COUNT(*) FROM users;` çalıştır; iki değer aynı olmalı (bu prompt gerçek veritabanına yazmaz).
    14.4. K5–K8 uygulamayı test veritabanına karşı çalıştırır; deneme için kullanılan `BOOTSTRAP_*` değerleri geçicidir, rapora yazılmaz.

15. **[İNSAN] Kendi ilk yönetici hesabını oluştur** (gerçek geliştirme veritabanında): IntelliJ → Run → Edit Configurations → `BackendApplication` → Environment variables satırının sonuna `;BOOTSTRAP_ADMIN_EMAIL=<e-postan>;BOOTSTRAP_ADMIN_PASSWORD=<güçlü parola>` ekle (en az 8 karakter, harf ve rakam; DB parolandan farklı). Uygulamayı çalıştır, konsolda `İlk SUPER_ADMIN hesabı oluşturuldu` satırını gör. Sonra iki değişkeni kutudan sil (hesap kalır, değişkenler artık yok sayılır). Bu parolayı ajana verme. Ajana "yaptım" de.

## 5. Kabul kriterleri

| K | Bağlı adım | Komut (`backend/` içinde) | Beklenen |
|---|---|---|---|
| K1 | 1–13 | `mvn -q -DskipTests package` | Hatasız biter, jar oluşur |
| K2 | 1, 6, 10, 12 | Hiçbir ortam değişkeni tanımlı değilken `mvn test` | Başarısız 0; hiçbir `*IT` sınıfı çalışmaz; yeni birim testi sayısı raporda |
| K3 | 12, 13 | Dört `TEST_*` değişkeni `yolhesaplayici_test`'i gösterirken `mvn verify -Pit` | `BUILD SUCCESS`; failsafe özeti başarısız 0; her IT sınıfının test sayısı ve T1–T21 eşleme tablosu raporda |
| K4 | 12 | Ortam değişkeni yokken `mvn verify` (profilsiz) | `BUILD SUCCESS`; failsafe çalışmaz |
| K5 | 10 | `yolhesaplayici_test` boşken (K3 sonrası `TRUNCATE users RESTART IDENTITY CASCADE`) `DB_*` test veritabanını gösterir, `BOOTSTRAP_ADMIN_EMAIL` ve `BOOTSTRAP_ADMIN_PASSWORD` geçerli geçici değerlerle `java -jar target/backend-1.0-SNAPSHOT.jar`; sonra bu bilgilerle `login` ve `GET /api/me` | Log `İlk SUPER_ADMIN hesabı oluşturuldu`; log e-postayı ve parolayı içermez; `user.role` = `SUPER_ADMIN`; `permissions` 18 kod |
| K6 | 10 | Uygulamayı aynı e-posta ve **farklı** parola değeriyle yeniden başlat; ilk parolayla ve ikinci parolayla `login` | Log `İlk yönetici adımı atlandı`; ilk parola `200`, ikinci `401` |
| K7 | 10 | `TRUNCATE` sonrası `BOOTSTRAP_*` tanımsız başlat | Uygulama başlar; `WARN` satırı `SUPER_ADMIN hesabı yok` |
| K8 | 10 | `TRUNCATE` sonrası `BOOTSTRAP_ADMIN_EMAIL` geçerli, `BOOTSTRAP_ADMIN_PASSWORD` kurala uymayan geçici bir değerle başlat | Uygulama başlamaz; çıktı `BOOTSTRAP_ADMIN_PASSWORD` adını içerir, değeri içermez |
| K9 | 9 | `grep -rn "@RequestMapping\|@PreAuthorize" src/main/java/com/yolhesaplayici/controller/MeController.java src/main/java/com/yolhesaplayici/controller/AdminUserController.java` | Her uç metodu `@PreAuthorize` taşır; `ROLE_ASSIGN` yalnızca rol ucunda |
| K10 | 14 | Gerçek `yolhesaplayici` veritabanında başta ve sonda `SELECT COUNT(*) FROM users;` | İki değer aynı |
| K11 | 3.3 | DB parolasının ve geçici `TEST_JWT_SECRET` ile `BOOTSTRAP_*` değerlerinin repoda araması (`git grep -c -F "<değer>"`, değer ekrana basılmadan) | Hiçbiri bulunmaz |

K3–K8 için yerel PostgreSQL yoksa "çalıştırılmadı" yaz. Adım 15'i ajan yapmaz; raporda "bekliyor" görünür.

## 6. Bitiş raporu

`docs/prompts/README.md` Bölüm 4 şablonuyla `docs/prompts/raporlar/P05_rapor.md`. Ek: yeni ve değişen dosya sayısı; `mvn test` ve `mvn verify -Pit` test sayıları; T1–T21 eşleme tablosu (senaryo → test sınıfı ve metodu → sonuç); `@MockBean` yapılan servisler; `authentication.md` Bölüm 8 ve `authorization.md` Bölüm 7'den bu prompt'ta karşılanmayan senaryolar ve hangi modüle kaldığı.

## Sürüm notları

- v1 (2026-12-21): ilk yazım.
- v2 (2026-12-21): Yönetim kuralı sırası netleştirildi: `ADMIN` aktörün yetki sınırı (`403`) son `SUPER_ADMIN` kontrolünden (`409`) önce gelir; T14 her zaman `403`, T15 (`SUPER_ADMIN`'in kendi son hesabı) `409` döner. Failsafe XML raporu kapalı tutulur (ortam değerlerini düz metin yazıyordu).
- v3 (2026-12-22): Metin düzenlemesi: Bölüm 1 yalnızca hedef durumu anlatacak şekilde yeniden yazıldı; kod ve kurallar değişmedi.
