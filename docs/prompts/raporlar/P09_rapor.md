# P09 Raporu
Tarih: 2026-12-22
Prompt sürümü: v2

Durum: **TAMAMLANDI.** K1–K9 geçti. Gerçek `yolhesaplayici` veritabanı V10'da (v1 çalıştırmasında uygulandı).

## v2 ile gelen farklar

| Konu | Değişiklik |
|---|---|
| LPG katsayısı | ×1,20 yalnızca fabrika değerine ve yüzde düzeltmeli değere uygulanır; kullanıcının doğrudan girdiği değere uygulanmaz. Şehir içi ve otoyol ayrı değerlendirilir: yalnızca biri doğrudan girildiyse diğeri (fabrika değeri) ×1,20 alır. `ConsumptionResolver.EffectiveConsumption` değerin doğrudan girildiğini taşır (`cityDirect`, `highwayDirect`) |
| LPG testleri | `FuelCostCalculatorTest.lpgFactorIsNotAppliedToDirectlyEnteredConsumption`, `CalculationIT.c2LpgFactorSkipsDirectConsumption` (fabrika, yüzde, iki doğrudan değer, tek doğrudan değer); `ConsumptionResolverTest` yeni alanları da doğruluyor |
| `User-Agent` | `app.contact=${APP_CONTACT:}`. Boşsa `YakitPusulasi/1.0`, doluysa `YakitPusulasi/1.0 (+<iletişim>)`. `RestTemplateConfigTest` eklendi; `backend/README.md` ve `.env.example` güncellendi |
| K6 | Yeni kapsam: yakıt fiyatı modülü dosyaları dahil değil |
| Yeniden çalıştırılanlar | K1, K2, K3, K6 ve K9'un araması. K4, K5, K7, K8 v1 sonuçlarıdır |

## Adım sonuçları

| Adım | Sonuç (geçti / kaldı / atlandı) | Not |
|---|---|---|
| 1 V10 migration | geçti | `route_calculations`, `chk_route_calc_nonnegative`, `chk_route_calc_stop_count`, iki indeks; `RouteCalculation`, `RouteCalculationRepository` |
| 2 Ayarlar | geçti | `application.properties`, `.env.example`, `backend/README.md` tablosu |
| 3.1 `ExternalCallThrottle` | geçti | OSRM ve Nominatim için ayrı sıra |
| 3.2 `RoutingService` | geçti | Tipli yanıt; `RoutingResult` |
| 3.3 `RoadSplitter` | geçti | Yalnızca hız eşiği; eski yol adı / kod sezgisi (`O-`, `D-100`, "otoyol") kaldırıldı |
| 3.4 `GeocodingService` | geçti | Koordinat ayrıştırma desenleri ve testleri korundu |
| 4.1 `FuelCostCalculator` | geçti | |
| 4.2 `Co2Estimator` | geçti | |
| 4.3 `CalculationEngineService` | geçti | |
| 4.4 Geometri sadeleştirme | geçti | K5'te iki bacak da 500 nokta |
| 5 Sınırlar | geçti | `ClientIpResolver`, `GuestRateLimiter`, `SecurityConfig` |
| 6 DTO, istisna, hata eşlemesi | geçti | `@ValidVehicleInput` sınıf düzeyi doğrulayıcı |
| 7 Controller'lar | geçti | Controller içi `@ExceptionHandler` ve boş gövdeli hata kalmadı |
| 8 Birim testleri | geçti | 76 yeni test |
| 9 Entegrasyon testleri | geçti | 21 yeni test; gerçek ağ yok |
| 10 Dokümantasyon | geçti | `05` Bölüm 6'ya `FUEL_PRICE_MISSING` |
| 11 Doğrulama | geçti | Aşağıda |

## Kabul kriterleri

| K | Komut | Beklenen | Gerçekleşen | Sonuç |
|---|---|---|---|---|
| K1 | `mvn -q -DskipTests package` | Hatasız | v2: çıkış kodu 0. K3 ile aynı anda çalışsın diye `pom.xml` ve `src`'nin geçici kopyasında; K3 de depoda paketledi | GEÇTİ |
| K2 | `mvn test` (ortam değişkeni yok) | Başarısız 0 | v2: `Tests run: 236, Failures: 0, Errors: 0, Skipped: 0`, `BUILD SUCCESS` (K1 ile aynı geçici kopyada) | GEÇTİ |
| K3 | `mvn verify -Pit` (`TEST_*` → `yolhesaplayici_test`) | `BUILD SUCCESS`, başarısız 0 | v2: 236 birim + `Tests run: 124, Failures: 0, Errors: 0, Skipped: 0`, `BUILD SUCCESS`; `CalculationIT` 16, `GeocodingIT` 5. v1 logunda `Migrating schema "public" to version "10 - route calculations"` | GEÇTİ |
| K4 (v1) | Gerçek veritabanıyla başlat | `Successfully validated 10 migrations`, `Started BackendApplication`; sayılar aynı | İkisi de var; `Successfully applied 1 migration ... now at version v10`. `users` / `user_vehicles`: önce 2 / 2, sonra 2 / 2 | GEÇTİ |
| K5 (v1) | Tokensız gerçek hesaplama | 200; 2 bacak; toplam farkı ≤ 0,1; `tollsIncluded=false`; 1 satır, `user_id` NULL | 200 (3,8 sn); 2 bacak; fark 0,01 km; `tollsIncluded=false`; satır 0 → 1, `user_id` NULL, `round_trip` true, `stop_count` 1 | GEÇTİ |
| K6 | `grep` (adres ve `Map<String`) | Dış servis adresi yok (yakıt fiyatı modülü hariç); `Map<String` yok | v2: `Map<String` 0. Adres: kapsamdaki dosyalarda 0; kalan tek eşleşme kapsam dışındaki `FuelPriceService.java:101` (CollectAPI) | GEÇTİ |
| K7 (v1) | `OSRM_URL=http://127.0.0.1:9` ile hesaplama | 503 `ROUTING_UNAVAILABLE` | HTTP 503, `{"error":"ROUTING_UNAVAILABLE",...}` | GEÇTİ |
| K8 (v1) | 31 tokensız arama, her birinde farklı `X-Forwarded-For` | 31. istek 429 | 30 × 200, 31. istek 429 `TOO_MANY_REQUESTS`. Nominatim yerine yerel sahte sunucu kullanıldı; gerçek servise istek gitmedi | GEÇTİ |
| K9 | DB parolası ve geçici değerlerin aranması | Bulunmaz | DB parolası ve K4–K8'in `JWT_SECRET` değeri: repoda (izlenmeyen dosyalar dahil) 0 dosya, uygulama ve Maven loglarında 0 satır. `TEST_JWT_SECRET`: repo, log ve `target` 0. v2: DB parolası ve yeni `TEST_JWT_SECRET` repoda 0 dosya, Maven logunda 0 satır | GEÇTİ |

K4–K8 sırasında uygulama loglarında koordinat, etiket ve arama metni de arandı: 0 satır. Başlatılan süreçler kapatıldı.

### K5 özet değerleri

İstanbul Kadıköy → Bolu → Ankara Kızılay, gidiş-dönüş, Renault Clio 1.0 TCe Joy (benzin), 2 kişi.

| | Gidiş | Dönüş | Toplam |
|---|---|---|---|
| Mesafe (km) | 437,69 | 433,25 | 870,94 |
| Şehir içi / otoyol (km) | 55,63 / 382,06 | 42,91 / 390,35 | 98,54 / 772,41 |
| Süre (dk) | 276,99 | 266,16 | 543,15 |
| Yakıt (L) | 22,50 | 22,04 | 44,54 |
| Maliyet (₺) | 945,16 | 925,87 | 1871,03 (kişi başı 935,52) |

CO₂ 102,89 kg. Fiyat 42,00 ₺/L, son güncelleme 2026-07-06 olduğu için `priceStale=true`. Gerçek istek sayısı:
OSRM 2, Nominatim 2 (bir arama, bir ters arama; ikisi de 200).

## Test sayıları

- `mvn test`: 236 (P07'de 160). Yeni 76: `GeocodingServiceTest` 17, `CalculationEngineServiceTest` +10,
  `FuelCostCalculatorTest` 10, `RoutingServiceTest` 9, `Co2EstimatorTest` 6, `ClientIpResolverTest` 5,
  `GlobalExceptionHandlerTest` +5, `ExternalCallThrottleTest` 4, `GuestRateLimiterTest` 3, `RoadSplitterTest` 3,
  `CalculationStatsServiceTest` 2, `GeocodingLinkParsingTest` +1, `RestTemplateConfigTest` 1.
- `mvn verify -Pit`: 236 birim + 124 entegrasyon (P07'de 103).

## C1–C11 eşlemesi

| # | Test | Sonuç |
|---|---|---|
| C1 | `CalculationIT.c1GuestCalculatesWithTrim` | geçti |
| C2 | `CalculationIT.c2UserCalculatesWithOwnVehicle`, `c2LpgFactorSkipsDirectConsumption` | geçti |
| C3 | `CalculationIT.c3SavedVehicleNeedsOwner` | geçti |
| C4 | `CalculationIT.c4VehicleInputMustHaveOneForm` (5 gövde), `c4IncompatibleFuelAndUnknownTrim` | geçti |
| C5 | `CalculationIT.c5InvalidPointsAreRejected` | geçti |
| C6 | `CalculationIT.c6ReturnIsQueriedDirectly` | geçti |
| C7 | `CalculationIT.c7RoutingFailures` (rota yok, gerçek zaman aşımı, 502) | geçti |
| C8 | `GeocodingIT.c8NominatimFailureIsUnavailable` | geçti |
| C9 | `CalculationIT.c9GuestRateLimit` | geçti |
| C10 | `CalculationIT.c10PerPersonCost` | geçti |
| C11 | `CalculationIT.c11LocationIsNeitherStoredNorLogged` (sütun listesi ve yakalanan log) | geçti |

## Değişen ve oluşan dosyalar

39 yeni, 22 değişen, 7 silinen dosya (bu rapor hariç). `V1`–`V9` değişmedi. Commit atılmadı.

- **Yeni, `src/main` (26):** `V10__route_calculations.sql`; 10 DTO ve `ValidVehicleInput`; `RouteCalculation`,
  `RouteCalculationRepository`; `FuelPriceMissingException`, `GeocodingUnavailableException`,
  `RoutingUnavailableException`; `CalculationStatsService`, `ClientIpResolver`, `Co2Estimator`,
  `ExternalCallThrottle`, `FuelCostCalculator`, `GuestRateLimiter`, `RoadSplitter`, `RoutingResult`, `RoutingService`
- **Yeni, `src/test` (13):** 10 birim test sınıfı; `it/CalculationIT`, `it/GeocodingIT`, `it/FakeExternalServices`
- **Değişen (22):** `RestTemplateConfig`, 2 controller, `GlobalExceptionHandler`, `RouteNotFoundException`,
  `RestAccessDeniedHandler`, `SecurityConfig`, `CalculationEngineService`, `ConsumptionResolver`, `GeocodingService`,
  `UserVehicleService`,
  `application.properties`; 6 test dosyası; `backend/README.md`, `.env.example`, `docs/05`, `docs/07`
- **Silinen eski sınıflar (7):** `OsrmService`, `OsrmServiceException`, `OsrmRouteResponse`, `OsrmSegment`,
  `RouteCostRequest`, `RouteCostResponse`, `RouteLegCost`

## Prompt'tan sapmalar ve sebepleri

1. **`PathPatternRequestMatcher` yerine `AntPathRequestMatcher`.** İlki Spring Security 6.5 ile geldi; sabit sürüm
   Spring Boot 3.3.1 onu içermiyor. `SecurityConfig` zaten aynı eşleştiriciyi kullanıyordu; ham URI karşılaştırması yok.
2. **Entegrasyon testlerinde `@MockBean` yerine yerel sahte HTTP sunucusu** (prompt izin veriyor). Adres kurma, yanıt
   okuma ve zaman aşımı gerçek kodla deneniyor. `ExternalCallThrottle` testleri yavaşlatmasın diye `@MockBean`;
   kendi birim testi var.
3. **Önbellek `@Cacheable` yerine `CacheManager` ile.** Paylaşılan bağlantı çözme aynı sınıfın arama metotlarını
   çağırıyor; `@Cacheable` bu iç çağrılarda çalışmaz ve her seferinde Nominatim'e giderdi. Önbellek adları aynı.
4. **`AuthenticationCredentialsNotFoundException` için işleyici eklendi.** Olmasaydı misafirin `userVehicleId` isteği
   401 yerine 500 dönerdi.
5. **`docs/07-coding-standards.md` güncellendi** (3 satır). Kaldırılan sınıf adlarını örnek gösteriyordu; doküman,
   yeniden adlandırmada güncellenmesini kendisi istiyor.
6. **Ortak `RestTemplate`'in zaman aşımı 5/8 sn'den 10/10 sn'ye çıktı.** CollectAPI çağrısı da bu bean'i kullanıyor.

Dokümanın açık bırakıp dar yorumla uygulanan noktalar:

- PHEV elektrik modunda `amount` ve `fuelAmount` elektrik miktarıdır (kWh); benzin `petrolL`'dedir. `electricKwh` ve
  `petrolL` yalnızca bu modda doludur.
- `co2Note`, aktif yakıt elektrik olan her hesaplamada (elektrikli araç ve PHEV) `TAILPIPE_ONLY`'dir.
- Bacak maliyeti yuvarlanmamış miktarla hesaplanır; toplamlar yuvarlanmış bacakların toplamıdır. `durationMin` da
  2 basamaklıdır.
- `vehicle.displayName`: takma ad, yoksa "Marka Model (yıl)"; mobildeki biçimle aynı.
- `lang` yalnızca `tr` ve `en`; başka değer `tr` sayılır.
- Ters aramada adres yoksa (ör. açık deniz) `404`. Bağlantıda koordinat varsa adres servisi çalışmasa bile koordinat
  "Paylaşılan Konum" adıyla döner. Kısa bağlantı servisine ulaşılamazsa `503 GEOCODING_UNAVAILABLE`.
- `X-Forwarded-For` beklenenden kısaysa bağlantı adresi kullanılır.
- Şehir içi veya otoyol tüketimi boş olan donanımda `400` (eskiden tüketim 0 sayılıyordu).

## Açık sorular ve sorunlar

v1'deki CollectAPI adresi, `User-Agent` iletişimi ve LPG katsayısı soruları v2 ile kapandı.

1. **Yayından önce `APP_CONTACT` tanımlanmalı** (`calculation.md` kural 12). Tanımlanan değer, paylaşılan kısa
   bağlantıları açmak için Google'a giden isteklerde de bulunur.
2. **Mobil hesaplama ekranı P10'a kadar çalışmaz** (prompt'ta beklenen ara durum).
3. **Gerçek veritabanındaki yakıt fiyatları 2026-07-06 tarihli;** hesaplamalar "güncel değil" işaretiyle dönüyor.
4. **K5 gerçek veritabanına 1 istatistik satırı ekledi;** silinmedi.
