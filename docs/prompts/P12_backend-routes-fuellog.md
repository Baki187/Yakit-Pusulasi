# P12 — Backend Kayıtlı Rotalar, Yakıt Defteri ve Bakım Görevi (V12)

| Alan | Değer |
|---|---|
| ID | P12 |
| Modül | Kayıtlı rotalar ve yakıt defteri (backend) |
| Bağımlılık | P11 |
| Girdi dokümanları | docs/modules/route.md, docs/modules/fuel-log.md, docs/modules/calculation.md (Bölüm 6), docs/modules/vehicle.md (Bölüm 5 kural 4), docs/04-database-design.md (Bölüm 4.5, 6), docs/06-authentication-authorization.md (Bölüm 3.2, 3.3, 8), docs/07-coding-standards.md |
| Hedef | Kayıtlı rotalar ve yakıt defteri backend'de `route.md` ve `fuel-log.md` ile birebir kurulur: V12 migration'ı, rota kaydetme/listeleme/düzenleme/silme/yeniden hesaplama ve aylık maliyet, yakıt kayıtları, gerçek tüketim, öneriyi araca uygulama, aylık özet, günlük bakım görevi ve korumalı bakım uç noktası |

## 1. Amaç ve kapsam

Bu prompt iki kullanıcı modülünün backend tarafını kurar:

1. **Kayıtlı rotalar** (`docs/modules/route.md`): rotayı adıyla kaydetme, listeleme, açma, tam güncelleme,
   silme; güncel fiyatla yeniden hesaplama ve aylık maliyet; saklama süresine göre silinme.
2. **Yakıt defteri** (`docs/modules/fuel-log.md`): yakıt alımı kayıtları, km tutarlılığı, ardışık "depo doldu"
   kayıtlarından gerçek tüketim, gerçek tüketimi araç tüketimi olarak uygulama, aylık harcama özeti.
3. **Bakım görevi** (`route.md` Bölüm 5 kural 8–9): süresi dolan rotaları, eski yenileme token'larını ve eski
   hesaplama istatistiklerini silen günlük görev ve `MAINTENANCE_TOKEN` ile korunan uç nokta.

**Bu prompt'ta yoktur:** mobil ekranlar (P13), `app_settings` ile ayarlanabilir sınırlar (yönetim modülü;
şimdilik sabit: 8 durak, 50 rota, 12 ay istatistik), geçiş ücreti (geçiş modülü).

Bu prompt hedef durumu tarif eder. Hedefin bir parçası zaten varsa yeniden yazma; kabul kriterini çalıştır,
uyuyorsa "zaten sağlanıyordu" yaz, uymuyorsa yalnızca farkı düzelt. `V1`–`V11` migration dosyalarına dokunulmaz.

## 2. Girdi dokümanları

1. `docs/modules/route.md` ve `docs/modules/fuel-log.md` (tüm bölümler)
2. `docs/modules/calculation.md` Bölüm 6 (`GeoPointDto`, `RouteCostResponseDto`) ve `CalculationEngineService`
3. `docs/modules/vehicle.md` Bölüm 5 kural 2 ve 4 (`FuelTypeValidator`, `ConsumptionResolver`)
4. `docs/04-database-design.md` Bölüm 4.5 ve 6
5. `docs/06-authentication-authorization.md` Bölüm 3.2, 3.3 ve 8 (T13, T22)
6. `docs/07-coding-standards.md` ve `docs/prompts/README.md`

## 3. Kısıtlar

### 3.1 Sabit sürümler ve ayarlar

| Öğe | Değer |
|---|---|
| Yeni bağımlılık | Yok |
| Migration | `V12__saved_routes_and_fuel_logs.sql` (ilk satır `-- V12: Kayıtlı rotalar ve yakıt defteri`) |
| Sabitler | En çok 8 durak, kullanıcı başına 50 rota, istatistik saklama 12 ay, iptal edilmiş token saklama 30 gün (servis sabitleri; yönetim modülü ayara bağlayacak) |
| Ayar | `app.maintenance-token=${MAINTENANCE_TOKEN:}` (boş = uç nokta kapalı, her istek 401) |
| Zamanlanmış görev | `cron = "0 30 3 * * *"`, `zone = "Europe/Istanbul"` |
| Aylık katsayı | `52 / 12` (haftalık → aylık) |

### 3.2 Kararlar

| Konu | Karar |
|---|---|
| Bakım yolu güvenliği | `SecurityConfig`'te `/api/internal/maintenance/**` için ayrı bir `SecurityFilterChain` (`@Order` ile önce) veya `requestMatchers` + `permitAll` ve önünde `MaintenanceTokenFilter`; JWT bu yolda yetki vermez. Filtre başarısızlıkta standart JSON `401 UNAUTHORIZED` yazar |
| Saat | Süre hesapları için `Clock` bean'i enjekte edilir (testte sabit saat) |
| Yeniden hesaplama | `SavedRouteService`, `CalculationEngineService`'e rotanın noktalarıyla bir `RouteCostRequestDto` kurup çağırır; hesaplama kuralları kopyalanmaz |
| Gerçek tüketimin uygulanması | `FuelLogService` aracı `UserVehicleService` üzerinden günceller (araç modülünün doğrulamaları geçerli) |
| Ortam değişkeni | `MAINTENANCE_TOKEN` `RequiredEnvironmentCheck` listesine **eklenmez** (yerel çalışma ve testler etkilenmesin); `backend/README.md` ve `.env.example`'ta "yayında zorunlu" olarak belgelenir; `docs/03-technical-architecture.md` ortam değişkenleri tablosu "Yayında evet" olarak güncellenir |

### 3.3 YAPMA listesi

1. Konum, adres, etiket veya bakım token'ını loglama.
2. Hesaplama veya etkin tüketim kurallarını yeniden yazma; ilgili servisleri kullan.
3. Kullanıcı kimliğini yoldan veya gövdeden alma; başkasının kaynağına `403` dönme (`404` dön).
4. `Map<String, Object>` ile istek veya yanıt.
5. `V1`–`V11` dosyalarını değiştirme; mevcut testleri zayıflatma; P04–P11 kabul davranışını bozma.
6. Testlerde gerçek OSRM, Nominatim veya CollectAPI'ye istek atma.

## 4. Adımlar

1. **[AJAN] V12 migration**: `route.md` Bölüm 3 ve `fuel-log.md` Bölüm 3 (üç tablo, kısıt ve indeks adları birebir); entity'ler (`SavedRoute` ile `SavedRouteStop` arasında `position` sıralı `@OneToMany(cascade = ALL, orphanRemoval = true)`), repository'ler.

2. **[AJAN] Kayıtlı rotalar**: DTO'lar ve mapper (`route.md` Bölüm 6); `SavedRouteService` (Bölüm 5 kural 1–7); `SavedRouteController`; istisnalar `RouteNameExistsException` → `409 ROUTE_NAME_EXISTS`, `RouteLimitExceededException` → `409 ROUTE_LIMIT_REACHED`, `RouteVehicleMissingException` → `409 ROUTE_VEHICLE_MISSING`.

3. **[AJAN] Yakıt defteri**: DTO'lar ve mapper (`fuel-log.md` Bölüm 6); `RealConsumptionCalculator` (Bölüm 5 kural 4–6); `FuelLogService` (kural 1–7); `FuelLogController`; `REAL_CONSUMPTION_UNAVAILABLE` (409) eşlemesi.

4. **[AJAN] Bakım**: `MaintenanceService` (`route.md` kural 8; her adım kendi transaction'ında, sonuç sayıları), zamanlanmış görev, `MaintenanceController`, `MaintenanceTokenFilter` (kural 9, `MessageDigest.isEqual`), `SecurityConfig` düzenlemesi; `PreAuthorizeCoverageTest` istisna listesine `MaintenanceController`. Ayar satırı, `backend/README.md`, `.env.example`, `docs/03-technical-architecture.md` güncellemesi (Bölüm 3.2).

5. **[AJAN] Hata eşlemeleri ve doküman**: dört yeni kod `GlobalExceptionHandler` ve testinde; `docs/05-ui-ux-guidelines.md` Bölüm 6 tablosuna `route.md` ve `fuel-log.md` Bölüm 8'deki dört mobil metin.

6. **[AJAN] Birim testleri**: `route.md` ve `fuel-log.md` Bölüm 10 birim listeleri (`RealConsumptionCalculatorTest`, aylık maliyet ve `expiresAt`, `MaintenanceServiceTest` sabit saatle, `MaintenanceTokenFilterTest`).

7. **[AJAN] Entegrasyon testleri**: `it/SavedRouteIT` (R1–R6, R9), `it/MaintenanceIT` (R7, R8; `MAINTENANCE_TOKEN` testte sistem özelliğiyle verilir, değer test kodunda rastgele üretilir), `it/FuelLogIT` (L1–L8). Hesaplama dış servisleri mevcut `@MockBean`'lerle. Mevcut IT'ler geçmeye devam eder.

8. **[AJAN] Doğrulama**: Bölüm 5'teki komutları sırayla çalıştır, gerçek çıktıyı rapora işle. DB parolasını kullanıcıdan iste; hiçbir dosyaya, loga veya rapora yazma. Geçici değerler yalnızca komut oturumunda. Gerçek veritabanında veri silinmez.

## 5. Kabul kriterleri

| K | Bağlı adım | Komut (`backend/` içinde) | Beklenen |
|---|---|---|---|
| K1 | 1–5 | `mvn -q -DskipTests package` | Hatasız |
| K2 | 6 | Ortam değişkeni yokken `mvn test` | Başarısız 0; yeni birim testi sayısı raporda |
| K3 | 7 | `TEST_*` değişkenleriyle `mvn verify -Pit` | `BUILD SUCCESS`; R1–R9 ve L1–L8 eşleme tablosu raporda |
| K4 | 1 | Gerçek veritabanına karşı uygulamayı başlat | `Successfully validated 12 migrations`, `Started BackendApplication`; `users`, `user_vehicles` sayıları önce ve sonra aynı |
| K5 | 4 | Çalışan uygulamada (`MAINTENANCE_TOKEN` geçici bir değerle) bakım ucu: tokensız, yanlış token, doğru token | 401, 401, 200 ve `MaintenanceResultDto` |
| K6 | 4 | `MAINTENANCE_TOKEN` tanımsız başlatılmış uygulamada doğru biçimli herhangi bir token ile bakım ucu | 401 |
| K7 | 2–4 | `grep -rn "Map<String" src/main/java/com/yolhesaplayici/controller/SavedRouteController.java src/main/java/com/yolhesaplayici/controller/FuelLogController.java src/main/java/com/yolhesaplayici/controller/MaintenanceController.java` | Eşleşme yok |
| K8 | 8 | DB parolası ve geçici değerlerin repoda araması (`git grep -c -F "<değer>"`, değer basılmadan) | Hiçbiri bulunmaz |

K3–K6 için veritabanı veya parola yoksa "çalıştırılmadı" yaz.

## 6. Bitiş raporu

`docs/prompts/README.md` Bölüm 4 şablonuyla `docs/prompts/raporlar/P12_rapor.md`. Ek: yeni ve değişen dosya sayısı; `mvn test` ve `mvn verify -Pit` test sayıları; R1–R9 ve L1–L8 eşleme tablosu; L4'teki örnek gerçek tüketim değeri; veritabanındaki toplam tablo sayısı (`SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = 'public' AND table_name <> 'flyway_schema_history';`).

## Sürüm notları

- v1 (2026-12-22): ilk yazım.
- v2 (2026-12-22): Modül dokümanlarında netleştirme: aylık özette `totalAmount` yalnızca aktif yakıt türüdür, PHEV elektrik modunda gerçek tüketim hesaplanmaz, yeniden hesaplamada verilen araç rotaya yazılmaz ve başarısız hesaplama `last_used_at`'i değiştirmez. Üretilen kod bu kurallara uyar.
