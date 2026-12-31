# P10 Raporu
Tarih: 2026-12-22
Prompt sürümü: v1

Durum: **TAMAMLANDI** — K1–K10 geçti (K10 emülatör denemesi kullanıcı tarafından yapıldı).

## Adım sonuçları

| Adım | Sonuç (geçti / kaldı / atlandı) | Not |
|---|---|---|
| 1 Paketler | geçti | `share_plus`, `url_launcher` eklendi, `geocoding` kaldırıldı, `<queries>` girdisi eklendi (sapma 1) |
| 2 Modeller | geçti | |
| 3 Servisler | geçti | |
| 4 Provider'lar | geçti | |
| 5 Widget'lar | geçti | |
| 6 Ekranlar | geçti | S04, S05, S06 ve paylaşım metni |
| 7 Gezinme ve temizlik | geçti | Eski dosyalar kaldırıldı (sapma 2) |
| 8 Hata metinleri ve yerelleştirme | geçti | 4 hata kodu; TR ve EN |
| 9 Testler | geçti | HTTP, konum, paylaşım, bağlantı açıcı ve harita karosu sahte |
| 10 Doğrulama | geçti | Aşağıdaki tablo |
| 11 Emülatör denemesi | geçti | [İNSAN] Kullanıcı emülatörde denedi; sorun yok. |

## Kabul kriterleri

| K | Komut | Beklenen | Gerçekleşen | Sonuç |
|---|---|---|---|---|
| K1 | `flutter pub get`, `flutter gen-l10n` | Hatasız | İkisi de çıkış 0 | GEÇTİ |
| K2 | `flutter analyze` | `No issues found!` | `No issues found!` | GEÇTİ |
| K3 | `flutter test` | Başarısız 0 | `+190: All tests passed!` | GEÇTİ |
| K4 | `flutter build apk --debug --dart-define=...` | APK oluşur | `Built build\app\outputs\flutter-apk\app-debug.apk` | GEÇTİ |
| K5 | `ls` (eski dosyalar) ve `grep` (eski modeller) | Dosya ve eşleşme yok | Dosyalar yok, eşleşme yok | GEÇTİ |
| K6 | `grep` (nominatim, osrm) | Eşleşme yok | Eşleşme yok | GEÇTİ |
| K7 | `grep` (sabit renk) ve `grep` (sabit metin) | Yalnızca `Colors.transparent`; sabit metin yok | İkisinde de eşleşme yok | GEÇTİ |
| K8 | `grep` (`print`, `debugPrint`) | Eşleşme yok | Eşleşme yok | GEÇTİ |
| K9 | `flutter test test/l10n_keys_test.dart` | Geçer | `+1: All tests passed!` | GEÇTİ |
| K10 | Emülatör denemesi (İNSAN) | Adım 11'deki yedi madde | Yedi madde ve paylaşım denemesi beklenen gibi (kullanıcı bildirimi) | GEÇTİ |

K7'nin renk araması ilk çalıştırmada `context.appColors.` kullanımlarını buldu (sabit renk değildi). Yazım düzeltildi; ardından K1–K4, K7'nin renk araması ve K9 yeniden çalıştırıldı.

### Prompt'un istediği ek bilgiler

- **Testler:** toplam **190**, yeni **41** (önceki 149).
- **Dosyalar (`mobile_app/`):** 37 yeni (30 `lib`, 7 `test`), 19 değişen, 4 silinen.
- **Paketler:** `share_plus` `^12.0.2` ve `url_launcher` `^6.3.3` eklendi; `geocoding` kaldırıldı.
- **Uyarlanan testler:** `home_shell_test` (harita bileşeninin yeni adı; "Araçlarım" metni artık iki yerde olduğu için sekme ayrıca belirtildi) ve `login_required_sheet_test` (sapma 6). Kaldırılan test yok.
- **Ekranlar:** toplam **18**. Kodlu 17: S01 Açılış, S02 Giriş, S03 Kayıt, S04 Hesapla (yenilendi), S05 Adres arama (yeni), S06 Sonuç (yenilendi), S07 Araç seçimi, S08 Araçlarım, S09 Araç düzenle, S10 Araç öner, S11 Yakıt fiyatları, S17 Profil, S18 Parola değiştir, S19 Ayarlar, S21 Hesabı sil, S25 Araç önerileri, S26 Katalog yönetimi. Kodu olmayan 1: misafir Hesap sekmesi. S05'in "Haritadan seç" alt ekranı ayrıca sayılmadı.

## Değişen ve oluşan dosyalar

- **Yeni, `lib/features/calculation`:** `models/` (9), `services/` (6), `providers/` (3), `utils/` (1), `widgets/` (7), `screens/` (3)
- **Yeni, `lib/core`:** `navigation/home_tab.dart`
- **Yeni, `test`:** 6 test dosyası, `helpers/calculation_test_kit.dart`
- **Değişen, `lib`:** `app.dart`, `models.dart`, `home_shell.dart`, `api_error_text.dart`, `providers.dart`, `repositories.dart`, `status_banner.dart`, `fuel_price_screen.dart`, `l10n/` (5)
- **Değişen, diğer:** `AndroidManifest.xml`, `pubspec.yaml`, `pubspec.lock`, `auth_test_kit.dart`, `home_shell_test.dart`, `login_required_sheet_test.dart`
- **Silinen:** `map_screen.dart`, `address_search_bar.dart`, `route_result_screen.dart`, `geocoding_service.dart`

Backend'e dokunulmadı. Commit atılmadı.

## Prompt'tan sapmalar ve sebepleri

1. **`share_plus` en yeni sürüm değil.** En yeni kararlı sürüm 13.3.1; mevcut paketlerin sürüm kısıtlarıyla kurulabilen en yeni sürüm 12.0.2. 13.x için başka paketlerin ana sürümünü yükseltmek gerekirdi.
2. **Hesaplama öncesi fiyat ekranı (`RouteFuelPriceScreen`) da kaldırıldı.** Prompt'ta adı geçmiyor; ama kaldırılması istenen modellere ve sonuç ekranına bağlıydı ve yeni akışta yeri yok. S11 Yakıt fiyatları duruyor.
3. **Prompt'ta adı geçmeyen altı `lib` dosyası eklendi:** `trip_form.dart` (form modeli), `location_service.dart` (sahte konum için arayüz), `my_location_button.dart` (S04 ve S05'te ortak), `value_row.dart` (sonuç satırı), `trip_format.dart` (para, mesafe, süre biçimi), `home_tab.dart` (paylaşımın sekme değiştirebilmesi için).
4. **`StatusBanner`'a isteğe bağlı düğme eklendi;** "Tekrar dene"li hata şeridi için.
5. **Konum izninden önce açıklama penceresi çıkar** (`05` Bölüm 11). Eski ekran açılışta kendiliğinden izin istiyordu; artık yalnızca "Konumum"a dokununca istenir.
6. **`login_required_sheet_test` artık S07'deki "Aracım listede yok" yolunu kullanır.** Eski haritadaki misafir "Araçlarım" kısayolu kalktı; kısayol artık yalnızca girişli kullanıcıda var.
7. **Araç değişince de haritadaki eski rota silinir.** Prompt yalnızca formu anıyor; sonuç araca da bağlı olduğu için aynı kural uygulandı.
8. **Listede olmayan bir test dosyası eklendi:** `shared_location_listener_test`. Taşma denetimi (360×640 ve 800×360, metin %100 ve %200) `calculate_screen_test` içindedir ve S04 ile S06'yı kapsar.

## Açık sorular ve sorunlar

1. **Zaman aşımı, uyanan sunucu için kısa.** `03` Bölüm 3.2 bağlantı için 60 sn, yanıt için 30 sn diyor; `api_client.dart`'ta 10 ve 15 sn yazıyor. Sunucu uykudaysa "Sunucu uyanıyor" şeridinden kısa süre sonra ağ hatası çıkabilir. Prompt kapsamında olmadığı için değiştirilmedi.
2. **Misafir özel yakıt fiyatı giremez.** Eski fiyat ekranı kalktı; özel fiyat yalnızca kayıtlı araçta (S09) var. Misafirde `FUEL_PRICE_MISSING` metnindeki "araç ayarlarından" önerisi bu yüzden karşılıksız kalır.
3. **TR para biçimi iki dokümanda farklı:** `05` Bölüm 9 `₺1.234,56`, prompt `1.871,03 ₺`. Prompt'taki biçim uygulandı.
4. **S11 eski sayı ve tarih biçimini kullanır** (`55.50 ₺/L`); yakıt fiyatı modülüne bırakıldı.
5. **Haritada OpenStreetMap kaynak yazısı yok.** OSM kullanım koşulları bunu ister; prompt'ta yer almadığı için eklenmedi, yayından önce gerekir.
6. **Gidiş-dönüşte harita bağlantıları yalnızca gidişi açar;** prompt'taki bağlantı biçiminde dönüş yok.
7. **Paylaşım dinleyicisi yalnızca Android'de çalışır** (önceki davranış korundu). Eklentinin kendisi testte çalıştırılmadı; emülatörde Google Maps'ten paylaşımla denenmesi yararlı olur (adım 11'de yok).
8. **Çalışma sırasında `P09_backend-calculation.md` ve `P10_mobile-calculation.md` dosyalarının Bölüm 1 metni değişti.** Bu değişiklikleri ajan yapmadı ve dokunmadı.
