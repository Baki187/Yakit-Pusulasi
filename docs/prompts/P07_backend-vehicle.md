# P07 — Backend Araç Modülü (V9, kişisel tüketim, öneri inceleme, katalog yönetimi)

| Alan | Değer |
|---|---|
| ID | P07 |
| Modül | Araç (backend) |
| Bağımlılık | P05 |
| Girdi dokümanları | docs/modules/vehicle.md, docs/04-database-design.md (Bölüm 4.1, 4.2, 5, 6), docs/06-authentication-authorization.md (Bölüm 1.2, 3), docs/07-coding-standards.md |
| Hedef | Araç modülünün backend'i `vehicle.md` ile birebir hâle gelir: V9 migration'ı, katalog arama, kişisel tüketim ve etkin tüketim, öneri gönderme ve listeleme, öneri onayı (kataloğa donanım ekler) ve reddi, katalog yönetimi uçları, birim ve entegrasyon testleri |

## 1. Amaç ve kapsam

Bu prompt araç modülünün backend tarafını `docs/modules/vehicle.md` ile birebir kurar: araç kataloğu ve
arama, kullanıcı araçları ve kişisel tüketim, araç önerisi, önerinin incelenip kataloğa eklenmesi ve katalog
yönetimi. Tüm istek gövdeleri tipli ve doğrulamalıdır.

**Bu prompt'ta yoktur:** mobil ekranlar (P08), hesaplama motorunun etkin tüketimi kullanması (hesaplama
modülü), öneri sonucu bildirimi (bildirim modülü), `app_settings` ile ayarlanabilir araç sınırı (yönetim
modülü; sınır şimdilik sabit 5).

Bu prompt hedef durumu tarif eder. Hedefin bir parçası `backend/` içinde zaten varsa yeniden yazma;
kabul kriterini çalıştır, uyuyorsa "zaten sağlanıyordu" yaz, uymuyorsa yalnızca farkı düzelt.
`V1`–`V8` migration dosyalarına dokunulmaz.

## 2. Girdi dokümanları

1. `docs/modules/vehicle.md` (tüm bölümler; sınıf adları Bölüm 2, migration Bölüm 3, kurallar Bölüm 5, API ve DTO alanları Bölüm 6, hata kodları Bölüm 8, testler Bölüm 10)
2. `docs/04-database-design.md` Bölüm 4.1, 4.2, 5, 6
3. `docs/06-authentication-authorization.md` Bölüm 1.2 (sahiplik) ve 3 (uç nokta yetkileri)
4. `docs/07-coding-standards.md` ve `docs/prompts/README.md`
5. Mevcut kod: `VehicleController`, `AdminController`, `UserVehicleController`, `VehicleService`, `UserVehicleService`, `FuelTypeValidator`, ilgili entity, repository, DTO ve mapper'lar; P05'in entegrasyon testi altyapısı (`it/AbstractIntegrationTest`)

## 3. Kısıtlar

### 3.1 Sabit sürümler ve ayarlar

| Öğe | Değer |
|---|---|
| Yeni bağımlılık | Yok |
| Migration | `V9__vehicle_module.sql` (ilk satır `-- V9: Araç modülü kısıtları ve yeni sütunlar`) |
| Araç sınırı | 5 (`UserVehicleService` sabiti; yönetim modülü ayara bağlayacak) |
| Bekleyen öneri sınırı | Kullanıcı başına 5 |
| Arama | `q` 2–100 karakter, en çok 20 sonuç |
| Yönetici öneri listesi | Varsayılan `status=pending`, `size` varsayılan 20, en çok 100; sıralama `submitted_at` artan (eski önce) |
| Ondalık | `BigDecimal`, 2 basamak, `RoundingMode.HALF_UP` |

### 3.2 Kararlar

| Konu | Karar |
|---|---|
| Yönetim controller'ları | `AdminController` içindeki öneri uçları `AdminSuggestionController`'a taşınır; yakıt fiyatı uçları `AdminController`'da kalır (yakıt fiyatı modülü ayrıca düzenler). Yollar değişmez |
| Kullanıcının önerileri | `MySuggestionController` (`GET /api/me/suggestions`) |
| JSONB eşleme | `VehicleSuggestion.consumptionData` alanı `SuggestedConsumptionDto` karşılığı tipli bir sınıf (ör. `SuggestedConsumption` gömülü JSON) olarak `@JdbcTypeCode(SqlTypes.JSON)` ile eşlenir |
| Marka/model bulma (öneri onayı) | `LOWER(TRIM(name))` eşitliği; bulunamazsa oluşturulur. Yeni marka `country` alanı onay isteğindeki `brandCountry` |
| Silme kontrolü | `CATALOG_IN_USE` denetimi servis katmanında sorguyla yapılır (`EXISTS` sorgusu), veritabanı hatasına güvenilmez |
| Denetim olayı | `AuditService.record(action, actorId, targetUserId)`; öneri işlemlerinde hedef önerinin sahibi, katalog işlemlerinde `null` |

### 3.3 YAPMA listesi

1. `V1`–`V8` dosyalarını değiştirme; V9 dışında migration yazma.
2. Hesaplama motorunu (`CalculationEngineService`) değiştirme; etkin tüketim yalnızca `ConsumptionResolver`'da hesaplanır ve yanıtta gösterilir.
3. `Map<String, Object>` ile istek gövdesi alma; tüm gövdeler tipli ve doğrulamalı DTO.
4. Kullanıcı kimliğini yoldan veya gövdeden alma; yalnızca `@AuthenticationPrincipal`.
5. Başkasının aracına veya önerisine `403` dönme; `404` dön.
6. Yanıtlarda kullanıcının e-postasını gösterme (`AdminSuggestionDto.submittedBy` yalnızca `id` ve `displayName`).
7. Mevcut testleri silme veya zayıflatma; P04/P05 kabul davranışını bozma.
8. `mvn test`'e veritabanı gerektiren test ekleme; entegrasyon testleri `*IT` ve `-Pit` profilinde.

## 4. Adımlar

1. **[AJAN] Ön kontrol**: V5 seed verisindeki `trims.engine_fuel_type` ve `data_source` değerlerinin V9'daki `CHECK` listelerine uyduğunu `grep` ile doğrula; uymayan değer varsa raporda belirt ve V9'da `CHECK` eklemeden önce o satırları **düzelten** bir `UPDATE` ekle (V5'e dokunmadan).

2. **[AJAN] `V9__vehicle_module.sql`** — `vehicle.md` Bölüm 3'teki üç madde, kısıt adları açık yazılarak (`chk_user_vehicles_active_fuel`, `chk_user_vehicles_custom_price`, `chk_user_vehicles_adjustment`, `chk_user_vehicles_custom_city`, `chk_user_vehicles_custom_highway`, `chk_user_vehicles_consumption_mode`, `chk_suggestions_status`, `chk_trims_engine_fuel`, `chk_trims_data_source`), `idx_suggestions_user_id`. Her blok Türkçe yorumla açıklanır.

3. **[AJAN] Entity'ler**: `UserVehicle`'a üç yeni alan; `VehicleSuggestion`'a `reviewedBy` (`Long`), `approvedTrimId` (`Long`) ve tipli `consumptionData`; `Trim`'de `co2GKm`, `dataSource`, `verified`, `consumptionElectricKwh100km` alanlarının eşlendiğini doğrula. `ddl-auto=validate` V9 sonrası geçmeli.

4. **[AJAN] Repository eklemeleri**: `BrandRepository.findByNameIgnoreCase`, `existsByNameIgnoreCase(AndIdNot)`; `CarModelRepository` için marka içinde aynı ad kontrolü; `TrimRepository.search(q, Pageable)` (marka, model veya donanım adında büyük/küçük harf duyarsız `LIKE`; sonuç `TrimSearchResultDto` projeksiyonu); `UserVehicleRepository.existsByTrimId`, model ve marka için "kullanımda mı" `EXISTS` sorguları, `findFirstByUserIdOrderByCreatedAtAsc`; `VehicleSuggestionRepository.countByUserIdAndStatus`, `findByUserIdOrderBySubmittedAtDesc`, `findByStatus(..., Pageable)`, `findAll(Pageable)`.

5. **[AJAN] DTO'lar**: `vehicle.md` Bölüm 6'daki tüm DTO'lar, alan adları ve doğrulama sınırları birebir (Türkçe mesajlar). `VehicleSuggestionResponseDto`'dan `userId` kaldırılır. `UserVehicleResponseDto.trim` alanı marka ve model adını da taşır.

6. **[AJAN] Servisler**:
   6.1. `ConsumptionResolver` (`@Component`): `vehicle.md` Bölüm 5 kural 4. Girdi `Trim` + `UserVehicle`, çıktı `EffectiveConsumption(city, highway)`.
   6.2. `TrimDataValidator` (`@Component`): Bölüm 5 kural 8; ihlalde `IllegalArgumentException` (Türkçe, alan adını içeren mesaj).
   6.3. `UserVehicleService`: ekleme (sınır, ilk araç ana, yakıt doğrulama, tüketim modu çakışması `400`), güncelleme (`UserVehicleUpdateRequestDto`; donanım değişmez), silme (ana araç silinirse en eski kalan araç ana olur, tek transaction), mevcut `setPrimary` düzeltmesi korunur.
   6.4. `VehicleService`: katalog okuma sıralamaları ve `search`.
   6.5. `VehicleSuggestionService`: gönderme (bekleyen sınırı → `SuggestionLimitExceededException`), kullanıcının listesi, yönetici listesi (`status`: `pending`/`approved`/`rejected`/`all`, başka değer `400`), onay (Bölüm 5 kural 6; `TrimDataValidator`; tek transaction), ret (not zorunlu), denetim olayları.
   6.6. `CatalogAdminService`: marka, model, donanım ekleme/güncelleme/silme; `CatalogDuplicateException`, `CatalogInUseException`; donanımda `TrimDataValidator`; `data_source = 'manual'`, `verified = true`; `CATALOG_CHANGED` denetim olayı.

7. **[AJAN] İstisnalar ve hata eşlemesi**: `SuggestionLimitExceededException` → `409 SUGGESTION_LIMIT_REACHED`, `SuggestionAlreadyReviewedException` → `409 SUGGESTION_ALREADY_REVIEWED`, `CatalogDuplicateException` → `409 CATALOG_DUPLICATE`, `CatalogInUseException` → `409 CATALOG_IN_USE` (Türkçe mesajlar). `GlobalExceptionHandlerTest`'e dördü için test.

8. **[AJAN] Controller'lar** (`vehicle.md` Bölüm 6 tablosu birebir; her metot `@PreAuthorize`; `PreAuthorizeCoverageTest` değişmeden geçer): `VehicleController` (+ `GET /search`), `UserVehicleController` (güncelleme gövdesi `UserVehicleUpdateRequestDto`), `MySuggestionController`, `AdminSuggestionController`, `AdminCatalogController`. Öneri uçları `AdminController`'dan kaldırılır. `SecurityConfig`'te `GET /api/vehicles/**` zaten açık; yeni yollar için yalnızca gerekiyorsa farkı düzelt.

9. **[AJAN] Birim testleri** (Spring bağlamı yok): `ConsumptionResolverTest` (fabrika; yüzde +10 ve −20; yalnız şehir içi doğrudan değer; yuvarlama; PHEV elektrik değişmez; elektrikli araç), `FuelTypeValidatorTest` (tüm izinli ve izinsiz eşleşmeler), `TrimDataValidatorTest` (beş yakıt türü için eksik zorunlu alan, sınır dışı değerler, yıl aralığı), `UserVehicleServiceTest` eklemeleri (tüketim modu çakışması, ana araç silinince devir), `VehicleSuggestionServiceTest` (sınır, tekrar inceleme, notsuz ret).

10. **[AJAN] Entegrasyon testleri** (`it/` paketinde, P05 altyapısıyla): `VehicleIT` (`vehicle.md` V1–V5), `SuggestionIT` (V6–V8, V12), `CatalogAdminIT` (V9–V11). Gereken `ADMIN` kullanıcısı `createUserWithRole` ile. Mevcut IT'ler geçmeye devam eder.

11. **[AJAN] Dokümantasyon**: `docs/05-ui-ux-guidelines.md` Bölüm 6 tablosuna `vehicle.md` Bölüm 8'deki dört mobil metin eklenir (`LAST_SUPER_ADMIN` satırından sonra, aynı biçimde).

12. **[AJAN] Doğrulama**: Bölüm 5'teki komutları sırayla çalıştır, gerçek çıktıyı rapora işle. DB parolasını kullanıcıdan iste; hiçbir dosyaya, loga veya rapora yazma. `TEST_JWT_SECRET` yalnızca komut oturumunda geçici. Gerçek `yolhesaplayici` veritabanına yalnızca K5'te uygulama başlatılarak V9 uygulanır; veri silinmez.

## 5. Kabul kriterleri

| K | Bağlı adım | Komut (`backend/` içinde) | Beklenen |
|---|---|---|---|
| K1 | 2–8 | `mvn -q -DskipTests package` | Hatasız biter |
| K2 | 9 | Ortam değişkeni yokken `mvn test` | Başarısız 0; yeni birim testi sayısı raporda |
| K3 | 10 | `TEST_*` değişkenleri `yolhesaplayici_test`'i gösterirken `mvn verify -Pit` | `BUILD SUCCESS`; başarısız 0; `VehicleIT`, `SuggestionIT`, `CatalogAdminIT` test sayıları ve V1–V12 eşleme tablosu raporda |
| K4 | 2 | `psql` ile test veritabanında `\d user_vehicles` ve `\d vehicle_suggestions` | Yeni sütunlar ve Adım 2'deki kısıt adları görünür |
| K5 | 2, 3 | Gerçek `yolhesaplayici` veritabanına karşı uygulamayı başlat (IntelliJ ortam değişkenleriyle aynı değerler, ajan oturumunda) | `Successfully validated 9 migrations`, `Started BackendApplication`; başlangıçta ve sonda `SELECT COUNT(*) FROM users;` ve `SELECT COUNT(*) FROM user_vehicles;` aynı |
| K6 | 5, 8 | `grep -rln "Map<String" src/main/java/com/yolhesaplayici/controller src/main/java/com/yolhesaplayici/dto` | Araç modülü dosyalarında (`vehicle.md` Bölüm 2) eşleşme yok; adres ve sağlık controller'larındaki eşleşmeler kendi modüllerinde ele alınır |
| K7 | 8 | `grep -n "suggestions" src/main/java/com/yolhesaplayici/controller/AdminController.java` | Eşleşme yok |
| K8 | 12 | DB parolası ve geçici değerlerin repoda araması (`git grep -c -F "<değer>"`, değer ekrana basılmadan) | Hiçbiri bulunmaz |

K3–K5 için yerel PostgreSQL veya parola yoksa "çalıştırılmadı" yaz.

## 6. Bitiş raporu

`docs/prompts/README.md` Bölüm 4 şablonuyla `docs/prompts/raporlar/P07_rapor.md`. Ek: yeni, değişen ve silinen dosya sayısı; `mvn test` ve `mvn verify -Pit` test sayıları; V1–V12 eşleme tablosu (senaryo → test sınıfı ve metodu → sonuç); Adım 1'in sonucu (seed verisinde uymayan değer var mıydı).

## Sürüm notları

- v1 (2026-12-22): ilk yazım.
- v2 (2026-12-22): Kullanıcı aracında kullanılan donanımın yakıt türü değiştirilemez (`409 CATALOG_IN_USE`, V10'a eklendi). `PUT /api/me/vehicles/{id}` tam değiştirme olarak belgelendi. K6 kapsamı araç modülü dosyalarıyla sınırlandı.
- v3 (2026-12-22): Metin düzenlemesi: Bölüm 1 yalnızca hedef durumu anlatacak şekilde yeniden yazıldı; kod ve kurallar değişmedi.
