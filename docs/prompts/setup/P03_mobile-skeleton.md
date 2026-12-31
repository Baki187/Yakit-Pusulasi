# P03 — Mobil İskelet (Flutter)

| Alan | Değer |
|---|---|
| ID | P03 |
| Modül | Altyapı (mobil) |
| Bağımlılık | P01 (P02 ile paralel yürütülebilir) |
| Girdi dokümanları | docs/05-ui-ux-guidelines.md (Bölüm 4, 5.1, 6, 7, 8, 9), docs/07-coding-standards.md (Bölüm 5), docs/03-technical-architecture.md |
| Hedef | `mobile_app/` içinde iki temalı (açık/koyu), iki dilli (TR/EN), taban adresi `--dart-define` ile verilen, ortak durum widget'larına sahip; `flutter analyze` temiz, testleri geçen, emülatörde açılan Flutter iskeleti |

## 1. Amaç ve kapsam

Sonraki tüm mobil modüllerin üzerine kurulacağı altyapıyı oluşturmak: tema (açık/koyu + Sistem/Açık/Koyu
seçimi), yerelleştirme altyapısı, API taban adresi yapılandırması, hata modeli, ortak durum widget'ları
(`AsyncStateView` vb.) ve test düzeni.

**Bu prompt'ta yoktur:** oturum/giriş (auth prompt'larında), alt gezinme ve rol bazlı menü, yeni ekranlar,
Ayarlar ekranı (yalnızca tema seçimini tutan provider vardır), mevcut ekranların metinlerinin `.arb`'a taşınması
(her ekran kendi modül prompt'unda yeniden yazılırken taşınır).

Bu prompt hedef durumu tarif eder. Hedefin bir parçası `mobile_app/` içinde zaten varsa yeniden yazma;
kabul kriterini çalıştır, uyuyorsa "zaten sağlanıyordu" yaz, uymuyorsa yalnızca farkı düzelt.
Klasör boşsa her şeyi oluştur (`flutter create` ile paket adı `com.yolhesaplayici.mobile_app`).

## 2. Girdi dokümanları

1. `docs/05-ui-ux-guidelines.md`: Bölüm 4 (ekran durumları), 5.1 (ortak bileşenler), 6 (hata metinleri), **7.1 (renk tablosu: onaylı değerler, birebir kullan)**, 7.2, 8, 9
2. `docs/07-coding-standards.md` Bölüm 5 (klasör düzeni, isimlendirme, kalıplar)
3. `docs/prompts/README.md` (ajan için sabit kurallar, rapor şablonu)

## 3. Kısıtlar

### 3.1 Sabit sürümler ve bağımlılıklar

| Öğe | Değer |
|---|---|
| Flutter | 3.50.3 (stable) |
| Dart SDK kısıtı (`pubspec.yaml`) | `'>=3.4.0 <4.0.0'` (mevcut değer korunur) |
| Mevcut bağımlılıklar | `dio`, `flutter_riverpod`, `flutter_secure_storage`, `uuid`, `flutter_map`, `latlong2`, `geolocator`, `geocoding`, `shared_preferences`, `cupertino_icons`, `receive_sharing_intent` (hepsi mevcut sürümleriyle kalır) |
| **Eklenecek** | `flutter_localizations` (`sdk: flutter`), `intl: any` (sürümü `flutter_localizations` belirler) |

`pubspec.yaml` içinde `flutter:` bölümüne `generate: true` eklenir.

**Bilinen sürüm davranışı:** Flutter 3.50.3 `package:flutter/material.dart` importunu "deprecated" sayıp başka bir pakete yönlendirir; yeni paket eklemek yasak olduğundan bu import satırlarının hemen üstüne `// ignore: deprecated_member_use` yazılır (başka deprecated kullanım susturulmaz). Üretilen `lib/l10n/app_localizations*.dart` dosyaları aynı uyarıyı verdiği için `analysis_options.yaml` içindeki `analyzer: exclude` listesine `lib/l10n/app_localizations*.dart` eklenir.

### 3.2 YAPMA listesi

1. Başka paket ekleme (`go_router`, `google_fonts`, `freezed`, `json_serializable`, `flutter_hooks` vb. yasak). Gezinme `Navigator` ile yapılır.
2. Yazı tipi dosyası veya ağdan yazı tipi ekleme; sistem yazı tipi kullanılır.
3. Gerçek bir IP adresi veya üretim URL'sini kodda sabit bırakma (Bölüm 4, adım 4); harita karo adresi (`openstreetmap.org`) bu yasağın dışındadır.
4. Kullanımdan kaldırılmış (deprecated) API kullanma: ör. `Color.withOpacity` yerine `withValues(alpha: ...)`, `WillPopScope` yerine `PopScope`.
5. Mevcut ekranların iş davranışını değiştirme; yalnızca renk kaynağını tema'ya bağla.
6. `UserIdentityService` ve `X-User-ID` başlığını kaldırma. Oturum modeline geçişte auth prompt'ları kaldırır.

## 4. Adımlar

1. **[AJAN] `mobile_app/pubspec.yaml`**: Bölüm 3.1'e göre `flutter_localizations`, `intl` ekle, `flutter: generate: true` yaz. `flutter pub get` çalıştır.

2. **[AJAN] `mobile_app/l10n.yaml`**:
   ```
   arb-dir: lib/l10n
   template-arb-file: app_tr.arb
   output-localization-file: app_localizations.dart
   nullable-getter: false
   ```

3. **[AJAN] `lib/l10n/app_tr.arb` ve `lib/l10n/app_en.arb`**: aşağıdaki anahtarlar, iki dosyada **aynı anahtar kümesiyle**. `app_tr.arb` şablon dosyasıdır; her anahtara `@anahtar` açıklaması yazılmaz, yalnızca `@@locale` bulunur.

   | Anahtar | Türkçe | İngilizce |
   |---|---|---|
   | `appTitle` | Yakıt Pusulası | Fuel Compass |
   | `retry` | Tekrar dene | Try again |
   | `cancel` | Vazgeç | Cancel |
   | `confirm` | Onayla | Confirm |
   | `loading` | Yükleniyor… | Loading… |
   | `emptyDefault` | Burada henüz bir şey yok. | Nothing here yet. |
   | `errorGeneric` | Bir şeyler ters gitti. Tekrar dene. | Something went wrong. Try again. |
   | `errorNetwork` | İnternet bağlantını kontrol et. | Check your internet connection. |
   | `errorNotFound` | Aradığın kayıt bulunamadı. | The record you are looking for was not found. |
   | `errorInvalidRequest` | Girdiğin bilgileri kontrol et. | Check the information you entered. |
   | `errorVehicleLimit` | En fazla 5 araç ekleyebilirsin. | You can add up to 5 vehicles. |
   | `serverWaking` | Sunucu uyanıyor, birkaç saniye sürebilir… | The server is waking up, this may take a few seconds… |
   | `offlineBanner` | Çevrimdışısın | You are offline |
   | `themeSystem` | Sistem | System |
   | `themeLight` | Açık | Light |
   | `themeDark` | Koyu | Dark |

4. **[AJAN] `lib/core/config/app_config.dart`**: `AppConfig` sınıfı, özel yapıcı. Tek üye:
   `static const String apiBaseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: 'http://10.0.2.2:8080');`
   Sınıf üstüne Türkçe yorum: varsayılan Android emülatöründen bilgisayardaki backend'e erişim adresidir; gerçek cihaz ve üretim için `--dart-define=API_BASE_URL=...` verilir.

5. **[AJAN] `lib/core/network/api_client.dart`**: taban adres `AppConfig.apiBaseUrl` olur; eski sabit IP ve yorum satırlarındaki adresler silinir. `updateBaseUrl` metodu projede başka yerde çağrılmıyorsa silinir (çağrılıyorsa dokunma ve raporla). `X-User-ID` interceptor'ı olduğu gibi kalır. `onError` içindeki `// TODO` satırı silinir (hata çevirisi `ApiException` ile yapılır).

6. **[AJAN] `lib/core/network/api_exception.dart`**: `ApiException implements Exception`:
   - Alanlar: `String code`, `int? statusCode`, `List<String> fields` (varsayılan boş).
   - `factory ApiException.from(Object error)`: `DioException` ise ve `response.data` bir `Map` içinde `error` anahtarı varsa o değeri `code`, `fields` anahtarı varsa listeyi alır; `connectionTimeout`, `receiveTimeout`, `sendTimeout`, `connectionError` türleri `NETWORK_ERROR`; yanıt yok ya da `error` anahtarı yoksa `UNKNOWN`. `ApiException` verilirse olduğu gibi döner. Başka her şey `UNKNOWN`.

7. **[AJAN] `lib/core/network/api_error_text.dart`**: `String apiErrorText(AppLocalizations l10n, Object error)`: `ApiException.from(error).code` değerini çevirir: `NETWORK_ERROR` → `errorNetwork`, `RESOURCE_NOT_FOUND` → `errorNotFound`, `INVALID_REQUEST` → `errorInvalidRequest`, `MAX_VEHICLE_LIMIT_REACHED` → `errorVehicleLimit`, diğer her şey → `errorGeneric`. Backend `message` metni hiçbir zaman gösterilmez. Sonraki modüller kendi kodlarını bu fonksiyona ekler.

8. **[AJAN] `lib/core/theme/app_colors.dart`**: `AppColors extends ThemeExtension<AppColors>`; alanlar: `mutedText`, `accentSurface`, `onAccentSurface`, `warningSurface`, `onWarningSurface`, `chart2`, `chart3`, `success`, `border`, `surfaceAlt`. `copyWith` ve `lerp` gerçek uygulamalıdır. Değerler `05` Bölüm 7.1 tablosundaki açık ve koyu sütunlardan alınır: `mutedText`=Soluk metin, `accentSurface`=Vurgu yüzeyi, `onAccentSurface`=Vurgu, `warningSurface`/`onWarningSurface`=Uyarı zemini/metni, `chart2`=Grafik 2, `chart3`=Grafik 3, `success`=Başarı, `border`=Kenarlık, `surfaceAlt`=İkincil yüzey. `static const AppColors light` ve `dark`. Ekranlar bu değerlere `Theme.of(context).extension<AppColors>()!` ile ulaşır; yardımcı olarak `extension AppColorsContext on BuildContext { AppColors get appColors => ... }`.

9. **[AJAN] `lib/core/theme/app_theme.dart`**: `AppTheme.light` ve `AppTheme.dark` (`ThemeData`, `useMaterial3: true`). Renk eşlemesi (`ColorScheme`): Zemin → `scaffoldBackgroundColor`, Yüzey → `ColorScheme.surface` ve kart rengi, Metin → `onSurface`, Soluk metin → `onSurfaceVariant`, Kenarlık → `outline`, İkincil yüzey → `surfaceContainerHighest`, Vurgu → `primary`, Vurgu üstü metin → `onPrimary`, Vurgu yüzeyi → `primaryContainer`, Vurgu → `onPrimaryContainer`, Grafik 2 → `secondary`, Vurgu yüzeyi → `secondaryContainer`, Vurgu → `onSecondaryContainer`, Hata → `error`, `onError` açıkta `#FFFFFF`, koyuda `#1A0000`; `onSecondary` açıkta `#FFFFFF`, koyuda `#0A1220`. Bileşen temaları:
   - Kart: köşe 20 dp; açık temada hafif gölge (elevation 2), koyu temada gölge 0 ve `border` renginde 1 dp kenarlık.
   - `ElevatedButton`/`FilledButton`: yükseklik en az 52 dp, köşe 14 dp, vurgu rengi dolgulu. `OutlinedButton`: aynı yükseklik, çerçeveli.
   - `InputDecorationTheme`: dolgulu, `surfaceContainerHighest` zemin, köşe 12 dp, kenarlıksız; odakta `primary` kenarlık.
   - `NavigationBarTheme`: gösterge (indicator) `primaryContainer`, hap biçimli; seçili etiket kalın; seçili simge `onPrimaryContainer`, diğer simgeler soluk metin rengi (`NavigationRailTheme` için de aynı).
   - `AppBarTheme`: zemin rengiyle aynı, `elevation 0`, başlık ortalı.
   - `TextTheme`: Material 3 ölçeği; `displayMedium` ağırlık 800 (toplam maliyet için).
   - `extensions: [AppColors.light]` / `[AppColors.dark]`.
   Dosyada renk değerleri yalnızca `AppColors` ve tema dosyasında `Color(0x...)` olarak bulunur.

10. **[AJAN] `lib/core/providers/theme_mode_provider.dart`**: `themeModeProvider` (`StateNotifierProvider<ThemeModeNotifier, ThemeMode>`). Başlangıç `ThemeMode.system`; `SharedPreferences` anahtarı `theme_mode` (`system` / `light` / `dark`) açılışta okunur; `set(ThemeMode)` değeri hem duruma hem depoya yazar. Geçersiz depo değeri `system` sayılır.

11. **[AJAN] `lib/app.dart`**: `MaterialApp` aşağıdaki ayarlarla; `AppRouter` ve `home: MapScreen` davranışı değişmez.
    - `theme: AppTheme.light`, `darkTheme: AppTheme.dark`, `themeMode: ref.watch(themeModeProvider)`.
    - `localizationsDelegates: AppLocalizations.localizationsDelegates`, `supportedLocales: AppLocalizations.supportedLocales`.
    - `localeResolutionCallback`: sistem dili `tr` veya `en` ise o; değilse `tr`.
    - `onGenerateTitle: (c) => AppLocalizations.of(c).appTitle`.

12. **[AJAN] `lib/main.dart`**: `UserIdentityService.init()` çağrısı ve `ProviderScope` kalır (adım 3.2 madde 6).

13. **[AJAN] `lib/core/widgets/`**: her widget kendi dosyasında; ekranlar sabit metin yazmaz, `AppLocalizations`'tan alır.
    13.1. `loading_list.dart`: `LoadingList({int itemCount = 6})`; `surfaceAlt` renginde yuvarlak köşeli iskelet satırlar (animasyon yok).
    13.2. `error_view.dart`: `ErrorView({required Object error, VoidCallback? onRetry})`; hata simgesi + `apiErrorText` metni + `retry` düğmesi (`onRetry` null ise düğme yok).
    13.3. `empty_view.dart`: `EmptyView({String? message, String? actionLabel, VoidCallback? onAction})`; simge + metin (`message` yoksa `emptyDefault`) + isteğe bağlı birincil düğme. Hata görünümünden farklı simge ve `mutedText` rengi kullanır.
    13.4. `async_state_view.dart`: `AsyncStateView<T>({required AsyncValue<T> value, required Widget Function(T data) data, bool Function(T data)? isEmpty, Widget? empty, VoidCallback? onRetry})`.
         - `loading`: **300 ms geçmeden hiçbir şey göstermez** (boş `SizedBox`), sonra `LoadingList`.
         - `error`: `ErrorView`; yenileme sırasında önceki değer varsa (`value.hasValue`) önceki veri `data` ile gösterilir ve üstte hata `StatusBanner`'ı çıkar. Hata sonrası yeniden denenirken önceki değer yoksa hata yerine yükleniyor durumu gösterilir.
         - `data`: `isEmpty` doğruysa `empty ?? EmptyView()`; değilse `data(...)`.
    13.5. `status_banner.dart`: `StatusBanner({required String message, StatusBannerKind kind = StatusBannerKind.warning})`; `kind` `info`, `warning`, `error`; renkler `warningSurface`/`onWarningSurface`, `accentSurface`/`onAccentSurface`, `error` ailesinden. Simge + metin birlikte (yalnızca renge dayanma).
    13.6. `confirm_dialog.dart`: `Future<bool> showConfirmDialog(BuildContext, {required String title, String? message, String? confirmLabel, bool destructive = false})`; `destructive` ise onay düğmesi `error` renginde. Varsayılan etiketler `confirm`/`cancel`.

14. **[AJAN] Mevcut ekranların renk bağı**: `lib/features/**` ve `lib/core/widgets/` altında `Colors.*` (`Colors.transparent` hariç) ve `Color(0x...)` kullanımını kaldır; karşılığını `Theme.of(context).colorScheme` veya `context.appColors`'tan al. Eşleme rehberi: `Color(0xFF6C63FF)` → `colorScheme.primary`; `Color(0xFF03DAC6)` → `colorScheme.secondary`; `Colors.white` → `colorScheme.onSurface`; `Colors.white70/54/38` → `appColors.mutedText`; `Colors.white12` → `appColors.border`; `Colors.orange`, `Colors.orangeAccent` → `appColors.onWarningSurface` (uyarı) ya da `colorScheme.primary` (vurgu; bağlama göre); `Colors.red` → `colorScheme.error`. Maliyet başlığındaki yarı saydam renk geçişi düz `colorScheme.primary` olur ve üzerindeki yazı `onPrimary` kullanır (açık temada beyaz yazı okunur kalsın). Deprecated `RadioListTile` `groupValue`/`onChanged` kullanımı `RadioGroup`'a taşınır. Ekranın davranışı ve metinleri değişmez.

15. **[AJAN] Testler** (`mobile_app/test/`; `widget_test.dart` placeholder'ı silinir):
    15.1. `api_exception_test.dart`: yanıtlı `DioException` (`{"error":"INVALID_REQUEST","fields":["name"]}`) → kod ve `fields`; zaman aşımı → `NETWORK_ERROR`; yanıtsız bilinmeyen hata → `UNKNOWN`; `apiErrorText` her bilinen kod için TR ve EN'de boş olmayan, farklı metin döndürür.
    15.2. `l10n_keys_test.dart`: `app_tr.arb` ve `app_en.arb` dosyalarını okuyup `@` ile başlamayan anahtar kümelerinin eşit olduğunu doğrular.
    15.3. `theme_test.dart`: `AppTheme.light` ve `dark` için `extension<AppColors>()` boş değil; `colorScheme.primary` açıkta `#C2410C`, koyuda `#FFB020`; `onSurface`/`scaffoldBackgroundColor` çiftinin kontrast oranı her iki temada ≥ 4.5; ayrıca `primary` / `primaryContainer`, `primary` / `surface` ve `onSecondaryContainer` / `secondaryContainer` çiftleri her iki temada ≥ 4.5; alt gezinme ve yan rayda seçili simge rengi ile gösterge rengi ≥ 4.5.
    15.4. `theme_mode_provider_test.dart`: `SharedPreferences.setMockInitialValues` ile başlangıç `system`; `set(ThemeMode.dark)` sonrası depoda `dark`; geçersiz depo değeri `system`.
    15.5. `async_state_view_test.dart` (TR yerelleştirmeli `MaterialApp` içinde): 300 ms öncesi yükleniyor göstergesi yok, sonrası `LoadingList`; hata → `ErrorView` ve `Tekrar dene` dokununca `onRetry` çağrılır; boş liste → `EmptyView`; dolu → veri widget'ı. Her durum 360×640 ve 800×360 yüzey boyutunda denenir.

16. **[AJAN] `mobile_app/README.md`**: bölümler: gereksinimler (Flutter 3.50.3, Android SDK), çalıştırma (`flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080` emülatör; gerçek cihazda bilgisayarın yerel IP'si), test ve analiz komutları, klasör düzeni (07 Bölüm 5.1), tema ve dil notları.

17. **[AJAN] Doğrulama**: Bölüm 5'teki K1–K8'i sırayla çalıştır, gerçek çıktıyı rapora işle.

18. **[İNSAN] Emülatör denemesi (K9)**: Emülatör açıkken (`flutter emulators --launch Pixel_9`), `mobile_app/` içinde `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080` komutuyla uygulamayı aç. Uygulama açılırsa ve harita ekranı görünürse tamam. Sonra emülatörde koyu/açık temayı değiştir (Ayarlar → Ekran → Koyu tema) ve her iki temada ekranın okunur olduğunu kontrol et. Sonucu ajana bildir.

## 5. Kabul kriterleri

| K | Bağlı adım | Komut (`mobile_app/` içinde) | Beklenen |
|---|---|---|---|
| K1 | 1 | `flutter pub get` | Hatasız biter |
| K2 | 2, 3 | `flutter gen-l10n` | Hatasız; `lib/l10n/app_localizations.dart` ve `_tr`, `_en` dosyaları oluşur |
| K3 | 4–16 | `flutter analyze` | `No issues found!` |
| K4 | 15 | `flutter test` | Tüm testler geçer, başarısız 0 (toplam test sayısı raporda) |
| K5 | 1–14 | `flutter build apk --debug --dart-define=API_BASE_URL=http://10.0.2.2:8080` | `Built build\app\outputs\flutter-apk\app-debug.apk` |
| K6 | 4, 5 | `grep -rnE "https?://\|192\.168" lib` (Windows'ta `findstr /S /R "http:// 192.168" lib\*.dart`) | `lib/core/config/app_config.dart` içindeki varsayılan adres ve harita karo adresleri (`openstreetmap.org`); başka eşleşme yok |
| K7 | 14 | `grep -rnE "Colors\.\|Color\(0x" lib/features lib/core/widgets` | Yalnızca `Colors.transparent` (varsa); başka eşleşme yok |
| K8 | 3 | `flutter test test/l10n_keys_test.dart` | Geçer (TR ve EN anahtar kümesi eşit) |
| K9 | 18 | Emülatör denemesi | Uygulama açılır; açık ve koyu temada okunur; çökme yok |

K5 ve K9 için emülatör/Android SDK yoksa "çalıştırılmadı" yaz.

## 6. Bitiş raporu

`docs/prompts/README.md` Bölüm 4 şablonuyla `docs/prompts/raporlar/P03_rapor.md`. Ek: `flutter test` toplam test sayısı, renk bağı değiştirilen dosya sayısı ve listesi, `updateBaseUrl` kullanımı bulundu mu.

## Sürüm notları

- v1 (2026-12-21): ilk yazım.
- v2 (2026-12-21): P03 raporundan çıkan düzeltmeler. Açık temada vurgu/vurgu yüzeyi kontrastı 4,41:1 çıktığı için Vurgu yüzeyi `#FDE9DD` → `#FFF1E8` (4,69:1; `05` Bölüm 7.1 de güncellendi) ve buna kontrast testi eklendi. Flutter 3.50.3'ün `material.dart` deprecated davranışı, `analysis_options.yaml` dışlaması, `onSecondary`, `RadioGroup`, maliyet başlığı düzeni, `AsyncStateView` yeniden deneme durumu ve K6'daki harita karo istisnası prompt'a işlendi.
- v3 (2026-12-22): `secondaryContainer`, `onSecondaryContainer` ve gezinme simgesi renkleri açıkça tanımlandı; tanımsızken açık temada seçili sekmenin simgesi gösterge zemininde okunmuyordu. Kontrast testi eklendi.
