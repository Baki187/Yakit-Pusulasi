# Modül: Kayıtlı Rotalar (`route`)

Sürüm 1.0 — 22 Aralık 2026. Kapsadığı gereksinimler: FR-ROUTE-01..05. Tablolar: `04-database-design.md`
Bölüm 4.5 (`saved_routes`, `saved_route_stops`). Bakım görevi: `03-technical-architecture.md`, `security/authorization.md` Bölüm 2.3.

## 1. Amaç ve kapsam

Kullanıcı hesapladığı bir rotayı (başlangıç, ara duraklar, varış, araç, gidiş-dönüş, kişi sayısı) adıyla kaydeder,
listeler, açar, düzenler, siler ve güncel fiyatla yeniden hesaplar. Haftada kaç gün kullanıldığı girilirse aylık
maliyet tahmini gösterilir. Kullanıcının seçtiği saklama süresi dolan rotalar günlük bakım göreviyle silinir.
Bakım görevi aynı zamanda süresi geçmiş yenileme token'larını ve eski hesaplama istatistiklerini temizler.

## 2. Veri modelleri

**Backend** (`com.yolhesaplayici`):

| Katman | Sınıf |
|---|---|
| `entity` | `SavedRoute`, `SavedRouteStop` |
| `repository` | `SavedRouteRepository` |
| `dto` | `SavedRouteRequestDto`, `SavedRouteResponseDto`, `SavedRouteSummaryDto`, `RouteRecalculateRequestDto`, `RouteRecalculateResponseDto`, `MaintenanceResultDto` |
| `mapper` | `SavedRouteMapper` |
| `service` | `SavedRouteService`, `MaintenanceService` |
| `controller` | `SavedRouteController` (`/api/me/routes`), `MaintenanceController` (`/api/internal/maintenance`) |
| `security` | `MaintenanceTokenFilter` |
| `exception` | `RouteNameExistsException`, `RouteLimitExceededException`, `RouteVehicleMissingException` |

**Mobil** (`lib/features/route/`):

| Klasör | Dosya |
|---|---|
| `models/` | `saved_route.dart`, `saved_route_summary.dart` |
| `services/` | `route_api.dart` |
| `providers/` | `saved_routes_provider.dart` |
| `screens/` | `saved_routes_screen.dart` (S12), `route_detail_screen.dart` (S13) |
| `widgets/` | `save_route_sheet.dart`, `route_card.dart`, `monthly_cost_card.dart` |

## 3. Veritabanı tabloları

Migration **V12** (`V12__saved_routes_and_fuel_logs.sql`, yakıt defteri tablosuyla birlikte): `saved_routes`,
`saved_route_stops` (`04` Bölüm 4.5, `passenger_count` ve `last_used_at` dahil). Kısıt adları: `uq_saved_routes_user_name`,
`chk_saved_routes_lat`, `chk_saved_routes_lng`, `chk_saved_routes_days`, `chk_saved_routes_passengers`,
`uq_saved_route_stops_position`, `chk_saved_route_stops_position`; indeks `idx_saved_routes_user_id`.

## 4. Ekranlar

| Ekran | Dosya | Rol | Davranış |
|---|---|---|---|
| S12 Kayıtlı rotalar | `saved_routes_screen.dart` | U | Arama kutusu (ada göre), rota kartları (ad, başlangıç → varış, durak sayısı, araç, son kullanım), üstte saklama süresi bilgisi ("Rotaların 3 ay kullanılmazsa silinir"; sınırsızsa gösterilmez) ve Ayarlar'a bağlantı. Boş: "Kayıtlı rota yok; bir rota hesaplayıp kaydet". Alt gezinmede "Rotalar" sekmesi (`ROUTE_OWN_MANAGE`) |
| S13 Rota detayı | `route_detail_screen.dart` | U | Noktalar ve duraklar (sırayla), araç, gidiş-dönüş, kişi sayısı; "Haftada kaç gün" seçici (boş, 1–7) ve aylık maliyet kartı; "Güncel fiyatla hesapla" (sonuç S06'da); "Hesapla ekranında aç" (noktaları S04 formuna yükler); yeniden adlandır, sil (onay). Araç silinmişse uyarı ve araç seçimi |
| S06 eklemesi | `save_route_sheet.dart` | U | S06'da "Kaydet" düğmesi (`ROUTE_OWN_MANAGE`); alt sayfa: ad (varsayılan "Başlangıç → Varış"), haftada kaç gün (isteğe bağlı). Misafirde düğme görünür, dokununca giriş istemi; girişten sonra S06'ya dönülür ve kaydetme sürer (`05` Bölüm 3.2) |

## 5. Kullanıcı işlemleri ve iş kuralları

1. **Kaydetme:** ad 1–100 karakter (kırpılır), kullanıcı içinde benzersiz (büyük/küçük harf duyarsız;
   `409 ROUTE_NAME_EXISTS`). Başlangıç ve varış zorunlu, en çok 8 durak (sıra listedeki sıradır), her noktada
   etiket 1–200 karakter. Araç isteğe bağlı; verilirse kullanıcının aracı olmalı (`404`). Kullanıcı başına en
   çok 50 rota (`409 ROUTE_LIMIT_REACHED`). `last_used_at = now`.
2. **Listeleme:** `last_used_at` azalan; `q` ada göre büyük/küçük harf duyarsız arama; her öğede `expiresAt`
   (`last_used_at` + kullanıcının saklama süresi; `unlimited` ise `null`).
3. **Güncelleme (`PUT`):** kaydetmeyle aynı gövde ve kurallar, tam değiştirme; duraklar baştan yazılır.
   `last_used_at = now`.
4. **Yeniden hesaplama:** rotanın noktaları, gidiş-dönüş ve kişi sayısıyla hesaplama modülü çağrılır
   (`CalculationEngineService`, istatistik kaydı dahil). Araç: istekte `userVehicleId` varsa o (kullanıcının
   olmalı), yoksa rotanın aracı; ikisi de yoksa `409 ROUTE_VEHICLE_MISSING`. `last_used_at = now`.
   Yanıt hesaplama yanıtının tamamı + `monthlyCostTl`.
   İstekte verilen araç yalnızca o hesaplamada kullanılır, rotaya yazılmaz (kalıcı değişiklik `PUT` ile).
   Hesaplama başarısız olursa `last_used_at` değişmez.
5. **Aylık maliyet** (FR-ROUTE-04): `days_per_week` doluysa
   `aylık = toplam_maliyet × days_per_week × 52 / 12` (2 ondalık, `HALF_UP`); boşsa `null`.
6. **Silme:** rota ve durakları silinir. Araç silinince rotanın `user_vehicle_id` alanı boşalır (veritabanı).
7. **Saklama süresi** (FR-ROUTE-05): `users.route_retention` (`1m`, `3m`, `12m`, `unlimited`); süre `last_used_at`'ten
   sayılır. Ayar değişince mevcut rotalara bir sonraki bakımda uygulanır.
8. **Bakım görevi** (`MaintenanceService.runCleanup()`, idempotent, tek transaction değil, her adım kendi
   transaction'ında): (a) süresi dolan kayıtlı rotalar; (b) süresi dolmuş veya 30 günden önce iptal edilmiş
   yenileme token'ları; (c) 90 günden eski bildirimler (`notification.md`); (d) 12 aydan eski `route_calculations` satırları (yönetim modülü bu süreyi
   `app_settings`'ten okur); (e) 12 aydan eski denetim kayıtları (`admin.md`). Sonuç: silinen satır sayıları. Tetikleyiciler: her gün 03:30 (`Europe/Istanbul`)
   zamanlanmış görev ve `POST /api/internal/maintenance/cleanup` (sunucu uyuduğu için dış zamanlayıcı da çağırır).
9. **Bakım uç noktası yetkisi:** `X-Maintenance-Token` başlığı `MAINTENANCE_TOKEN` ortam değişkeniyle sabit
   zamanlı karşılaştırılır. Değişken tanımsızsa uç nokta her istekte `401`. Token yalnızca bu yolda geçerlidir,
   hiçbir rol yetkisi vermez; kullanıcı token'ı bu yolu açmaz.

## 6. API detayları

| Metot ve yol | Yetki | İstek | Yanıt |
|---|---|---|---|
| `GET /api/me/routes` | `ROUTE_OWN_MANAGE` | `q?` | 200 `SavedRouteSummaryDto[]` |
| `POST /api/me/routes` | `ROUTE_OWN_MANAGE` | `SavedRouteRequestDto` | 201 `SavedRouteResponseDto` |
| `GET /api/me/routes/{id}` | `ROUTE_OWN_MANAGE` | — | 200 `SavedRouteResponseDto` |
| `PUT /api/me/routes/{id}` | `ROUTE_OWN_MANAGE` | `SavedRouteRequestDto` | 200 `SavedRouteResponseDto` |
| `DELETE /api/me/routes/{id}` | `ROUTE_OWN_MANAGE` | — | 204 |
| `POST /api/me/routes/{id}/calculate` | `ROUTE_OWN_MANAGE` | `RouteRecalculateRequestDto` (`userVehicleId?`) | 200 `RouteRecalculateResponseDto` |
| `POST /api/internal/maintenance/cleanup` | `X-Maintenance-Token` | — | 200 `MaintenanceResultDto` |

DTO alanları:

- `SavedRouteRequestDto`: `name`, `origin` (`GeoPointDto`, etiket zorunlu), `stops` (0–8), `destination`, `userVehicleId?`, `roundTrip`, `passengerCount` (1–9, varsayılan 1), `daysPerWeek?` (1–7).
- `SavedRouteResponseDto`: istek alanları + `id`, `vehicle` (`{userVehicleId, displayName}` veya araç silindiyse `null`), `createdAt`, `updatedAt`, `lastUsedAt`, `expiresAt`.
- `SavedRouteSummaryDto`: `id`, `name`, `originLabel`, `destinationLabel`, `stopCount`, `vehicleName?`, `roundTrip`, `daysPerWeek?`, `lastUsedAt`, `expiresAt`.
- `RouteRecalculateResponseDto`: `result` (`RouteCostResponseDto`), `monthlyCostTl?`.
- `MaintenanceResultDto`: `deletedRoutes`, `deletedRefreshTokens`, `deletedCalculations`, `deletedNotifications`, `ranAt`.

## 7. Authentication ve Authorization

`/api/me/routes/**` yalnızca `ROUTE_OWN_MANAGE`; kaynak sahibi token'daki kullanıcıdır, başkasının rotası `404`.
Bakım uç noktası Bölüm 5 kural 9; `SecurityConfig`'te bu yol JWT kuralları dışında, `MaintenanceTokenFilter` ile
korunur ve `PreAuthorizeCoverageTest` istisna listesine eklenir.

## 8. Hata yönetimi ve doğrulama

| HTTP | `error` | Durum |
|---|---|---|
| 400 | `INVALID_REQUEST` | Doğrulama (ad, etiket, koordinat, durak sayısı, gün, kişi) |
| 401 | `UNAUTHORIZED` | Bakım token'ı yok, yanlış veya tanımsız |
| 404 | `RESOURCE_NOT_FOUND` | Rota veya araç yok / başkasının |
| 409 | `ROUTE_NAME_EXISTS` | Aynı adla rota var |
| 409 | `ROUTE_LIMIT_REACHED` | 50 rota sınırı |
| 409 | `ROUTE_VEHICLE_MISSING` | Yeniden hesaplamada araç yok |

Hesaplama hataları (`ROUTE_NOT_FOUND`, `ROUTING_UNAVAILABLE` …) yeniden hesaplamada aynen döner. Mobil metinler
(`05` Bölüm 6'ya eklenir): `ROUTE_NAME_EXISTS` "Bu adla kayıtlı bir rotan var.", `ROUTE_LIMIT_REACHED` "En fazla 50
rota kaydedebilirsin.", `ROUTE_VEHICLE_MISSING` "Bu rotanın aracı silinmiş; hesaplamak için bir araç seç."

## 9. Diğer modüllerle ilişkiler

| Modül | İlişki |
|---|---|
| Hesaplama | Yeniden hesaplama `CalculationEngineService`'i kullanır; S06'daki "Kaydet" |
| Araç | Rota aracı; araç silinince `user_vehicle_id` boşalır |
| Kimlik | `users.route_retention`; hesap silinince rotalar silinir; bakım görevi yenileme token'larını temizler |
| Yönetim | `app_settings.max_route_stops`, istatistik saklama süresi (V15 sonrası) |

## 10. Beklenen test senaryoları

Backend birim: aylık maliyet formülü, `expiresAt` hesabı (dört süre), bakım görevinin üç adımı (sahte saat).

Backend entegrasyon (`*IT`):

| # | Senaryo | Beklenen |
|---|---|---|
| R1 | Kaydet, listele, aç | 201; listede; durak sırası korunur |
| R2 | Aynı ad (farklı harf) | 409 `ROUTE_NAME_EXISTS` |
| R3 | 9 durak; başkasının aracı | 400; 404 |
| R4 | Başkasının rotasını okuma, güncelleme, silme, hesaplama | 404 (`security/authorization.md` T13) |
| R5 | Yeniden hesaplama, `daysPerWeek=5` | 200; `monthlyCostTl = toplam × 5 × 52 / 12`; `last_used_at` güncel |
| R6 | Araç silindikten sonra araçsız yeniden hesaplama; araçla | 409 `ROUTE_VEHICLE_MISSING`; 200 |
| R7 | Bakım: süresi dolan rota silinir, `unlimited` kalır; eski token ve eski istatistik silinir | Doğru sayılar; tekrar çağrıda 0 |
| R8 | Bakım ucu tokensız / yanlış / doğru; `MAINTENANCE_TOKEN` tanımsız | 401 / 401 / 200; 401 (`security/authorization.md` T22) |
| R9 | Hesap silinince rotalar | Kalmaz |

Mobil: S06 kaydetme alt sayfası (misafirde giriş istemi ve dönüş), S12 arama ve boş durum, S13 aylık maliyet
gösterimi, araç silinmiş uyarısı, "Hesapla ekranında aç".

## 11. Kodlama standartları ve mimari kurallar

`07-coding-standards.md` geçerlidir. Bu modüle özgü kararlar:

1. Koordinatlar `NUMERIC(9,6)`; API'de `lat`/`lon` (`GeoPointDto`), veritabanında `lat`/`lng`.
2. Rota hesaplaması hesaplama modülünde kalır; bu modül yalnızca çağırır.
3. Bakım token'ı karşılaştırması `MessageDigest.isEqual` ile; değer loglanmaz.
4. Migration yalnızca yeni dosya (V12).
