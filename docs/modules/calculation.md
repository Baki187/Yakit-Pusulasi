# Modül: Hesaplama ve Adres (`calculation`)

Sürüm 1.0 — 22 Aralık 2026. Kapsadığı gereksinimler: FR-CALC-01..10, FR-SHARE-01..03, NFR-05, NFR-06.
FR-CALC-11 ve 12 (C katmanı) kapsam dışıdır. Tablo: `04-database-design.md` Bölüm 4.5 (`route_calculations`).

## 1. Amaç ve kapsam

Kullanıcının seçtiği başlangıç, ara duraklar ve varış noktası için rotayı bulur, yolu şehir içi ve otoyol
olarak ayırır, aracın etkin tüketimi ve yakıt fiyatıyla yakıt maliyetini, kişi başı maliyeti ve tahmini CO₂
salınımını hesaplar. Adres arama, haritadan seçim, koordinattan adres bulma ve başka uygulamadan paylaşılan
konum bağlantısını çözme de bu modüldedir. Her hesaplama, kişisel veri içermeden istatistik için kaydedilir.

Köprü, tünel ve otoyol ücretleri geçiş ücretleri modülünden (`toll.md`) alınır ve toplama eklenir. Rota kaydetme
kayıtlı rotalar modülündedir.

## 2. Veri modelleri

**Backend** (`com.yolhesaplayici`):

| Katman | Sınıf |
|---|---|
| `entity` | `RouteCalculation` |
| `repository` | `RouteCalculationRepository` |
| `dto` | `RouteCostRequestDto`, `GeoPointDto`, `VehicleInputDto`, `RouteCostResponseDto`, `RouteLegDto`, `RouteVehicleSummaryDto`, `FuelUsageDto`, `TollItemDto`, `GeocodeResultDto`, `ResolveLinkRequestDto` |
| `service` | `CalculationEngineService`, `RoutingService` (OSRM, yedek Stadia Maps), `GeocodingService` (Geoapify, yedek Nominatim ve Photon), `ExternalServerChain` (ortak yedek sırası), `RoadSplitter`, `FuelCostCalculator`, `Co2Estimator`, `CalculationStatsService`, `GuestRateLimiter`, `ExternalCallThrottle`, `ClientIpResolver` |
| `controller` | `CalculateController` (`/api/calculate`), `GeocodingController` (`/api/geocode`) |
| `exception` | `RouteNotFoundException`, `RoutingUnavailableException`, `GeocodingUnavailableException` |

**Mobil** (`lib/features/calculation/`, her model kendi dosyasında):

| Klasör | Dosya |
|---|---|
| `models/` | `geo_point.dart`, `route_cost_request.dart`, `route_cost_result.dart`, `route_leg.dart`, `geocode_result.dart` |
| `services/` | `calculation_api.dart`, `geocoding_api.dart`, `share_service.dart`, `recent_searches_store.dart` |
| `providers/` | `trip_form_provider.dart`, `calculation_provider.dart`, `geocoding_providers.dart` |
| `screens/` | `calculate_screen.dart` (S04), `address_search_screen.dart` (S05), `result_screen.dart` (S06) |
| `widgets/` | `trip_points_editor.dart`, `vehicle_summary_tile.dart`, `cost_breakdown_card.dart`, `route_map.dart`, `estimated_badge.dart` |

## 3. Veritabanı tabloları

Migration **V10** (`V10__route_calculations.sql`): `route_calculations` (`04` Bölüm 4.5): `user_id` (FK →
`users`, `ON DELETE SET NULL`), `trim_id` (FK → `trims`, `ON DELETE SET NULL`), `distance_km`, `fuel_cost_tl`,
`toll_cost_tl`, `total_cost_tl`, `round_trip`, `stop_count`, `created_at`; `CHECK` ile negatif olmayan
değerler, `stop_count BETWEEN 0 AND 8`; `idx_route_calculations_created_at`, `idx_route_calculations_trim_id`.
Koordinat, adres veya etiket saklanmaz.

## 4. Ekranlar

| Ekran | Dosya | Rol | Davranış |
|---|---|---|---|
| S04 Hesapla | `calculate_screen.dart` | G | Üstte harita (seçilen noktalar işaretli, son hesaplanan rota çizili), altta form kartı: Başlangıç ("Konumum" kısayolu), ara duraklar (en çok 8; ekle, sil, sürükleyerek sırala), Varış; araç özeti satırı (seçili araç, etkin tüketim; dokununca S07, girişli kullanıcıda Araçlarım'a geçiş); gidiş-dönüş anahtarı; kişi sayısı (1–9, artı/eksi); "Hesapla" düğmesi (başlangıç, varış ve araç seçili olmadan devre dışı). Haritaya uzun basınca "Başlangıç / Durak / Varış olarak ekle" menüsü. Geniş ekranda form solda, harita sağda |
| S05 Adres arama | `address_search_screen.dart` | G | Arama alanı (en az 2 karakter; istek yalnızca klavyenin arama tuşu veya arama düğmesiyle gider), sonuç listesi (ad + kısa adres), "Konumum", "Haritadan seç" (harita ortasındaki işaretle onay), son 10 arama (cihazda). Boş: "Sonuç bulunamadı" |
| S06 Sonuç | `result_screen.dart` | G | Büyük toplam tutar; döküm kartı: yakıt, geçiş ücretleri ("tahmini" rozeti; `tollsIncluded` `false` ise "henüz dahil değil" notu), kişi başı; mesafe (toplam, şehir içi, otoyol çubuğu), süre, yakıt miktarı (L veya kWh; PHEV'de ikisi), CO₂ (tahmini); kullanılan fiyat ve tarihi, eskime uyarısı; gidiş ve dönüş ayrı satırlar; rota haritası; eylemler: Paylaş (metin), Google Maps'te aç, Yandex Haritalar'da aç, Kaydet (rota modülü gelene kadar gösterilmez) |

Paylaşılan konum (FR-SHARE-03): başka uygulamadan gelen bağlantı `resolve-shared-link` ile çözülür ve varış
noktası olarak S04'e yazılır; çözülemezse "Konum okunamadı" snackbar. Durumlar `05` Bölüm 4'e göre; hesaplama
sırasında düğmede gösterge, 5 sn aşılırsa "Sunucu uyanıyor…" şeridi.

## 5. Kullanıcı işlemleri ve iş kuralları

1. **Noktalar:** başlangıç ve varış zorunlu; en çok 8 ara durak. Koordinatlar geçerli aralıkta (enlem −90…90,
   boylam −180…180). Ardışık iki nokta aynıysa (50 m'den yakın) `400`.
2. **Araç girdisi** (`VehicleInputDto`), iki biçimden yalnızca biri:
   - `userVehicleId`: girişli kullanıcının kayıtlı aracı. Yetki `VEHICLE_OWN_MANAGE`; araç başkasınınsa `404`.
     Etkin tüketim `ConsumptionResolver`'dan, aktif yakıt ve özel fiyat araçtan alınır.
   - `trimId` + `activeFuelType` (+ isteğe bağlı `customFuelPrice`): herkes (misafir dahil). Fabrika tüketimi
     kullanılır. Yakıt türü eşleşmesi `FuelTypeValidator` ile.
3. **Rota:** gidiş tek OSRM isteğiyle (başlangıç; duraklar; varış). Gidiş-dönüşte dönüş ayrıca sorgulanır:
   varıştan başlangıca **doğrudan** (ara duraklar dönüşte yok). Rota bulunamazsa `422 ROUTE_NOT_FOUND`;
   sunucuların hiçbiri yanıt vermezse (kural 12) `503 ROUTING_UNAVAILABLE`.
4. **Şehir içi / otoyol ayrımı** (`RoadSplitter`): OSRM adımlarının ortalama hızı 80 km/sa ve üstündeyse otoyol,
   altındaysa şehir içi. Eşik sabit ve belgelenmiştir.
5. **Yakıt miktarı** (`FuelCostCalculator`): her bacak için
   `şehir_km × şehir_tüketimi / 100 + otoyol_km × otoyol_tüketimi / 100`.
   LPG (benzinli motor, aktif `lpg`): tüketim ×1,20; bu katsayı fabrika değerine ve yüzde düzeltmeli değere
   uygulanır, kullanıcının doğrudan girdiği değere uygulanmaz (doğrudan değer aktif yakıtla ölçülmüş kabul edilir). Elektrikli: kWh. PHEV aktif `electric`: araç tam şarjla
   başlar, menzil yolculuk boyunca bir kez kullanılır (gidişte biten menzil dönüşte yoktur, varışta şarj
   varsayılmaz); menzil içindeki km elektrik tüketimiyle (kWh), kalan km benzin tüketimiyle (L) hesaplanır.
   PHEV elektrik tüketimi verisi yoksa `400`.
6. **Fiyat:** özel fiyat varsa o (`source = custom`); yoksa `fuel_prices` tablosundaki güncel fiyat
   (`source = national`), güncelleme tarihi ve eskime durumu (`fuel.md` Bölüm 5 kural 1) yanıtta. PHEV elektrik
   modunda benzin kısmı benzin fiyatıyla. Fiyat kaydı yoksa `422 FUEL_PRICE_MISSING`.
7. **Maliyet:** `yakıt_maliyeti = Σ(miktar × birim_fiyat)`; `toplam = yakıt + geçiş`; kişi sayısı 1–9,
   `kişi_başı = toplam / kişi_sayısı`. Para değerleri `BigDecimal`, 2 basamak, `HALF_UP`.
8. **CO₂** (`Co2Estimator`, tahmini, egzoz): benzin 2,31 kg/L, motorin 2,68 kg/L, LPG 1,66 kg/L; elektrik 0
   (yanıtta `co2Note = TAILPIPE_ONLY`). PHEV'de yalnızca benzin kısmı.
9. **İstatistik** (FR-CALC-10): başarılı her hesaplama `route_calculations`'a yazılır (girişliyse `user_id`,
   misafirde `NULL`; `trim_id`, toplam mesafe, yakıt, geçiş ve toplam maliyet, gidiş-dönüş, durak sayısı).
   Kayıt hatası hesaplama yanıtını engellemez (loglanır).
10. **Adres arama:** `q` 2–200 karakter; Nominatim `jsonv2`, en çok 8 sonuç, `accept-language` istek diline
    göre (`tr` varsayılan), Türkiye sonuçları önce (`countrycodes` filtresi yok, `viewbox` ile Türkiye öne
    alınır). Türkiye'de il sonucu il merkezinin koordinatını taşır. Ters arama koordinattan tek sonuç. Sonuçlar 24 saat önbellekte. Sunucuların hiçbiri yanıt
    vermezse (kural 12) `503 GEOCODING_UNAVAILABLE`.
11. **Paylaşılan bağlantı:** yalnızca Google Maps bağlantıları (`google.com/maps`, `maps.google.com`, `goo.gl`,
    `maps.app.goo.gl`); kısa bağlantı yalnızca bu alan adlarına yönlendirilirse izlenir (en çok 3 yönlendirme).
    Koordinat bulunamazsa `404 RESOURCE_NOT_FOUND`; desteklenmeyen alan adı `400`.
12. **Dış servis koruması** (`ExternalCallThrottle`): OSRM ve Nominatim'e uygulama genelinde saniyede en çok 1
    istek; sıra 3 sn'den uzun beklerse ilgili `503`. Her isteğe `User-Agent: YakitPusulasi/1.0`; `app.contact` (`APP_CONTACT` ortam değişkeni, isteğe
    bağlı) doluysa sonuna ` (+<iletişim>)` eklenir. Yayında bir iletişim e-postası tanımlanır.
    OSRM adresleri `osrm.base-url` ayarından okunur: virgülle ayrılmış, sıralı liste. Bir sunucuya bağlanılamazsa,
    zaman aşımı olursa veya 4xx/5xx (rota yok yanıtı hariç) dönerse aynı istek sıradaki sunucuya gönderilir; hiçbiri
    yanıt vermezse `503 ROUTING_UNAVAILABLE`. Yanıt vermeyen sunucu 10 dakika atlanır; hepsi atlanmışsa yine denenir.
    Saniyede 1 istek sınırı her sunucu için ayrıdır. OSRM listesinden sonra, `STADIA_API_KEY` tanımlıysa Stadia Maps
    denenir. Adres aramada aynı kuralla sıra: `GEOAPIFY_API_KEY` tanımlıysa Geoapify, sonra Nominatim,
    sonra Photon; boş sonuç geçerli yanıttır, JSON olmayan
    yanıt hata sayılır. Nominatim yazarken aramayı yasakladığı için istemci otomatik istek göndermez.
13. **Misafir istek sınırı** (`GuestRateLimiter`, `security/authorization.md` Bölüm 2.1): kimliksiz isteklerde `/api/calculate/**` ve
    `/api/geocode/**` için IP başına dakikada 30 istek; aşılırsa `429 TOO_MANY_REQUESTS`. İstemci IP'si
    `ClientIpResolver` ile: `app.trusted-proxy-hops` = 0 ise bağlantı adresi; > 0 ise `X-Forwarded-For`
    listesinin **sağından** o kadar adım içerideki değer (istemcinin yazdığı soldaki değerlere güvenilmez).
    Yerelde 0, yayında vekil sayısına göre ayarlanır. Girişli kullanıcıya bu sınır uygulanmaz.

## 6. API detayları

| Metot ve yol | Yetki | İstek | Yanıt |
|---|---|---|---|
| `POST /api/calculate/route-cost` | `CALC_RUN` (+ `userVehicleId` için `VEHICLE_OWN_MANAGE`) | `RouteCostRequestDto` | 200 `RouteCostResponseDto` |
| `GET /api/geocode/search?q=` | `CALC_RUN` | `q`, `lang?` | 200 `GeocodeResultDto[]` |
| `GET /api/geocode/reverse?lat=&lon=` | `CALC_RUN` | `lat`, `lon`, `lang?` | 200 `GeocodeResultDto` |
| `POST /api/geocode/resolve-shared-link` | `CALC_RUN` | `{url}` (≤ 2000) | 200 `GeocodeResultDto` |

DTO alanları:

- `RouteCostRequestDto`: `origin` (`GeoPointDto`), `stops` (`GeoPointDto[]`, 0–8), `destination`, `vehicle` (`VehicleInputDto`), `roundTrip` (varsayılan `false`), `passengerCount` (1–9, varsayılan 1).
- `GeoPointDto`: `lat`, `lon`, `label?` (≤ 200; yalnızca yanıtta geri döner, saklanmaz).
- `VehicleInputDto`: `userVehicleId?` **veya** `trimId?` + `activeFuelType?` + `customFuelPrice?` (> 0, ≤ 1000).
- `RouteCostResponseDto`: `legs` (`RouteLegDto[]`: gidiş, varsa dönüş), `totalDistanceKm`, `cityKm`, `highwayKm`, `durationMin`, `fuel` (`FuelUsageDto`), `fuelCostTl`, `tolls` (`TollItemDto[]`), `tollCostTl`, `tollsIncluded` (geçiş ücretleri modülüyle `true`), `tollsPartial`, `totalCostTl`, `passengerCount`, `perPersonTl`, `co2Kg`, `co2Note?`, `vehicle` (`RouteVehicleSummaryDto`).
- `RouteLegDto`: `direction` (`OUTBOUND`/`RETURN`), `distanceKm`, `cityKm`, `highwayKm`, `durationMin`, `fuelAmount`, `fuelCostTl`, `electricKwh?`, `petrolL?`, `geometry` (`[[lon, lat], …]`, en çok 500 nokta; fazlası sadeleştirilir).
- `FuelUsageDto`: `activeFuelType`, `amount`, `unit` (`L`/`kWh`), `electricKwh?`, `petrolL?`, `priceUsed`, `priceSource` (`custom`/`national`), `priceUpdatedAt?`, `priceStale`, `petrolPriceUsed?`.
- `RouteVehicleSummaryDto`: `userVehicleId?`, `trimId`, `displayName`, `engineFuelType`, `activeFuelType`, `consumptionCity`, `consumptionHighway` (kullanılan etkin değerler).
- `TollItemDto`: `name`, `type` (`BRIDGE`/`TUNNEL`/`HIGHWAY`), `amountTl`, `estimated`, `direction` (`OUTBOUND`/`RETURN`), `distanceKm?`, `tariffDate`; geçiş ücretleri modülü üretir (`toll.md`).
- `GeocodeResultDto`: `lat`, `lon`, `name`, `displayAddress`, `city?`, `country?`.

## 7. Authentication ve Authorization

Hesaplama ve adres uçları misafire açıktır (`CALC_RUN`). Kayıtlı araçla hesaplama `VEHICLE_OWN_MANAGE` ister;
araç başkasınınsa `404`. Misafir sınırı Bölüm 5 kural 13. `route_calculations` kayıtları yalnızca yönetim
istatistiğinde (özet) okunur.

## 8. Hata yönetimi ve doğrulama

| HTTP | `error` | Durum |
|---|---|---|
| 400 | `INVALID_REQUEST` | Doğrulama, aynı nokta, araç girdisi biçimi, yakıt türü eşleşmesi, PHEV verisi eksik, desteklenmeyen bağlantı |
| 404 | `RESOURCE_NOT_FOUND` | Araç veya donanım yok / başkasının; bağlantıda konum yok |
| 422 | `ROUTE_NOT_FOUND` | Noktalar arasında rota yok |
| 422 | `FUEL_PRICE_MISSING` | Yakıt fiyatı kaydı yok |
| 429 | `TOO_MANY_REQUESTS` | Misafir sınırı |
| 503 | `ROUTING_UNAVAILABLE` | Rota sunucularının hiçbiri yanıt vermiyor veya yoğunluk |
| 503 | `GEOCODING_UNAVAILABLE` | Adres sunucularının hiçbiri yanıt vermiyor veya yoğunluk |

Tüm hatalar standart JSON'dur (`{error, message, timestamp}`); controller içinde düz metin veya boş gövdeli
hata yanıtı yazılmaz. Mobil metinler `05` Bölüm 6'da; `FUEL_PRICE_MISSING`: "Yakıt fiyatı bulunamadı; araç
ayarlarından özel fiyat girebilirsin."

## 9. Diğer modüllerle ilişkiler

| Modül | İlişki |
|---|---|
| Araç | `ConsumptionResolver`, `FuelTypeValidator`; seçili araç (mobil `selectedVehicleProvider`) |
| Yakıt fiyatı | Güncel fiyat ve eskime durumu |
| Geçiş ücretleri | `tolls`, `tollCostTl`, `tollsIncluded` alanlarını doldurur |
| Kayıtlı rotalar | S06'daki "Kaydet" ve kayıtlı rotayı yeniden hesaplama bu modülün uç noktasını kullanır |
| Yönetim | `route_calculations` istatistikleri (günlük hesaplama, popüler araçlar) |

## 10. Beklenen test senaryoları

Backend birim (sahte OSRM yanıtlarıyla): `RoadSplitter` (eşik), `FuelCostCalculator` (benzin, dizel, LPG ×1,2,
elektrik kWh, PHEV menzil gidişte biter / dönüşe kalır / hiç yetmez), `Co2Estimator`, kişi başı yuvarlama,
`ClientIpResolver` (0 adım; 1 adım ve sahte soldaki değer), `GuestRateLimiter` (31. istek), `ExternalCallThrottle`,
paylaşılan bağlantı ayrıştırma (geçerli, kısa, yabancı alan adı).

Backend entegrasyon (`*IT`, OSRM ve Nominatim `@MockBean`):

| # | Senaryo | Beklenen |
|---|---|---|
| C1 | Misafir `trimId` ile hesaplama | 200; `route_calculations`'ta `user_id` NULL satır |
| C2 | Girişli kullanıcı kendi aracıyla (yüzde +10 düzeltmeli) | 200; `vehicle.consumptionCity` düzeltilmiş değer |
| C3 | Başkasının `userVehicleId`'si; misafir `userVehicleId` | 404; 401 |
| C4 | `userVehicleId` ile `trimId` birlikte; ikisi de yok | 400 |
| C5 | 9 ara durak; aynı ardışık nokta | 400 |
| C6 | Gidiş-dönüş: dönüş ayrı sorgulanır ve duraksız | OSRM iki kez, ikinci çağrı iki noktalı |
| C7 | OSRM rota yok / zaman aşımı | 422 `ROUTE_NOT_FOUND` / 503 `ROUTING_UNAVAILABLE` (JSON) |
| C8 | Nominatim hata | 503 `GEOCODING_UNAVAILABLE` (JSON) |
| C9 | Misafir 31. istek; girişli kullanıcı 31. istek | 429; 200 |
| C10 | `passengerCount` 3 | `perPersonTl` = toplam / 3 |
| C11 | Yanıt ve log | Koordinat ve etiket `route_calculations`'ta yok |

Mobil: S04 "Hesapla" düğmesinin etkinlik koşulu, durak ekleme sınırı (8) ve sıralama, S05 aramanın yalnızca arama tuşuyla başlaması ve son
aramalar, S06 döküm (geçiş "henüz dahil değil" notu, kişi başı, PHEV iki miktar), paylaşım metni ve harita
bağlantılarının biçimi.

## 11. Kodlama standartları ve mimari kurallar

`07-coding-standards.md` geçerlidir. Bu modüle özgü kararlar:

1. Dış servis adresleri yapılandırmadan okunur (`osrm.base-url`, `nominatim.base-url`); kodda sabit URL yok.
2. Dış servis yanıtları tipli sınıflara dönüştürülür; controller ve DTO'larda `Map<String, Object>` yok.
3. Hesaplama kuralları (Bölüm 5) yalnızca ilgili sınıflarda; controller iş kuralı içermez.
4. Konum, adres ve rota geometrisi loglanmaz ve saklanmaz.
5. Migration yalnızca yeni dosya (V10).
