# P17 Raporu
Tarih: 2026-12-22

Durum: **TAMAMLANDI.** K1–K8 geçti.

## Adım sonuçları

| Adım | Sonuç (geçti / kaldı / atlandı) | Not |
|---|---|---|
| 1 V15, entity, repository | geçti | `audit_logs`, `app_settings`, dört ayar |
| 2 Denetim kaydı | geçti | `NoOpAuditService` silindi; bütün çağrılar `AuditActions` sabitini kullanır |
| 3 Ayarlar | geçti | Araç sınırı, durak sınırı, fiyat eskime günü ve istatistik saklama süresi ayardan okunur |
| 4 İstatistik | geçti | Sayımlar veritabanında yapılır |
| 5 Uçlar | geçti | Beş uç; hepsinde `@PreAuthorize` |
| 6 Bakım görevi | geçti | Sonuca `deletedAuditLogs` eklendi |
| 7 Testler | geçti | +36 birim, +27 entegrasyon |
| 8 `backend/README.md` | geçti | "Uygulama ayarları" bölümü eklendi |
| 9 Doğrulama | geçti | Aşağıdaki tablo |

## Kabul kriterleri

| K | Komut | Beklenen | Gerçekleşen | Sonuç |
|---|---|---|---|---|
| K1 | `mvn -q -DskipTests package` | Hatasız | Çıkış 0, çıktı boş | GEÇTİ |
| K2 | `mvn test` (ortam değişkensiz) | Başarısız 0 | `Tests run: 372, Failures: 0, Errors: 0, Skipped: 0` (P16: 336; yeni 36) | GEÇTİ |
| K3 | `mvn verify -Pit` (`TEST_*` ile) | `BUILD SUCCESS` | `Tests run: 216, Failures: 0, Errors: 0, Skipped: 0`, `BUILD SUCCESS` (P16: 189; yeni 27) | GEÇTİ |
| K4 | Uygulamayı gerçek veritabanıyla başlatma | `Successfully validated 15 migrations`; sayılar aynı; 4 ayar | `Successfully validated 15 migrations`, `now at version v15`. Önce ve sonra: `users` 2, `user_vehicles` 2, `saved_routes` 1. `app_settings` 4 satır | GEÇTİ |
| K5 | `GET /api/app-config`; tokensız üç yönetim ucu | 200 ve sınırlar; üçü 401 | 200 `{"maxVehiclesPerUser":5,"maxRouteStops":8}`; `stats`, `audit-logs`, `settings` 401 | GEÇTİ |
| K6 | `grep` (kaldırılan adlar) | Eşleşme yok | Eşleşme yok | GEÇTİ |
| K7 | `grep` (`AuditLogRepository`) | Üç servis | `DatabaseAuditService`, `AuditLogQueryService`, `MaintenanceService` | GEÇTİ |
| K8 | `git grep -c -F` (izlenmeyen dosyalar dahil) | Bulunmaz | Parola sızmamış; not aşağıda | GEÇTİ |

- **K1, K2:** `target` klasörü K3 ile çakışmasın diye aynı dosyaların geçici bir kopyasında çalıştırıldı. Sonradan yalnızca `AdminUserIT` ve `README.md` değişti; K3 birim testlerini proje klasöründe yeniden çalıştırdı (372, başarısız 0).
- **K3:** İlk tam çalıştırmada bir test kaldı: `AdminUserIT.t11UserCannotReachAnyAdminEndpoint` yönetim uçlarının tam listesini tutuyor ve yeni dört uç listede yoktu. Liste güncellendi; tablodaki sonuç ikinci tam çalıştırmaya aittir.
- **K4:** V15 gerçek veritabanına uygulandı; bundan sonra `V15__audit_and_settings.sql` değiştirilmemeli. Girişli davranış gerçek veritabanında değil, entegrasyon testlerinde denendi. Başlatılan uygulama kapatıldı.
- **K8:** Aranan değer yalnızca önceden var olan mobil test dosyalarında, başka sayıların parçası olarak geçiyor. Geçici JWT anahtarları komut içinde rastgele üretildi ve saklanmadı; bu yüzden ayrıca aranmadı.

### A1–A15 eşlemesi

| A | Test | Sonuç |
|---|---|---|
| A1 | `AdminIT.a1UserAndGuestAreRejected` | geçti |
| A2 | `AdminIT.a2AdminSeesOnlyStats` | geçti |
| A3 | `AdminIT.a3Stats`, `a3EmptyAndInvalidPeriod`, `a3TopVehiclesAreLimited` | geçti |
| A4 | `AuditLogIT.a4AuthenticationEvents`, `a4TokenReuse` | geçti |
| A5 | `AuditLogIT.a5UserPriceAndSettingEvents`, `a5OneRowPerFuelType`, `a5CatalogEvents`, `a5TollEvents`, `a5SuggestionEvents` | geçti |
| A6 | `AuditLogIT.a6RolledBackOperationLeavesNoRow`; tersi: `failedAuditRollsBackOperation` | geçti |
| A7 | `AuditLogIT.a7AccountDeletionKeepsRows` | geçti |
| A8 | `AuditLogIT.a8ListContent`, `a8FiltersAndPaging`, `a8InvalidFilters` | geçti |
| A9 | `AdminIT.a9VehicleLimit` | geçti |
| A10 | `AdminIT.a10StopLimit` | geçti |
| A11 | `AdminIT.a11FuelPriceMaxAge` | geçti |
| A12 | `AdminIT.a12InvalidAndUnchangedSettings` | geçti |
| A13 | `AdminIT.a13AppConfig` | geçti |
| A14 | `AdminIT.a14Cleanup` | geçti |
| A15 | `AuditLogIT.a15NoPersonalDataOrSecrets` | geçti |

Ek testler: `AdminIT.settingsList`, `AuditLogIT.rowsCannotBeChanged`.

### Olaylar

| Olay | Hedef türü | Ayrıntı alanları |
|---|---|---|
| `REGISTER`, `LOGIN`, `LOGIN_FAILED`, `LOGOUT`, `PASSWORD_CHANGED`, `ACCOUNT_DELETED` | `user` | yok |
| `TOKEN_REUSE_DETECTED` | `user` | yok (yapan boş) |
| `USER_BLOCKED`, `USER_UNBLOCKED` | `user` | yok |
| `ROLE_ASSIGNED` | `user` | `from`, `to` (rol kodu) |
| `FUEL_PRICE_UPDATED` | `fuel_price` (hedef: yakıt türü) | `from`, `to` (fiyat, 3 ondalık) |
| `TOLL_UPDATED` | `toll_point`, `toll_road` | `operation`, `name` |
| `CATALOG_CHANGED` | `brand`, `model`, `trim` | `operation`, `name` |
| `SUGGESTION_APPROVED`, `SUGGESTION_REJECTED` | `vehicle_suggestion` | `name` (marka ve model) |
| `SETTING_CHANGED` | `setting` (hedef: anahtar) | `from`, `to` (değer) |

## Değişen ve oluşan dosyalar

Yeni 32 (27 ana, 5 test), değişen 31 (21 ana, 9 test, `README.md`), silinen 1. Bu rapor sayılara dahil değildir.

**Yeni, ana:**
- Migration: `V15__audit_and_settings.sql`
- Entity ve repository: `AuditLog`, `AppSetting`, `AuditLogRepository`, `AppSettingRepository`
- DTO: `AdminStatsDto`, `DailyCountDto`, `TopVehicleDto`, `AuditLogDto`, `AuditDetails`, `AdminSettingDto`, `SettingUpdateItemDto`, `SettingsUpdateRequestDto`, `AppConfigDto`
- Mapper: `AuditLogMapper`, `AppSettingMapper`
- Servis: `DatabaseAuditService`, `AuditActions`, `AuditTarget`, `AuditLogQueryService`, `AppSettingsService`, `AppSettingKey`, `AdminStatsService`
- Controller: `AdminStatsController`, `AdminAuditLogController`, `AdminSettingsController`, `AppConfigController`

**Yeni, test:** `AdminIT`, `AuditLogIT`, `AppSettingsServiceTest`, `AdminStatsServiceTest`, `DatabaseAuditServiceTest`.

**Değişen, ana:** `application.properties`, `SecurityConfig`, `FuelPriceResponseDto` (yorum), `MaintenanceResultDto`, `VehicleLimitExceededException`, `RouteCalculationRepository`, `UserRepository`, `VehicleSuggestionRepository`, `AdminUserService`, `AuditService`, `AuthService`, `CalculationEngineService`, `CatalogAdminService`, `FuelPriceService`, `MaintenanceService`, `RefreshTokenService`, `SavedRouteService`, `TollAdminService`, `UserService`, `UserVehicleService`, `VehicleSuggestionService`.

**Değişen, test:** `AbstractIntegrationTest` (temizlik ayarları da boşalttığı için dört satır geri yazılır), `AdminUserIT`, `AuthServiceTest`, `CalculationEngineServiceTest`, `FuelPriceServiceTest`, `MaintenanceServiceTest`, `SavedRouteServiceTest`, `UserVehicleServiceTest`, `VehicleSuggestionServiceTest`.

**Silinen:** `NoOpAuditService`.

**Toplam:** 23 tablo (`flyway_schema_history` dahil; o hariç 22), 81 uç nokta (yeni 5).

## Prompt'tan sapmalar ve sebepleri

1. **Dokümanda adı geçmeyen iki mapper eklendi** (`AuditLogMapper`, `AppSettingMapper`): `07` Bölüm 3.3, entity–DTO dönüşümünü mapper'da ister.
2. **`target_type` için `CHECK` kısıtı eklendi:** `04` Bölüm 4.8'de yazmıyor, `07` Bölüm 4 yeni tablolarda istiyor. Yeni bir hedef türü migration gerektirir. `action` için kısıt yok; liste `AuditActions`'tadır.
3. **Kayıtlı rotanın yeniden hesaplanması durak sınırına takılmaz:** `admin.md` Bölüm 5 kural 8 sınır düşünce yalnızca yeni eklemenin engelleneceğini söylüyor.
4. **Ondalıklı ayar değeri (5.5) reddedilir:** istek alanı `BigDecimal`'dir; tam sayı alan 5.5'i sessizce 5'e çevirirdi.

## Açık sorular ve sorunlar

1. **Sınırı aşan eski rotayı düzenleme:** `PUT /api/me/routes/{id}` kaydetmeyle aynı kurala bağlı (`route.md` kural 3). Sınır 3'e inerse 4 duraklı eski rota, durak çıkarılmadan yeniden adlandırılamaz. İstenen bu mu?
2. **Sunucu saat dilimi:** İstatistikte gün sınırı sunucu saatidir. Sunucu UTC'de çalışırsa gün, Türkiye saatiyle 03:00'te değişir. Yayında sunucu `Europe/Istanbul` diliminde çalışmalı.
3. **`targetName` tanımı:** Doküman içeriğini belirtmiyor. Kullanıcı hedefinde güncel görünen ad, diğerlerinde `details.name` döner; yakıt fiyatı ve ayarda boştur.
4. **Eski ayar adı dokümanlarda duruyor:** `calculation.md` ve `fuel.md` hâlâ `fuel.price.max-age-days` özelliğinden söz ediyor. README kural 8 gereği değiştirilmedi.
