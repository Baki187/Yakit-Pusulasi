# P12 Raporu
Tarih: 2026-12-22
Prompt sürümü: v1

Durum: **TAMAMLANDI** — K1–K8 geçti.

## Adım sonuçları

| Adım | Sonuç (geçti / kaldı / atlandı) | Not |
|---|---|---|
| 1 V12 migration, entity, repository | geçti | Üç tablo; V1–V11 değişmedi |
| 2 Kayıtlı rotalar | geçti | |
| 3 Yakıt defteri | geçti | |
| 4 Bakım | geçti | Ayrı güvenlik zinciri (`@Order(1)`) ve `MaintenanceTokenFilter` |
| 5 Hata eşlemeleri ve doküman | geçti | Dört kod; `docs/05` Bölüm 6'ya dört satır |
| 6 Birim testleri | geçti | 40 yeni test |
| 7 Entegrasyon testleri | geçti | 28 yeni test |
| 8 Doğrulama | geçti | Aşağıdaki tablo |

## Kabul kriterleri

| K | Komut | Beklenen | Gerçekleşen | Sonuç |
|---|---|---|---|---|
| K1 | `mvn -q -DskipTests package` | Hatasız | Çıkış 0, çıktı yok | GEÇTİ |
| K2 | `mvn test` (ortam değişkensiz) | Başarısız 0 | `Tests run: 307, Failures: 0, Errors: 0, Skipped: 0` | GEÇTİ |
| K3 | `mvn verify -Pit` | `BUILD SUCCESS` | 307 birim + `Tests run: 169, Failures: 0, Errors: 0, Skipped: 0`, `BUILD SUCCESS` | GEÇTİ |
| K4 | Gerçek veritabanıyla başlatma | 12 migration; sayılar aynı | `Successfully validated 12 migrations`, V12 uygulandı, `Started BackendApplication`; `users` 2 → 2, `user_vehicles` 2 → 2 | GEÇTİ |
| K5 | Bakım ucu: tokensız, yanlış, doğru | 401, 401, 200 | 401, 401, 200 ve `{"deletedRoutes":0,"deletedRefreshTokens":0,"deletedCalculations":0,"ranAt":...}` | GEÇTİ (test veritabanında, sapma 1) |
| K6 | `MAINTENANCE_TOKEN` tanımsızken bakım ucu | 401 | Rastgele token, boş başlık ve başlıksız istek: üçü de 401 | GEÇTİ |
| K7 | `grep "Map<String"` (üç controller) | Eşleşme yok | Eşleşme yok | GEÇTİ |
| K8 | `git grep -c -F` (izlenmeyen dosyalar dahil) | Hiçbiri bulunmaz | DB parolası, JWT anahtarı ve bakım token'ı bulunmadı | GEÇTİ |

- **K3 ilk denemede kaldı (169 testten 11'i, hepsi `FuelLogIT`).** Türkçe sistem dilinde Hibernate `MIN` fonksiyonunun adını `mın` diye küçültüyor ve sorgu 500 veriyordu. Sorgu küçük harfle yazıldı, nedeni koda not edildi; K1–K3 baştan çalıştırıldı.
- **K3, kaynak kodun birebir kopyasında çalıştırıldı;** K2 ile aynı anda koşup aynı `target` klasörüne yazmasınlar diye.
- K4 ve K6 18080, K5 18081 portunda denendi; uygulamalar denemeden sonra kapatıldı. V12 artık gerçek veritabanında uygulanmış durumda; dosyası değiştirilmemelidir.

### Entegrasyon senaryoları

| Senaryo | Test |
|---|---|
| R1 | `SavedRouteIT.r1CreateListOpen`, `r1OptionalFieldsHaveDefaults`, `r1ListOrderSearchAndExpiry`, `r1UpdateReplacesEverything` |
| R2 | `SavedRouteIT.r2DuplicateName`, `r2RouteLimit` (51. rota) |
| R3 | `SavedRouteIT.r3InvalidInput` |
| R4 (T13) | `SavedRouteIT.r4OthersRouteIsNotFound` |
| R5 | `SavedRouteIT.r5Recalculate`, `r5NoDaysAndRoutingFailure` |
| R6 | `SavedRouteIT.r6VehicleDeleted` |
| R7 | `MaintenanceIT.r7CleanupDeletesOnlyExpiredRows` |
| R8 (T22) | `MaintenanceIT.r8TokenIsRequired`, `r8TokensAreNotInterchangeable`, `MaintenanceDisabledIT.r8UndefinedTokenClosesEndpoint` |
| R9 | `SavedRouteIT.r9AccountDeletion` (yakıt kayıtları dahil) |
| L1 | `FuelLogIT.l1Crud` |
| L2 | `FuelLogIT.l2InvalidFields`, `l2OdometerMustBeConsistent` |
| L3 (T13) | `FuelLogIT.l3OthersDataIsNotFound` |
| L4 | `FuelLogIT.l4RealConsumption` |
| L5 | `FuelLogIT.l5ApplyRealConsumption`, `l5LpgAndOutOfRange` |
| L6 | `FuelLogIT.l6Unavailable`, `l6PhevElectricIsNotApplied` |
| L7 | `FuelLogIT.l7MonthlySummary` |
| L8 | `FuelLogIT.l8VehicleDeletion` |

`SavedRouteIT.locationIsNotLogged` ayrıca konum ve etiketin loga yazılmadığını denetler.

### Prompt'un istediği ek bilgiler

- **Testler:** 307 birim (önceki 267), 169 entegrasyon (önceki 141).
- **Dosyalar:** 42 yeni (34 ana, 8 test), 15 değişen backend dosyası; ayrıca `.env.example` ve iki doküman.
- **L4 örneği:** 600 km'de 42 L → gerçek tüketim **7,00 L/100 km**; aracın etkin değeri 5,85, fark %19,66, `suggestApply = true`.
- **Toplam tablo sayısı:** 16 (`flyway_schema_history` hariç).
- **Yeni bağımlılık yok.**

## Değişen ve oluşan dosyalar

- **Yeni, ana:** `V12__saved_routes_and_fuel_logs.sql`; `ClockConfig`; `SavedRouteController`, `FuelLogController`, `MaintenanceController`; 12 DTO dosyası (`LabelRequired` doğrulaması dahil); `SavedRoute`, `SavedRouteStop`, `FuelLog`; beş istisna; `SavedRouteMapper`, `FuelLogMapper`; `SavedRouteRepository`, `FuelLogRepository`; `MaintenanceTokenFilter`; `SavedRouteService`, `FuelLogService`, `RealConsumptionCalculator`, `MaintenanceService`
- **Yeni, test:** `SavedRouteIT`, `FuelLogIT`, `MaintenanceIT`, `MaintenanceDisabledIT`, `SavedRouteServiceTest`, `RealConsumptionCalculatorTest`, `MaintenanceServiceTest`, `MaintenanceTokenFilterTest`
- **Değişen, ana:** `GeoPointDto` (yalnızca açıklama), `Trim`, `UserVehicle`, `GlobalExceptionHandler`, `RefreshTokenRepository`, `RouteCalculationRepository`, `UserRepository`, `SecurityConfig`, `CalculationEngineService`, `FuelCostCalculator`, `application.properties`, `README.md`
- **Değişen, test:** `GlobalExceptionHandlerTest`, `AbstractIntegrationTest`, `PreAuthorizeCoverageTest`
- **Diğer:** `.env.example`, `docs/03-technical-architecture.md` (1 satır), `docs/05-ui-ux-guidelines.md` (4 satır)

Commit atılmadı.

## Prompt'tan sapmalar ve sebepleri

1. **K5 test veritabanında denendi.** Doğru token'lı çağrı süresi dolmuş satırları gerçekten siler; adım 8 ise gerçek veritabanında silmeyi yasaklıyor.
2. **PHEV elektrik modunda gerçek tüketim hesaplanmaz** (`realConsumption = null`, uygulama 409). Km sayacı benzinle gidilen yolu da içerir ve araçtaki yüzde düzeltme benzin tüketimine uygulanır; kural olduğu gibi uygulansaydı kWh değeri aracın benzin tüketimini bozardı.
3. **Listede olmayan dosyalar eklendi:** `InvalidFieldException` (km hatasında yanıta `odometerKm` alan adını koyar), `RealConsumptionUnavailableException`, `LabelRequired` (etiket hesaplamada isteğe bağlı, kayıtlı rotada zorunlu), `ClockConfig`, `MaintenanceDisabledIT` (tanımsız token ayrı bir uygulama bağlamı ister).
4. **Araç adı ve LPG katsayısı kodu ortak kullanıma açıldı.** Kopyalamamak için ad üretimi `Trim` ve `UserVehicle`'a taşındı, LPG kuralı `FuelCostCalculator` içinde paylaşılır hâle geldi; hesaplama davranışı değişmedi.

## Açık sorular ve sorunlar

1. **Aylık özetteki `totalAmount` belirsiz.** `fuel-log.md` kural 7 "tür bazında" diyor, DTO'da ise tek alan var. En dar yorum uygulandı: `totalAmount` yalnızca aktif yakıt türünü toplar; `totalCostTl` ve `logCount` bütün türleri kapsar. Tür bazında döküm isteniyorsa DTO değişmeli; P13'ten önce karar verilmesi iyi olur.
2. **Rota adının tekilliğinde harf duyarsızlığını servis sağlar.** `docs/04`'teki kısıt harfe duyarlıdır (`UNIQUE (user_id, name)`); servis eşzamanlı istekleri kullanıcı satırını kilitleyerek sıraya koyar. Büyük/küçük harf eşlemesi veritabanının dil ayarına bağlıdır: yerelde Türkçe (`I`/`ı`, `İ`/`i`), Neon'da farklı olabilir.
3. **Yeniden hesaplamada seçilen araç rotaya kaydedilmez** (doküman belirtmiyor). Kalıcı olması için rota `PUT` ile güncellenmelidir.
4. **Hesaplama başarısız olursa `last_used_at` değişmez** (doküman belirtmiyor).
5. **50 m'den yakın ardışık noktalarla rota kaydedilebilir,** ancak hesaplanırken 400 döner; `route.md` kaydetmede böyle bir kural tanımlamıyor.
