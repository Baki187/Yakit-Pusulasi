# P11 Raporu
Tarih: 2026-12-22
Prompt sürümü: v1

Durum: **TAMAMLANDI** — K1–K11 geçti (K11 emülatör denemesi kullanıcı tarafından yapıldı).

## Adım sonuçları

| Adım | Sonuç (geçti / kaldı / atlandı) | Not |
|---|---|---|
| 1 Migration ve entity | geçti | V11; V1–V10 değişmedi |
| 2 Servisler | geçti | Fiyat yönetimi ve otomatik kaynak ayrı servislerde |
| 3 DTO, mapper, controller, ayarlar | geçti | `AdminController` silindi |
| 4 Backend testleri | geçti | F1–F7 dahil |
| 5 Mobil fiyat modülü | geçti | S11 yenilendi, S27 eklendi |
| 6 S04 ve S06 eklemeleri | geçti | Kullanılan fiyat, misafir özel fiyatı |
| 7 Zaman aşımı ve harita kaynağı | geçti | 60 sn / 30 sn; kaynak yazısı iki haritada da var |
| 8 Mobil testleri | geçti | |
| 9 `docs/05` Bölüm 6 | geçti | Yalnızca `FUEL_SYNC_UNAVAILABLE` satırı eklendi |
| 10 Doğrulama | geçti | Aşağıdaki tablo |
| 11 Emülatör denemesi | geçti | [İNSAN] Kullanıcı emülatörde denedi; sorun yok. |

## Kabul kriterleri

| K | Komut | Beklenen | Gerçekleşen | Sonuç |
|---|---|---|---|---|
| K1 | `mvn -q -DskipTests package` | Hatasız | Çıkış 0 | GEÇTİ |
| K2 | `mvn test` (ortam değişkensiz) | Başarısız 0 | `Tests run: 267, Failures: 0, Errors: 0, Skipped: 0` | GEÇTİ |
| K3 | `mvn verify -Pit` | Başarısız 0 | 267 birim + `Tests run: 141, Failures: 0, Errors: 0, Skipped: 0` | GEÇTİ |
| K4 | Gerçek veritabanıyla başlatma | 11 migration; 4 fiyat; kullanıcı sayısı aynı | `Successfully validated 11 migrations`, V11 uygulandı; `fuel_prices` 4; `users` önce 2, sonra 2 | GEÇTİ |
| K5 | `grep` (sabit URL) ve `grep` (`Map<String`) | Eşleşme yok | İkisinde de eşleşme yok | GEÇTİ |
| K6 | `flutter analyze` | `No issues found!` | `No issues found!` | GEÇTİ |
| K7 | `flutter test` | Başarısız 0 | `+212: All tests passed!` | GEÇTİ |
| K8 | `flutter build apk --debug --dart-define=...` | APK oluşur | `Built build\app\outputs\flutter-apk\app-debug.apk` | GEÇTİ |
| K9 | `grep` (sabit renk, sabit metin, `TileLayer`) | Sabit renk ve metin yok; her haritada kaynak yazısı | Eşleşme yok; tek `TileLayer` `route_map.dart`'ta, onu kullanan iki haritada da `MapAttribution` var | GEÇTİ |
| K10 | `git grep -c -F` (izlenmeyen dosyalar dahil) | Eşleşme yok | Eşleşme yok | GEÇTİ |
| K11 | Emülatör denemesi (İNSAN) | Adım 11'deki maddeler | Altı madde beklenen gibi (kullanıcı bildirimi) | GEÇTİ |

- **K2 ve K3 ilk denemede kaldı:** MapStruct, birim dönüşümünü bütün metin alanlarına uyguluyordu. Mapper düzeltildi; K1–K3 yeniden çalıştırıldı.
- **K7 ilk denemede kaldı (211 geçti, 1 kaldı):** S04 artık fiyat da istediği için bir testin sahte sunucusu uyarlandı; K6 ve K7 yeniden çalıştırıldı.
- **K3, kaynak kodun birebir kopyasında çalıştırıldı;** K1 ve K2 ile aynı anda koşup aynı `target` klasörüne yazmasınlar diye.
- **K4'te uygulama 18080 portunda, otomatik kaynak anahtarı boş olarak başlatıldı** ve denemeden sonra kapatıldı. V11 artık gerçek veritabanında uygulanmış durumda; dosyası değiştirilmemelidir.

### Entegrasyon senaryoları (`FuelPriceIT`)

| Senaryo | Test |
|---|---|
| F1 | `f1GuestReadsPrices` |
| F2 | `f2AdminUpdatesAndConfirms` |
| F3 | `f3InvalidUpdateIsRejected` (11 geçersiz gövde) |
| F4 | `f4UserCannotManagePrices` |
| F5 | `f5SyncWithoutKeyIsUnavailable` |
| F6 | `f6ConfirmingClearsStaleFlag` |
| F7 | `f7DeletedUpdaterBecomesNull` |

### Prompt'un istediği ek bilgiler

- **Backend testleri:** 267 birim (önceki 236), 141 entegrasyon (önceki 124).
- **Mobil testler:** 212 (önceki 190). Eski ekranı deneyen "fiyat sekmesi" testi kaldırıldı; yerini `fuel_prices_screen_test` aldı.
- **Backend dosyaları:** 14 yeni (9 ana, 5 test), 13 değişen, 1 silinen. Ayrıca kökteki `.env.example` değişti.
- **Mobil dosyaları:** 13 yeni (9 `lib`, 4 `test`), 32 değişen (26 `lib`, 6 `test`), 4 silinen.
- **Ekranlar:** toplam **19**. Kodlu 18: S01, S02, S03, S04 (eklemeler), S05, S06 (eklemeler), S07, S08, S09, S10, S11 (yenilendi), S17, S18, S19, S21, S25, S26, S27 (yeni). Kodu olmayan 1: misafir Hesap sekmesi.
- **Yeni bağımlılık yok.**

## Değişen ve oluşan dosyalar

- **Backend, yeni:** `V11__fuel_prices_admin.sql`, `AdminFuelController`, `AdminFuelPriceDto`, `AdminFuelPricesResponseDto`, `FuelPriceUpdateItemDto`, `DistinctFuelTypes`, `FuelSyncUnavailableException`, `FuelPriceChangedEvent`, `FuelPriceSyncService`
- **Backend, yeni test:** `FuelPriceIT`, `FuelPriceEventRecorder`, `FuelPriceServiceTest`, `FuelPriceSyncServiceTest`, `FuelPriceUpdateRequestDtoTest`
- **Backend, değişen:** `FuelController`, `FuelPriceResponseDto`, `FuelPriceUpdateRequestDto`, `FuelPrice`, `GlobalExceptionHandler`, `FuelPriceMapper`, `FuelPriceRepository`, `FuelPriceService`, `application.properties`, `README.md`, `GlobalExceptionHandlerTest`, `AbstractIntegrationTest`, `AdminUserIT`
- **Backend, silinen:** `AdminController`
- **Mobil, yeni:** `lib/features/fuel/` (8 dosya), `trip_price_section.dart`
- **Mobil, yeni test:** `fuel_prices_screen_test`, `admin_fuel_prices_screen_test`, `route_map_test`, `helpers/fuel_test_kit.dart`
- **Mobil, değişen `lib`:** `core/` (5), `features/auth` (1), `features/calculation` (11), `features/vehicle` (4), `l10n/` (5)
- **Mobil, değişen test:** `admin_shortcuts_test`, `api_exception_test`, `calculate_screen_test`, `result_screen_test`, `trip_form_provider_test`, `vehicle_selection_guest_test`
- **Mobil, silinen:** `fuel_price_screen.dart`, `core/models/models.dart`, `core/repositories/repositories.dart`, `core/providers/providers.dart` (son üçünde yalnızca yakıt fiyatı kodu kalmıştı)
- **Diğer:** `.env.example`, `docs/05-ui-ux-guidelines.md` (1 satır)

`docs/03`, `docs/04`, `docs/modules/` ve `docs/prompts/README.md` içindeki değişiklikler bu çalışmadan önce vardı; dokunulmadı. Commit atılmadı.

## Prompt'tan sapmalar ve sebepleri

1. **Listede olmayan dosyalar eklendi:** `DistinctFuelTypes` (aynı yakıt türünün iki kez gönderilmesini reddeder), `trip_price_section.dart` (S04'teki fiyat bölümü) ve test yardımcıları.
2. **Test veritabanı temizliği yakıt fiyatlarını yeniden yazar.** Yeni `updated_by` bağı yüzünden kullanıcı tablosunu boşaltmak `fuel_prices` tablosunu da boşaltıyor. Yalnızca testleri etkiler; `backend/README.md`'deki uyarı güncellendi.
3. **S04'e "Kullanılan fiyat" satırı eklendi.** Prompt buna dokunulmasını istiyor, ama ekranda böyle bir satır yoktu.
4. **Misafir özel fiyatı geçersizken "Hesapla" kapalıdır** ve hata alanın altında görünür; değer sessizce yok sayılmaz.
5. **Fiyatlar S04, S06 ve S11'de aynı biçimde yazılır:** `55,125 ₺/L` (TR), `₺55.125/L` (EN). Üçüncü ondalık yalnızca varsa görünür.

## Açık sorular ve sorunlar

1. **CollectAPI yanıt biçimi doğrulanamadı.** Gerçek anahtar olmadığı için istek atılmadı ve web aramasında resmî doküman bulunamadı. Önceki kodun adresi ve alan adları (`marka`, `benzin`, `motorin`, `lpg`) korundu. Anahtar alınınca S27'deki "Otomatik kaynaktan güncelle" ile bir kez denenmeli.
2. **S11'deki "X günden eski" sayısı sunucu ayarı değildir.** Herkese açık yanıtta eskime süresi yok; şeritte eskiyen fiyatların en yenisinin yaşı yazılır. Ayarın kendisi isteniyorsa yanıta `maxAgeDays` eklenmeli.
3. **Misafir özel fiyatı iki ondalığa yuvarlanır.** Ulusal fiyat üç ondalık tutarken hesaplama ucu özel fiyatı iki ondalığa yuvarlıyor (önceki davranış).
4. **Gerçek veritabanındaki dört fiyat da eski** (son güncelleme 2026-07-06). S27'den güncellenene kadar uyarı şeridi görünür.
