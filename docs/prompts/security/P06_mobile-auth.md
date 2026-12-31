# P06 — Mobil Kimlik (giriş, kayıt, profil, ayarlar, yetkiye göre gezinme)

| Alan | Değer |
|---|---|
| ID | P06 |
| Modül | Kimlik ve yetki (mobil, 3/3) |
| Bağımlılık | P03, P05 |
| Girdi dokümanları | docs/modules/auth.md, docs/security/authentication.md (Bölüm 1, 2, 3, 5, 6), docs/security/authorization.md (Bölüm 5, 6), docs/05-ui-ux-guidelines.md (Bölüm 2, 3, 4, 6, 7), docs/07-coding-standards.md |
| Hedef | Mobil uygulama P05'teki kimlik uçlarına bağlanır: token saklama, otomatik oturum yenileme, açılış, giriş, kayıt, misafir modu, profil, parola değiştirme, hesap silme, ayarlar; alt gezinme sekmeleri kullanıcının yetkisine göre oluşur; eski anonim kimlik (`X-User-ID`) kaldırılır ve araç istekleri `/api/me/vehicles` yoluna taşınır |

## 1. Amaç ve kapsam

Bu prompt mobil uygulamayı P04 ve P05'teki kimlik modeline bağlar: her korumalı istek
`Authorization: Bearer <token>` ile gönderilir ve kullanıcı kimliği yalnızca token'dan gelir. Kapsam:

1. **Oturum altyapısı:** token'ların güvenli saklanması, her isteğe token eklenmesi, süresi dolan token'ın
   kullanıcıya hissettirmeden tek seferde yenilenmesi, oturum bitince giriş ekranına dönüş.
2. **Ekranlar:** S01 Açılış, S02 Giriş, S03 Kayıt, misafir Hesap sekmesi, S17 Profil, S18 Parola değiştir,
   S19 Ayarlar (tema, dil, rota saklama süresi, hesabı sil girişi), S21 Hesabı sil.
3. **Gezinme:** alt gezinme (geniş ekranda yan ray) ve sekmelerin kullanıcının yetki listesine göre
   oluşması (FR-ROLE-04).
4. **Kimlik geçişi:** anonim cihaz kimliği (`UserIdentityService`, `X-User-ID`, `uuid` paketi) varsa kaldırılır; araç istekleri `/api/me/vehicles`
   olur; misafir araç seçebilir ama kaydedemez.

**Bu prompt'ta yoktur:** Rotalar (S12) ve Defter (S14) sekmeleri (ilgili modül prompt'ları ekler), Yönetim
paneli (S22) ve yönetim ekranları (yönetim modülü), bildirim tercihi, gizlilik politikası (S20), hakkında,
backend değişikliği. Araç seçim akışının yeniden tasarımı araç modülündedir; burada yalnızca kimlik
geçişi için gereken en küçük değişiklik yapılır.

Bu prompt hedef durumu tarif eder. Hedefin bir parçası `mobile_app/` içinde zaten varsa yeniden yazma;
kabul kriterini çalıştır, uyuyorsa "zaten sağlanıyordu" yaz, uymuyorsa yalnızca farkı düzelt.

## 2. Girdi dokümanları

1. `docs/modules/auth.md` (Bölüm 2 mobil dosya adları, Bölüm 4 ekranlar, Bölüm 6 API)
2. `docs/security/authentication.md` (Bölüm 1 token modeli, 2 akışlar, 3 doğrulama, 5 hata kodları, 6 mobil kuralları) ve `docs/security/authorization.md` (Bölüm 5 hata kodları, 6 yetkiye göre gösterim)
3. `docs/05-ui-ux-guidelines.md` (Bölüm 2 ekran listesi, 3 gezinme, 4 ekran durumları, 6 hata metinleri, 7 görsel dil, duyarlı yerleşim)
4. `docs/07-coding-standards.md` ve `docs/prompts/README.md`
5. P03'ün ürettiği mobil iskelet: `core/theme`, `core/widgets`, `core/network/api_exception.dart`, `api_error_text.dart`, `theme_mode_provider.dart`, `l10n/`

## 3. Kısıtlar

### 3.1 Sabit sürümler ve ayarlar

| Öğe | Değer |
|---|---|
| Yeni paket | Yok. `flutter_secure_storage`, `dio`, `flutter_riverpod`, `shared_preferences` zaten var; `uuid` kaldırılır |
| Güvenli depo anahtarları | `access_token`, `refresh_token` (yalnızca `flutter_secure_storage`) |
| `shared_preferences` anahtarları | `theme_mode` (P03), `app_locale` (`system` \| `tr` \| `en`), `guest_mode` (`true` ise açılışta giriş ekranı atlanır) |
| Açılış isteği zaman aşımı | 60 sn (sunucu uykudan uyanabilir); 5 sn'yi geçerse "Sunucu uyanıyor…" metni |
| Diğer istekler | P03'teki zaman aşımları değişmez |
| Parola kuralı (istemci) | 8–72 karakter, en az bir harf ve bir rakam (`authentication.md` Bölüm 3); görünen ad kırpılmış 2–80 |
| Rol gösterimi | `USER` → Kullanıcı / User, `ADMIN` → Yönetici / Admin, `SUPER_ADMIN` → Sistem sahibi / Owner |

### 3.2 Kararlar

| Konu | Karar |
|---|---|
| Token eklenmeyen yollar | `/api/auth/` ile başlayan istekler (`register`, `login`, `refresh`, `logout`). Süresi dolmuş token bu isteklere eklenirse yenileme bozulur |
| Yenileme tetikleyicisi | Yalnızca `401` ve `error` = `TOKEN_EXPIRED`. Yenileme tek seferliktir: eşzamanlı istekler aynı yenilemeyi bekler, her istek en çok bir kez yinelenir |
| Yenileme isteği | Interceptor'sız ayrı bir `Dio` örneğiyle yapılır (sonsuz döngü olmasın) |
| Oturumun düşmesi | Yenileme `401` (`REFRESH_TOKEN_INVALID` dahil) veya `403 ACCOUNT_BLOCKED` dönerse; ya da token gönderilmiş bir istek `TOKEN_EXPIRED` dışında `401` veya `403 ACCOUNT_BLOCKED` alırsa: token'lar silinir, oturum durumu "çıkış yapıldı" olur, giriş ekranı nedeniyle (oturum sona erdi / hesap engelli) gösterilir |
| Ağ hatası | Yenileme sırasında ağ hatası oturumu düşürmez; token'lar korunur, istek hatası ekrana iletilir |
| Misafir modu hatırlama | "Misafir olarak devam et" seçilince `guest_mode=true`; sonraki açılışlarda token yoksa doğrudan ana ekran açılır. Giriş, kayıt veya çıkışta `guest_mode` silinir |
| Kullanıcı bilgisi | `GET /api/me` yanıtı (`MeResponseDto`) bellekte tutulur; menü ve ekranlar `permissions` listesine bakar, rol adına bakmaz. Rol adı yalnızca profilde gösterim içindir |
| Misafirin araç seçimi | Misafir katalogdan araç seçer, seçim yalnızca bellekte tutulur (sunucuya kaydedilmez) ve hesaplamada kullanılır. Kayıt gerektiren eylem (araç kaydetme, Araçlarım) "Giriş yap veya kayıt ol" alt sayfası açar |
| Giriş ekranının iki kullanımı | Açılıştan (kök) gelindiyse başarıda ana ekrana geçilir ve geri yığını temizlenir; bir ekrandan açıldıysa (`push`) başarıda `true` ile kapanır ve kullanıcı kaldığı yere döner |
| Dil | Ayarlardaki seçim cihazda saklanır ve uygulamaya uygulanır; giriş yapılmışsa `tr`/`en` seçimi `PUT /api/me/settings` ile sunucuya da yazılır (`system` seçiminde sunucuya istek gitmez) |

### 3.3 YAPMA listesi

1. Token'ı `shared_preferences`'a, loga, `print`/`debugPrint`'e veya hata metnine yazma.
2. Rol adına göre menü veya ekran kararı verme (`role == 'ADMIN'` yok); `hasPermission('<KOD>')` kullan.
3. Backend `message` metnini kullanıcıya gösterme; hata kodunu `apiErrorText` ile çevir (`05` Bölüm 6).
4. Ekranlarda sabit renk kodu veya `Colors.*` kullanma (`Colors.transparent` hariç); tema renkleri `Theme.of(context)` ve `AppColors` üzerinden.
5. Ekranlarda sabit Türkçe veya İngilizce metin yazma; tüm metinler `app_tr.arb` / `app_en.arb` anahtarı.
6. Yeni paket ekleme; `go_router` gibi yönlendirme paketi kullanma (`Navigator` kalır).
7. Henüz olmayan ekranlar için yer tutucu sekme veya "Yakında" ekranı ekleme.
8. Backend'de değişiklik yapma.
9. Test için gerçek ağa veya gerçek `flutter_secure_storage`'a bağlanma; testlerde sahte depo ve sahte HTTP adaptörü kullan.

## 4. Adımlar

1. **[AJAN] Eski anonim kimliğin kaldırılması**: `lib/core/services/user_identity_service.dart` silinir; `main.dart`'taki `UserIdentityService.init()` çağrısı ve `api_client.dart`'taki `X-User-ID` interceptor'ı kaldırılır; `pubspec.yaml`'dan `uuid` çıkarılır (başka kullanımı yoksa; `grep` ile doğrula). Uygulama derlenebilir kalır.

2. **[AJAN] Modeller** (`lib/features/auth/models/`, her model kendi dosyasında, `fromJson`):
   - `auth_tokens.dart`: `AuthTokens(accessToken, refreshToken)`.
   - `user_profile.dart`: `UserProfile(id, email, displayName, preferredLanguage, routeRetention, role, permissions)`; `permissions` bir `Set<String>`; `bool hasPermission(String code)`.

3. **[AJAN] Token deposu** (`lib/features/auth/services/token_storage.dart`): soyut `TokenStorage` (`read()`, `save(AuthTokens)`, `clear()`) ve `flutter_secure_storage` ile çalışan `SecureTokenStorage`. Testler için `InMemoryTokenStorage` test klasöründe yazılır. Provider: `tokenStorageProvider`.

4. **[AJAN] Kimlik API'si** (`lib/features/auth/services/auth_api.dart`): `register`, `login`, `refresh`, `logout`, `getMe`, `updateProfile(displayName)`, `changePassword(current, newPassword)` → `AuthTokens` (yanıt yeni çift içerir), `updateSettings({preferredLanguage, routeRetention})`, `deleteAccount(password)` (gövdeli `DELETE`). Uç noktalar `auth.md` Bölüm 6 ile birebir. Hatalar `ApiException.from` ile dönüştürülür.

5. **[AJAN] Kimlik interceptor'ı** (`lib/core/network/auth_interceptor.dart`), Bölüm 3.2'deki kurallarla:
   5.1. `onRequest`: yol `/api/auth/` ile başlamıyorsa ve depoda erişim token'ı varsa `Authorization: Bearer <token>` ekler.
   5.2. `onError`: `401 TOKEN_EXPIRED` → tek seferlik yenileme (`Completer` ile; aynı anda gelen diğer istekler bu yenilemeyi bekler). Başarıda yeni çift depoya yazılır ve istek yeni token'la **bir kez** yinelenir (`extra['retried'] = true`). Yinelenen istek yine `401` alırsa oturum düşer.
   5.3. Oturumu düşürme işi bir geri çağırma (`onSessionEnded(reason)`) ile kimlik denetleyicisine bildirilir; interceptor ekran açmaz.
   5.4. `ApiClient` Riverpod üzerinden sağlanır (`dioProvider`); depolar (`VehicleRepository` vb.) `Dio`'yu bu provider'dan alır. `ApiClient.instance` statik erişimi kaldırılır veya provider'a yönlendirilir; uygulamada tek `Dio` örneği kalır.

6. **[AJAN] Kimlik denetleyicisi** (`lib/features/auth/providers/auth_controller.dart`, `Notifier`/`AsyncNotifier`):
   6.1. Durumlar (sealed class `AuthState`): `AuthUnknown` (açılış), `AuthGuest`, `AuthSignedIn(UserProfile)`, `AuthSignedOut(reason)` (`reason`: `none`, `sessionExpired`, `accountBlocked`, `accountDeleted`).
   6.2. `bootstrap()`: depoda refresh token varsa `refresh` + `getMe` → `AuthSignedIn`; refresh `401`/`403` → token'ları sil, `guest_mode` ise `AuthGuest` değilse `AuthSignedOut(sessionExpired)`; ağ hatası → hata durumu (S01 "Tekrar dene" gösterir, token'lar korunur). Token yoksa `guest_mode` true ise `AuthGuest`, değilse `AuthSignedOut(none)`.
   6.3. `login`, `register`: token'ları kaydet, `guest_mode`'u sil, `getMe`, `AuthSignedIn`.
   6.4. `continueAsGuest()`: `guest_mode=true`, `AuthGuest`.
   6.5. `logout()`: `POST /api/auth/logout` (hata yok sayılır), token'ları sil, `guest_mode` sil, `AuthSignedOut(none)`.
   6.6. `refreshProfile()`, `updateProfile`, `changePassword` (yeni çift depoya yazılır, oturum sürer), `updateSettings`, `deleteAccount` (başarıda token'ları sil, `AuthSignedOut(accountDeleted)`).
   6.7. `sessionEnded(reason)`: interceptor'dan gelir; token'ları sil, `AuthSignedOut(reason)`.
   6.8. `permissionProvider` (`lib/features/auth/providers/permission_provider.dart`): geçerli yetki kümesi (`AuthSignedIn` ise profilinkiler, misafirde `{CATALOG_READ, CALC_RUN}`, diğerlerinde boş) ve `bool hasPermission(WidgetRef, String)` yardımcısı.

7. **[AJAN] Hata metinleri**: `api_error_text.dart`'a `05` Bölüm 6'daki kimlik kodları eklenir: `INVALID_CREDENTIALS`, `EMAIL_ALREADY_EXISTS`, `ACCOUNT_BLOCKED`, `TOKEN_EXPIRED` ve `REFRESH_TOKEN_INVALID` (aynı metin), `FORBIDDEN`, `TOO_MANY_REQUESTS`, `LAST_SUPER_ADMIN`, `INTERNAL_ERROR`. Anahtarlar `app_tr.arb` ve `app_en.arb`'a eklenir (Türkçe metinler `05` tablosundan birebir).

8. **[AJAN] Uygulama kökü ve açılış**:
   8.1. `main.dart`: `ProviderScope` + `App`; `UserIdentityService` yok.
   8.2. `lib/core/providers/locale_provider.dart`: `system`/`tr`/`en` seçimi (`app_locale`), `App`'te `locale` olarak uygulanır (`system` → mevcut çözümleme).
   8.3. `lib/core/splash_screen.dart` (S01): marka (uygulama adı ve simge), `bootstrap()` çağrısı, 5 sn sonra "Sunucu uyanıyor…" metni, ağ hatasında `ErrorView` + "Tekrar dene". Sonuca göre: `AuthSignedIn` veya `AuthGuest` → ana ekran; `AuthSignedOut` → S02 (kök kullanım, nedene göre üstte bilgi şeridi).
   8.4. Uygulama boyunca `AuthSignedOut(reason)` durumuna geçilirse (interceptor, çıkış, hesap silme) gezinme yığını temizlenip S02 açılır; neden şeritte gösterilir (oturum sona erdi / hesap engelli / hesabın silindi; `none` için şerit yok).

9. **[AJAN] Ana gezinme** (`lib/core/navigation/home_shell.dart`):
   9.1. Sekme tanımları bir listede tutulur; her sekmenin gerekli yetkisi ve hangi durumda görüneceği tanımdadır. Bu prompt'taki sekmeler:

   | Sekme | Ekran | Görünme koşulu |
   |---|---|---|
   | Hesapla | mevcut `MapScreen` (S04) | `CALC_RUN` |
   | Fiyatlar | mevcut `FuelPriceScreen` (S11) | misafir (`AuthGuest`) |
   | Araçlarım | mevcut `MyVehiclesScreen` (S08) | `VEHICLE_OWN_MANAGE` |
   | Hesap | `guest_account_screen.dart` | misafir |
   | Hesabım | `profile_screen.dart` (S17) | `PROFILE_OWN_MANAGE` |

   Tablodaki `MapScreen`, `FuelPriceScreen` veya `MyVehiclesScreen` projede yoksa (README sabit kural 9) aynı adla, başlığı ve boş durum görünümü olan en küçük ekran oluşturulur; içeriklerini P08, P10 ve P11 kurar. Bu durum Bölüm 3.3 madde 7'nin istisnasıdır.

   9.2. Genişlik < 600 dp: alt `NavigationBar`; ≥ 600 dp: sol `NavigationRail` (`05` duyarlı yerleşim). Sekmeler `IndexedStack` ile durumunu korur. Yetki listesi değişince (giriş, çıkış) sekmeler yeniden oluşur ve seçili sekme geçerli bir sekmeye düşer.
   9.3. Seçili sekme `05` Bölüm 7.2 madde 5'teki görünümde (vurgu yüzeyi hap, kalın etiket); tema renkleri.
   9.4. Kök sekmede geri tuşuna iki kez basınca çıkış onayı (`05` Bölüm 3.1 madde 5).

10. **[AJAN] Ekranlar** (`lib/features/auth/screens/`, `lib/features/settings/screens/`); tüm formlarda alan doğrulaması, gönderimde düğme devre dışı + gösterge, sunucu hatası `apiErrorText` ile, ağ hatasında tekrar deneme:
    10.1. **S02 `login_screen.dart`**: e-posta, parola (göster/gizle), "Giriş yap"; "Hesabın yok mu? Kayıt ol" → S03; "Misafir olarak devam et" (yalnızca kök kullanımda). `INVALID_CREDENTIALS` formda, `TOO_MANY_REQUESTS` snackbar, `ACCOUNT_BLOCKED` şeritte. Bölüm 3.2'deki iki kullanım.
    10.2. **S03 `register_screen.dart`**: görünen ad, e-posta, parola, parola tekrar; parola kuralı ipucu alanın altında sürekli görünür. `EMAIL_ALREADY_EXISTS` e-posta alanının altında. Başarıda S02 ile aynı dönüş kuralı.
    10.3. **Misafir Hesap sekmesi `guest_account_screen.dart`**: kısa açıklama (hesapla neler kazanılır), "Giriş yap" ve "Kayıt ol" düğmeleri (push kullanımı), "Ayarlar" girişi (S19).
    10.4. **Giriş gerektiren alt sayfa** (`lib/features/auth/widgets/login_required_sheet.dart`): başlık + açıklama + "Giriş yap" / "Kayıt ol" / "Vazgeç". `Future<bool> requireSignIn(context, ref)` yardımcısı: kullanıcı zaten girişliyse hemen `true`; değilse sayfayı açar, giriş/kayıt başarılıysa `true`.
    10.5. **S17 `profile_screen.dart`**: görünen ad (düzenle → diyalog, `PUT /api/me`), e-posta (salt okunur), rol (Bölüm 3.1 gösterimi), "Parolayı değiştir" → S18, "Ayarlar" → S19, "Çıkış yap" (onay diyaloğu). Aşağı çekince `refreshProfile`.
    10.6. **S18 `change_password_screen.dart`**: mevcut parola, yeni parola, yeni parola tekrar. Hata `INVALID_REQUEST` ve `fields` içinde `currentPassword` varsa mevcut parola alanının altında "Mevcut parola hatalı"; başarıda snackbar "Parolan değiştirildi, diğer cihazlardaki oturumlar kapatıldı" ve geri dönüş.
    10.7. **S19 `settings_screen.dart`** (`lib/features/settings/screens/`): Tema (Sistem/Açık/Koyu, mevcut `themeModeProvider`), Dil (Sistem/Türkçe/English), Rota saklama süresi (1 ay / 3 ay / 12 ay / Sınırsız; yalnızca girişliyken, `PUT /api/me/settings`, hata olursa önceki değere döner ve snackbar), "Hesabı sil" (yalnızca `PROFILE_OWN_MANAGE` varken, yıkıcı renkte) → S21.
    10.8. **S21 `delete_account_screen.dart`**: silinecek verilerin açıklaması (hesap, araçlar, kayıtlı rotalar, yakıt kayıtları, bildirimler), geri alınamaz uyarısı, parola alanı, "Geri alınamayacağını anlıyorum" onay kutusu; düğme kutu işaretlenmeden devre dışı. Yanlış parola alan altında; `LAST_SUPER_ADMIN` diyalog. Başarıda Bölüm 8.4 akışı (S02, "Hesabın silindi" şeridi).

11. **[AJAN] Araç isteklerinin taşınması** (`lib/core/repositories/repositories.dart` ve ilgili ekranlar):
    11.1. `/api/users/{userId}/vehicles` yolları `/api/me/vehicles` olur (`GET`, `POST`, `DELETE /{id}`, `PATCH /{id}/primary`); `userId` parametresi kalkar.
    11.2. `userVehiclesProvider` misafirde istek atmaz, boş liste döner.
    11.3. `VehicleSelectionScreen`: girişliyse mevcut davranış (araç kaydedilir). Misafirse sunucuya istek atmadan seçim `selectedUserVehicleProvider`'a bellek içi kayıt olarak yazılır (`UserVehicle.unsaved(...)` gibi adlandırılmış bir kurucu; kaydedilmemiş olduğu modelde açıkça işaretlidir) ve hesaplamada kullanılır.
    11.4. Haritadaki "Araçlarım" kısayolu ve benzeri kayıt gerektiren giriş noktaları misafirde `requireSignIn` çağırır.
    11.5. P03 raporundaki açık not: bu prompt'un dokunduğu ekranlarda ham `Hata: $e` metni varsa `apiErrorText` ile değiştirilir.

12. **[AJAN] Testler** (`test/`; sahte `TokenStorage` ve `Dio` için sahte `HttpClientAdapter`, gerçek ağ yok):
    12.1. `auth_interceptor_test.dart`: `/api/auth/login`'e `Authorization` eklenmez, diğer yollara eklenir; aynı anda iki istek `401 TOKEN_EXPIRED` alır → **tek** `refresh` çağrısı, ikisi de yeni token'la yinelenir ve başarılı olur; yinelenen istek yine `401` → oturum düşer; refresh `401 REFRESH_TOKEN_INVALID` → token'lar silinir, `onSessionEnded(sessionExpired)`; `403 ACCOUNT_BLOCKED` → `onSessionEnded(accountBlocked)`; refresh sırasında ağ hatası → token'lar silinmez.
    12.2. `auth_controller_test.dart`: `bootstrap` token yok + `guest_mode` yok → `AuthSignedOut(none)`; token yok + `guest_mode` → `AuthGuest`; geçerli refresh → `AuthSignedIn`; `logout` ağ hatasında da token'ları siler; `deleteAccount` → `AuthSignedOut(accountDeleted)`.
    12.3. `login_screen_test.dart`: boş alanlarda doğrulama mesajları; `INVALID_CREDENTIALS` yanıtında Türkçe hata metni; gönderim sırasında düğme devre dışı.
    12.4. `register_screen_test.dart`: zayıf parola ve uyuşmayan tekrar için alan mesajları; `EMAIL_ALREADY_EXISTS` e-posta alanı altında.
    12.5. `home_shell_test.dart`: misafirde sekmeler Hesapla, Fiyatlar, Hesap; `USER` yetkileriyle Hesapla, Araçlarım, Hesabım; yetki listesinde `VEHICLE_OWN_MANAGE` yoksa Araçlarım görünmez (rol adından bağımsız olduğunu gösterir).
    12.6. `login_required_sheet_test.dart`: misafir "Araçlarım" kısayoluna dokununca alt sayfa açılır.
    12.7. Mevcut testler (`l10n_keys_test` dahil) geçmeye devam eder.

13. **[AJAN] Doğrulama**: Bölüm 5'teki komutları sırayla çalıştır, gerçek çıktıyı rapora işle.

14. **[İNSAN] Emülatör denemesi** (backend IntelliJ'de çalışırken, `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080`):
    1. İlk açılışta S02 açılır; "Misafir olarak devam et" → sekmeler Hesapla, Fiyatlar, Hesap. Uygulamayı kapatıp aç: doğrudan ana ekran.
    2. Hesap → Kayıt ol: yeni bir deneme hesabı oluştur → sekmeler Hesapla, Araçlarım, Hesabım. Araçlarım'da araç ekle, listede gör.
    3. Hesabım → görünen adı değiştir; Parolayı değiştir; Çıkış yap → S02; yeni parolayla giriş.
    4. Ayarlar: tema ve dil değişiyor mu; rota saklama süresi kaydediliyor mu.
    5. Kendi `SUPER_ADMIN` hesabınla giriş: profilde rol "Sistem sahibi".
    6. Deneme hesabıyla giriş → Ayarlar → Hesabı sil → S02 ve "Hesabın silindi".
    Gözlemleri ve varsa ekran görüntülerini ajana veya rapora ekletmek için not et.

## 5. Kabul kriterleri

| K | Bağlı adım | Komut (`mobile_app/` içinde) | Beklenen |
|---|---|---|---|
| K1 | 1 | `flutter pub get` | Hatasız biter |
| K2 | 7 | `flutter gen-l10n` | Hatasız |
| K3 | 1–12 | `flutter analyze` | `No issues found!` |
| K4 | 12 | `flutter test` | Başarısız 0; toplam ve yeni test sayısı raporda |
| K5 | 1–11 | `flutter build apk --debug --dart-define=API_BASE_URL=http://10.0.2.2:8080` | `Built build\app\outputs\flutter-apk\app-debug.apk` |
| K6 | 1, 11 | `grep -rnE "X-User-ID\|UserIdentityService\|/api/users/\|package:uuid" lib test` ve `grep -n "uuid" pubspec.yaml` | Eşleşme yok |
| K7 | 3, 3.3 | `grep -rnE "SharedPreferences\|shared_preferences" lib` çıktısında token ile ilgili satır; `grep -rniE "print\(.*token\|debugPrint\(.*token" lib` | Token `shared_preferences`'a yazılmıyor; token basan satır yok |
| K8 | 6, 9 | `grep -rnE "role ?== ?'\|'ADMIN'\|'SUPER_ADMIN'" lib/core/navigation lib/features --include=*.dart` | Yalnızca profil ekranındaki rol gösterim eşlemesi; gezinme ve yetki kararlarında eşleşme yok |
| K9 | 10 | `grep -rnE "Colors\.\|Color\(0x" lib/features lib/core/widgets lib/core/navigation lib/core/splash_screen.dart` | Yalnızca `Colors.transparent` (varsa) |
| K10 | 7 | `flutter test test/l10n_keys_test.dart` | Geçer (TR ve EN anahtar kümesi eşit) |
| K11 | 14 | Emülatör denemesi (İNSAN) | Adım 14'teki altı madde beklenen gibi; raporda "bekliyor" olarak bırakılır, kullanıcı sonucu bildirir |

## 6. Bitiş raporu

`docs/prompts/README.md` Bölüm 4 şablonuyla `docs/prompts/raporlar/P06_rapor.md`. Ek: yeni, değişen ve silinen dosya sayısı; `flutter test` toplam ve yeni test sayısı; uygulamadaki toplam ekran sayısı ve listesi (S kodlarıyla); hâlâ ham hata metni (`Hata: $e`) gösteren ekran kaldı mı.

## Sürüm notları

- v1 (2026-12-21): ilk yazım.
- v2 (2026-12-22): Metin düzenlemesi: Bölüm 1 yalnızca hedef durumu anlatacak şekilde yeniden yazıldı; kod ve kurallar değişmedi.
- v3 (2026-12-22): Sıralı ilk kurulumda henüz bulunmayan sekme ekranlarının en küçük hâli tanımlandı; mevcut projede kod değişmez.
