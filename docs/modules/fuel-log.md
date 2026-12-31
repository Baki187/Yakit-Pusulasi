# Modül: Yakıt Defteri (`fuel-log`)

Sürüm 1.0 — 22 Aralık 2026. Kapsadığı gereksinimler: FR-LOG-01..05. Tablo: `04-database-design.md` Bölüm 4.5
(`fuel_logs`).

## 1. Amaç ve kapsam

Kullanıcı aracına yaptığı yakıt alımlarını (tarih, yakıt türü, miktar, tutar, kilometre sayacı, depo doldu mu)
kaydeder. Ardışık "depo doldu" kayıtlarından aracın gerçek ortalama tüketimi hesaplanır; sistem bu değeri araç
tüketimi olarak kullanmayı önerir ve kullanıcı onaylarsa aracın kişisel tüketimi güncellenir. Aylık yakıt
harcaması özeti gösterilir.

## 2. Veri modelleri

**Backend** (`com.yolhesaplayici`):

| Katman | Sınıf |
|---|---|
| `entity` | `FuelLog` |
| `repository` | `FuelLogRepository` |
| `dto` | `FuelLogRequestDto`, `FuelLogResponseDto`, `FuelStatsResponseDto`, `MonthlyFuelSummaryDto`, `ApplyRealConsumptionResponseDto` |
| `mapper` | `FuelLogMapper` |
| `service` | `FuelLogService`, `RealConsumptionCalculator` |
| `controller` | `FuelLogController` (`/api/me/fuel-logs`, `/api/me/vehicles/{vehicleId}/fuel-stats`, `/api/me/vehicles/{vehicleId}/apply-real-consumption`) |

**Mobil** (`lib/features/fuel_log/`):

| Klasör | Dosya |
|---|---|
| `models/` | `fuel_log.dart`, `fuel_stats.dart`, `monthly_fuel_summary.dart` |
| `services/` | `fuel_log_api.dart` |
| `providers/` | `fuel_log_providers.dart` |
| `screens/` | `fuel_log_screen.dart` (S14), `fuel_log_form_screen.dart` (S15) |
| `widgets/` | `fuel_log_tile.dart`, `real_consumption_card.dart`, `monthly_spend_chart.dart` |

## 3. Veritabanı tabloları

`fuel_logs` (`04` Bölüm 4.5), kayıtlı rotalarla aynı migration **V12**. Kısıt adları: `chk_fuel_logs_type`,
`chk_fuel_logs_liters`, `chk_fuel_logs_cost`, `chk_fuel_logs_odometer`; indeks `idx_fuel_logs_vehicle_date`.
`user_vehicle_id` `ON DELETE CASCADE`: araç silinince kayıtları silinir.

## 4. Ekranlar

| Ekran | Dosya | Rol | Davranış |
|---|---|---|---|
| S14 Yakıt defteri | `fuel_log_screen.dart` | U | Üstte araç seçici (ana araç varsayılan); gerçek tüketim kartı (değer, hesaplandığı aralık sayısı ve mesafe, aracın etkin tüketimiyle fark yüzdesi, "Bu değeri kullan" düğmesi; veri yetersizse açıklama: "Gerçek tüketim için en az iki 'depo doldu' kaydı gerekir"); aylık harcama grafiği (son 6 ay, çubuk, tutar etiketiyle); kayıt listesi (tarih azalan; tarih, yakıt rozeti, miktar, tutar, km, depo doldu işareti); "Kayıt ekle" (FAB). Boş: "İlk yakıt alımını ekle". Alt gezinmede "Defter" sekmesi (`FUEL_LOG_OWN_MANAGE`). Aracı olmayan kullanıcıya "Önce bir araç ekle" ve Araçlarım bağlantısı |
| S15 Yakıt kaydı ekle/düzenle | `fuel_log_form_screen.dart` | U | Araç, tarih (bugün varsayılan, ileri tarih seçilemez), yakıt türü (araca izinli türler; varsayılan aktif yakıt), miktar (L veya kWh), tutar (₺), birim fiyat önizlemesi (tutar / miktar), km sayacı (önceki kaydın değeri ipucu olarak), "Depo doldu" anahtarı; düzenlemede sil. Alan doğrulaması ve sunucu hatası alan altında |

## 5. Kullanıcı işlemleri ve iş kuralları

1. **Kayıt:** araç kullanıcının olmalı (`404`). Tarih 2000-01-01 ile bugün arasında. Yakıt türü aracın fabrika
   türüne göre izinli olmalı (`FuelTypeValidator`). Miktar 0 < x ≤ 200 (L veya kWh, 2 ondalık), tutar 0 ≤ x ≤ 100 000
   (2 ondalık), km sayacı 0 ≤ x ≤ 2 000 000.
2. **Km tutarlılığı:** aynı araçta, tarihe göre (aynı tarihte oluşturulma sırasına göre) kendinden önceki kaydın
   km değerinden küçük veya sonraki kaydınkinden büyük olamaz (`400`, alan `odometerKm`).
3. **Listeleme:** `vehicleId?`, `from?`, `to?`, `page`, `size` (varsayılan 20, en çok 100); tarih azalan.
   `PageResponseDto<FuelLogResponseDto>`.
4. **Gerçek tüketim** (`RealConsumptionCalculator`, FR-LOG-03): yalnızca aracın **aktif yakıt türündeki**
   kayıtlar kullanılır (ör. LPG'li araçta benzin alımları hesap dışı). Kayıtlar km sayacına göre sıralanır.
   Ardışık iki "depo doldu" kaydı A ve B bir **aralık** oluşturur: mesafe = B.km − A.km, yakıt = A'dan sonraki
   (A hariç) B'ye kadar (B dahil) kayıtların miktar toplamı. Mesafesi 50 km'den kısa aralıklar atlanır.
   Gerçek tüketim = Σyakıt / Σmesafe × 100 (2 ondalık). Hiç aralık yoksa veya toplam mesafe 100 km'den azsa
   `null`.
   PHEV araçta aktif yakıt `electric` ise gerçek tüketim hesaplanmaz (`null`): km sayacı benzinle gidilen yolu
   da içerir ve yüzde düzeltme benzin tüketimine uygulanır.
5. **Öneri** (FR-LOG-04): istatistik yanıtı gerçek tüketimi, aracın etkin birleşik tüketimini
   (`(etkin_şehir + etkin_otoyol) / 2`; LPG aktifse ×1,20 dahil) ve farkı (%) döndürür. Fark %5'ten büyükse
   `suggestApply = true`.
6. **Uygulama:** `apply-real-consumption` aracın tüketimini gerçek değere göre ayarlar:
   `yüzde = (gerçek / (fabrika_birleşik × lpg_katsayısı) − 1) × 100` (fabrika birleşik = fabrika şehir ve otoyol
   ortalaması; LPG aktifse katsayı 1,20, değilse 1); sonuç −50…100 aralığındaysa aracın
   `consumption_adjustment_percent` alanına yazılır ve doğrudan tüketim alanları temizlenir (şehir/otoyol oranı
   korunur). Aralık dışındaysa `400` ("Gerçek tüketim fabrika değerinden çok farklı; kayıtlarını kontrol et").
   Gerçek tüketim yoksa `409 REAL_CONSUMPTION_UNAVAILABLE`.
7. **Aylık özet** (FR-LOG-05): `months` 1–24 (varsayılan 6); son N takvim ayı, eskiden yeniye. Her ayda
   `month` (`YYYY-MM`), `totalCostTl` ve `logCount` (aracın tüm yakıt türleri), `totalAmount` (yalnızca aracın
   aktif yakıt türü; litre ile kWh, LPG ile benzin toplanmaz). Verisi olmayan ay `0` ile döner.

## 6. API detayları

| Metot ve yol | Yetki | İstek | Yanıt |
|---|---|---|---|
| `GET /api/me/fuel-logs` | `FUEL_LOG_OWN_MANAGE` | `vehicleId?`, `from?`, `to?`, `page`, `size` | 200 `PageResponseDto<FuelLogResponseDto>` |
| `POST /api/me/fuel-logs` | `FUEL_LOG_OWN_MANAGE` | `FuelLogRequestDto` | 201 |
| `PUT /api/me/fuel-logs/{id}` | `FUEL_LOG_OWN_MANAGE` | `FuelLogRequestDto` | 200 |
| `DELETE /api/me/fuel-logs/{id}` | `FUEL_LOG_OWN_MANAGE` | — | 204 |
| `GET /api/me/vehicles/{vehicleId}/fuel-stats` | `FUEL_LOG_OWN_MANAGE` | `months?` | 200 `FuelStatsResponseDto` |
| `POST /api/me/vehicles/{vehicleId}/apply-real-consumption` | `FUEL_LOG_OWN_MANAGE` + `VEHICLE_OWN_MANAGE` | — | 200 `ApplyRealConsumptionResponseDto` |

DTO alanları:

- `FuelLogRequestDto`: `userVehicleId`, `fueledAt` (`YYYY-MM-DD`), `fuelType`, `liters`, `totalCostTl`, `odometerKm`, `isFullTank`.
- `FuelLogResponseDto`: istek alanları + `id`, `unit` (`L`/`kWh`), `unitPriceTl` (tutar / miktar, 3 ondalık), `createdAt`.
- `FuelStatsResponseDto`: `userVehicleId`, `activeFuelType`, `unit`, `realConsumption?`, `intervalCount`, `intervalDistanceKm`, `effectiveCombinedConsumption`, `differencePercent?`, `suggestApply`, `monthly` (`MonthlyFuelSummaryDto[]`: `month`, `totalCostTl`, `totalAmount`, `logCount`).
- `ApplyRealConsumptionResponseDto`: `vehicle` (`UserVehicleResponseDto`), `appliedAdjustmentPercent`.

## 7. Authentication ve Authorization

Tüm uçlar `FUEL_LOG_OWN_MANAGE`; uygulama ucu ayrıca `VEHICLE_OWN_MANAGE` (araç değiştiği için). Kaynak sahibi
token'daki kullanıcıdır; başkasının kaydı veya aracı `404`.

## 8. Hata yönetimi ve doğrulama

| HTTP | `error` | Durum |
|---|---|---|
| 400 | `INVALID_REQUEST` | Alan doğrulaması, izinsiz yakıt türü, km tutarsızlığı, uygulanacak yüzde aralık dışı |
| 404 | `RESOURCE_NOT_FOUND` | Kayıt veya araç yok / başkasının |
| 409 | `REAL_CONSUMPTION_UNAVAILABLE` | Gerçek tüketim hesaplanamıyor |

Mobil metin (`05` Bölüm 6'ya eklenir): `REAL_CONSUMPTION_UNAVAILABLE` "Gerçek tüketim için yeterli 'depo doldu' kaydı yok."

## 9. Diğer modüllerle ilişkiler

| Modül | İlişki |
|---|---|
| Araç | Kayıtlar araca bağlı; araç silinince silinir; öneri uygulanınca `consumption_adjustment_percent` güncellenir (`ConsumptionResolver` kuralları) |
| Hesaplama | Güncellenen etkin tüketim sonraki hesaplamalarda kullanılır |
| Kimlik | Hesap silinince kayıtlar silinir |

## 10. Beklenen test senaryoları

Backend birim (`RealConsumptionCalculator`): iki depo doldu kaydı (tek aralık), arada kısmi alım, üç kayıt iki
aralık, 50 km'den kısa aralık atlanır, LPG'li araçta benzin kayıtları hariç, veri yetersiz → `null`; uygulama
yüzdesi (benzin, LPG ×1,20, aralık dışı).

Backend entegrasyon (`*IT`):

| # | Senaryo | Beklenen |
|---|---|---|
| L1 | Kayıt ekle, listele (sayfalı, araca göre), düzenle, sil | 201 / 200 / 200 / 204 |
| L2 | İleri tarih; izinsiz yakıt türü; km geri gitmiş | 400 |
| L3 | Başkasının aracına kayıt; başkasının kaydı | 404 (`security/authorization.md` T13) |
| L4 | Gerçek tüketim (ör. 600 km'de 42 L → 7,00) ve `suggestApply` | Doğru değer |
| L5 | Öneriyi uygula | Araçta yüzde düzeltme; `effectiveConsumption*` güncel; doğrudan değerler boş |
| L6 | Veri yetersizken uygula | 409 `REAL_CONSUMPTION_UNAVAILABLE` |
| L7 | Aylık özet, verisiz ay | `0` değerli ay |
| L8 | Araç silinince kayıtlar | Kalmaz |

Mobil: S15 doğrulaması (ileri tarih, km ipucu, birim fiyat önizlemesi), S14 araç seçici, gerçek tüketim kartının
üç hâli (yetersiz, öneri var, öneri yok), "Bu değeri kullan" sonrası araç bilgisinin yenilenmesi, boş durum.

## 11. Kodlama standartları ve mimari kurallar

`07-coding-standards.md` geçerlidir. Bu modüle özgü kararlar:

1. Miktar ve tutar `BigDecimal`, 2 ondalık; birim fiyat 3 ondalık; `HALF_UP`.
2. Tüketim formülleri yalnızca `RealConsumptionCalculator`'da; araç güncellemesi araç modülünün servisi üzerinden.
3. Grafik `05` Bölüm 7.2 kurallarıyla (en çok üç seri, renk dışında etiket); yeni grafik paketi eklenmez, çubuklar widget'larla çizilir.
4. Migration kayıtlı rotalarla ortak (V12).
