# Modül: Yakıt Fiyatı (`fuel`)

Sürüm 1.0 — 22 Aralık 2026. Kapsadığı gereksinimler: FR-FUEL-01..04; FR-FUEL-06 isteğe bağlı otomatik
kaynak olarak. FR-FUEL-05 (il bazlı fiyat, C katmanı) kapsam dışıdır. Tablo: `04-database-design.md` Bölüm 4.3.

## 1. Amaç ve kapsam

Benzin, motorin, LPG ve elektrik için tek bir ulusal güncel fiyat tutulur. Herkes fiyatları ve son güncelleme
tarihini görür; fiyat belirlenen günden eskiyse uyarı gösterilir. Yönetici fiyatları bir ekrandan günceller
veya (anahtar tanımlıysa) otomatik kaynaktan çeker. Fiyat değişikliği bir uygulama olayı olarak yayınlanır;
bildirim modülü bu olayı dinleyerek zam/indirim bildirimi üretir. Kullanıcıya özel fiyat araç modülündedir
(kayıtlı araç) veya hesaplama isteğindedir (misafir).

## 2. Veri modelleri

**Backend** (`com.yolhesaplayici`):

| Katman | Sınıf |
|---|---|
| `entity` | `FuelPrice` |
| `repository` | `FuelPriceRepository` |
| `dto` | `FuelPriceResponseDto`, `AdminFuelPriceDto`, `AdminFuelPricesResponseDto`, `FuelPriceUpdateItemDto`, `FuelPriceUpdateRequestDto` |
| `mapper` | `FuelPriceMapper` |
| `service` | `FuelPriceService`, `FuelPriceSyncService` (otomatik kaynak), `FuelPriceChangedEvent` (olay kaydı) |
| `controller` | `FuelController` (`/api/fuel`), `AdminFuelController` (`/api/admin/fuel`) |
| `exception` | `FuelSyncUnavailableException` |

**Mobil** (`lib/features/fuel/`):

| Klasör | Dosya |
|---|---|
| `models/` | `fuel_price.dart`, `admin_fuel_prices.dart` |
| `services/` | `fuel_api.dart` |
| `providers/` | `fuel_price_providers.dart` |
| `screens/` | `fuel_prices_screen.dart` (S11), `admin_fuel_prices_screen.dart` (S27) |
| `widgets/` | `fuel_price_card.dart`, `stale_price_banner.dart` |

## 3. Veritabanı tabloları

`fuel_prices` (`04` Bölüm 4.3). Migration **V11** (`V11__fuel_prices_admin.sql`): `updated_by` (FK →
`users`, `ON DELETE SET NULL`) eklenir; `chk_fuel_prices_type` (`fuel_type IN ('petrol','diesel','lpg','electric')`),
`chk_fuel_prices_positive` (`price_tl > 0`); `updated_at` `NOT NULL`. Dört satır (V3 seed) her zaman vardır;
satır eklenmez ve silinmez. Fiyat geçmişi tutulmaz.

## 4. Ekranlar

| Ekran | Dosya | Rol | Davranış |
|---|---|---|---|
| S11 Yakıt fiyatları | `fuel_prices_screen.dart` | G | Dört kart (benzin, motorin, LPG, elektrik): yakıt rozeti (renk + simge + ad), fiyat ve birim (₺/L, ₺/kWh), son güncelleme (göreli tarih, ör. "3 gün önce"); fiyatlardan biri eskiyse üstte sarı uyarı şeridi ("Fiyatlar X günden eski olabilir; hesaplamada kendi fiyatını girebilirsin"); aşağı çekerek yenileme. Boş: "Fiyat verisi yok". Misafirde Fiyatlar sekmesi; kullanıcıda S04'teki fiyat bilgisinden ve S06'daki kullanılan fiyat satırından açılır |
| S27 Yakıt fiyatı güncelle | `admin_fuel_prices_screen.dart` | A (`FUEL_PRICE_UPDATE`) | Dört sayı alanı (mevcut değerlerle dolu, 3 ondalık), her birinin altında son güncelleme ve güncelleyen; "Kaydet" (yalnızca değişen veya teyit edilen alanlar gönderilir); otomatik kaynak etkinse "Otomatik kaynaktan güncelle" düğmesi. Kaydetmeden çıkışta onay |

Hesabım'daki "Yönetim" bölümüne S27 kısayolu eklenir (`FUEL_PRICE_UPDATE`). Misafir S04'te kaydedilmemiş araç
seçiliyken araç özeti satırının altında isteğe bağlı "Kendi yakıt fiyatın" alanı görür (boş = güncel fiyat);
değer yalnızca o hesaplama formunda tutulur.

## 5. Kullanıcı işlemleri ve iş kuralları

1. **Okuma:** fiyatlar sabit sırayla (`petrol`, `diesel`, `lpg`, `electric`) döner; her birinde `stale`
   bayrağı: `updated_at` şimdiden `fuel_price_max_age_days` ayarındaki (varsayılan 7) günden eskiyse `true`.
   Yönetim modülü (`app_settings`, V15) kurulana kadar değer uygulama yapılandırmasından okunur.
2. **Güncelleme:** istek 1–4 öğe, her yakıt türü en çok bir kez; fiyat 0 < x ≤ 1000, en çok 3 ondalık. Gönderilen
   her tür için `price_tl`, `updated_at = now`, `updated_by = yönetici` yazılır (fiyat aynı olsa bile: bu bir
   **teyit**tir ve eskime uyarısını kaldırır). Tüm işlem tek transaction'dadır.
3. **Olay:** fiyatı gerçekten değişen her tür için transaction tamamlandıktan sonra
   `FuelPriceChangedEvent(fuelType, oldPrice, newPrice, changedAt)` yayınlanır
   (`@TransactionalEventListener(AFTER_COMMIT)` ile dinlenebilir). Teyit (aynı fiyat) olay üretmez.
4. **Denetim:** her güncelleme `FUEL_PRICE_UPDATED` olayı bildirir.
5. **Otomatik kaynak (isteğe bağlı, FR-FUEL-06):** `collectapi.key` tanımlıysa etkin. Kaynak adresi
   `collectapi.base-url` ayarından. Benzin, motorin, LPG çekilir (elektrik çekilmez). Uygulama açılışında
   fiyatlardan biri eskiyse ve her gün 08:00'de (`Europe/Istanbul`) çalışır; elle tetikleme yönetici ucundan.
   Otomatik güncelleme `updated_by = NULL` yazar ve aynı olay kurallarına uyar. Anahtar yoksa elle tetikleme
   `503 FUEL_SYNC_UNAVAILABLE`; kaynak hata verirse aynı kod; zamanlanmış çalışmada yalnızca `WARN` log.
6. Elektrik fiyatı kWh başına ₺'dir; ekranda birim her zaman gösterilir.

## 6. API detayları

| Metot ve yol | Yetki | İstek | Yanıt |
|---|---|---|---|
| `GET /api/fuel/prices` | `CATALOG_READ` | — | 200 `FuelPriceResponseDto[]` (4 öğe) |
| `GET /api/fuel/prices/{type}` | `CATALOG_READ` | `type` dört değerden biri | 200 `FuelPriceResponseDto`; geçersiz tür 404 |
| `GET /api/admin/fuel/prices` | `FUEL_PRICE_UPDATE` | — | 200 `AdminFuelPricesResponseDto` |
| `PUT /api/admin/fuel/prices` | `FUEL_PRICE_UPDATE` | `FuelPriceUpdateRequestDto` | 200 `AdminFuelPricesResponseDto` |
| `POST /api/admin/fuel/prices/sync` | `FUEL_PRICE_UPDATE` | — | 200 `AdminFuelPricesResponseDto`; 503 `FUEL_SYNC_UNAVAILABLE` |

DTO alanları:

- `FuelPriceResponseDto`: `fuelType`, `priceTl`, `unit` (`L`/`kWh`), `updatedAt`, `stale`.
- `AdminFuelPriceDto`: `FuelPriceResponseDto` alanları + `updatedBy` (`{id, displayName}`; otomatik güncellemede veya hesap silindiyse `null`).
- `AdminFuelPricesResponseDto`: `prices` (`AdminFuelPriceDto[]`, 4 öğe), `autoSyncEnabled`, `maxAgeDays`.
- `FuelPriceUpdateRequestDto`: `items` (`FuelPriceUpdateItemDto[]`, 1–4); `FuelPriceUpdateItemDto`: `fuelType`, `priceTl`.

## 7. Authentication ve Authorization

Okuma misafire açıktır (`CATALOG_READ`). Güncelleme, liste ve otomatik güncelleme yalnızca `FUEL_PRICE_UPDATE`
(`ADMIN`, `SUPER_ADMIN`). Her controller metodu `@PreAuthorize` taşır.

## 8. Hata yönetimi ve doğrulama

| HTTP | `error` | Durum |
|---|---|---|
| 400 | `INVALID_REQUEST` | Boş liste, 4'ten fazla öğe, tekrar eden tür, geçersiz tür, fiyat sınırı veya ondalık sayısı |
| 404 | `RESOURCE_NOT_FOUND` | `GET /api/fuel/prices/{type}` geçersiz tür |
| 503 | `FUEL_SYNC_UNAVAILABLE` | Otomatik kaynak kapalı veya ulaşılamıyor |

Mobil metin (`05` Bölüm 6'ya eklenir): `FUEL_SYNC_UNAVAILABLE` "Otomatik fiyat kaynağına şu an ulaşılamıyor; fiyatları elle girebilirsin."

## 9. Diğer modüllerle ilişkiler

| Modül | İlişki |
|---|---|
| Hesaplama | Güncel fiyat, `stale`; misafirin özel fiyatı istekte gelir |
| Araç | Kayıtlı aracın özel fiyatı fiyatın yerine geçer |
| Bildirim | `FuelPriceChangedEvent` → zam/indirim bildirimi (FR-NOTIF-04) |
| Yönetim | `app_settings.fuel_price_max_age_days`, denetim kaydı, S22 kısayolu |

## 10. Beklenen test senaryoları

Backend birim: eskime hesabı (sınır günü), güncelleme doğrulaması (tekrar eden tür, sınırlar, ondalık), olay
yalnızca değişen türler için, otomatik kaynak yanıtının ayrıştırılması (sahte yanıt; elektrik yok), anahtar yokken
`FuelSyncUnavailableException`.

Backend entegrasyon (`*IT`):

| # | Senaryo | Beklenen |
|---|---|---|
| F1 | Misafir fiyat listesi | 200, 4 öğe, sabit sıra, `unit` doğru |
| F2 | `ADMIN` iki türü günceller, biri aynı fiyat | 200; ikisinin `updated_at`'i yeni; yalnızca değişen tür için olay (test dinleyicisiyle) |
| F3 | Tekrar eden tür; 0 fiyat; 4 ondalık | 400 |
| F4 | `USER` ile yönetim uçları | 403 |
| F5 | Anahtar yokken elle senkron | 503 `FUEL_SYNC_UNAVAILABLE` |
| F6 | Eski tarihli fiyat → `stale=true`; teyit sonrası `false` | Doğru bayrak |
| F7 | Güncelleyen hesap silinince `updatedBy` | `null` |

Mobil: S11 kartları ve birimler, eskime şeridi, göreli tarih; S27 doğrulama (0, 4 ondalık), yalnızca değişen
alanların gönderilmesi, otomatik düğmenin `autoSyncEnabled`'a göre görünmesi; misafir özel fiyat alanının istek
gövdesine girmesi.

## 11. Kodlama standartları ve mimari kurallar

`07-coding-standards.md` geçerlidir. Bu modüle özgü kararlar:

1. Otomatik kaynak yanıtı tipli sınıflara dönüştürülür; `Map` ile ayrıştırma yapılmaz. Kaynak adresi yapılandırmadan okunur.
2. Fiyat `BigDecimal`, 3 ondalık, `HALF_UP`.
3. Olay yayınlama `ApplicationEventPublisher` ile; bildirim modülüne doğrudan bağımlılık yoktur.
4. Migration yalnızca yeni dosya (V11).
