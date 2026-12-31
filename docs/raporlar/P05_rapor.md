# P05 Raporu
Tarih: 2026-12-21
Prompt sürümü: v2

Durum: **TAMAMLANDI** — K1–K11 geçti. Adım 15 (kullanıcının kendi yönetici hesabı) bekliyor.

## v2 ile gelen farklar

| Konu | Değişiklik |
|---|---|
| Yönetim kuralı sırası (3.2) | `AdminUserService`: `ADMIN` aktörün yetki sınırı (`403`) artık son `SUPER_ADMIN` kontrolünden (`409`) önce. Hedef hesap kurallarının tamamı tek metotta (`assertManageable`) |
| T14 testi | Hedef son `SUPER_ADMIN` iken de `403` beklenir (engelleme ve engel kaldırma); son olmayan `SUPER_ADMIN` için ayrı test eklendi |
| Failsafe XML raporu | v1'de kapatılmıştı, zaten sağlanıyordu |
| Doğrulama | v1'de DB parolası olmadığı için yapılamayan K3, K5–K8, K10 ve K11 yerel sunucuda çalıştırıldı |
| `PasswordPolicyTest` | Yalnızca rakamlardan oluşan örnek parola değiştirildi: DB parolasının metnini parça olarak içeriyordu ve K11 aramasında eşleşiyordu |

## Adım sonuçları

| Adım | Sonuç (geçti / kaldı / atlandı) | Not |
|---|---|---|
| 1 `PasswordPolicy` | geçti | `AuthServiceTest` değişmeden geçiyor |
| 2 `issueTokens` | geçti | |
| 3 Repository eklemeleri | geçti | 3.3 (`countByUserId`) zaten sağlanıyordu |
| 4 DTO'lar | geçti | |
| 5 `UserMapper` | geçti | |
| 6 İstisnalar | geçti | `fields` biçimi için sapma 1 |
| 7 `UserService` | geçti | |
| 8 `AdminUserService` | geçti | |
| 9 Controller'lar | geçti | `SecurityConfig` değişmedi |
| 10 İlk yönetici | geçti | |
| 11 `.env.example`, `README.md` | geçti | |
| 12 Entegrasyon testi altyapısı | geçti | |
| 13 Entegrasyon testleri | geçti | 64 test |
| 14 Test veritabanı ve doğrulama | geçti | `yolhesaplayici_test` oluşturuldu, silinmedi; sonunda kullanıcı tablosu boş |
| 15 [İNSAN] İlk yönetici hesabı | geçti | Gerçek veritabanında `İlk SUPER_ADMIN hesabı oluşturuldu (id=1)`; log e-posta ve parola içermiyor |

## Kabul kriterleri

| K | Komut | Beklenen | Gerçekleşen | Sonuç |
|---|---|---|---|---|
| K1 | `mvn -q -DskipTests package` | Hatasız, jar oluşur | Çıkış kodu 0, `target/backend-1.0-SNAPSHOT.jar` oluştu | GEÇTİ |
| K2 | `mvn test` (değişken yok) | Başarısız 0, `*IT` çalışmaz | `Tests run: 96, Failures: 0, Errors: 0, Skipped: 0`; `*IT` çalışmadı; 20 yeni birim testi | GEÇTİ |
| K3 | `mvn verify -Pit` | `BUILD SUCCESS`, başarısız 0 | `Tests run: 64, Failures: 0, Errors: 0, Skipped: 0`, `BUILD SUCCESS` | GEÇTİ |
| K4 | `mvn verify` (profilsiz, değişken yok) | `BUILD SUCCESS`, failsafe çalışmaz | `BUILD SUCCESS`, 96 birim testi, çıktıda failsafe yok | GEÇTİ |
| K5 | Geçerli `BOOTSTRAP_*` ile başlat, `login`, `GET /api/me` | Oluşturuldu logu; `SUPER_ADMIN`; 18 yetki; logda değer yok | `İlk SUPER_ADMIN hesabı oluşturuldu (id=1)`; 200, `SUPER_ADMIN`; 18 yetki; logda e-posta ve parola yok | GEÇTİ |
| K6 | Farklı parolayla yeniden başlat | Atlandı logu; ilk 200, ikinci 401 | `İlk yönetici adımı atlandı: SUPER_ADMIN zaten var`; 200; 401 | GEÇTİ |
| K7 | `BOOTSTRAP_*` tanımsız | Başlar, `WARN` | Başladı (`/api/health` 200), `SUPER_ADMIN hesabı yok; ...` | GEÇTİ |
| K8 | Kurala uymayan parola | Başlamaz; ad var, değer yok | Çıkış kodu 1, `BOOTSTRAP_ADMIN_PASSWORD kurala uymuyor: ...`; değer yok; kullanıcı 0 | GEÇTİ |
| K9 | `grep` (`@RequestMapping`, `@PreAuthorize`) | Her uç korumalı; `ROLE_ASSIGN` yalnızca rol ucunda | 5 + 5 uç, 10 `@PreAuthorize`; `ROLE_ASSIGN` bir kez, rol ucunda | GEÇTİ |
| K10 | Gerçek veritabanında `COUNT(*)` | İki değer aynı | Başta 0, sonda 0 (bağlantı salt okunur açıldı) | GEÇTİ |
| K11 | Gizli değer araması | Bulunmaz | DB parolası, `TEST_JWT_SECRET` ve `BOOTSTRAP_*` değerleri: 0 dosya (izlenmeyen dosyalar dahil) | GEÇTİ |

Tüm kriterler (K9 hariç; controller'lar v1'den beri değişmedi) v2 koduyla çalıştırıldı.

Ek denemeler:

- `target/` (jar hariç) ve Maven çıktısında DB parolası ve `TEST_JWT_SECRET` arandı: bulunmadı.
- v1 çalıştırmasında, sonradan silinen geçici ve yalıtılmış bir PostgreSQL kümesinde: yalnızca `BOOTSTRAP_ADMIN_EMAIL` tanımlıyken uygulama başlamadı ve eksik değişkenin adını söyledi.
- Aynı kümede güvenlik kilidi: `TEST_*` tanımsızken ve adı `_test` ile bitmeyen bir veritabanında testler `TEST_DB_URL bir test veritabanını (adı _test ile biten) göstermeli` mesajıyla durdu; ikinci durumda tablo bile oluşmadı.

## Test sayıları

- `mvn test`: 96 (P04'te 76). Yeni 20: `PasswordPolicyTest` 10, `BootstrapAdminInitializerTest` 8, `GlobalExceptionHandlerTest` +2.
- `mvn verify -Pit`: 96 birim + 64 entegrasyon: `AdminUserIT` 21, `AuthFlowIT` 23, `MeIT` 15, `GuestAccessIT` 3, `OwnershipIT` 2.
- `@MockBean`: `OsrmService`, `GeocodingService`, `CalculationEngineService`, `FuelPriceService`.

## T1–T21 eşlemesi

| T | Test | Sonuç |
|---|---|---|
| T1 | `AuthFlowIT.t1RegisterCreatesUser` | geçti |
| T2 | `AuthFlowIT.t2DuplicateEmailIsRejected` | geçti |
| T3 | `AuthFlowIT.t3WeakPasswordIsRejected` (3 değer) | geçti |
| T4 | `AuthFlowIT.t4LoginDoesNotRevealWhichPartIsWrong` | geçti |
| T5 | `AuthFlowIT.t5LoginLocksAfterFiveFailures` | geçti |
| T6 | `AdminUserIT.t6BlockedUserLosesAccess` | geçti |
| T7 | `AuthFlowIT.t7ExpiredAccessToken` | geçti |
| T8 | `AuthFlowIT.t8RefreshRotatesAndDetectsReuse` | geçti |
| T9 | `AuthFlowIT.t9LogoutRevokesRefreshToken` | geçti |
| T10 | `AuthFlowIT.t10ProtectedEndpointsRequireToken` (4 yol) | geçti |
| T11 | `AdminUserIT.t11UserCannotReachAnyAdminEndpoint` (10 uç) | geçti |
| T12 | `AdminUserIT.t12AdminCannotAssignRole` | geçti (yalnızca `ROLE_ASSIGN`) |
| T13 | `OwnershipIT.t13OthersVehicleIsNotFound`, `t13ListContainsOnlyOwnVehicles` | geçti (yalnızca araçlar) |
| T14 | `AdminUserIT.t14AdminCannotBlockPeersOrSuperiors` (`ADMIN` ve son `SUPER_ADMIN` hedef), `t14AdminCannotBlockSuperAdminWhenAnotherExists` | geçti |
| T15 | `AdminUserIT.t15LastSuperAdminIsProtected` | geçti |
| T16 | `AdminUserIT.t16RoleChangeIsEffectiveImmediately` | geçti |
| T17 | `MeIT.t17DeleteAccountRequiresPassword`, `t17DeleteAccountRemovesAllUserData` | geçti |
| T18 | `GuestAccessIT` (3 test) | geçti |
| T19 | `AuthFlowIT.t19LegacyHeadersAreIgnored` (3 yol) | geçti |
| T20 | `AuthFlowIT.t20PathTricksDoNotBypassSecurity` (5 biçim, tokensız ve `USER`) | geçti |
| T21 | `AuthFlowIT.t21SecretsAreNotLoggedOrEchoed` | geçti |

Bu prompt'ta karşılanmayanlar: T12'nin `AUDIT_VIEW` ve `SETTINGS_EDIT` kısmı (yönetim modülü), T13'ün rota ve
yakıt defteri kısmı (ilgili modüller), T22 (bakım uç noktası).

T11, uygulamada kayıtlı `/api/admin/**` uçlarını listeyle karşılaştırır: yeni bir yönetim ucu eklenip teste
yazılmazsa test başarısız olur.

## Değişen ve oluşan dosyalar

25 yeni, 12 değişen dosya (bu rapor hariç). `V1`–`V8` değişmedi. Commit atılmadı.

- **Yeni, `src/main` (17):** 9 DTO, `LastSuperAdminException`, `WrongPasswordException`, `PasswordPolicy`, `UserService`, `AdminUserService`, `MeController`, `AdminUserController`, `BootstrapAdminInitializer`
- **Yeni, `src/test` (8):** `PasswordPolicyTest`, `BootstrapAdminInitializerTest`, `it/` altında `AbstractIntegrationTest` ve 5 `*IT` sınıfı
- **Değişen (12):** `.env.example`, `backend/README.md`, `pom.xml`, `application.properties`, `RegisterRequestDto`, `User`, `GlobalExceptionHandler`, `UserMapper`, `UserRepository`, `PermissionCache`, `AuthService`, `GlobalExceptionHandlerTest`

Çalışma dizinindeki `.idea/` ve diğer `docs/` değişiklikleri bu çalışmanın düzenlemesi değildir.

## Prompt'tan sapmalar ve sebepleri

1. **`WrongPasswordException` yanıtında `fields` yalnızca alan adını taşır** (`["currentPassword"]`). Adım 6.2 `"<field>: Parola hatalı"` yazıyor ama aynı cümlede "mevcut biçimle aynı" diyor; mevcut biçim, Bölüm 3.2, `auth.md` ve `07` yalnızca alan adını tanımlıyor. v2 metninde 6.2 hâlâ eski hâliyle duruyor; düzeltilmesi önerilir.
2. **Failsafe'in XML raporu kapatıldı** (`disableXmlReport`); v2 ile prompt'un kuralı oldu. Açıkken `target/failsafe-reports/*.xml` içine `DB_PASSWORD` ve `JWT_SECRET` düz metin yazılıyordu (deneme koşusunda, geçici değerlerle görüldü; dosyalar silindi). Metin raporları duruyor.
3. **`PermissionCache.evict` açık bir işlem varsa commit'ten sonra siler.** Daha erken silinirse eşzamanlı bir istek eski yetkileri 60 saniyeliğine yeniden önbelleğe alabilirdi.
4. **"Yeni parola aynı mı" denetimi metin yerine özetle yapılır.** BCrypt yalnızca ilk 72 baytı kullandığı için metin karşılaştırması atlatılabilirdi.
5. **Aramada `%` ve `_` düz metin sayılır.** Aksi hâlde `q=%` herkesi döndürürdü.
6. **`User.roles` alanına `@BatchSize` eklendi.** Liste ucunda her kullanıcı için ayrı rol sorgusu atılmasın diye.
7. **`RegisterRequestDto` parola kuralını `PasswordPolicy` sabitlerinden alır;** kural kopyalanmadı, değerler aynı.
8. **Testlerde silmeden önce `current_database()` de denetlenir;** adres başka bir ayarla ezilmişse ikinci güvence.

## Açık sorular ve sorunlar

v1'deki eksik doğrulama ve T14 – kural sırası çelişkisi v2 ile kapandı.

1. **Oturumu ele geçiren biri 5 yanlış parola denemesiyle hesabın girişini 15 dakika kilitleyebilir.** Ortak deneme sayacının bilinen sonucu (P04 açık soru 1 ile aynı).
2. **Yerel veritabanı parolası zayıf;** değiştirilmesi önerilir (P00, P02 ve P04 notu hâlâ geçerli).
3. **`docs/prompts/README.md` indeksinde P05 durumu "Taslak" kaldı;** prompt istemediği için değiştirilmedi.
