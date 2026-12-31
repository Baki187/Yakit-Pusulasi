# Modül: Araç (`vehicle`)

Sürüm 1.0 — 22 Aralık 2026. Kapsadığı gereksinimler: FR-VEH-01..07. Tablolar: `04-database-design.md`
Bölüm 4.1 ve 4.2. Yetkiler: `security/authorization.md` Bölüm 1.1 ve 2.

## 1. Amaç ve kapsam

Araç kataloğu (marka, model, donanım), kullanıcının kendi araçları (en çok 5, ana araç, aktif yakıt türü,
özel yakıt fiyatı, kişisel tüketim düzeltmesi), katalogda olmayan araç için öneri ve önerinin yönetici
tarafından incelenmesi, yöneticinin kataloğu yönetmesi.

Hesaplama modülü aracın **etkin tüketimini** bu modülden alır (Bölüm 5, kural 4). Yakıt defterinin önerdiği
tüketim (FR-LOG-04) bu modüldeki kişisel tüketim alanlarını günceller. Öneri sonucunun bildirimi bildirim
modülündedir.

## 2. Veri modelleri

**Backend** (`com.yolhesaplayici`):

| Katman | Sınıf |
|---|---|
| `entity` | `Brand`, `CarModel`, `Trim`, `UserVehicle`, `VehicleSuggestion` |
| `repository` | `BrandRepository`, `CarModelRepository`, `TrimRepository`, `UserVehicleRepository`, `VehicleSuggestionRepository` |
| `dto` | `BrandResponseDto`, `CarModelResponseDto`, `TrimResponseDto`, `TrimDetailResponseDto`, `TrimSearchResultDto`, `UserVehicleRequestDto`, `UserVehicleUpdateRequestDto`, `UserVehicleResponseDto`, `VehicleSuggestionRequestDto`, `SuggestedConsumptionDto`, `VehicleSuggestionResponseDto`, `AdminSuggestionDto`, `ApproveSuggestionRequestDto`, `RejectSuggestionRequestDto`, `BrandRequestDto`, `CarModelRequestDto`, `TrimRequestDto` |
| `mapper` | `VehicleMapper`, `UserVehicleMapper` (MapStruct) |
| `service` | `VehicleService` (katalog okuma), `CatalogAdminService`, `UserVehicleService`, `VehicleSuggestionService`, `FuelTypeValidator`, `ConsumptionResolver`, `TrimDataValidator` |
| `controller` | `VehicleController` (`/api/vehicles`), `UserVehicleController` (`/api/me/vehicles`), `MySuggestionController` (`/api/me/suggestions`), `AdminSuggestionController` (`/api/admin/suggestions`), `AdminCatalogController` (`/api/admin/catalog`) |
| `exception` | `VehicleLimitExceededException`, `SuggestionLimitExceededException`, `SuggestionAlreadyReviewedException`, `CatalogDuplicateException`, `CatalogInUseException` |

**Mobil** (`lib/features/vehicle/`, her model kendi dosyasında):

| Klasör | Dosya |
|---|---|
| `models/` | `brand.dart`, `car_model.dart`, `trim.dart`, `trim_search_result.dart`, `user_vehicle.dart`, `vehicle_suggestion.dart` |
| `services/` | `vehicle_api.dart`, `suggestion_api.dart`, `catalog_admin_api.dart` |
| `providers/` | `catalog_providers.dart`, `user_vehicles_provider.dart`, `selected_vehicle_provider.dart`, `suggestion_providers.dart` |
| `screens/` | `vehicle_selection_screen.dart` (S07), `my_vehicles_screen.dart` (S08), `vehicle_edit_screen.dart` (S09), `vehicle_suggestion_screen.dart` (S10), `admin_suggestions_screen.dart` (S25), `admin_catalog_screen.dart` (S26) |
| `widgets/` | `vehicle_card.dart`, `fuel_type_chip.dart`, `consumption_editor.dart`, `trim_form.dart` |

## 3. Veritabanı tabloları

`brands`, `models`, `trims`, `user_vehicles`, `vehicle_suggestions` (`04` Bölüm 4.1, 4.2).
Migration **V9** (`V9__vehicle_module.sql`):

1. `user_vehicles`: `consumption_adjustment_percent` (`CHECK BETWEEN -50 AND 100`),
   `custom_consumption_city_l_100km` ve `custom_consumption_highway_l_100km` (`CHECK > 0`) eklenir;
   `active_fuel_type` için `CHECK IN ('diesel','petrol','lpg','electric')`, `custom_fuel_price` için
   `CHECK > 0`; `chk_user_vehicles_consumption_mode`: yüzde düzeltme ile doğrudan değer aynı anda dolu olamaz.
2. `vehicle_suggestions`: `reviewed_by` (FK → `users`, `ON DELETE SET NULL`), `approved_trim_id`
   (FK → `trims`, `ON DELETE SET NULL`) eklenir; `brand_name`, `model_name`, `status` `NOT NULL`;
   `status` için `CHECK IN ('pending','approved','rejected')`; `idx_suggestions_user_id`.
3. `trims`: `engine_fuel_type` için `CHECK IN ('diesel','petrol','electric','phev','hev')`, `data_source`
   için `CHECK IN ('eea','carquery','manual','user')`.

V1–V8 değişmez. Araç sınırı (5) yönetim modülü `app_settings` tablosunu (V15) getirene kadar sabittir.

## 4. Ekranlar

| Ekran | Dosya | Rol | Davranış |
|---|---|---|---|
| S07 Araç seçimi | `vehicle_selection_screen.dart` | G | Marka → model → donanım adımları; üstte arama (en az 2 karakter, donanım sonuçları); donanım kartında yakıt türü, şehir içi / otoyol tüketimi; seçimden sonra yakıt türü seçimi (izin verilenler). Kullanıcıda araç kaydedilir ve S09'a geçilebilir; misafirde seçim yalnızca bellekte tutulur. "Aracım listede yok" → S10 (misafirde giriş istemi) |
| S08 Araçlarım | `my_vehicles_screen.dart` | U | Araç kartları (takma ad veya marka-model, yakıt türü rozeti, ana araç işareti, etkin tüketim); kart menüsü: ana araç yap, düzenle (S09), sil (onay); "Araç ekle" (5 araçta devre dışı ve açıklama); "Önerilerim" → S10 |
| S09 Araç düzenle | `vehicle_edit_screen.dart` | U | Takma ad, aktif yakıt türü (izin verilenler), özel yakıt fiyatı, kişisel tüketim: "Fabrika değeri" / "Yüzde fark" / "Kendi değerim" seçimi ve alanları; fabrika ve etkin değer yan yana gösterilir; ana araç anahtarı; sil |
| S10 Araç öner | `vehicle_suggestion_screen.dart` | U | Form: marka, model, yıl, motor bilgisi, yakıt türü, tüketim (isteğe bağlı); altta "Önerilerim" listesi ve durum rozetleri (bekliyor, onaylandı, reddedildi + yönetici notu) |
| S25 Araç önerileri | `admin_suggestions_screen.dart` | A (`SUGGESTION_REVIEW`) | Durum filtresi (varsayılan bekleyen); öneri detayı; onay formu (öneriden önceden doldurulmuş marka, model ve donanım alanları, düzenlenebilir); ret (not zorunlu) |
| S26 Katalog yönetimi | `admin_catalog_screen.dart` | A (`CATALOG_MANAGE`) | Marka listesi → modeller → donanımlar; her seviyede ekle, düzenle, sil (onay); kullanımdaki kayıt silinemez uyarısı |

Hesabım (S17) ekranında yetkisi olan kullanıcıya "Yönetim" bölümü görünür; bu modül oraya S25 ve S26
girişlerini ekler (her giriş kendi yetkisiyle). Yönetim modülü S22 panelini getirdiğinde girişler oraya taşınır.
Durumlar `05` Bölüm 4'e göre: listelerde iskelet satırlar, boş durum metinleri `05` Bölüm 2 tablosundan.

## 5. Kullanıcı işlemleri ve iş kuralları

1. **Katalog okuma** herkese açıktır (`CATALOG_READ`). Markalar ada, modeller ada, donanımlar yıla (azalan) ve
   ada göre sıralıdır. Arama `q` en az 2 karakter; marka, model veya donanım adında geçen donanımları en çok 20
   sonuçla döndürür.
2. **Araç ekleme:** kullanıcı başına en çok 5 araç (`409 MAX_VEHICLE_LIMIT_REACHED`). İlk araç otomatik ana
   araçtır. Aktif yakıt türü donanımın fabrika türüne göre doğrulanır (FR-VEH-03): `diesel`→`diesel`;
   `petrol`→`petrol`,`lpg`; `electric`→`electric`; `phev`→`petrol`,`electric`; `hev`→`petrol`. Uymazsa `400`.
3. **Araç güncelleme:** donanım değiştirilemez (yeni araç eklenir). `PUT` tam değiştirmedir: takma ad, aktif
   yakıt, özel fiyat ve kişisel tüketim alanları gönderildiği gibi yazılır, gönderilmeyen isteğe bağlı alan
   temizlenir (böylece "Fabrika değeri"ne dönülebilir). Ana araç silinirse en eski kalan araç ana araç olur.
4. **Etkin tüketim** (`ConsumptionResolver`): doğrudan değer doluysa o; yoksa yüzde düzeltme doluysa
   `fabrika × (1 + yüzde / 100)` (iki ondalığa yuvarlanır); ikisi de boşsa fabrika değeri. Şehir içi ve otoyol
   ayrı hesaplanır. Doğrudan değerden yalnızca biri girildiyse diğeri fabrika değerinden gelir. Doğrudan değer, aracın
   aktif yakıt türüyle ölçülmüş tüketim kabul edilir (LPG'li araçta LPG tüketimi). PHEV elektrik
   tüketimi (`consumption_electric_kwh_100km`) düzeltmeden etkilenmez. Elektrikli araçta değerler kWh/100 km'dir.
   Yüzde düzeltme ile doğrudan değer aynı anda gönderilirse `400`.
5. **Öneri gönderme:** marka ve model zorunlu; yıl, motor bilgisi, yakıt türü, tüketim isteğe bağlı. Kullanıcının
   aynı anda en çok 5 bekleyen önerisi olabilir (`409 SUGGESTION_LIMIT_REACHED`). Kullanıcı yalnızca kendi
   önerilerini görür.
6. **Öneri inceleme:** yalnızca bekleyen öneri incelenir (`409 SUGGESTION_ALREADY_REVIEWED`). Onayda yönetici
   donanım verisini tamamlar; marka ve model adla (büyük/küçük harf duyarsız) bulunur, yoksa oluşturulur;
   yeni donanım `data_source = 'user'`, `verified = true` ile eklenir ve öneriye `approved_trim_id` yazılır.
   Ret için not zorunludur. İnceleyen `reviewed_by`, zaman `reviewed_at`.
7. **Katalog yönetimi:** aynı ada sahip marka veya aynı markada aynı adlı model `409 CATALOG_DUPLICATE`
   (büyük/küçük harf duyarsız). Kullanıcı aracında kullanılan donanım, ya da böyle bir donanımı içeren model
   veya marka silinemez; kullanılan donanımın fabrika yakıt türü (`engine_fuel_type`) de değiştirilemez,
   çünkü mevcut araçların aktif yakıt türü geçersiz kalır (`409 CATALOG_IN_USE`). Yönetici eklediği donanım `data_source = 'manual'`,
   `verified = true`.
8. **Donanım verisi kuralları** (`TrimDataValidator`, katalog ve öneri onayı için ortak): `petrol`, `diesel`,
   `hev` için şehir içi ve otoyol tüketimi zorunlu; `electric` için şehir içi, otoyol (kWh/100 km) ve menzil
   zorunlu; `phev` için şehir içi, otoyol, elektrik tüketimi ve menzil zorunlu. Sınırlar: tüketim 0 < x ≤ 60,
   menzil 1–1500 km, güç 1–2000 hp, silindir hacmi 1–10000 cc, CO₂ 0–1000 g/km, yıl 1950 – (bu yıl + 1),
   model yıl aralığında başlangıç ≤ bitiş.
9. Yönetim işlemleri denetim olayı bildirir: `CATALOG_CHANGED`, `SUGGESTION_APPROVED`, `SUGGESTION_REJECTED`.

## 6. API detayları

| Metot ve yol | Yetki | İstek | Yanıt |
|---|---|---|---|
| `GET /api/vehicles/brands` | `CATALOG_READ` | — | 200 `BrandResponseDto[]` |
| `GET /api/vehicles/brands/{brandId}/models` | `CATALOG_READ` | — | 200 `CarModelResponseDto[]`; marka yoksa 404 |
| `GET /api/vehicles/models/{modelId}/trims` | `CATALOG_READ` | — | 200 `TrimDetailResponseDto[]`; model yoksa 404 |
| `GET /api/vehicles/trims/{trimId}` | `CATALOG_READ` | — | 200 `TrimDetailResponseDto` |
| `GET /api/vehicles/search?q=` | `CATALOG_READ` | `q` 2–100 karakter; marka, model, "marka model" veya donanım adında geçer | 200 `TrimSearchResultDto[]` (en çok 20) |
| `GET /api/me/vehicles` | `VEHICLE_OWN_MANAGE` | — | 200 `UserVehicleResponseDto[]` (ana araç önce, sonra eklenme sırası) |
| `POST /api/me/vehicles` | `VEHICLE_OWN_MANAGE` | `UserVehicleRequestDto` | 201 |
| `PUT /api/me/vehicles/{id}` | `VEHICLE_OWN_MANAGE` | `UserVehicleUpdateRequestDto` | 200 |
| `PATCH /api/me/vehicles/{id}/primary` | `VEHICLE_OWN_MANAGE` | — | 200 |
| `DELETE /api/me/vehicles/{id}` | `VEHICLE_OWN_MANAGE` | — | 204 |
| `POST /api/vehicles/suggestions` | `SUGGESTION_CREATE` | `VehicleSuggestionRequestDto` | 201 `VehicleSuggestionResponseDto` |
| `GET /api/me/suggestions` | `SUGGESTION_CREATE` | — | 200 `VehicleSuggestionResponseDto[]` (yeniden eskiye) |
| `GET /api/admin/suggestions` | `SUGGESTION_REVIEW` | `status` (`pending` varsayılan, `approved`, `rejected`, `all`), `page`, `size` | 200 `PageResponseDto<AdminSuggestionDto>` |
| `PUT /api/admin/suggestions/{id}/approve` | `SUGGESTION_REVIEW` | `ApproveSuggestionRequestDto` | 200 `AdminSuggestionDto` |
| `PUT /api/admin/suggestions/{id}/reject` | `SUGGESTION_REVIEW` | `{adminNote}` | 200 `AdminSuggestionDto` |
| `POST /api/admin/catalog/brands`, `PUT/DELETE /api/admin/catalog/brands/{id}` | `CATALOG_MANAGE` | `BrandRequestDto` | 201 / 200 / 204 |
| `POST /api/admin/catalog/brands/{brandId}/models`, `PUT/DELETE /api/admin/catalog/models/{id}` | `CATALOG_MANAGE` | `CarModelRequestDto` | 201 / 200 / 204 |
| `POST /api/admin/catalog/models/{modelId}/trims`, `PUT/DELETE /api/admin/catalog/trims/{id}` | `CATALOG_MANAGE` | `TrimRequestDto` | 201 / 200 / 204 |

DTO alanları:

- `UserVehicleRequestDto`: `trimId`, `nickname?` (≤100), `activeFuelType`, `customFuelPrice?` (> 0, ≤ 1000), `consumptionAdjustmentPercent?` (−50…100), `customConsumptionCityL100km?`, `customConsumptionHighwayL100km?` (0 < x ≤ 60).
- `UserVehicleUpdateRequestDto`: `trimId` hariç aynı alanlar.
- `UserVehicleResponseDto`: `id`, `trim` (`TrimDetailResponseDto` + `brandName`, `modelName`), `nickname`, `activeFuelType`, `customFuelPrice`, `consumptionAdjustmentPercent`, `customConsumptionCityL100km`, `customConsumptionHighwayL100km`, `effectiveConsumptionCityL100km`, `effectiveConsumptionHighwayL100km`, `isPrimary`, `createdAt`. Kullanıcı kimliği yanıtta yer almaz.
- `TrimDetailResponseDto`: mevcut alanlar + `co2GKm`, `dataSource`, `verified`.
- `TrimSearchResultDto`: `trimId`, `brandName`, `modelName`, `trimName`, `year`, `engineFuelType`.
- `VehicleSuggestionRequestDto`: `brandName` (1–100), `modelName` (1–150), `year?`, `engineInfo?` (≤500), `fuelType?` (`diesel`, `petrol`, `electric`, `phev`, `hev`), `consumption?` (`SuggestedConsumptionDto`: `cityL100km?`, `highwayL100km?`, `electricKwh100km?`, her biri 0 < x ≤ 60). Veritabanında `consumption_data` JSONB olarak saklanır.
- `VehicleSuggestionResponseDto`: `id`, `brandName`, `modelName`, `year`, `engineInfo`, `fuelType`, `consumption`, `status`, `adminNote`, `submittedAt`, `reviewedAt`, `approvedTrimId`.
- `AdminSuggestionDto`: kullanıcı yanıtındaki alanlar + `submittedBy` (`{id, displayName}` veya hesap silindiyse `null`), `reviewedBy` (`{id, displayName}` veya `null`).
- `ApproveSuggestionRequestDto`: `brandName`, `brandCountry?`, `modelName`, `trim` (`TrimRequestDto`), `adminNote?` (≤500).
- `RejectSuggestionRequestDto`: `adminNote` (1–500, zorunlu).
- `BrandRequestDto`: `name` (1–100), `country?` (≤50). `CarModelRequestDto`: `name` (1–150), `startYear?`, `endYear?`. `TrimRequestDto`: `trimName?` (≤200), `year?`, `engineDisplacementCc?`, `enginePowerHp?`, `engineFuelType`, `consumptionCityL100km?`, `consumptionHighwayL100km?`, `consumptionElectricKwh100km?`, `electricRangeKm?`, `co2GKm?` (Bölüm 5 kural 8).

## 7. Authentication ve Authorization

Uç nokta yetkileri Bölüm 6 tablosundadır ve `security/authorization.md` Bölüm 2 ile aynıdır; her controller metodu
`@PreAuthorize("hasAuthority('...')")` taşır. Kullanıcı kimliği yalnızca token'dan alınır; başkasının aracı
veya önerisi `404` döner (`security/authorization.md` Bölüm 1.2). Misafir katalogu okur ve araç seçer, kaydedemez.

## 8. Hata yönetimi ve doğrulama

| HTTP | `error` | Durum |
|---|---|---|
| 400 | `INVALID_REQUEST` | Alan doğrulaması, yakıt türü eşleşmesi, donanım verisi kuralı, tüketim modu çakışması |
| 404 | `RESOURCE_NOT_FOUND` | Marka, model, donanım, araç veya öneri yok ya da başkasına ait |
| 409 | `MAX_VEHICLE_LIMIT_REACHED` | 5 araç sınırı |
| 409 | `SUGGESTION_LIMIT_REACHED` | 5 bekleyen öneri sınırı |
| 409 | `SUGGESTION_ALREADY_REVIEWED` | Öneri zaten incelenmiş |
| 409 | `CATALOG_DUPLICATE` | Aynı adlı marka veya aynı markada aynı adlı model |
| 409 | `CATALOG_IN_USE` | Kullanıcı aracında kullanılan kayıt silinemez |

Mobil metinler (`05` Bölüm 6 tablosuna eklenir): `SUGGESTION_LIMIT_REACHED` "En fazla 5 bekleyen önerin olabilir.",
`SUGGESTION_ALREADY_REVIEWED` "Bu öneri zaten incelenmiş.", `CATALOG_DUPLICATE` "Bu adla bir kayıt zaten var.",
`CATALOG_IN_USE` "Bu kayıt kullanıcı araçlarında kullanıldığı için silinemez."

## 9. Diğer modüllerle ilişkiler

| Modül | İlişki |
|---|---|
| Kimlik | Kullanıcı kimliği ve yetkiler; hesap silinince araçlar silinir, önerilerin `user_id` alanı boşalır |
| Hesaplama | Etkin tüketim (`ConsumptionResolver`), aktif yakıt ve özel fiyat; hesaplama isteği kayıtlı araç id'si veya donanım + yakıt türüyle (misafir) yapılır |
| Yakıt defteri | Önerilen gerçek tüketim kullanıcı onayıyla `custom_consumption_*` alanlarına yazılır (FR-LOG-04); araç silinince yakıt kayıtları silinir |
| Kayıtlı rotalar | Rota aracı silinirse rotanın `user_vehicle_id` alanı boşalır |
| Bildirim | Öneri onay/ret sonucu kullanıcıya bildirim (bildirim modülü) |
| Yönetim | `app_settings.max_vehicles_per_user` (V15 sonrası), denetim kaydı, S22 kısayolları |

## 10. Beklenen test senaryoları

Backend birim: `ConsumptionResolver` (üç mod, tek doğrudan değer, yuvarlama, PHEV elektrik değişmez),
`FuelTypeValidator` (tüm eşleşmeler), `TrimDataValidator` (her yakıt türü için zorunlu alanlar ve sınırlar).

Backend entegrasyon (`*IT`, `mvn verify -Pit`):

| # | Senaryo | Beklenen |
|---|---|---|
| V1 | Katalog misafir okuma, sıralama, arama (1 karakter → 400; 2+ karakter sonuç) | 200 / 400 |
| V2 | Araç ekleme: izinsiz yakıt (dizel aracı benzin) | 400 |
| V3 | 6. araç | 409 `MAX_VEHICLE_LIMIT_REACHED` |
| V4 | Kişisel tüketim: yüzde +10 → etkin değer; doğrudan şehir içi → otoyol fabrika; ikisi birden | doğru değerler; 400 |
| V5 | Ana araç silinince en eski araç ana olur | `isPrimary` doğru |
| V6 | Öneri gönder; 6. bekleyen öneri; başkasının önerisi listede yok | 201; 409; görünmez |
| V7 | Öneri onayı: yeni marka ve model oluşur, donanım eklenir, `approvedTrimId` dolu; tekrar onay | 200; 409 `SUGGESTION_ALREADY_REVIEWED` |
| V8 | Notsuz ret | 400 |
| V9 | Katalog: aynı ad (farklı harf) | 409 `CATALOG_DUPLICATE` |
| V10 | Kullanılan donanımı, modelini, markasını silme; kullanılan donanımın yakıt türünü değiştirme | 409 `CATALOG_IN_USE` |
| V11 | `USER` ile katalog ve öneri yönetim uçları | 403 |
| V12 | Hesap silindikten sonra önerinin `submittedBy` alanı | `null` |

Mobil: S07 adım geçişleri ve arama, S09 tüketim modu seçimi ve etkin değer gösterimi, S08 5 araçta
ekle düğmesinin devre dışı olması, S10 form doğrulaması, misafirde S10 girişinin giriş istemi açması,
"Yönetim" bölümünün yetkiye göre görünmesi.

## 11. Kodlama standartları ve mimari kurallar

`07-coding-standards.md` geçerlidir. Bu modüle özgü kararlar:

1. Tüketim değerleri `BigDecimal`, iki ondalık, `RoundingMode.HALF_UP`.
2. JSONB `consumption_data` için tipli DTO (`SuggestedConsumptionDto`) kullanılır; `Map<String, Object>` kullanılmaz.
3. Etkin tüketim hesaplaması yalnızca `ConsumptionResolver`'da yapılır; hesaplama modülü kopyalamaz.
4. Katalog ad karşılaştırmaları `LOWER(...)` ile yapılır; Türkçe yerel ayar etkisi için Java tarafında `Locale.ROOT`.
5. Migration yalnızca yeni dosya (V9); V1–V8 değiştirilmez.
