# P07 Raporu
Tarih: 2026-12-22
Prompt sürümü: v2

Durum: **TAMAMLANDI.** K1–K8 geçti. Gerçek `yolhesaplayici` veritabanı V9'da (v1 çalıştırmasında uygulandı).

## v2 ile gelen farklar

| Konu | Değişiklik |
|---|---|
| Kullanımdaki donanımın yakıt türü | `CatalogAdminService.updateTrim`: donanım bir kullanıcı aracındaysa ve `engineFuelType` değişiyorsa `409 CATALOG_IN_USE` ("Bu donanım kullanıcı araçlarında kullanıldığı için yakıt türü değiştirilemez."). Aynı yakıt türüyle diğer alanlar güncellenebilir. `CatalogInUseException`'a mesaj alan kurucu eklendi; hata kodu aynı |
| V10 testi | `CatalogAdminIT.v10CatalogInUseCannotBeDeleted`: kullanımdayken yakıt türü değişikliği 409 ve veritabanında değer değişmez; aynı türle güncelleme 200; araç silinince yakıt türü değişikliği 200 |
| Mobil test verisi | `mobile_app/test/register_screen_test.dart`: rakamlardan oluşan zayıf parola örneği `98765432` yapıldı (v1'de K8 aramasında eşleşiyordu). `flutter test test/register_screen_test.dart`: `All tests passed!` (6 test) |
| K6 | Yeni tanım: eşleşme araç modülü dosyalarında olmamalı |
| Yeniden çalıştırılanlar | K1, K2, K3, K6, K8. K4, K5 ve K7 v1 sonuçlarıdır (v2 şemayı ve `AdminController`'ı değiştirmedi) |

## Adım sonuçları

| Adım | Sonuç (geçti / kaldı / atlandı) | Not |
|---|---|---|
| 1 Ön kontrol (seed verisi) | geçti | V5'teki 44 donanımın hepsi `data_source = 'user'`; yakıt türleri `diesel` 13, `petrol` 21, `hev` 6, `electric` 3, `phev` 1. Uymayan değer yok, `UPDATE` gerekmedi. Gerçek ve test veritabanında da (salt okunur sorgu) kısıtları bozan satır 0 |
| 2 `V9__vehicle_module.sql` | geçti | 9 kısıt adı ve `idx_suggestions_user_id`; her blokta Türkçe yorum |
| 3 Entity'ler | geçti | `UserVehicle` 3 alan; `VehicleSuggestion` `reviewedBy`, `approvedTrimId`, tipli `consumptionData` (`SuggestedConsumption`). `Trim`'de 4 alan zaten eşlenmişti. `ddl-auto=validate` V9 sonrası geçiyor (K3, K5) |
| 4 Repository eklemeleri | geçti | Ek: `VehicleSuggestionRepository.findByIdForUpdate` (sapma 3) |
| 5 DTO'lar | geçti | `vehicle.md` Bölüm 6 birebir. `VehicleSuggestionResponseDto`'da `userId` yok. `UserVehicleResponseDto.trim` = `TrimResponseDto` (detay alanları + `brandName`, `modelName`) |
| 6.1 `ConsumptionResolver` | geçti | |
| 6.2 `TrimDataValidator` | geçti | Model yılları için `validateModelYears` da burada |
| 6.3 `UserVehicleService` | geçti | Ekleme ve güncellemede tüketim modu çakışması `400`; ana araç silinince `findFirstByUserIdOrderByCreatedAtAsc`; `setPrimary` değişmedi |
| 6.4 `VehicleService` | geçti | Sıralamalar zaten sağlanıyordu; `search` eklendi, öneri metotları `VehicleSuggestionService`'e taşındı |
| 6.5 `VehicleSuggestionService` | geçti | |
| 6.6 `CatalogAdminService` | geçti | v2: kullanımdaki donanımın yakıt türü değiştirilemez |
| 7 İstisnalar ve hata eşlemesi | geçti | 4 istisna, 4 işleyici, `GlobalExceptionHandlerTest`'te 4 test |
| 8 Controller'lar | geçti | `AdminController`'da yalnızca yakıt fiyatı uçları kaldı. `SecurityConfig` değişmedi (`GET /api/vehicles/**` aramayı da kapsıyor, diğer yollar `authenticated()` + `@PreAuthorize`) |
| 9 Birim testleri | geçti | 64 yeni test |
| 10 Entegrasyon testleri | geçti | `VehicleIT` 19, `SuggestionIT` 15, `CatalogAdminIT` 5; `AdminUserIT` T11 yeni uçlarla güncellendi |
| 11 Dokümantasyon | geçti | `05` Bölüm 6'ya 4 satır, `LAST_SUPER_ADMIN`'den sonra |
| 12 Doğrulama | geçti | Aşağıda |

## Kabul kriterleri

| K | Komut | Beklenen | Gerçekleşen | Sonuç |
|---|---|---|---|---|
| K1 | `mvn -q -DskipTests package` | Hatasız | v2: çıkış kodu 0, `target/backend-1.0-SNAPSHOT.jar` | GEÇTİ |
| K2 | `mvn test` (ortam değişkeni yok) | Başarısız 0 | v2: `Tests run: 160, Failures: 0, Errors: 0, Skipped: 0`, `BUILD SUCCESS` (P05'te 96; 64 yeni) | GEÇTİ |
| K3 | `mvn verify -Pit` (`TEST_*` → `yolhesaplayici_test`) | `BUILD SUCCESS`, başarısız 0 | v2: 160 birim + `Tests run: 103, Failures: 0, Errors: 0, Skipped: 0`, `BUILD SUCCESS`. v1 logunda `Migrating schema "public" to version "9 - vehicle module"` | GEÇTİ |
| K4 (v1) | `psql` ile `\d user_vehicles`, `\d vehicle_suggestions` | Yeni sütunlar ve kısıt adları | 3 + 2 yeni sütun; `chk_user_vehicles_active_fuel`, `_custom_price`, `_adjustment`, `_custom_city`, `_custom_highway`, `_consumption_mode`, `chk_suggestions_status`, `idx_suggestions_user_id`, iki FK `ON DELETE SET NULL`; `brand_name`, `model_name`, `status` `not null`. `pg_constraint`: `chk_trims_engine_fuel`, `chk_trims_data_source` | GEÇTİ |
| K5 (v1) | Gerçek `yolhesaplayici` ile başlat | `Successfully validated 9 migrations`, `Started BackendApplication`; sayılar aynı | `Successfully validated 9 migrations`, `Successfully applied 1 migration ... now at version v9`, `Started BackendApplication in 10.272 seconds`. `users` / `user_vehicles`: önce 1 / 0, sonra 1 / 0. Ek: `/api/health` 200, `/api/vehicles/search?q=gte` 200 (1 sonuç). Logda parola yok. Uygulama sonra durduruldu | GEÇTİ |
| K6 | `grep -rln "Map<String" .../controller .../dto` | Araç modülü dosyalarında eşleşme yok | v2: yalnızca `GeocodingController.java` ve `HealthController.java` (kendi modüllerinde ele alınır); `vehicle.md` Bölüm 2'deki controller ve DTO'larda 0 | GEÇTİ |
| K7 (v1) | `grep -n "suggestions" .../AdminController.java` | Eşleşme yok | Eşleşme yok (çıkış kodu 1) | GEÇTİ |
| K8 | DB parolası ve geçici değerlerin repoda araması | Bulunmaz | v2: DB parolası `git grep --untracked -l -F` ile 0 dosya (izlenmeyen dosyalar dahil); `backend/target` (jar hariç) 0; Maven çıktısı 0. `TEST_JWT_SECRET` ve K5'in `JWT_SECRET` değeri komut içinde üretildi, hiç yazdırılmadı ve saklanmadı; bu yüzden ayrıca aranamadı | GEÇTİ |

## Test sayıları

- `mvn test`: 160 (P05'te 96). Yeni 64: `ConsumptionResolverTest` 18, `TrimDataValidatorTest` 18, `VehicleSuggestionServiceTest` 13, `FuelTypeValidatorTest` 6, `UserVehicleServiceTest` +5, `GlobalExceptionHandlerTest` +4.
- `mvn verify -Pit`: 160 birim + 103 entegrasyon (P05'te 64): `AdminUserIT` 21, `AuthFlowIT` 23, `MeIT` 15, `VehicleIT` 19, `SuggestionIT` 15, `CatalogAdminIT` 5, `GuestAccessIT` 3, `OwnershipIT` 2.

## V1–V12 eşlemesi

| # | Test | Sonuç |
|---|---|---|
| V1 | `VehicleIT.v1GuestReadsSortedCatalog`, `v1UnknownCatalogRecordIsNotFound` (3 yol), `v1SearchMatchesBrandModelAndTrimNames`, `v1SearchRejectsInvalidQuery` | geçti |
| V2 | `VehicleIT.v2IncompatibleFuelIsRejected` (ekleme ve güncelleme) | geçti |
| V3 | `VehicleIT.v3SixthVehicleIsRejected` | geçti |
| V4 | `VehicleIT.v4EffectiveConsumptionFollowsMode`, `v4BothModesTogetherAreRejected`, `v4ValuesOutsideLimitsAreRejected` (8 değer) | geçti |
| V5 | `VehicleIT.v5OldestVehicleBecomesPrimary` | geçti |
| V6 | `SuggestionIT.v6UserSeesOnlyOwnSuggestions`, `v6SixthPendingSuggestionIsRejected`, `v6InvalidSuggestionIsRejected` (6 gövde) | geçti |
| V7 | `SuggestionIT.v7ApproveAddsTrimToCatalog`, `v7ApproveReusesExistingBrandAndModel`, `v7InvalidTrimLeavesSuggestionPending` | geçti |
| V8 | `SuggestionIT.v8RejectRequiresNote` | geçti |
| V9 | `CatalogAdminIT.v9DuplicateNamesAreRejected` | geçti |
| V10 | `CatalogAdminIT.v10CatalogInUseCannotBeDeleted` (silme 3 seviye + yakıt türü değişikliği) | geçti |
| V11 | `CatalogAdminIT.v11UserCannotManageCatalogOrSuggestions` (12 uç; misafir 401, `USER` 403), `AdminUserIT.t11UserCannotReachAnyAdminEndpoint` | geçti |
| V12 | `SuggestionIT.v12DeletedAccountLeavesAnonymousSuggestion` | geçti |

Ek: `SuggestionIT.adminListFiltersAndPages`, `unknownSuggestionIsNotFound`; `CatalogAdminIT.catalogCrud`, `invalidDataAndUnknownRecords`.

## Değişen ve oluşan dosyalar

29 yeni, 28 değişen, 0 silinen dosya (bu rapor hariç). `V1`–`V8` değişmedi. Commit atılmadı.

- **Yeni, `src/main` (22):** `V9__vehicle_module.sql`; `AdminCatalogController`, `AdminSuggestionController`, `MySuggestionController`; 9 DTO (`AdminSuggestionDto`, `ApproveSuggestionRequestDto`, `BrandRequestDto`, `CarModelRequestDto`, `RejectSuggestionRequestDto`, `SuggestedConsumptionDto`, `TrimRequestDto`, `TrimSearchResultDto`, `UserVehicleUpdateRequestDto`); `SuggestedConsumption`; 4 istisna; `CatalogAdminService`, `ConsumptionResolver`, `TrimDataValidator`, `VehicleSuggestionService`
- **Yeni, `src/test` (7):** `ConsumptionResolverTest`, `FuelTypeValidatorTest`, `TrimDataValidatorTest`, `VehicleSuggestionServiceTest`, `it/VehicleIT`, `it/SuggestionIT`, `it/CatalogAdminIT`
- **Değişen (27):** 3 controller, 6 DTO, 2 entity, `GlobalExceptionHandler`, 2 mapper, 5 repository, `UserVehicleService`, `VehicleService`; testlerden `GlobalExceptionHandlerTest`, `UserVehicleServiceTest`, `AbstractIntegrationTest`, `AdminUserIT`; `docs/05-ui-ux-guidelines.md`, `backend/README.md`; v2 ile `mobile_app/test/register_screen_test.dart`

Çalışma dizinindeki diğer `docs/` değişiklikleri (`03`, `04`, `auth.md`, `prompts/README.md`, `vehicle.md`, P07 prompt'u) bu çalışmadan önce de vardı.

## Prompt'tan sapmalar ve sebepleri

1. **Ondalık değerler doğrulamadan önce yuvarlanır.** İstek DTO'larının (`UserVehicle*`, `SuggestedConsumptionDto`, `TrimRequestDto`) yapıcısı `ConsumptionResolver.round` (2 basamak, `HALF_UP`) çağırır. Böylece yanıttaki değer veritabanındakiyle aynı olur. `0.004` gibi 0'a yuvarlanan bir değer de `CHECK` ihlali (500) yerine `400` alır. `round`, `1e999999999` gibi bir sayıyı açmaz; açsaydı bellek tükenirdi (testli).
2. **Öneri incelemesinde satır kilidi** (`findByIdForUpdate`, `PESSIMISTIC_WRITE`). Adım 4'teki listede yok. Kilit olmasa aynı öneriyi aynı anda onaylayan iki yönetici iki donanım oluşturabilirdi.
3. **`PUT /api/me/vehicles/{id}` tam değiştirmedir** (v2 ile `vehicle.md`'de belgelendi; artık sapma değil, kayıt için duruyor). Gönderilmeyen isteğe bağlı alan (takma ad, özel fiyat, tüketim) temizlenir; S09'daki "Fabrika değeri" seçeneği başka türlü uygulanamaz. Eski kod `null`'ı "değiştirme" sayıyordu. `activeFuelType` zorunlu.
4. **Donanım güncellemesi `data_source` ve `verified` değerlerini değiştirmez.** `vehicle.md` 5.7 "yöneticinin eklediği" donanımı tarif ediyor. Adım 6.6'daki cümle güncellemeyi de kapsıyor gibi okunabilir; dar yorum uygulandı.
5. **Ad karşılaştırması tamamen veritabanında yapılır** (`LOWER(TRIM(sütun)) = LOWER(:ad)`, ad Java'da `strip()` ile kırpılır). Java'da küçültme yapılmadığı için Türkçe yerel ayar etkisi yok. Yerel veritabanının collation'ı `Turkish_Türkiye.1254`, ama `LOWER('I')` sonucu `i` (denendi). JVM'in varsayılan yerel ayarı `tr`; testler bu yüzden `toLowerCase(Locale.ROOT)` kullanıyor.
6. **`AdminUserIT.T11` yönetim uç listesi 9 katalog ucuyla genişletildi; onay, ret ve katalog uçlarına geçerli gövde gönderiliyor.** `@Valid` gövde doğrulaması `@PreAuthorize`'dan önce çalışıyor: `{}` gövdesi `USER`'a 403 yerine 400 döndürürdü. Test zayıflamadı, yalnızca yetki denetimine ulaşabilmesi sağlandı.
7. **Entegrasyon testleri kataloğa `IT-` önekli markalar ekler; `AbstractIntegrationTest` bunları her testten önce siler** (donanım ve modeller cascade ile). Seed kataloğuna dokunulmaz.
8. **`backend/README.md`'de "Flyway `V1`–`V8` migration'larını uygular" cümlesi `V1`–`V9` yapıldı.** Prompt'ta yoktu; değişiklik sonrası yanlış kalacaktı.
9. **`SuggestedConsumption` bilinmeyen JSON anahtarlarını yok sayar.** Tipli eşlemeden önce `Map` ile yazılmış satırlar okunurken hata verilmez. Şu an iki veritabanında da öneri satırı yok.

## Açık sorular ve sorunlar

v1'deki kullanımdaki donanımın yakıt türü sorusu v2 ile kapandı.

1. **Öneri `year` alanının sınırı yok.** `vehicle.md` yalnızca `year?` diyor; 1950 – (bu yıl + 1) kuralı katalog ve onay için tanımlı.
2. **Eşzamanlılık:** araç sınırı (5), bekleyen öneri sınırı (5) ve katalog ad tekilliği "say, sonra ekle" biçiminde. Aynı anda gelen iki istek sınırı bir aşabilir; aynı anda eklenen iki aynı adlı marka (harf farkıyla) ikisi de kaydolabilir. Ana araç ve tam aynı ad veritabanı indeksiyle korunuyor. Araç sınırı için bu durum P04'ten beri var.
3. **Yılı boş donanımlar** model listesinde en üstte çıkar (PostgreSQL `DESC` sıralamada `NULL`'u önce koyar). Seed verisinde yok; yönetici yılı boş donanım eklerse görülür.
4. **`docs/prompts/README.md` indeksinde P07 durumu "Taslak" kaldı;** prompt istemediği için değiştirilmedi.
