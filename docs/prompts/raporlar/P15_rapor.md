# P15 Raporu
Tarih: 2026-12-22
Prompt sürümü: v2 (v1 kodu üzerine yalnızca v2 farkları uygulandı)

Durum: **TAMAMLANDI** — K1–K9 geçti (K9 emülatör denemesi kullanıcı tarafından yapıldı).

## v2 farkları

| Fark | Durum | Not |
|---|---|---|
| S06 gidiş ve dönüş satırlarının yakıt etiketi | uygulandı | "Gidiş (yakıt)", "Dönüş (yakıt)" / "Outbound (fuel)", "Return (fuel)" |
| Veri eksik ve liste boşken yalnızca uyarı | uygulandı | "Bu rotada ücretli geçiş yok" artık yalnızca veri tamken yazılır |
| Paylaşım metninin eksik veri hâlleri | uygulandı | "(tahmini, eksik olabilir)"; liste boşsa "hesaplanamadı". Prompt İngilizcesini vermediği için "(estimated, may be incomplete)" ve "could not be calculated" kullanıldı |

## Adım sonuçları

| Adım | Sonuç (geçti / kaldı / atlandı) | Not |
|---|---|---|
| 1 Hesaplama modeli | geçti | Birleştirme ve en eski tarih `toll_lines.dart` içinde; toplama kuruş üzerinden |
| 2 S06 dökümü | geçti | |
| 3 Paylaşım ve S13 | geçti | S13 notu yalnızca aylık tutar görünürken çıkar |
| 4 Tarife altyapısı | geçti | |
| 5 S28 | geçti | Arama cihazda yapılır; `İ`, `I`, `ı`, `i` aynı sayılır |
| 6 Formlar | geçti | |
| 7 Kısayol, hata metni, yerelleştirme | geçti | TR ve EN |
| 8 Testler | geçti | HTTP sahte; gerçek ağ yok |
| 9 Doğrulama | geçti | Aşağıdaki tablo |
| 10 Emülatör denemesi | geçti | [İNSAN] Kullanıcı emülatörde denedi; sorun yok. |

## Kabul kriterleri

| K | Komut | Beklenen | Gerçekleşen | Sonuç |
|---|---|---|---|---|
| K1 | `flutter pub get`, `flutter gen-l10n` | Hatasız | İkisi de çıkış 0 | GEÇTİ |
| K2 | `flutter analyze` | `No issues found!` | `No issues found!` | GEÇTİ |
| K3 | `flutter test` | Başarısız 0 | `+323: All tests passed!` | GEÇTİ |
| K4 | `flutter build apk --debug --dart-define=...` | APK oluşur | `Built build\app\outputs\flutter-apk\app-debug.apk` | GEÇTİ |
| K5 | `grep` (sabit renk) ve `grep` (sabit metin) | Yalnızca `Colors.transparent`; sabit metin yok | İkisinde de eşleşme yok | GEÇTİ |
| K6 | `grep` (rol adı, `print`, `debugPrint`) | Eşleşme yok | Eşleşme yok | GEÇTİ |
| K7 | `git diff --stat -- pubspec.yaml ../backend` | Boş | Boş | GEÇTİ |
| K8 | `flutter test test/l10n_keys_test.dart` | Geçer | `+1: All tests passed!` | GEÇTİ |
| K9 | Emülatör denemesi (İNSAN) | Adım 10'daki altı madde | Altı madde beklenen gibi (kullanıcı bildirimi) | GEÇTİ |

v1'in ilk çalıştırmalarında üç sorun testlerin kendisindeydi (tek testte iki oturum açılması, simge etiketinin yanlış aranması, eksik import). K5'in deseni ilk başta `context.appColors.` yazımıyla da eşleşti; sabit renk yoktu, yazım projedeki diğer dosyalara uyduruldu. Tablo v2 kodunun sonuçlarıdır; K1–K8 yeniden çalıştırıldı.

### Prompt'un istediği ek bilgiler

- **Testler:** toplam **323**, yeni **41** (P15 öncesi 282; v1'de 39, v2'de 2). Kaldırılan test yok.
- **Dosyalar (`mobile_app/`):** 20 yeni (15 `lib`, 5 `test`), 20 değişen (15 `lib`, 5 `test`), silinen yok.
- **Uyarlanan testler:** `result_screen_test` (rozet artık kalemlerde tekrarlanmadığı için beklenen sayı 2'den 1'e indi; gidiş ve dönüş etiketleri v2'ye göre); örnek geçiş verileri yeni zorunlu alanları taşıyor.
- **Ekranlar:** toplam **24**. Kodlu 23: S01, S02, S03, S04, S05, S06 (döküm genişledi), S07, S08, S09, S10, S11, S12, S13, S14, S15, S17, S18, S19, S21, S25, S26, S27, S28 (yeni; iki formu ayrıca sayılmadı). Kodu olmayan 1: misafir Hesap sekmesi.

## Değişen ve oluşan dosyalar

- **Yeni, `lib/features/toll` (13):** `models/` (`toll_tariff`, `toll_point`, `toll_road`, `admin_tolls`), `services/toll_api.dart`, `providers/toll_providers.dart`, `utils/toll_format.dart`, `screens/` (`admin_tolls`, `toll_point_form`, `toll_road_form`), `widgets/` (`toll_tile`, `toll_form_state`, `toll_mapping_section`)
- **Yeni, diğer `lib` (2):** `calculation/utils/toll_lines.dart`, `core/widgets/date_field.dart`
- **Yeni, `test` (5):** `toll_lines`, `admin_tolls_screen`, `toll_forms`, `toll_layout` testleri; `helpers/toll_test_kit.dart`
- **Değişen, `lib` (15):** `admin_shortcuts.dart`, `api_error_text.dart`, `permission_provider.dart`, `route_cost_result.dart`, `toll_item.dart`, `share_service.dart`, `trip_format.dart`, `cost_breakdown_card.dart`, `fuel_log_form_screen.dart`, `monthly_cost_card.dart`, `l10n/` (5)
- **Değişen, `test` (5):** `admin_shortcuts_test`, `result_screen_test`, `route_detail_screen_test`, `share_service_test`, `helpers/calculation_test_kit.dart`

Backend'e, prompt dosyalarına ve girdi dokümanlarına dokunulmadı. Commit atılmadı.

## Prompt'tan sapmalar ve sebepleri

1. **`toll.md` Bölüm 2'de olmayan dosyalar:** `toll_tariff.dart` (iki tarifenin ortak alanları), `toll_format.dart` (form sınırları, arama), `toll_tile.dart`, `toll_form_state.dart` (iki formun ortak davranışı), `toll_mapping_section.dart`. Amaç, iki formda aynı kodu tekrarlamamak.
2. **Tarih alanı ortaklaştırıldı:** S15'in içindeki özel alan `core/widgets/date_field.dart`'a taşındı; S15'in davranışı aynı.
3. **Tarife tarihi kuralına iki ekleme:** ücret eski değerine dönünce eski tarih de döner; kullanıcının elle seçtiği tarih, ücret sonradan değişse de korunur.
4. **Tür alanı (köprü / tünel)** formun üst bölümünde, adın altında. Dokümanlar yerini belirtmiyor.
5. **Tarih seçici** 2000 ile gelecek yılın sonu arasında. Sunucuda sınır yok; ileri tarihli tarife girilebilsin diye bugünle sınırlanmadı.

## Açık sorular ve sorunlar

v1'deki 1–3. maddeler v2 ile kapandı.

1. **Tarih biçimi:** `05` Bölüm 9 "19 Ara 2026" der, prompt "1 Ocak 2026" yazar. Tarife tarihlerinde prompt'taki uzun biçim, son güncelleme tarihinde kısa biçim kullanıldı.
2. **Simgeler:** Material simge setinde köprü simgesi yok; köprüde `architecture`, tünelde `subway`, otoyolda `add_road` kullanıldı. Tür adı ekran okuyucuya da verilir. Emülatörde göz atılmalı.
