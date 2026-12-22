# P09 — Backend Hesaplama ve Adres Modülü (V10, duraklar, kişisel tüketim, CO₂, istatistik, sınırlar)

| Alan | Değer |
|---|---|
| ID | P09 |
| Modül | Hesaplama ve adres (backend) |
| Bağımlılık | P07 |
| Girdi dokümanları | docs/modules/calculation.md, docs/modules/vehicle.md (Bölüm 5 kural 2 ve 4), docs/04-database-design.md (Bölüm 4.5, 7), docs/06-authentication-authorization.md (Bölüm 3.1), docs/07-coding-standards.md |
| Hedef | Hesaplama ve adres modülünün backend'i `calculation.md` ile birebir hâle gelir: en çok 8 ara durak, kayıtlı araçla (etkin tüketim) veya donanımla hesaplama, kişi başı maliyet, CO₂, yeni yanıt biçimi, istatistik kaydı (V10), standart JSON hatalar, dış servis koruması ve misafir istek sınırı |

## 1. Amaç ve kapsam

Bu prompt hesaplama ve adres modülünün backend tarafını `docs/modules/calculation.md` ile **birebir** kurar:
en çok 8 ara duraklı rota, şehir içi / otoyol ayrımı, kayıtlı araçla (etkin tüketim) veya donanımla
hesaplama, kişi başı maliyet, CO₂, istatistik kaydı, standart JSON hatalar, dış servis koruması ve misafir
istek sınırı. Modülün tüm sınıfları `calculation.md` Bölüm 2'deki adlarla ve Bölüm 5'teki kurallarla çalışır;
prompt, boş bir projede aynı modülü üretecek kadar ayrıntılıdır.

**Bu prompt'ta yoktur:** mobil ekranlar (P10), geçiş ücreti hesabı (geçiş modülü; yanıt alanları şimdiden var,
değerleri boş ve `0`), rota kaydetme (kayıtlı rotalar modülü), yakıt fiyatı yönetimi (yakıt fiyatı modülü),
FR-CALC-11 ve 12.

Not: bu prompt API yanıt biçimini belirler; mobil hesaplama ekranları P10 ile bu biçime uyar.

Bu prompt hedef durumu tarif eder. Hedefin bir parçası zaten varsa yeniden yazma; kabul kriterini çalıştır,
uyuyorsa "zaten sağlanıyordu" yaz, uymuyorsa yalnızca farkı düzelt. `V1`–`V9` migration dosyalarına dokunulmaz.

## 2. Girdi dokümanları

1. `docs/modules/calculation.md` (tüm bölümler; sınıf adları Bölüm 2, kurallar Bölüm 5, DTO alanları Bölüm 6, hata kodları Bölüm 8, testler Bölüm 10)
2. `docs/modules/vehicle.md` Bölüm 5 kural 2 (yakıt eşleşmesi) ve kural 4 (etkin tüketim)
3. `docs/04-database-design.md` Bölüm 4.5 (`route_calculations`) ve 7
4. `docs/06-authentication-authorization.md` Bölüm 3.1 (misafir uçları ve istek sınırı)
5. `docs/07-coding-standards.md` ve `docs/prompts/README.md`
6. Mevcut kod: `CalculateController`, `GeocodingController`, `CalculationEngineService`, `OsrmService`, `GeocodingService`, `RouteCost*`, `RouteLegCost`, `Osrm*` DTO'ları, `GeocodingLinkParsingTest`, `CalculationEngineServiceTest`; P07'den `ConsumptionResolver`, `FuelTypeValidator`; P05'ten entegrasyon testi altyapısı

## 3. Kısıtlar

### 3.1 Sabit sürümler ve ayarlar

| Öğe | Değer |
|---|---|
| Yeni bağımlılık | Yok |
| Migration | `V10__route_calculations.sql` (ilk satır `-- V10: Hesaplama istatistikleri`) |
| Ayarlar (`application.properties`, Türkçe yorumla) | `osrm.base-url=${OSRM_URL:https://router.project-osrm.org}`, `nominatim.base-url=${NOMINATIM_URL:https://nominatim.openstreetmap.org}`, `app.trusted-proxy-hops=${TRUSTED_PROXY_HOPS:0}`, `app.guest-rate-limit-per-minute=30`, `app.external-call.max-wait-ms=3000`, `app.external-call.timeout-ms=10000` |
| Otoyol eşiği | 80 km/sa (`RoadSplitter` sabiti) |
| LPG katsayısı | 1,20 |
| CO₂ katsayıları | benzin 2,31; motorin 2,68; LPG 1,66 kg/L; elektrik 0 |
| Dış servis hızı | OSRM ve Nominatim için ayrı ayrı, uygulama genelinde saniyede 1 istek |
| Geometri | Bacak başına en çok 500 nokta (fazlası eşit aralıklı örnekleme ile; ilk ve son nokta korunur) |
| Para ve miktar | `BigDecimal`, 2 basamak, `HALF_UP` (mesafe ve CO₂ dahil) |
| Önbellek | Mevcut `geocodeSearch`, `geocodeReverse` (5000 kayıt, 24 saat); anahtar sorgu + dil |

### 3.2 Kararlar

| Konu | Karar |
|---|---|
| Sınıf adları | `OsrmService` → `RoutingService`; mevcut `Osrm*` DTO'ları servis içi tipli sınıflara dönüşür (`dto` paketinden API'de görünmeyen iç tiplere). `RouteCostRequest`/`RouteCostResponse`/`RouteLegCost` yerine `calculation.md` Bölüm 6'daki `*Dto` sınıfları |
| Bacak hesabı | Gidiş için OSRM'den tek rota (tüm noktalar); şehir/otoyol ayrımı ve yakıt bu rotanın adımlarından. Dönüş ayrı OSRM çağrısı, iki noktalı |
| Hata yanıtları | `CalculateController` ve `GeocodingController` içindeki `@ExceptionHandler`'lar ve `ResponseEntity.badRequest().build()` / `notFound().build()` kaldırılır; tüm hatalar `GlobalExceptionHandler` üzerinden standart JSON |
| Misafir sınırı yeri | `GuestRateLimiter`, Spring Security zincirinde JWT filtresinden sonra çalışan bir filtre (yalnızca anonim kimlikli ve yolu `/api/calculate/` veya `/api/geocode/` ile başlayan istekler; eşleştirme `PathPatternRequestMatcher` / `requestMatchers`, ham URI karşılaştırması yok). Sayaç Caffeine, 1 dakikalık pencere |
| İstatistik kaydı | `CalculationStatsService.record(...)` ayrı transaction (`REQUIRES_NEW`); hata olursa yalnızca `WARN` log (konum yok) |
| `userVehicleId` yetkisi | Controller `CALC_RUN` ister; servis, `userVehicleId` varsa ve kullanıcı anonimse `401 UNAUTHORIZED` (`AuthenticationCredentialsNotFoundException`), kullanıcının `VEHICLE_OWN_MANAGE` yetkisi yoksa `403`, araç başkasınınsa `404` |

### 3.3 YAPMA listesi

1. Kodda sabit dış servis adresi yazma; `osrm.base-url`, `nominatim.base-url`.
2. Koordinat, adres, etiket veya geometriyi loglama ya da veritabanına yazma.
3. `Map<String, Object>` ile istek veya yanıt; tüm gövdeler tipli DTO.
4. Etkin tüketimi yeniden hesaplama; yalnızca `ConsumptionResolver` kullanılır.
5. `X-Forwarded-For`'un soldaki (istemcinin yazdığı) değerine güvenme; `ClientIpResolver` kuralı (`calculation.md` Bölüm 5 kural 13).
6. Entegrasyon ve birim testlerinde gerçek OSRM veya Nominatim'e istek atma.
7. `V1`–`V9` dosyalarını değiştirme.
8. P04–P07 kabul davranışını bozma; mevcut testleri silme (yeni biçime uyarlanabilir).

## 4. Adımlar

1. **[AJAN] V10 migration**: `calculation.md` Bölüm 3; kısıt adları `chk_route_calc_nonnegative`, `chk_route_calc_stop_count`; iki indeks. `RouteCalculation` entity ve `RouteCalculationRepository`.

2. **[AJAN] Ayarlar**: Bölüm 3.1'deki satırlar; `backend/README.md` ortam değişkenleri tablosuna `OSRM_URL`, `NOMINATIM_URL` (isteğe bağlı), `TRUSTED_PROXY_HOPS` (yerelde 0, yayında vekil sayısı) eklenir; `.env.example`'a boş/varsayılan satırlar.

3. **[AJAN] Dış servis katmanı**:
   3.1. `ExternalCallThrottle`: servis adına göre saniyede 1 izin; bekleme `max-wait-ms`'i aşarsa çağıran servis kendi `*UnavailableException`'ını fırlatır.
   3.2. `RoutingService`: `osrm.base-url` + `/route/v1/driving/{lon,lat;...}?steps=true&overview=full&geometries=geojson`; zaman aşımı `timeout-ms`; `code != Ok` veya rota yoksa `RouteNotFoundException`; ağ hatası, zaman aşımı, 5xx → `RoutingUnavailableException`. Yanıt tipli iç sınıflara (`RoutingResult`: toplam mesafe ve süre, adımlar (mesafe, süre), geometri).
   3.3. `RoadSplitter`: adımlardan şehir içi ve otoyol km.
   3.4. `GeocodingService`: `nominatim.base-url`; arama (en çok 8, `accept-language`, Türkiye `viewbox` önceliği), ters arama, paylaşılan bağlantı (`calculation.md` kural 11). Yanıtlar `GeocodeResultDto`. Hata → `GeocodingUnavailableException`; mevcut bağlantı ayrıştırma mantığı ve testleri korunur.

4. **[AJAN] Hesaplama çekirdeği**:
   4.1. `FuelCostCalculator`: `calculation.md` kural 5 ve 7 (LPG, elektrik, PHEV menzilin yolculuk boyunca bir kez kullanılması).
   4.2. `Co2Estimator`: kural 8.
   4.3. `CalculationEngineService`: istek doğrulama (kural 1, 2), aracın çözülmesi (kayıtlı araç → `ConsumptionResolver`; donanım → fabrika), fiyat (kural 6; `FUEL_PRICE_MISSING`), rota çağrıları (kural 3), bacaklar, toplamlar, kişi başı, CO₂, `tolls = []`, `tollCostTl = 0`, `tollsIncluded = false`, yanıt (`RouteCostResponseDto`), istatistik kaydı.
   4.4. Geometri sadeleştirme (Bölüm 3.1).

5. **[AJAN] Sınırlar**: `ClientIpResolver` (kural 13), `GuestRateLimiter` filtresi (Bölüm 3.2), `SecurityConfig`'e eklenmesi. Limit aşımında standart JSON `429 TOO_MANY_REQUESTS`.

6. **[AJAN] DTO, istisna ve hata eşlemesi**: `calculation.md` Bölüm 6 DTO'ları (Bean Validation, Türkçe mesajlar; `VehicleInputDto` için "tam olarak bir biçim" sınıf düzeyi doğrulayıcı); `RouteNotFoundException` → `422 ROUTE_NOT_FOUND`, `FuelPriceMissingException` → `422 FUEL_PRICE_MISSING`, `RoutingUnavailableException` → `503 ROUTING_UNAVAILABLE`, `GeocodingUnavailableException` → `503 GEOCODING_UNAVAILABLE`; `GlobalExceptionHandlerTest`'e eklemeler. Eski `OsrmServiceException` ve controller içi handler'lar kaldırılır.

7. **[AJAN] Controller'lar**: `CalculateController` (`POST /route-cost`), `GeocodingController` (`GET /search`, `GET /reverse`, `POST /resolve-shared-link` gövdesi `ResolveLinkRequestDto`), her metot `@PreAuthorize("hasAuthority('CALC_RUN')")`. Kimlik `@AuthenticationPrincipal` ile (anonimde `null`).

8. **[AJAN] Birim testleri** (Spring bağlamı yok, sahte OSRM/Nominatim yanıtları): `calculation.md` Bölüm 10 birim listesi; mevcut `CalculationEngineServiceTest` ve `GeocodingLinkParsingTest` yeni sınıflara uyarlanır.

9. **[AJAN] Entegrasyon testleri**: `it/CalculationIT` (C1–C7, C9–C11) ve `it/GeocodingIT` (C8 ve arama/ters arama/bağlantı başarılı yolları). `RoutingService`'in HTTP katmanı ve Nominatim çağrısı `@MockBean` veya sahte HTTP sunucusu ile (gerçek ağ yok); P05'teki `AbstractIntegrationTest` `@MockBean` listesi gerekiyorsa yeni sınıf adlarına göre güncellenir (bağlam tek kalır). Mevcut IT'ler geçmeye devam eder.

10. **[AJAN] Dokümantasyon**: `docs/05-ui-ux-guidelines.md` Bölüm 6 tablosuna `FUEL_PRICE_MISSING` satırı (`calculation.md` Bölüm 8 metni).

11. **[AJAN] Doğrulama**: Bölüm 5'teki komutları sırayla çalıştır, gerçek çıktıyı rapora işle. DB parolasını kullanıcıdan iste; hiçbir dosyaya, loga veya rapora yazma. Geçici değerler yalnızca komut oturumunda. Gerçek `yolhesaplayici` veritabanında veri silinmez.

## 5. Kabul kriterleri

| K | Bağlı adım | Komut (`backend/` içinde) | Beklenen |
|---|---|---|---|
| K1 | 1–7 | `mvn -q -DskipTests package` | Hatasız biter |
| K2 | 8 | Ortam değişkeni yokken `mvn test` | Başarısız 0; yeni birim testi sayısı raporda |
| K3 | 9 | `TEST_*` değişkenleriyle `mvn verify -Pit` | `BUILD SUCCESS`; başarısız 0; `CalculationIT`, `GeocodingIT` test sayıları ve C1–C11 eşleme tablosu raporda |
| K4 | 1 | Gerçek veritabanına karşı uygulamayı başlat | `Successfully validated 10 migrations`, `Started BackendApplication`; `users` ve `user_vehicles` sayıları önce ve sonra aynı |
| K5 | 3, 7 | Çalışan uygulamada tokensız gerçek bir hesaplama (İstanbul Kadıköy → Ankara Kızılay, `trimId` ile, gidiş-dönüş, 1 durak) | 200; `legs` 2 öğe; `cityKm + highwayKm ≈ totalDistanceKm` (±0,1); `tollsIncluded=false`; `route_calculations`'a 1 satır, `user_id` NULL |
| K6 | 6, 7 | `grep -rnE "https?://" src/main/java` ve `grep -rn "Map<String" src/main/java/com/yolhesaplayici/controller/CalculateController.java src/main/java/com/yolhesaplayici/controller/GeocodingController.java src/main/java/com/yolhesaplayici/dto` | Dış servis adresi Java kodunda yok (izinli: paylaşılan bağlantı alan adı listesi); `Map<String` eşleşmesi yok |
| K7 | 6 | Çalışan uygulamada `OSRM_URL=http://127.0.0.1:9` (kapalı port) ile hesaplama | 503, gövde `{"error":"ROUTING_UNAVAILABLE",...}` |
| K8 | 5 | Çalışan uygulamada tokensız 31 adres araması (`TRUSTED_PROXY_HOPS=0`, her istekte farklı sahte `X-Forwarded-For`) | 31. istek 429 (sahte başlık sınırı aşmaz) |
| K9 | 11 | DB parolası ve geçici değerlerin repoda araması (`git grep -c -F "<değer>"`, değer ekrana basılmadan) | Hiçbiri bulunmaz |

K5 gerçek OSRM ve Nominatim'e az sayıda istek atar; ağ yoksa "çalıştırılmadı" yaz. K4–K8 için veritabanı yoksa "çalıştırılmadı".

## 6. Bitiş raporu

`docs/prompts/README.md` Bölüm 4 şablonuyla `docs/prompts/raporlar/P09_rapor.md`. Ek: yeni, değişen ve silinen dosya sayısı; `mvn test` ve `mvn verify -Pit` test sayıları; C1–C11 eşleme tablosu; K5'teki gerçek hesaplamanın özet değerleri (mesafe, şehir/otoyol km, yakıt, toplam, CO₂); eski sınıflardan kaldırılanların listesi.

## Sürüm notları

- v1 (2026-12-22): ilk yazım.
- v2 (2026-12-22): LPG katsayısı (×1,20) kullanıcının doğrudan girdiği tüketime uygulanmaz. `User-Agent` iletişim bilgisi `app.contact` (`APP_CONTACT`, isteğe bağlı) ayarından gelir. K6 kapsamına yakıt fiyatı modülü dosyaları dahil değildir (CollectAPI adresi yakıt fiyatı modülünde ayara taşınır).
- v3 (2026-12-22): Metin düzenlemesi: Bölüm 1 yalnızca hedef durumu anlatacak şekilde yeniden yazıldı; kod ve kurallar değişmedi.
