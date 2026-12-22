# P13 Raporu
Tarih: 2026-12-22
Prompt sürümü: v2 (v1 kodu üzerine yalnızca v2 farkları uygulandı)

Durum: **TAMAMLANDI** — K1–K9 geçti (K9 emülatör denemesi kullanıcı tarafından yapıldı).

## v2 farkları

| Fark | Durum | Not |
|---|---|---|
| S06'dan kaydedilen rotanın aylık tutarı S13'te hemen görünür | uygulandı | Kaydedilen sonucun toplamı bu oturumdaki hesaplama sayılır; tutar istemcide `monthly_cost.dart` formülüyle bulunur, ek istek atılmaz |
| Araçsız rotada araç seçimi yalnızca düğmeyi etkinleştirir | zaten sağlanıyordu | |
| Araç değişince aylık tutar silinir | zaten sağlanıyordu | S06'dan gelen tutar için de test edildi |
| Gezinme renkleri ve kontrast testi (P03 v3) | uygulandı | `app_theme.dart`, `theme_test.dart` |

Yeni 6 testin 4'ü düzeltmeden önce çalıştırıldığında kaldı, sonra geçti. Diğer 2'si (`onSecondaryContainer` / `secondaryContainer` kontrastı) önceki renklerle de geçiyordu.

## Adım sonuçları

| Adım | Sonuç (geçti / kaldı / atlandı) | Not |
|---|---|---|
| 1 Yetkiler ve gezinme | geçti | Beş sekme; Rotalar ve Defter ilk açılışta oluşur. 360 dp'de etiketler gerçek Roboto genişliğiyle TR ve EN ölçüldü |
| 2 Kayıtlı rotalar altyapısı | geçti | |
| 3 S06 kaydetme | geçti | |
| 4 S12 | geçti | |
| 5 S13 | geçti | |
| 6 Yakıt defteri altyapısı | geçti | |
| 7 S14 | geçti | |
| 8 S15 | geçti | |
| 9 Hata metinleri ve yerelleştirme | geçti | 4 hata kodu; TR ve EN |
| 10 Testler | geçti | HTTP sahte; gerçek ağ yok |
| 11 Gezinme renkleri ve doğrulama | geçti | Seçili simge / gösterge ≥ 4,5; alt çubuk ve yan rayda çizilen simge renkleri iki temada ölçüldü |
| 12 Emülatör denemesi | geçti | [İNSAN] Kullanıcı emülatörde denedi; sorun yok. |

## Kabul kriterleri

| K | Komut | Beklenen | Gerçekleşen | Sonuç |
|---|---|---|---|---|
| K1 | `flutter pub get`, `flutter gen-l10n` | Hatasız | İkisi de çıkış 0 | GEÇTİ |
| K2 | `flutter analyze` | `No issues found!` | `No issues found!` | GEÇTİ |
| K3 | `flutter test` | Başarısız 0 | `+282: All tests passed!` | GEÇTİ |
| K4 | `flutter build apk --debug --dart-define=...` | APK oluşur | `Built build\app\outputs\flutter-apk\app-debug.apk` | GEÇTİ |
| K5 | `grep` (sabit renk) ve `grep` (sabit metin) | Yalnızca `Colors.transparent`; sabit metin yok | İkisinde de eşleşme yok | GEÇTİ |
| K6 | `grep` (rol adı, `print`, `debugPrint`) | Eşleşme yok | Eşleşme yok | GEÇTİ |
| K7 | `git diff --stat -- pubspec.yaml ../backend` | Boş | Boş | GEÇTİ |
| K8 | `flutter test test/l10n_keys_test.dart` | Geçer | `+1: All tests passed!` | GEÇTİ |
| K9 | Emülatör denemesi (İNSAN) | Adım 12'deki yedi madde | Beklenen gibi (kullanıcı bildirimi) | GEÇTİ |

Tablo v2 kodunun sonuçlarıdır; K1–K8 yeniden çalıştırıldı.

v1'de testlerin ilk çalıştırmasında 9 test kalmıştı. İkisi koddaki sorunu gösterdi ve düzeltildi: araçlar yüklenirken rota listesi iki kez isteniyordu; grafik çubuklarının ekran okuyucu etiketleri tek etikette birleşiyordu. Kalanlar testlerin kendi hatasıydı.

### Prompt'un istediği ek bilgiler

- **Testler:** toplam **282**, yeni **70** (P13 öncesi 212; v1'de 64, v2'de 6). Kaldırılan test yok.
- **Dosyalar (`mobile_app/`):** 31 yeni (23 `lib`, 8 `test`), 18 değişen (15 `lib`, 3 `test`), silinen yok.
- **Uyarlanan testler:** `home_shell_test` (kullanıcı sekmeleri üçten beşe çıktı) ve `helpers/auth_test_kit` (sahte kullanıcıya iki yeni yetki).
- **Ekranlar:** toplam **23**. Kodlu 22: S01, S02, S03, S04, S05, S06 (Kaydet eklendi), S07, S08, S09, S10, S11, S12 (yeni), S13 (yeni), S14 (yeni), S15 (yeni), S17, S18, S19, S21, S25, S26, S27. Kodu olmayan 1: misafir Hesap sekmesi.

## Değişen ve oluşan dosyalar

- **Yeni, `lib/features/route` (12):** `models/` (2), `services/route_api.dart`, `providers/saved_routes_provider.dart`, `utils/monthly_cost.dart`, `screens/` (2), `widgets/` (5)
- **Yeni, `lib/features/fuel_log` (11):** `models/` (3), `services/fuel_log_api.dart`, `providers/fuel_log_providers.dart`, `utils/fuel_log_format.dart`, `screens/` (2), `widgets/` (3)
- **Yeni, `test` (8):** `save_route_sheet`, `saved_routes_screen`, `route_detail_screen`, `fuel_log_screen`, `fuel_log_form_screen`, `monthly_cost`, `route_fuel_log_layout` testleri; `helpers/route_fuel_log_test_kit.dart`
- **Değişen, `lib` (15):** `app_theme.dart` (v2), `home_shell.dart`, `home_tab.dart`, `api_error_text.dart`, `permission_provider.dart`, `login_required_sheet.dart`, `trip_form_provider.dart`, `calculate_screen.dart`, `result_screen.dart`, `value_row.dart`, `l10n/` (5)
- **Değişen, `test` (3):** `theme_test.dart` (v2), `home_shell_test.dart`, `helpers/auth_test_kit.dart`

Backend'e, prompt dosyalarına ve girdi dokümanlarına dokunulmadı. Commit atılmadı.

## Prompt'tan sapmalar ve sebepleri

1. **Listede olmayan üç `lib` dosyası:** `days_per_week_selector.dart` (gün seçici S06 ve S13'te ortak), `vehicle_picker_sheet.dart` (S13 araç seçimi), `fuel_log_format.dart` (km biçimi ve form sınırları).
2. **`value_row.dart` değişti:** kısa değerler satırın ortasında kalıyordu, artık sağa yaslı (`05` Bölüm 7.2). S06'daki satırları da etkiler.
3. **`requireSignIn` isteğe bağlı bir mesaj alıyor:** S06'da "Rotalarını kaydetmek için giriş yap." yazar (`05` Bölüm 3.2). Diğer çağrılar aynı.
4. **Kaydetme sayfasındaki diğer hatalar** (ör. ağ) snackbar yerine sayfanın içinde gösterilir; yazılan ad kaybolmaz.
5. **Gerçek tüketim sınır dışıysa** (yüzde −50…100 dışında) genel hata yerine "Gerçek tüketim fabrika değerinden çok farklı; kayıtlarını kontrol et." yazar (`fuel-log.md` Bölüm 5 kural 6).
6. **Araç değişince de yenileme yapılır:** araç adı veya listesi değişince S12, aracın yakıtı veya tüketimi değişince S14 istatistiği yeniden istenir. Aksi hâlde eski ad ve eski öneri görünürdü.

## Açık sorular ve sorunlar

v1'deki 1–4. maddeler v2 ile kapandı.

1. **Araçsız kaydedilen rotada da aylık tutar görünür.** Misafirin kaydedilmemiş aracıyla yapılan hesaplama kaydedilince tutar o araca aittir. Prompt "kaydedilen sonucun toplamı" dediği için istisna yapılmadı; araç seçilince tutar silinir.
2. **"X gün sonra silinecek" cihazın takvimine göredir.** Sunucu saati saat dilimi bilgisi taşımadığından gece yarısına yakın bir gün oynayabilir.
