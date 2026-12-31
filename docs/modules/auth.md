# Modül: Kimlik ve Yetki (`auth`)

Sürüm 1.0 — 19 Aralık 2026. Kapsadığı gereksinimler: FR-AUTH-01..08, FR-ROLE-01..07, NFR-01..03.
Ayrıntılı kurallar `security/authentication.md` ve `security/authorization.md` içindedir; bu doküman modülü tek yerde
toplar ve uygulamada kullanılacak dosya, sınıf ve uç nokta adlarını sabitler.

## 1. Amaç ve kapsam

Kayıt, giriş, oturum yenileme, çıkış, profil, parola değiştirme, hesap silme, rol ve yetki
denetimi, kullanıcı engelleme ve ilk yönetici oluşturma. Parola sıfırlama e-postası ilk sürümde
yoktur. Diğer tüm modüller kimliği ve yetkiyi bu modülden alır; bu modül sıralamada ilk gelir.

## 2. Veri modelleri

**Backend** (`com.yolhesaplayici`):

| Katman | Sınıf |
|---|---|
| `entity` | `User`, `Role`, `Permission`, `RefreshToken` |
| `repository` | `UserRepository`, `RoleRepository`, `PermissionRepository`, `RefreshTokenRepository` |
| `dto` | `RegisterRequestDto`, `LoginRequestDto`, `RefreshRequestDto`, `LogoutRequestDto`, `AuthResponseDto`, `UserSummaryDto`, `MeResponseDto`, `UpdateProfileRequestDto`, `ChangePasswordRequestDto`, `DeleteAccountRequestDto`, `UpdateSettingsRequestDto`, `AdminUserSummaryDto`, `AdminUserDetailDto`, `AssignRoleRequestDto`, `PageResponseDto` |
| `mapper` | `UserMapper` (MapStruct) |
| `security` (yeni paket) | `SecurityConfig`, `JwtService`, `JwtAuthenticationFilter`, `AuthenticatedUser`, `PermissionCache`, `RestAuthenticationEntryPoint`, `RestAccessDeniedHandler` |
| `service` | `AuthService`, `RefreshTokenService`, `UserService`, `LoginThrottleService`, `AdminUserService`, `PasswordPolicy` |
| `controller` | `AuthController`, `MeController`, `AdminUserController` |
| `config` | `BootstrapAdminInitializer` |
| `exception` | `InvalidCredentialsException`, `AccountBlockedException`, `EmailAlreadyExistsException`, `LastSuperAdminException`, `RefreshTokenInvalidException`, `TooManyRequestsException`, `WrongPasswordException` |

`GlobalExceptionHandler` bu istisnaları `security/authentication.md` ve `security/authorization.md` Bölüm 5'teki HTTP kodu ve `error` koduyla eşler.
`MeResponseDto`: `id`, `email`, `displayName`, `preferredLanguage`, `routeRetention`, `role`
(en yüksek rol kodu), `permissions` (kod listesi).

**Mobil** (`lib/features/auth/`, her model kendi dosyasında):

| Klasör | Dosya |
|---|---|
| `models/` | `auth_tokens.dart`, `user_profile.dart` |
| `services/` | `auth_api.dart`, `token_storage.dart` |
| `providers/` | `auth_controller.dart`, `permission_provider.dart` |
| `screens/` | `login_screen.dart`, `register_screen.dart`, `guest_account_screen.dart`, `profile_screen.dart`, `change_password_screen.dart`, `delete_account_screen.dart` |
| `widgets/` | `login_required_sheet.dart` |
| `lib/core/network/` | `auth_interceptor.dart` (Dio) |
| `lib/core/navigation/` | `home_shell.dart` (yetkiye göre sekmeler) |
| `lib/core/providers/` | `locale_provider.dart` |
| `lib/features/settings/screens/` | `settings_screen.dart` (S19) |

## 3. Veritabanı tabloları

`users`, `roles`, `permissions`, `role_permissions`, `user_roles`, `refresh_tokens`
(`04-database-design.md` Bölüm 4.4). Migration **V7**. V7 aynı zamanda şunları seed eder:
4 rol, 18 yetki ve `security/authorization.md` Bölüm 1.1'deki rol–yetki matrisinin tamamı. `audit_logs` tablosu
yönetim modülüne aittir (V15). Bu modül olayları `AuditService` arayüzü üzerinden bildirir; yönetim
modülü gelene kadar arayüzün uygulaması hiçbir şey yazmaz (no-op), V15 ile gerçek kayıt eklenir.

## 4. Ekranlar

| Ekran | Dosya | Davranış |
|---|---|---|
| S01 Açılış | `splash_screen.dart` (`lib/core`) | Depodaki yenileme token'ı varsa sessiz `refresh`; başarılıysa S04, değilse S02. Token yoksa ve misafir modu hatırlanmışsa S04 |
| S02 Giriş | `login_screen.dart` | E-posta + parola; "Misafir olarak devam et" → S04; kayıt bağlantısı → S03 |
| S03 Kayıt | `register_screen.dart` | E-posta, parola, görünen ad; parola kuralı ipucu görünür |
| S17 Profil | `profile_screen.dart` | Görünen ad düzenleme, e-posta ve rol gösterimi, çıkış |
| S18 Parola değiştir | `change_password_screen.dart` | Mevcut + yeni parola |
| S21 Hesabı sil | `delete_account_screen.dart` | Etkiyi açıklar, parola ister, onay düğmesi |

Durumlar: form ekranlarında alan doğrulaması, gönderimde düğme devre dışı + ilerleme göstergesi,
sunucu hatası `05-ui-ux-guidelines.md` hata metni tablosuna göre. Ağ hatasında "Tekrar dene".
Sunucu uyuyorsa ilk istekte "Sunucu uyanıyor…" bandı (NFR-05). Gezinme ve rol bazlı menü: `05` Bölüm 3.

## 5. Kullanıcı işlemleri ve iş kuralları

1. Kayıt: e-posta küçük harfe çevrilir, `USER` rolü atanır, kullanıcı ve rol kaydı tek işlemde oluşur. Bildirim tercihi kayıtta oluşturulmaz; satır yoksa varsayılan geçerlidir (`notification.md`).
2. Giriş: yanlış e-posta ve yanlış parola aynı hatayı verir; 5 başarısız denemede 15 dakika kilit.
3. Oturum: erişim token'ı 15 dk, yenileme token'ı 30 gün, yenilemede rotation ve yeniden kullanım tespiti (`security/authentication.md` Bölüm 1).
4. Çıkış: yenileme token'ı iptal edilir; ağ hatasında bile yerel token'lar silinir.
5. Profil: görünen ad değiştirilebilir; e-posta değiştirilemez (ilk sürüm).
6. Parola değiştirme: mevcut parola istenir; başarıda tüm yenileme token'ları iptal edilir ve işlemi yapan cihaza yeni token çifti verilir. Yanlış mevcut parola `400 INVALID_REQUEST` (`fields`: `currentPassword`) döner ve giriş deneme sayacına işlenir.
7. Hesap silme: parola istenir (yanlışsa `400 INVALID_REQUEST`, `fields`: `password`); kullanıcı ve bağlı veriler silinir (`04` Bölüm 6); son `SUPER_ADMIN` silinemez.
8. Ayarlar: `preferredLanguage` ve `routeRetention` `PUT /api/me/settings` ile güncellenir.
9. Yönetim: `ADMIN`/`SUPER_ADMIN` engelleyebilir, `SUPER_ADMIN` rol atar; engelleme ve rol kuralları `security/authorization.md` Bölüm 1.3.
10. İlk `SUPER_ADMIN`: `BootstrapAdminInitializer`, `SUPER_ADMIN` yoksa `BOOTSTRAP_ADMIN_EMAIL` / `BOOTSTRAP_ADMIN_PASSWORD` ile hesabı oluşturur (`security/authorization.md` Bölüm 1.4).

## 6. API detayları

| Metot ve yol | İstek | Yanıt |
|---|---|---|
| `POST /api/auth/register` | `{email, password, displayName}` | 201 `{accessToken, refreshToken, user}` |
| `POST /api/auth/login` | `{email, password}` | 200 `{accessToken, refreshToken, user}` |
| `POST /api/auth/refresh` | `{refreshToken}` | 200 `{accessToken, refreshToken, user}` |
| `POST /api/auth/logout` | `{refreshToken}` | 204 |
| `GET /api/me` | — | 200 `MeResponseDto` |
| `PUT /api/me` | `{displayName}` | 200 `MeResponseDto` |
| `PUT /api/me/password` | `{currentPassword, newPassword}` | 200 `{accessToken, refreshToken, user}` (diğer oturumlar kapanır) |
| `PUT /api/me/settings` | `{preferredLanguage?, routeRetention?}` | 200 `MeResponseDto` |
| `DELETE /api/me` | `{password}` | 204 |
| `GET /api/admin/users` | sorgu: `q`, `status`, `page`, `size` | 200 sayfalı `AdminUserSummaryDto` |
| `GET /api/admin/users/{id}` | — | 200 `AdminUserDetailDto` |
| `PUT /api/admin/users/{id}/block`, `/unblock` | — | 200 `AdminUserDetailDto` |
| `PUT /api/admin/users/{id}/role` | `{role}` (`USER` \| `ADMIN`) | 200 `AdminUserDetailDto` |

Sayfalı yanıt: `PageResponseDto` `{content, page, size, totalElements, totalPages}`; `size` en çok 100, varsayılan 20.
`AuthResponseDto.user`: `UserSummaryDto` (`id`, `email`, `displayName`, `role`). Başlık: `Authorization: Bearer <accessToken>`.
JSON alanları `camelCase`, hata biçimi `{error, message, timestamp}`.

## 7. Authentication ve Authorization

Bu modül kimlik doğrulamanın kendisidir. Uç nokta–yetki tablosunun tamamı `security/authorization.md` Bölüm 2'dedir; bu modüldeki uç noktalar:

- Herkese açık: `register`, `login`, `refresh`, `logout` (yalnızca gövdedeki yenileme token'ını iptal eder).
- `Bearer` + `PROFILE_OWN_MANAGE`: `/api/me/**`.
- `USER_VIEW`: kullanıcı liste ve detay. `USER_BLOCK`: engelle/engeli kaldır. `ROLE_ASSIGN`: rol atama.

Her yönetim yolu metot düzeyinde `@PreAuthorize("hasAuthority('...')")` ile korunur. `AdminKeyFilter`,
`UserIdFilter`, `ADMIN_DISABLED` ve `admin.api-key` kaldırılır. Varsayılan ret kuralı geçerlidir
(`security/authorization.md` Bölüm 3).

## 8. Hata yönetimi ve doğrulama

Doğrulama: `email` geçerli biçim ≤254, `password` 8–72 karakter + harf + rakam, `displayName` 2–80
(`security/authentication.md` Bölüm 3). Bean Validation ile DTO üzerinde; ihlal `400 INVALID_REQUEST`. Hata kodları ve
HTTP eşleşmeleri `security/authentication.md` ve `security/authorization.md` Bölüm 5. Mobil `error` koduna göre Türkçe metin gösterir.
`TOKEN_EXPIRED` kullanıcıya gösterilmez, interceptor tek seferlik yenileme dener.

## 9. Diğer modüllerle ilişkiler

| Modül | İlişki |
|---|---|
| Araç (`vehicle`) | `user_vehicles.user_id` artık `users.id`; `/api/me/vehicles/**` kimliği token'dan alır |
| Rota, yakıt defteri, bildirim | Aynı: kaynak sahibi token'daki kullanıcıdır, başkasının kaydı 404 |
| Hesaplama | `CALC_RUN` misafire açık; sonuç yalnızca `USER` ve üstünde kaydedilebilir |
| Yönetim (`admin`) | `audit_logs` ve `AuditService`; ayarlar ekranı ve istatistik |
| Bildirim | Hesap silinince bildirimler ve tercih silinir |
| Mobil çekirdek | `auth_interceptor`, `token_storage`, `permission_provider` tüm modüllerce kullanılır |

Mevcut koddan geçiş: `UserIdentityService`, `X-User-ID` interceptor'ı ve `users/{userId}/vehicles`
yolları kaldırılır; V8 anonim araç satırlarını siler (`04` Bölüm 7).

## 10. Beklenen test senaryoları

Backend entegrasyon testleri T1–T22 (`security/authentication.md` Bölüm 8, `security/authorization.md` Bölüm 7): kayıt/giriş/yenileme/çıkış, kilit, engelleme,
rol sınırları, sahiplik (404), son `SUPER_ADMIN`, hesap silme, eski başlıkların etkisizliği,
yol atlatma denemeleri (T20), log sızıntısı. Birim testleri: `JwtService` (süre, imza), `LoginThrottleService`,
parola doğrulama, `RefreshTokenService` rotation ve yeniden kullanım.
Mobil: giriş ve kayıt formu doğrulaması, hata durumu, misafir kısıtlı eylem yönlendirmesi,
yetkiye göre menü, `auth_interceptor` tek seferlik yenileme (birim testi).

## 11. Kodlama standartları ve mimari kurallar

`07-coding-standards.md` geçerlidir. Bu modüle özgü sabit kararlar:

1. Yeni bağımlılıklar: backend `spring-boot-starter-security`, `spring-boot-starter-validation`, `io.jsonwebtoken:jjwt-api/impl/jackson` 0.12.x (sürüm prompt'ta sabitlenir), test için `spring-security-test`. Mobil `flutter_secure_storage`.
2. JWT: HS256, `JWT_SECRET` ≥ 32 bayt; tanımsızsa uygulama başlamaz.
3. BCrypt maliyeti 10. Yenileme token'ı `SecureRandom` ile 32 bayt, Base64 URL; yalnızca SHA-256 özeti saklanır.
4. Yetki önbelleği: Caffeine, 60 sn, rol/engelleme/silme olaylarında anında temizlenir.
5. Loglarda parola, token, `Authorization` başlığı yer almaz.
6. Migration yalnızca yeni dosya (V7, V8); V1–V6 değiştirilmez.
7. Mobilde token'lar yalnızca `flutter_secure_storage`'da; `SharedPreferences`'a yazılmaz.
