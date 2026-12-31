# P04 — Backend Kimlik Altyapısı ve Giriş (V7, V8, güvenlik, auth uçları)

| Alan | Değer |
|---|---|
| ID | P04 |
| Modül | Kimlik ve yetki (backend, 1/3) |
| Bağımlılık | P02, P02B |
| Girdi dokümanları | docs/modules/auth.md, docs/security/authentication.md, docs/security/authorization.md, docs/04-database-design.md (Bölüm 4.2, 4.4, 6, 7), docs/07-coding-standards.md |
| Hedef | Backend'e JWT tabanlı kimlik doğrulama ve yetki altyapısı eklenir: V7 ve V8 migration'ları, `register` / `login` / `refresh` / `logout` uçları, tüm mevcut uç noktalar yetkiyle korunur, eski filtreler ve `X-User-ID` kalkar, araç uçları `/api/me/vehicles` olur |

## 1. Amaç ve kapsam

Bu prompt kimlik doğrulama ve yetkilendirmenin çekirdeğini kurar: kullanıcı, rol ve yetki tabloları
(seed dahil), JWT erişim token'ı, dönen (rotation) yenileme token'ı, giriş denemesi sınırı, Spring Security
zinciri, metot düzeyinde yetki denetimi ve katalog, yakıt fiyatı, hesaplama ve araç uçlarının bu modelle
korunması.

**Bu prompt'ta yoktur** (P05'te): `GET/PUT /api/me`, parola değiştirme, ayarlar, hesap silme, kullanıcı
yönetimi uçları, ilk yönetici oluşturma (`BootstrapAdminInitializer`), `LastSuperAdminException`,
entegrasyon testleri T1–T22. Misafir istek sınırı (IP başına dakikada 30) hesaplama ve adres modülü prompt'unda eklenir.
`fuel_prices.updated_by` sütunu yakıt fiyatı modülünün migration'ındadır.

Bu prompt hedef durumu tarif eder. Hedefin bir parçası `backend/` içinde zaten varsa yeniden yazma;
kabul kriterini çalıştır, uyuyorsa "zaten sağlanıyordu" yaz, uymuyorsa yalnızca farkı düzelt.
`V1`–`V6` migration dosyalarına dokunulmaz.

## 2. Girdi dokümanları

1. `docs/modules/auth.md` (sınıf adları, uç noktalar, kurallar)
2. `docs/security/authentication.md` (token modeli, akışlar, doğrulama, hata kodları) ve `docs/security/authorization.md` (roller, matris, uç nokta yetki tablosu, hata kodları)
3. `docs/04-database-design.md` Bölüm 4.4 (tablolar), 4.2 (`user_vehicles`, `vehicle_suggestions`), 6, 7
4. `docs/07-coding-standards.md` ve `docs/prompts/README.md`

## 3. Kısıtlar

### 3.1 Sabit sürümler ve ayarlar

| Öğe | Değer |
|---|---|
| `spring-boot-starter-security` | Spring Boot 3.3.1'in yönettiği sürüm (sürüm yazılmaz) |
| `io.jsonwebtoken:jjwt-api` (compile), `jjwt-impl`, `jjwt-jackson` (runtime) | `0.12.6` |
| `spring-security-test` | scope `test`, yönetilen sürüm |
| JWT algoritması | HS256 |
| Erişim token'ı ömrü | 15 dakika (`jwt.access-ttl-minutes`) |
| Yenileme token'ı ömrü | 30 gün (`jwt.refresh-ttl-days`) |
| BCrypt maliyeti | 10 |
| Yetki önbelleği | Caffeine, `expireAfterWrite` 60 sn, en çok 10 000 kayıt |
| Giriş sınırı | Aynı e-posta için 5 başarısız deneme (IP'den bağımsız), ardından 15 dakika kilit |

### 3.2 YAPMA listesi

1. `JWT_SECRET` için varsayılan değer yazma; gerçek anahtar, parola veya token'ı hiçbir dosyaya, loga veya rapora yazma.
2. Token'a rol veya yetki yazma (yalnızca `sub`, `iat`, `exp`).
3. Kodda `if (rol == ...)` zinciri yazma; yetki kodu (`hasAuthority`) kullan.
4. Elle `startsWith` veya `getRequestURI()` karşılaştırması yazma; yol eşleştirmesi Spring Security `requestMatchers` ile yapılır.
5. Parola, parola özeti, token veya `Authorization` başlığını loga ya da hata yanıtına yazma.
6. `V1`–`V6` dosyalarını değiştirme; yeni dosya dışında migration yazma.
7. P05 kapsamındaki uçları (`/api/me` profil, parola, ayarlar, hesap silme, `/api/admin/users/**`) ekleme.
8. Testlerde Spring bağlamı yükleme (`@SpringBootTest`, `@WebMvcTest`, `@DataJpaTest`); testler ortam değişkeni ve veritabanı olmadan çalışmalıdır (P05'teki entegrasyon testleri ayrıdır).
9. Hata yanıtlarında istisna mesajının içindeki iç ayrıntıyı (SQL, sınıf adı) gösterme.

## 4. Adımlar

1. **[AJAN] `backend/pom.xml`**: Bölüm 3.1'deki üç bağımlılık grubunu ekle (`spring-boot-starter-security`, `jjwt-api` + `jjwt-impl` + `jjwt-jackson`, test kapsamında `spring-security-test`). Başka bağımlılık ekleme.

2. **[AJAN] `application.properties`**:
   2.1. Yeni bölüm "KİMLİK DOĞRULAMA": `jwt.secret=${JWT_SECRET}` (varsayılan yok), `jwt.access-ttl-minutes=15`, `jwt.refresh-ttl-days=30`.
   2.2. `server.forward-headers-strategy` **eklenmez**; istemcinin yazabildiği `X-Forwarded-For` başlığına güvenilmez, hiçbir güvenlik kararı istemci IP'sine dayanmaz.
   2.3. "ADMIN" bölümünü ve `admin.api-key=${ADMIN_API_KEY:}` satırını sil.
   2.4. `logging.level.org.hibernate.engine.jdbc.spi.SqlExceptionHelper=off` (veritabanı hata ayrıntısındaki e-posta gibi kişisel verinin loga yazılmaması için, Türkçe yorumla).

3. **[AJAN] Ortam değişkeni denetimi**: `config/RequiredEnvironmentCheck` zorunlu listesine `JWT_SECRET` ekle (liste artık `DB_URL`, `DB_USERNAME`, `DB_PASSWORD`, `JWT_SECRET`; hata mesajı biçimi aynı kalır). `RequiredEnvironmentCheckTest` dört değişkene göre güncellenir. Kök `.env.example` içine `JWT_SECRET=change_me_min_32_characters_long_random_value` ekle, `ADMIN_API_KEY` satırı varsa sil. `backend/README.md` ortam değişkenleri tablosuna `JWT_SECRET` (zorunlu, en az 32 bayt, ör. rastgele 48 karakter) ekle ve IntelliJ Run Configuration → Environment variables bölümünde nasıl ekleneceğini yaz.

4. **[AJAN] `db/migration/V7__create_auth_tables.sql`** (ilk satır `-- V7: Kimlik ve yetki tabloları`), `04` Bölüm 4.4'teki sütun, kısıt ve indekslerle birebir:
   4.1. Tablolar, bu sırayla: `users`, `roles`, `permissions`, `role_permissions`, `user_roles`, `refresh_tokens`. `users`: `uq_users_email_lower` = `UNIQUE (LOWER(email))`; `status`, `preferred_language`, `route_retention` için `CHECK` kısıtları. `refresh_tokens`: `idx_refresh_tokens_user_id`.
   4.2. **Roller (4)**: `GUEST` (Misafir), `USER` (Kullanıcı), `ADMIN` (Yönetici), `SUPER_ADMIN` (Sistem sahibi); `description` alanları Türkçe tek cümle.
   4.3. **Yetkiler (18)**, `description` Türkçe tek cümle: `CATALOG_READ`, `CALC_RUN`, `PROFILE_OWN_MANAGE`, `VEHICLE_OWN_MANAGE`, `ROUTE_OWN_MANAGE`, `FUEL_LOG_OWN_MANAGE`, `NOTIFICATION_OWN_READ`, `SUGGESTION_CREATE`, `FUEL_PRICE_UPDATE`, `CATALOG_MANAGE`, `SUGGESTION_REVIEW`, `TOLL_EDIT`, `USER_VIEW`, `USER_BLOCK`, `STATS_VIEW`, `ROLE_ASSIGN`, `AUDIT_VIEW`, `SETTINGS_EDIT`.
   4.4. **`role_permissions` seed'i** (`authorization.md` Bölüm 1.1 matrisi; toplam 43 satır, `INSERT ... SELECT` ile kod üzerinden eşle):
        - `GUEST`: `CATALOG_READ`, `CALC_RUN` (2)
        - `USER`: GUEST yetkileri + `PROFILE_OWN_MANAGE`, `VEHICLE_OWN_MANAGE`, `ROUTE_OWN_MANAGE`, `FUEL_LOG_OWN_MANAGE`, `NOTIFICATION_OWN_READ`, `SUGGESTION_CREATE` (8)
        - `ADMIN`: USER yetkileri + `FUEL_PRICE_UPDATE`, `CATALOG_MANAGE`, `SUGGESTION_REVIEW`, `TOLL_EDIT`, `USER_VIEW`, `USER_BLOCK`, `STATS_VIEW` (15)
        - `SUPER_ADMIN`: ADMIN yetkileri + `ROLE_ASSIGN`, `AUDIT_VIEW`, `SETTINGS_EDIT` (18)

5. **[AJAN] `db/migration/V8__user_vehicles_identity.sql`** (ilk satır `-- V8: Araç kayıtlarını hesap kimliğine bağla`), `04` Bölüm 7 "V8 notu" kararına göre:
   5.1. `DELETE FROM user_vehicles;` ve `DELETE FROM vehicle_suggestions;` (anonim kimlikli kayıtlar hesaba taşınmaz; Türkçe yorumla gerekçesini yaz).
   5.2. `user_vehicles`: `idx_user_vehicles_user_id` indeksini ve eski `user_id` sütununu sil; `user_id BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE` ekle; `idx_user_vehicles_user_id` yeniden oluştur; `is_primary` için `NULL` satırları `FALSE` yap, `SET DEFAULT FALSE`, `SET NOT NULL`; `uq_user_vehicles_primary` = `CREATE UNIQUE INDEX ... ON user_vehicles(user_id) WHERE is_primary`.
   5.3. `vehicle_suggestions`: eski `user_id` sütununu sil; `user_id BIGINT REFERENCES users(id) ON DELETE SET NULL` ekle.

6. **[AJAN] Entity ve repository'ler** (`entity/`, `repository/`):
   6.1. `User` (tablo `users`; `roles` alanı `@ManyToMany` + `@JoinTable(user_roles)`), `Role` (`permissions` alanı `@ManyToMany` + `@JoinTable(role_permissions)`), `Permission`, `RefreshToken` (`userId` `Long`). Alan adları sütunların `camelCase` karşılığıdır; `status` için `String` (`active`/`blocked`).
   6.2. `UserRepository` (`findByEmailIgnoreCase`, `existsByEmailIgnoreCase`), `RoleRepository` (`findByCode`), `PermissionRepository` (`findCodesByUserId(Long)`: kullanıcının rollerinin yetki kodlarının birleşimi, `@Query` ile), `RefreshTokenRepository` (`findByTokenHash` üstünde `@Lock(PESSIMISTIC_WRITE)`; kullanıcının iptal edilmemiş token'larını iptal eden `@Modifying` sorgu).
   6.3. `UserVehicle.userId` ve `VehicleSuggestion.userId` alanları `Long` olur (sütun `user_id`; ilişkisel `@ManyToOne` kurma); eski "anonim UUID" yorumları silinir. `UserVehicleRepository` metotlarının `userId` parametreleri `Long` olur.

7. **[AJAN] İstisnalar** (`exception/`), hepsi `RuntimeException`, Türkçe sabit mesajlı: `InvalidCredentialsException` ("E-posta veya parola hatalı"), `AccountBlockedException` ("Hesap erişime kapatılmış"), `EmailAlreadyExistsException` ("Bu e-posta ile zaten bir hesap var"), `RefreshTokenInvalidException` ("Yenileme token'ı geçersiz"), `TooManyRequestsException` ("Çok fazla deneme yapıldı, daha sonra tekrar dene"). `GlobalExceptionHandler`'a eşleşmeler:

   | İstisna | HTTP | `error` |
   |---|---|---|
   | `InvalidCredentialsException` | 401 | `INVALID_CREDENTIALS` |
   | `RefreshTokenInvalidException` | 401 | `REFRESH_TOKEN_INVALID` |
   | `AccountBlockedException` | 403 | `ACCOUNT_BLOCKED` |
   | `EmailAlreadyExistsException` | 409 | `EMAIL_ALREADY_EXISTS` |
   | `TooManyRequestsException` | 429 | `TOO_MANY_REQUESTS` |
   | `AccessDeniedException` (Spring Security; metot yetkisi reddi) | geçerli kimlik anonimse 401 `UNAUTHORIZED`, değilse 403 `FORBIDDEN` | |

   `AccessDeniedException` işleyicisi olmazsa `Exception` işleyicisi onu 500'e çevirir; bu yüzden zorunludur. Anonim olup olmadığı `SecurityContextHolder`'daki kimlikten (`AnonymousAuthenticationToken`) anlaşılır. `message` alanları Türkçe sabit metindir.

8. **[AJAN] DTO'lar** (`dto/`, `record`, Bean Validation ile `authentication.md` Bölüm 3 kuralları):
   `RegisterRequestDto(email, password, displayName)`, `LoginRequestDto(email, password)`, `RefreshRequestDto(refreshToken)`, `LogoutRequestDto(refreshToken)`, `UserSummaryDto(id, email, displayName, role)`, `AuthResponseDto(accessToken, refreshToken, user)`.
   Kurallar: `email` `@NotBlank`, `@Email`, `@Size(max=254)`; `password` `@Size(min=8, max=72)` ve en az bir harf + en az bir rakam (`@Pattern`); `displayName` `@Size(min=2, max=80)`; `refreshToken` `@NotBlank`. `LoginRequestDto.password` için biçim kuralı **uygulanmaz** (yalnızca `@NotBlank` ve `@Size(max=200)`): kurala uymayan yanlış parola 400 değil 401 `INVALID_CREDENTIALS` dönmeli ve deneme sayılmalıdır. `UserVehicleResponseDto` ve `VehicleSuggestionResponseDto`: `userId` alanı `UserVehicleResponseDto`'dan **kaldırılır**, `VehicleSuggestionResponseDto`'da `Long` olur.

9. **[AJAN] `mapper/UserMapper`** (MapStruct, `componentModel = "spring"`): `User` → `UserSummaryDto`; `role` alanı kullanıcının rolleri arasından en yüksek olanın kodudur (öncelik `SUPER_ADMIN` > `ADMIN` > `USER`; arayüzde `default` metot olarak yazılır, `expression` ile çağrılır).

10. **[AJAN] `security/` paketi**:
    10.1. `AuthenticatedUser` (`record`: `id`, `email`, `displayName`, `role`, `permissions` (`Set<String>`)).
    10.2. `JwtService`: yapıcı `JwtService(String secret, long accessTtlMinutes, Clock clock)`; secret 32 bayttan kısaysa `IllegalStateException`. `generateAccessToken(Long userId)` (`sub`=id metni, `iat`, `exp`), `parse(String token)` → kullanıcı id'si; süre dolmuşsa kendi `TokenExpiredAuthException`, imza/biçim hatasında `InvalidTokenAuthException` (ikisi de `AuthenticationException` alt sınıfı, `security` paketinde, `error` kodu taşır: `TOKEN_EXPIRED` / `UNAUTHORIZED`). Bean tanımı `SecurityConfig` içinde (`jwt.*` değerleri `@Value` ile, `Clock.systemUTC()`).
    10.3. `PermissionCache`: Caffeine; `UserAccess` (`record`: `id`, `email`, `displayName`, `blocked`, `role`, `permissions`) döndürür. `find(Long userId)` kullanıcı yoksa boş; `guestPermissions()` `GUEST` rolünün yetkilerini döndürür (ayrı, tek girişli önbellek); `evict(Long)`, `evictAll()`.
    10.4. `JwtAuthenticationFilter` (`OncePerRequestFilter`):
         - İstek yolu `/api/auth/**` ile başlıyorsa (`requestMatchers` ile, ham yol karşılaştırması yok) filtre hiçbir şey yapmadan zinciri sürdürür: süresi dolmuş erişim token'ı `refresh` veya `logout` çağrısını engellemez.
         - `Authorization` başlığı yoksa: `GUEST` yetkileriyle `AnonymousAuthenticationToken` (anahtar sabit, principal `"guest"`) `SecurityContext`'e konur.
         - Başlık var ama `Bearer ` ile başlamıyorsa veya token geçersizse: `RestAuthenticationEntryPoint` çağrılır (`UNAUTHORIZED` / süre dolmuşsa `TOKEN_EXPIRED`), zincir durur.
         - Token geçerli ama kullanıcı yoksa `UNAUTHORIZED`; kullanıcı `blocked` ise `403 ACCOUNT_BLOCKED` (standart hata JSON'u, doğrudan yanıta yazılır).
         - Geçerliyse `UsernamePasswordAuthenticationToken` (principal `AuthenticatedUser`, yetkiler `SimpleGrantedAuthority(kod)`) konur.
         - Önbellek veya veritabanı erişiminde beklenmeyen bir istisna olursa (ör. veritabanı kapalı) filtre iç ayrıntı vermeden standart JSON ile `500 INTERNAL_ERROR` (`Beklenmeyen bir hata oluştu`) yazar ve istisnayı yalnızca sunucu loguna yazar.
         - Token, `Authorization` başlığı ve parola hiçbir zaman loglanmaz.
    10.5. `RestAuthenticationEntryPoint` → 401, `RestAccessDeniedHandler` → 403; ikisi de `ApiErrorDto` JSON'u (`ObjectMapper` ile). Giriş noktası, `AuthenticationException` türünden gelen koda göre `TOKEN_EXPIRED` veya `UNAUTHORIZED` yazar. Eski `filter/FilterErrors` yerine bunlar kullanılır.
    10.6. `SecurityConfig` (`@Configuration`, `@EnableWebSecurity`, `@EnableMethodSecurity`):
         - `PasswordEncoder` bean'i: `BCryptPasswordEncoder(10)`.
         - Zincir: CSRF kapalı, oturum `STATELESS`, `cors` (adı `corsFilter` olan mevcut `CorsFilter` bean'i kullanılır; `CorsConfig` gerekirse bean adı için düzeltilir), `JwtAuthenticationFilter` `UsernamePasswordAuthenticationFilter`'dan önce, `exceptionHandling` içinde iki işleyici.
         - Kurallar (sırayla): `OPTIONS` tüm yollar `permitAll`; `POST /api/auth/register`, `/api/auth/login`, `/api/auth/refresh`, `/api/auth/logout` ve `GET /api/health` `permitAll`; `authorization.md` Bölüm 2.1'deki misafire açık uçlar için `hasAuthority('CATALOG_READ')` / `hasAuthority('CALC_RUN')` (aşağıdaki adım 13 eşlemesi); `/api/admin/**` için `authenticated()`; **`anyRequest().authenticated()`** (varsayılan ret).
         - Yetkinin asıl denetimi metot düzeyindedir (adım 13); URL kuralları ikinci katmandır.
    10.7. Eski `filter/` paketi (`AdminKeyFilter`, `UserIdFilter`, `FilterErrors`) ve `ADMIN_DISABLED` kod/mesajları silinir; projede `X-User-ID`, `X-Admin-Key`, `admin.api-key`, `userId` request attribute'u kalmaz.

11. **[AJAN] Servisler** (`service/`):
    11.1. `AuditService` (arayüz: `void record(String action, Long actorUserId, Long targetUserId)`) ve `NoOpAuditService` (`@Service`, hiçbir şey yazmaz). Yönetim modülü gerçek uygulamayla değiştirir ve imzayı genişletebilir. Olay adları `authorization.md` Bölüm 4'tendir (bu prompt `REGISTER`, `LOGIN`, `LOGIN_FAILED`, `LOGOUT`, `TOKEN_REUSE_DETECTED` kullanır; `LOGIN_FAILED` için `actorUserId` yalnızca kullanıcı biliniyorsa doludur, e-posta hiçbir yere yazılmaz).
    11.2. `LoginThrottleService`: Bölüm 3.1 sınırı. Yapıcı `LoginThrottleService(Ticker ticker)` (test için) ve `@Autowired` varsayılan yapıcı (`Ticker.systemTicker()`). Anahtar: `trim` edilmiş, küçük harfli e-posta (IP kullanılmaz). Yöntemler: `assertNotLocked(key)` (kilitliyse `TooManyRequestsException`), `recordFailure(key)`, `reset(key)`.
    11.3. `RefreshTokenService`: `issue(Long userId)` → düz token (`SecureRandom` 32 bayt, Base64 URL, dolgusuz) döndürür, **yalnızca SHA-256 özetini** (hex) `refresh_tokens.token_hash`'e yazar, `expires_at` = şimdi + 30 gün; `rotate(String rawToken)` → eski token'ı iptal eder, yenisini üretir; token yoksa, süresi dolmuşsa → `RefreshTokenInvalidException`; **iptal edilmiş token tekrar kullanılırsa** kullanıcının tüm yenileme token'ları iptal edilir ve `RefreshTokenInvalidException` fırlatılır; `revoke(String rawToken)` (yoksa sessizce çık); `revokeAll(Long userId)`.
    11.4. `AuthService`:
         - `register(RegisterRequestDto)` (`@Transactional`): e-posta `trim` + küçük harf; parola UTF-8 bayt uzunluğu 72'yi aşarsa `IllegalArgumentException` (→ 400 `INVALID_REQUEST`); mevcutsa `EmailAlreadyExistsException` (eşzamanlı kayıtta `DataIntegrityViolationException` da aynı istisnaya çevrilir); `displayName` kırpılır; `USER` rolü atanır; parola BCrypt ile özetlenir; token çifti üretilir; `REGISTER` kaydı. Yanıt `AuthResponseDto`.
         - `login(LoginRequestDto)`: önce `assertNotLocked`; kullanıcı yoksa da parola karşılaştırması sabit bir sahte BCrypt özetiyle yapılır (zamanlama farkını azaltmak için); yanlışsa `recordFailure` + `LOGIN_FAILED` + `InvalidCredentialsException` (iki durumda aynı); parola doğru ve kullanıcı `blocked` ise `AccountBlockedException`; başarıda `reset`, `last_login_at` güncelle, token çifti, `LOGIN`.
         - `refresh(RefreshRequestDto)`: `RefreshTokenService.rotate`; token'ın sahibi `blocked` ise tüm token'lar iptal edilir ve `AccountBlockedException`; yanıt yeni çift + kullanıcı özeti.
         - `logout(LogoutRequestDto)`: `revoke`; `LOGOUT` kaydı (kullanıcı biliniyorsa).

12. **[AJAN] `controller/AuthController`** (`/api/auth`): `POST /register` → `201`, `POST /login` → `200`, `POST /refresh` → `200`, `POST /logout` → `204`. Gövdeler `@Valid`. Metotların üstünde tek satırlık Javadoc (`/** POST /api/auth/login */`). Bu controller'da `@PreAuthorize` yoktur (dört uç herkese açık).

13. **[AJAN] Mevcut controller'ların taşınması** (yetki eşlemesi; her metoda `@PreAuthorize("hasAuthority('<KOD>')")`):

    | Controller ve yol | Yetki |
    |---|---|
    | `VehicleController`: `GET /api/vehicles/brands`, `/brands/{brandId}/models`, `/models/{modelId}/trims`, `/trims/{trimId}` | `CATALOG_READ` |
    | `VehicleController`: `POST /api/vehicles/suggestions` | `SUGGESTION_CREATE`; kullanıcı kimliği `@AuthenticationPrincipal AuthenticatedUser` ile alınır, `@RequestAttribute userId` kalkar |
    | `FuelController`: `GET /api/fuel/prices`, `/api/fuel/prices/{type}` | `CATALOG_READ` |
    | `GeocodingController`: `GET /api/geocode/search`, `/reverse`; `POST /api/geocode/resolve-shared-link` | `CALC_RUN` |
    | `CalculateController`: `POST /api/calculate/route-cost` | `CALC_RUN` |
    | `AdminController`: `GET /api/admin/suggestions`, `PUT .../{id}/approve`, `PUT .../{id}/reject` | `SUGGESTION_REVIEW` |
    | `AdminController`: `PUT /api/admin/fuel/prices`, `POST /api/admin/fuel/prices/sync` | `FUEL_PRICE_UPDATE` |
    | `UserVehicleController`: **yolu `/api/me/vehicles` olur**; `GET`, `POST`, `PUT /{vehicleId}`, `PATCH /{vehicleId}/primary`, `DELETE /{vehicleId}` | `VEHICLE_OWN_MANAGE` |

    `UserVehicleController` ve `UserVehicleService` kullanıcı kimliğini yoldan değil, `@AuthenticationPrincipal AuthenticatedUser` içindeki `id`'den alır (`Long`). Başkasının aracına erişim `404 RESOURCE_NOT_FOUND` döner (mevcut davranış korunur). Mevcut iş kuralları (5 araç sınırı, ilk araç ana araç, yakıt türü doğrulaması) olduğu gibi kalır; tek düzeltme: `setPrimary` çağrılan araç zaten ana araçsa hiçbir şey yapmadan o aracı döndürür (eski hâli veritabanında işareti kaldırıp geri yazmadığı için kullanıcıyı ana araçsız bırakıyordu).

    Tablodaki bir controller projede yoksa (README sabit kural 9): `UserVehicleController` ve `UserVehicleService` yukarıdaki kurallarla, `POST /api/vehicles/suggestions` ve `PUT /api/admin/fuel/prices` en küçük hâliyle oluşturulur (K8, K9 ve K16 bunları kullanır). Hesaplama, adres, öneri inceleme ve otomatik fiyat uçları P07, P09 ve P11'de gelir; `SecurityConfig` yol kuralları şimdiden yazılır.

14. **[AJAN] Testler** (`src/test/java/com/yolhesaplayici/`, Spring bağlamı yok, değişken ve veritabanı gerekmez):
    14.1. `security/JwtServiceTest`: geçerli token → doğru id; sabit `Clock` ile süresi dolmuş token → `TokenExpiredAuthException`; imzası bozulmuş ve rastgele metin → `InvalidTokenAuthException`; 31 baytlık secret → `IllegalStateException`.
    14.2. `service/LoginThrottleServiceTest` (`Ticker` ile): 4 hata sonrası kilit yok, 5. hata sonrası `assertNotLocked` istisna fırlatır; 15 dakika sonra kilit açılır; `reset` sayacı sıfırlar; farklı e-posta ayrı sayılır.
    14.3. `service/RefreshTokenServiceTest` (Mockito): `issue` yalnızca özeti saklar (düz token veritabanına giden nesnede yok); `rotate` eskiyi iptal edip yenisini döndürür; süresi dolmuş ve bilinmeyen token → `RefreshTokenInvalidException`; iptal edilmiş token'ın yeniden kullanımı `revokeAll` çağırır.
    14.4. `service/AuthServiceTest` (Mockito): kayıtta e-posta küçük harfe çevrilir, kayıtlı parola özeti düz parolaya eşit değildir ve BCrypt ile doğrulanır; var olan e-posta → `EmailAlreadyExistsException`; 73 baytlık parola (ör. çok baytlı karakterlerle) → `IllegalArgumentException`; giriş: yanlış parola ve olmayan e-posta aynı `InvalidCredentialsException`; engelli kullanıcı doğru parolayla → `AccountBlockedException`; başarılı girişte `last_login_at` güncellenir.
    14.5. `security/PreAuthorizeCoverageTest`: sınıf yolunu tarayarak `com.yolhesaplayici.controller` paketindeki her `@RestController` sınıfının `@RequestMapping`/`@GetMapping` vb. ile işaretli her metodunun `@PreAuthorize` taşıdığını doğrular; istisna listesi yalnızca `AuthController` ve `HealthController`'dır. (Yeni modüllerin yetkisiz uç eklemesini yakalar.)
    14.6. `security/JwtAuthenticationFilterTest` (`MockHttpServletRequest`/`Response`, Mockito): başlıksız istek → anonim kimlik ve `GUEST` yetkileri; geçerli token → `AuthenticatedUser` principal; süresi dolmuş token → 401 `TOKEN_EXPIRED`; `/api/auth/refresh` yoluna süresi dolmuş token'lı istek → filtre müdahale etmez; `blocked` kullanıcı → 403 `ACCOUNT_BLOCKED`; `PermissionCache` istisna fırlatırsa → 500 `INTERNAL_ERROR` ve yanıtta istisna mesajı yok.
    14.7. `service/UserVehicleServiceTest` (Mockito): `setPrimary` zaten ana olan araçta `clearPrimaryForUser` çağırmaz ve aracı olduğu gibi döndürür; başkasının aracı → `ResourceNotFoundException`.
    14.8. `exception/GlobalExceptionHandlerTest`'e eklemeler: Bölüm 4 adım 7 tablosundaki her yeni istisnanın durum ve `error` kodu; `AccessDeniedException` anonim kimlikle 401 `UNAUTHORIZED`, kimlik doğrulanmış kullanıcıyla 403 `FORBIDDEN` (`SecurityContextHolder` testte elle kurulur ve her testten sonra temizlenir).

15. **[AJAN] Doğrulama**: Bölüm 5'teki komutları sırayla çalıştır, gerçek çıktıyı rapora işle. `JWT_SECRET` değerini ajan yalnızca komut oturumunda geçici üretir (en az 48 rastgele karakter), dosyaya ve rapora yazmaz. K6–K11 için uygulama yerelde çalıştırılır; DB parolasını kullanıcıdan iste, hiçbir yere yazma.

16. **[İNSAN] IntelliJ Run Configuration**: IntelliJ'de uygulamayı IntelliJ'den açabilmek için Run Configuration → Environment variables'a `JWT_SECRET` ekle (`backend/README.md`'deki adımlar; değer en az 32 karakterli rastgele metin, repoya yazılmaz). Ajana "yaptım" de.

## 5. Kabul kriterleri

| K | Bağlı adım | Komut (`backend/` içinde) | Beklenen |
|---|---|---|---|
| K1 | 1–13 | `mvn -q -DskipTests package` | Hatasız biter, jar oluşur |
| K2 | 14 | Hiçbir ortam değişkeni tanımlı değilken `mvn test` | Tüm testler geçer, başarısız 0 (yeni test sayısı raporda) |
| K3 | 3 | `DB_*` ve `JWT_SECRET` tanımsızken `java -jar target/backend-1.0-SNAPSHOT.jar` | Başlamaz; mesaj dört adı da içerir |
| K4 | 2, 4, 5 | Dört değişken tanımlı, yerel PostgreSQL açıkken aynı komut | `Successfully validated 8 migrations`, `Started BackendApplication` |
| K5 | 4, 5 | `psql` ile `SELECT COUNT(*) FROM roles; SELECT COUNT(*) FROM permissions; SELECT COUNT(*) FROM role_permissions;` | `4`, `18`, `43` |
| K6 | 10, 13 | `POST /api/auth/register` geçerli gövdeyle, sonra aynı e-postanın farklı büyük/küçük harfiyle tekrar | `201` ve `accessToken`, `refreshToken`, `user.role` = `USER`; ikincisi `409` `EMAIL_ALREADY_EXISTS` |
| K7 | 10, 11 | `login` doğru parola / yanlış parola / olmayan e-posta | `200` / `401` `INVALID_CREDENTIALS` / aynı `401` |
| K8 | 10, 11 | `GET /api/vehicles/brands` tokensız; `GET /api/me/vehicles` tokensız; `GET /api/me/vehicles` `Authorization: Bearer <accessToken>` ile | `200`; `401` `UNAUTHORIZED`; `200` ve boş liste |
| K9 | 10, 13 | `PUT /api/admin/fuel/prices` USER token'ı ile; `POST /api/vehicles/suggestions` tokensız | `403` `FORBIDDEN`; `401` |
| K10 | 11 | `refresh` ile token yenile, **eski** refresh token'ı tekrar kullan, sonra yeni çifti kullan | İlk `refresh` `200` yeni çift; eskinin tekrarı `401` `REFRESH_TOKEN_INVALID`; ardından yeni refresh token da `401` (hepsi iptal) |
| K11 | 11, 12 | `logout` sonrası aynı refresh token ile `refresh`; `X-User-ID: 1` ve `X-Admin-Key: x` başlıklarıyla korumalı yol | `204` sonra `401` `REFRESH_TOKEN_INVALID`; başlıklar etkisiz, korumalı yol `401` |
| K12 | 10 | `grep -rn "X-User-ID\|X-Admin-Key\|admin.api-key\|ADMIN_DISABLED\|UserIdFilter\|AdminKeyFilter" backend/src/main` | Eşleşme yok |
| K13 | 1, 3 | `grep -rn "JWT_SECRET" backend/src/main/resources/application.properties` ve gerçek anahtar taraması (`grep -rnE "jwt\.secret=[^$]" backend/src`) | Yalnızca `${JWT_SECRET}` biçimi; sabit değer yok |
| K14 | 2, 11 | Aynı e-posta için `X-Forwarded-For: 1.1.1.1` … `X-Forwarded-For: 6.6.6.6` gibi her seferinde farklı sahte başlıkla 6 yanlış giriş | 6. istek `429` `TOO_MANY_REQUESTS` |
| K15 | 10 | `POST /api/auth/refresh` geçerli refresh token'la ve `Authorization: Bearer <süresi dolmuş veya bozuk token>` başlığıyla | `200` yeni çift |
| K16 | 13 | Zaten ana olan araca `PATCH /api/me/vehicles/{id}/primary` | `200`, `isPrimary` `true`; sonraki `GET` listesinde yine ana araç var |

K4–K11 için yerelde PostgreSQL ve değişkenler yoksa "çalıştırılmadı" yaz. Not: P02'deki "bilinmeyen yol → 404" denemesi artık tokensız `401` döner (varsayılan ret kuralı); 404 görmek için geçerli token gerekir.

## 6. Bitiş raporu

`docs/prompts/README.md` Bölüm 4 şablonuyla `docs/prompts/raporlar/P04_rapor.md`. Ek: yeni ve değişen dosya sayısı, `mvn test` test sayısı, `AnonymousAuthenticationToken` ile misafir yetkisinin (`hasAuthority`) çalışıp çalışmadığı (K8), eski kodda `userId` kullanan başka yer bulundu mu.

## Sürüm notları

- v1 (2026-12-21): ilk yazım.
- v2 (2026-12-21): P04 raporundan çıkan düzeltmeler. Giriş kilidi artık yalnızca e-postaya bağlı ve `forward-headers-strategy` kaldırıldı (sahte `X-Forwarded-For` ile kilit aşılabiliyordu). `/api/auth/**` yollarında JWT filtresi devre dışı (süresi dolmuş token `refresh`'i engelliyordu). Filtre içi beklenmeyen hata standart JSON döner. Giriş isteğinde parola biçim kuralı kaldırıldı. `setPrimary` ana araç kaybını düzeltildi. Hibernate SQL hata günlüğü kapatıldı. Filtre ve araç servisi testleri, K14–K16 eklendi.
- v3 (2026-12-22): Metin düzenlemesi: Bölüm 1 yalnızca hedef durumu anlatacak şekilde yeniden yazıldı; kod ve kurallar değişmedi.
- v4 (2026-12-22): Sıralı ilk kurulum için bağımlılığa P02B eklendi ve projede bulunmayan controller'ların hangi hâlde oluşturulacağı yazıldı; mevcut projede kod değişmez.
