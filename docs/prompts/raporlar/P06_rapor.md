# P06 Raporu
Tarih: 2026-12-22
Prompt sürümü: v1

Durum: **TAMAMLANDI** — K1–K11 geçti (K11 emülatör denemesi kullanıcı tarafından yapıldı).

## Adım sonuçları

| Adım | Sonuç (geçti / kaldı / atlandı) | Not |
|---|---|---|
| 1 Eski anonim kimlik | geçti | `UserIdentityService`, `X-User-ID` ve `uuid` kaldırıldı. `uuid` `pubspec.lock`'ta başka bir paketin bağımlılığı olarak duruyor. |
| 2 Modeller | geçti | `AuthTokens`, `UserProfile`. |
| 3 Token deposu | geçti | `resetOnError` açık: şifreleme anahtarı bozulursa depo sıfırlanır, kullanıcı yeniden giriş yapar. |
| 4 Kimlik API'si | geçti | `auth.md` Bölüm 6 ile aynı uçlar. |
| 5 Kimlik interceptor'ı | geçti | `ApiClient.instance` kaldırıldı; `dioProvider` ve yalnızca yenileme için `refreshDioProvider` var. |
| 6 Kimlik denetleyicisi | geçti | |
| 7 Hata metinleri | geçti | Türkçe metinler `05` Bölüm 6'dan birebir. |
| 8 Uygulama kökü ve açılış | geçti | Kök ekranı oturum durumu seçer; oturum kapanınca açık ekranlar kapanır. |
| 9 Ana gezinme | geçti | |
| 10 Ekranlar | geçti | 10.1–10.8. |
| 11 Araç istekleri | geçti | |
| 12 Testler | geçti | Gerçek ağ ve gerçek güvenli depo kullanılmadı. |
| 13 Doğrulama | geçti | Aşağıdaki tablo. |
| 14 Emülatör denemesi | geçti | [İNSAN] Kullanıcı Pixel_9 emülatöründe altı maddeyi denedi; sorun yok. |

## Kabul kriterleri

| K | Komut | Beklenen | Gerçekleşen | Sonuç |
|---|---|---|---|---|
| K1 | `flutter pub get` | Hatasız | Çıkış 0 | GEÇTİ |
| K2 | `flutter gen-l10n` | Hatasız | Çıkış 0 | GEÇTİ |
| K3 | `flutter analyze` | `No issues found!` | `No issues found!` | GEÇTİ |
| K4 | `flutter test` | Başarısız 0 | `+95: All tests passed!` | GEÇTİ |
| K5 | `flutter build apk --debug --dart-define=...` | APK oluşur | `Built build\app\outputs\flutter-apk\app-debug.apk` | GEÇTİ |
| K6 | İki `grep` (eski kimlik, `uuid`) | Eşleşme yok | Eşleşme yok | GEÇTİ |
| K7 | İki `grep` (token saklama ve loglama) | Token `shared_preferences`'ta ve logda yok | `shared_preferences` yalnızca `theme_mode`, `app_locale`, `guest_mode` için; token basan satır yok | GEÇTİ |
| K8 | `grep` (rol adı) | Yalnızca profil gösterimi | `profile_screen.dart:144-145` (gösterim eşlemesi) | GEÇTİ |
| K9 | `grep` (sabit renk) | Yalnızca `Colors.transparent` | `route_result_screen.dart:77`, `Colors.transparent` | GEÇTİ |
| K10 | `flutter test test/l10n_keys_test.dart` | Geçer | `+1: All tests passed!` | GEÇTİ |
| K11 | Emülatör denemesi | Adım 14'teki altı madde | Altı madde beklenen gibi (kullanıcı bildirimi) | GEÇTİ |

### Prompt'un istediği ek bilgiler

- **Testler:** toplam **95**, yeni **61** (önceki 34).
- **Dosyalar (`mobile_app/`):** 31 yeni (19 `lib`, 12 `test`), 22 değişen, 1 silinen.
- **Ekranlar:** toplam **14**. Kodlu 12: S01 Açılış, S02 Giriş, S03 Kayıt, S04 Harita, S06 Sonuç, S07 Araç seçimi, S08 Araçlarım, S11 Yakıt fiyatları, S17 Profil, S18 Parola değiştir, S19 Ayarlar, S21 Hesabı sil. Kodu olmayan 2: misafir Hesap sekmesi ve hesaplama öncesi fiyat onayı.
- **Ham hata metni:** kullanıcıya `$e` gösteren ekran kalmadı.

## Değişen ve oluşan dosyalar

- **Yeni, `lib/core`:** `navigation/home_shell.dart`, `network/auth_interceptor.dart`, `providers/locale_provider.dart`, `splash_screen.dart`
- **Yeni, `lib/features/auth`:** `models/` (2), `providers/` (2), `services/` (2), `screens/` (6), `widgets/auth_form.dart`, `widgets/login_required_sheet.dart`
- **Yeni, `lib/features/settings`:** `screens/settings_screen.dart`
- **Yeni, `test`:** 9 test dosyası, `helpers/` altında 3 yardımcı
- **Değişen:** `pubspec.yaml`, `pubspec.lock`, `main.dart`, `app.dart`, `models.dart`, `api_client.dart`, `api_error_text.dart`, `api_exception.dart`, `providers.dart`, `repositories.dart`, `geocoding_service.dart`, `app_theme.dart`, `fuel_price_screen.dart`, `map_screen.dart`, `my_vehicles_screen.dart`, `vehicle_selection_screen.dart`, `l10n/` (5), `test/api_exception_test.dart`
- **Silinen:** `user_identity_service.dart`

Backend'e dokunulmadı. Commit atılmadı.

## Prompt'tan sapmalar ve sebepleri

1. **Fiyatlar sekmesi için yeni bir liste ekranı yazıldı.** Prompt "mevcut `FuelPriceScreen`" diyor, ama o ekran rota ve araç isteyen bir hesaplama onayıydı; sekme olarak açılamıyordu. `FuelPriceScreen` artık fiyat listesidir (S11); eski ekran aynı dosyada `RouteFuelPriceScreen` adıyla duruyor.
2. **Haritanın alt paneline misafir için "Araç seç" satırı eklendi.** Sağ üstteki araç simgesi misafirde giriş sayfası açtığından (11.4) misafirin araç seçebileceği başka bir yer kalmıyordu.
3. **Prompt'ta adı geçmeyen `auth_form.dart` eklendi.** Parola alanı, gönder düğmesi, doğrulama kuralları ve hata snackbar'ı en az dört ekranda ortak; kopyalanmadı.
4. **Prompt'un listesinde olmayan üç test dosyası eklendi:** `auth_flow_test` (açılış, kayıt, oturum düşmesi, hesap silme, profil, ayarlar), `auth_screens_layout_test` (360×640 ve 800×360, metin %100 ve %200, taşma denetimi), `vehicle_selection_guest_test`.
5. **Araçlarım'da araç seçilince Hesapla sekmesine geçilir; araç kaydedilince Araçlarım'a geri dönülür.** Eski davranış (ekranı kapatmak, üstüne yeni Araçlarım açmak) sekme düzeninde boş ekrana veya çift ekrana yol açardı.
6. **Geri tuşu:** ilk basışta "Çıkmak için tekrar geri tuşuna bas" uyarısı çıkar, 3 saniye içinde ikinci basış uygulamadan çıkarır. Ayrı bir onay penceresi yok; "iki kez basınca çıkış onayı" böyle yorumlandı.
7. **Dokunulan ekranlarda küçük düzeltmeler:** harita ekranı konum beklenirken kapanırsa hata vermiyor; araç silme ve ana araç yapma hataları artık gösteriliyor; uzun araç adı kartta taşmıyor.

Uygulama sırasında bulunan hata: Dio 5.10 her isteği ayrı bir hata bölgesinde çalıştırıyor. Ortak yenileme hatayla bitince bekleyen ikinci istek sonsuza dek asılı kalıyordu. Hata artık değer olarak taşınıyor ve testi var.

## Açık sorular ve sorunlar

1. **Sunucu uykudayken ilk giriş veya kayıt zaman aşımına uğrayabilir.** 60 saniyelik süre prompt gereği yalnızca açılıştaki oturum denetiminde geçerli. Token yoksa açılışta sunucuya istek gitmez, bu yüzden giriş isteği 10–15 saniyelik normal süreyle ilk istek olur. Kullanıcı "Tekrar dene" görür.
2. **Mevcut harita, araç ve sonuç ekranlarındaki eski sabit Türkçe metinler duruyor.** Dil English seçilince bu ekranlar Türkçe kalır; yalnızca yeni metinler çevrildi. İlgili modül prompt'larında taşınmalı.
3. **Rota hataları genel metne düşüyor.** `ROUTE_NOT_FOUND` ve `ROUTING_UNAVAILABLE` Adım 7'nin listesinde olmadığı için `apiErrorText`'e eklenmedi.
4. **Yenileme yanıtı yolda kaybolursa kullanıcı yeniden giriş yapmak zorunda kalır.** Sunucu eski token'ı iptal etmiş olur ve ikinci kullanımı çalıntı sayar (`authentication.md` Bölüm 1 kural 3'ün sonucu).
5. **APK derlemesi eski Kotlin Gradle eklentisi uyarısını vermeye devam ediyor** (P03 açık notu).
6. **`docs/prompts/README.md` indeksinde P06 durumu "Taslak";** prompt istemediği için değiştirilmedi.
