# P17 — Backend yönetim: istatistik, denetim kaydı ve ayarlar (V15)

| Alan | Değer |
|---|---|
| ID | P17 |
| Modül | Yönetim (backend) |
| Bağımlılık | P05, P14, P16 |
| Girdi dokümanları | docs/modules/admin.md, docs/04-database-design.md (Bölüm 4.8), docs/06-authentication-authorization.md (Bölüm 1, 3, 4.3), docs/modules/vehicle.md (Bölüm 5), docs/modules/fuel.md (Bölüm 5), docs/modules/route.md (Bölüm 5), docs/07-coding-standards.md |
| Hedef | Güvenlik olayları ve yönetici işlemleri veritabanına kaydedilir; uygulama sınırları yönetici tarafından değiştirilebilen ayarlardan okunur; istatistik, denetim kaydı ve ayar uçları yetkiyle korunarak çalışır |

## 1. Amaç ve kapsam

Bu prompt yönetim modülünün backend bölümünü `docs/modules/admin.md` ile birebir kurar:

1. V15: `audit_logs`, `app_settings` ve başlangıç ayarları.
2. Denetim kaydının gerçek uygulaması; tüm olaylarda hedef ve ayrıntı.
3. Araç sınırı, durak sınırı, fiyat eskime günü ve istatistik saklama süresinin ayarlardan okunması.
4. İstatistik, denetim kaydı, ayar ve `app-config` uçları.

**Bu prompt'ta yoktur:** mobil ekranlar, kullanıcı yönetimi uçlarının davranış değişikliği.

Bu prompt hedef durumu tarif eder. Hedefin bir parçası zaten varsa yeniden yazma; kabul kriterini çalıştır,
uyuyorsa "zaten sağlanıyordu" yaz, uymuyorsa yalnızca farkı düzelt. `V1`–`V14` migration dosyalarına dokunulmaz.

## 2. Girdi dokümanları

1. `docs/modules/admin.md` (tüm bölümler; mobil bölümler yalnızca bilgi)
2. `docs/04-database-design.md` Bölüm 4.8
3. `docs/06-authentication-authorization.md` Bölüm 1 (yetkiler), 3 (uçlar), 4.3 (olaylar)
4. `docs/modules/vehicle.md`, `docs/modules/fuel.md`, `docs/modules/route.md` Bölüm 5 (sınırlar ve bakım görevi)
5. `docs/07-coding-standards.md` ve `docs/prompts/README.md`
6. Kod: `AuditService` ve onu çağıran tüm servisler, `UserVehicleService`, `FuelPriceService`, `SavedRouteService`, `CalculationEngineService`, `MaintenanceService`, `TollTariffCache`, `RouteCalculationRepository`, `UserRepository`, güvenlik yapılandırması

## 3. Kısıtlar

### 3.1 Sabit sürümler ve ayarlar

| Öğe | Değer |
|---|---|
| Yeni bağımlılık | Yok |
| Migration | `V15__audit_and_settings.sql` (ilk satır `-- V15: Denetim kaydı ve uygulama ayarları`) |
| Ayar anahtarları ve aralıkları | `admin.md` Bölüm 3 |
| Denetim kaydı saklama | 12 ay (servis sabiti) |
| İstatistik dönemi | 7–90 gün, varsayılan 30 |
| Sayfa boyutu | Varsayılan 20, en çok 100 |

### 3.2 Kararlar

| Konu | Karar |
|---|---|
| Denetim arayüzü | `AuditService.record(action, actorUserId, targetUserId)` kullanıcı hedefli olaylar için kalır; `record(action, actorUserId, AuditTarget target, AuditDetails details)` eklenir. `NoOpAuditService` yerini `DatabaseAuditService` alır ve silinir |
| İşlem sınırı | `DatabaseAuditService` çağıranın işlemine katılır (`REQUIRED`); ayrı işlem açmaz |
| Olay adları | `AuditActions` sabitlerinde; çağıranlar ve filtre doğrulaması aynı listeyi kullanır |
| Ayar okuma | `AppSettingsService` değerleri bellekte tutar (`TollTariffCache` ile aynı yaklaşım); değişiklikte önbellek commit sonrasında boşaltılır |
| Fiyat eskime günü | `fuel.price.max-age-days` özelliği ve `FUEL_PRICE_MAX_AGE_DAYS` değişkeni kaldırılır; tek kaynak `app_settings`'tir |
| Durak sınırı | DTO'daki `@Size(max = 8)` teknik üst sınır olarak kalır; ayardaki sınır serviste, dış servis çağrısından önce denetlenir: `400 INVALID_REQUEST`, `fields.stops` |
| Sınır mesajları | Hata mesajındaki sayı ayardan gelir ("En fazla 5 araç ekleyebilirsiniz") |
| Bakım sonucu | `MaintenanceResultDto`'ya `deletedAuditLogs` eklenir |
| `app-config` | Misafir uçlarıyla aynı güvenlik ve erişim düzenindedir |

### 3.3 YAPMA listesi

1. Denetim kaydına veya loga parola, token, e-posta, konum, IP adresi ya da yönetici notu yazma.
2. Denetim kaydını değiştiren veya silen uç ekleme.
3. İstatistik için satırları belleğe çekip sayma; rol adına göre yetki kararı verme.
4. Ayar varsayılanlarını ve aralıklarını `AppSettingKey` dışında tekrarlama.
5. Yeni bağımlılık ekleme; testlerde gerçek ağ kullanma.
6. `V1`–`V14` dosyalarını değiştirme; P04–P16 kabul davranışını bozma.

## 4. Adımlar

1. **[AJAN] V15 migration** (`04` Bölüm 4.8, `admin.md` Bölüm 3): tablolar, indeksler, dört ayar; entity ve repository'ler.

2. **[AJAN] Denetim kaydı**: `DatabaseAuditService`, `AuditActions`, `AuditTarget`, `AuditDetails`; tüm çağrılarda `admin.md` Bölüm 5 kural 1–4'e göre hedef ve ayrıntı.

3. **[AJAN] Ayarlar**: `AppSettingKey`, `AppSettingsService`; dört değerin kullanıldığı servislerin bağlanması (Bölüm 3.2).

4. **[AJAN] İstatistik**: `AdminStatsService` ve toplama sorguları (`admin.md` Bölüm 5 kural 10–11).

5. **[AJAN] Uçlar**: `admin.md` Bölüm 6'daki beş uç; her metot `@PreAuthorize`.

6. **[AJAN] Bakım görevi**: istatistik saklama süresi ayardan; 12 aydan eski denetim kayıtlarının silinmesi.

7. **[AJAN] Testler**: `admin.md` Bölüm 10 birim listesi ve `it/AdminIT` (A1–A15; gerekirse konuya göre birden fazla `*IT` sınıfı). Mevcut testler geçmeye devam eder.

8. **[AJAN] `backend/README.md`**: migration aralığı, kaldırılan `FUEL_PRICE_MAX_AGE_DAYS`, bakım bölümünde denetim kaydı, ayarların uygulamadan değiştiği bilgisi.

9. **[AJAN] Doğrulama**: Bölüm 5'teki komutları sırayla çalıştır, gerçek çıktıyı rapora işle. DB parolasını kullanıcıdan iste; hiçbir dosyaya, loga veya rapora yazma. Geçici değerler yalnızca komut oturumunda. Gerçek veritabanında veri silinmez.

## 5. Kabul kriterleri

| K | Bağlı adım | Komut | Beklenen |
|---|---|---|---|
| K1 | 1–6 | `backend/` içinde `mvn -q -DskipTests package` | Hatasız |
| K2 | 7 | Ortam değişkeni yokken `mvn test` | Başarısız 0; yeni test sayısı raporda |
| K3 | 7 | `TEST_*` değişkenleriyle `mvn verify -Pit` | `BUILD SUCCESS`; A1–A15 eşleme tablosu raporda |
| K4 | 1 | Gerçek veritabanına karşı uygulamayı başlat | `Successfully validated 15 migrations`; `users`, `user_vehicles` ve `saved_routes` sayıları önce ve sonra aynı; `app_settings` 4 satır |
| K5 | 5 | Çalışan uygulamada `GET /api/app-config`; tokensız `GET /api/admin/stats`, `/audit-logs`, `/settings` | 200 ve `{"maxVehiclesPerUser":5,"maxRouteStops":8}`; üçü 401 |
| K6 | 2, 3 | `grep -rn "NoOpAuditService\|MAX_VEHICLES_PER_USER\|CALCULATION_RETENTION_MONTHS\|max-age-days\|FUEL_PRICE_MAX_AGE_DAYS" backend/src backend/README.md` | Eşleşme yok |
| K7 | 2 | `grep -rnE "AuditLogRepository" backend/src/main/java --include=*Service.java -l` | Yalnızca `DatabaseAuditService`, `AuditLogQueryService`, `MaintenanceService` |
| K8 | 9 | DB parolası ve geçici değerlerin repoda araması (`git grep -c -F "<değer>"`, değer basılmadan) | Hiçbiri bulunmaz |

K3–K5 için veritabanı veya parola yoksa "çalıştırılmadı" yaz.

## 6. Bitiş raporu

`docs/prompts/README.md` Bölüm 4 şablonuyla `docs/prompts/raporlar/P17_rapor.md`. Ek: yeni ve değişen dosya sayıları; test sayıları; A1–A15 eşleme tablosu; olay adı → hedef türü ve ayrıntı alanları tablosu; toplam tablo ve uç nokta sayısı.

## Sürüm notları

- v1 (2026-12-22): ilk yazım.
