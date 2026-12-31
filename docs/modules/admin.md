# Modül: Yönetim (`admin`)

Sürüm 1.0 — 22 Aralık 2026. Kapsadığı gereksinimler: FR-ADMIN-01..05, FR-ROLE-05, FR-ROLE-07 (ekranlar).
Tablolar: `04-database-design.md` Bölüm 4.8. Yetkiler: `security/authorization.md` Bölüm 1.

## 1. Amaç ve kapsam

Yetkili kullanıcıların uygulamayı izlediği ve yönettiği bölüm:

1. **İstatistik:** kullanıcı ve hesaplama sayıları, günlük hesaplama grafiği, en çok kullanılan araçlar.
2. **Kullanıcı yönetimi:** arama, engelleme, engeli kaldırma, rol atama.
3. **Denetim kaydı:** güvenlik olayları ve yönetici işlemlerinin değiştirilemez listesi.
4. **Uygulama ayarları:** sınırlar ve saklama süreleri; yeniden kurulum gerektirmeden değişir.

Araç önerisi (S25), katalog (S26), yakıt fiyatı (S27) ve geçiş ücreti (S28) ekranları kendi modüllerindedir; bu modül
onlara tek giriş noktası (S22) sağlar.

## 2. Veri modelleri

**Backend** (`com.yolhesaplayici`):

| Katman | Sınıf |
|---|---|
| `entity` | `AuditLog`, `AppSetting` |
| `repository` | `AuditLogRepository`, `AppSettingRepository`; istatistik sorguları `RouteCalculationRepository` ve `UserRepository` içinde |
| `dto` | `AdminStatsDto`, `DailyCountDto`, `TopVehicleDto`, `AuditLogDto`, `AuditDetails`, `AdminSettingDto`, `SettingUpdateItemDto`, `SettingsUpdateRequestDto`, `AppConfigDto` |
| `mapper` | `AuditLogMapper`, `AppSettingMapper` |
| `service` | `AuditService` (arayüz), `DatabaseAuditService`, `AuditActions`, `AuditTarget`, `AuditLogQueryService`, `AppSettingsService`, `AppSettingKey`, `AdminStatsService` |
| `controller` | `AdminStatsController`, `AdminAuditLogController`, `AdminSettingsController`, `AppConfigController` |

Kullanıcı yönetimi uçları (`AdminUserController`, `AdminUserService`) kimlik modülündedir.

**Mobil** (`lib/features/admin/`):

| Klasör | Dosya |
|---|---|
| `models/` | `admin_stats.dart`, `admin_user.dart`, `audit_log.dart`, `app_setting.dart` |
| `services/` | `admin_api.dart` |
| `providers/` | `admin_providers.dart` |
| `screens/` | `admin_home_screen.dart` (S22), `admin_users_screen.dart` (S23), `admin_user_detail_screen.dart` (S24), `audit_log_screen.dart` (S29), `app_settings_screen.dart` (S30) |
| `widgets/` | `stat_card.dart`, `daily_calculations_chart.dart`, `top_vehicles_list.dart` |

Uygulama sınırları (`AppConfigDto`) `lib/core/config/app_config_provider.dart` içindedir; tüm modüller kullanır.

## 3. Veritabanı tabloları

Migration **V15** (`V15__audit_and_settings.sql`): `audit_logs`, `app_settings` ve dört başlangıç ayarı.

| Ayar anahtarı | Varsayılan | Aralık | Kullanıldığı yer |
|---|---|---|---|
| `max_vehicles_per_user` | 5 | 1–20 | Araç ekleme |
| `max_route_stops` | 8 | 1–8 | Hesaplama ve rota kaydetme (üst değer veritabanı kısıtıdır) |
| `fuel_price_max_age_days` | 7 | 1–90 | Yakıt fiyatının "güncel değil" sayılması |
| `calculation_stats_retention_months` | 12 | 1–36 | Bakım görevi, `route_calculations` |

`audit_logs` hedefleri: `target_type` = `user`, `brand`, `model`, `trim`, `vehicle_suggestion`, `fuel_price`, `toll_point`,
`toll_road`, `setting`. `target_id` metindir (kimlik, yakıt türü veya ayar anahtarı). `details` alanları: `operation`
(`create`, `update`, `delete`), `name`, `from`, `to`; hepsi isteğe bağlıdır.

## 4. Ekranlar

| Ekran | Dosya | Rol | Davranış |
|---|---|---|---|
| S22 Yönetim paneli | `admin_home_screen.dart` | A (`STATS_VIEW`) | Üstte kartlar: toplam kullanıcı (altında son 7 günde yeni), bugünkü hesaplama, engelli kullanıcı, bekleyen öneri (dokununca S25). 7 / 30 gün seçimi; günlük hesaplama çubuk grafiği ve en çok kullanılan 5 araç. Altta yetkiye göre kısayollar. Aşağı çekerek yenileme |
| S23 Kullanıcılar | `admin_users_screen.dart` | A (`USER_VIEW`) | Ad veya e-posta araması (400 ms gecikmeli), durum filtresi (tümü, etkin, engelli), sayfalı liste; ad, e-posta, rol ve durum etiketi. Boş: "Kullanıcı bulunamadı" |
| S24 Kullanıcı detayı | `admin_user_detail_screen.dart` | A (`USER_VIEW`) | Bilgiler, kayıt ve son giriş tarihi, araç sayısı. "Engelle" / "Engeli kaldır" (`USER_BLOCK`) ve rol seçimi USER ↔ ADMIN (`ROLE_ASSIGN`), ikisi de onayla. İzin verilmeyen hedefte (kendisi, SUPER_ADMIN, ADMIN'in gördüğü ADMIN) düğme yerine açıklama |
| S29 Denetim kaydı | `audit_log_screen.dart` | S (`AUDIT_VIEW`) | Yeniden eskiye sayfalı liste; olay adı, yapan, hedef, değişiklik ("LPG: 22,00 → 23,50"), tarih ve saat. Olay türü ve tarih aralığı filtresi. Boş: "Kayıt yok" |
| S30 Uygulama ayarları | `app_settings_screen.dart` | S (`SETTINGS_EDIT`) | Dört sayı alanı; açıklama, izin verilen aralık, son güncelleyen ve tarih. "Kaydet" yalnızca değişenleri gönderir. Kaydetmeden çıkışta onay |

Hesabım'daki "Yönetim" bölümü tek girişten oluşur: "Yönetim paneli" (S22); en az bir yönetim yetkisi olan görür.
İstatistik bölümü `STATS_VIEW` ister. Yetkisi olmayan giriş ve kısayol hiç gösterilmez.

## 5. Kullanıcı işlemleri ve iş kuralları

1. **Denetim yazımı:** kayıt, işlemle aynı veritabanı işleminde yazılır; işlem geri alınırsa kayıt da geri alınır, kayıt
   yazılamazsa işlem tamamlanmaz. Olay listesi `security/authorization.md` Bölüm 4'tür.
2. `LOGIN_FAILED` yalnızca e-posta kayıtlı bir hesaba aitse yazılır.
3. **Hedef ve ayrıntı:** rol atamada `from`/`to` rol kodudur. Yakıt fiyatında her tür için ayrı kayıt yazılır
   (`from`, `to` fiyat; teyitte eşit). Katalog ve geçiş ücretinde `operation` ve `name`. Öneride hedef öneridir, `name`
   marka ve modeldir. Ayarda hedef anahtardır, `from`/`to` değerdir.
4. **Kayda yazılmayanlar:** parola, token, e-posta, konum, IP adresi, yönetici notu.
5. Denetim kaydını değiştiren veya silen uç yoktur. 12 aydan eski kayıtları günlük bakım görevi siler
   (`deletedAuditLogs`).
6. Yapan kullanıcı yoksa (otomatik işlem veya silinmiş hesap) `actorUserId` ve `actorName` boştur; ekranda "Sistem veya
   silinmiş hesap" yazar.
7. **Ayarlar:** değer tam sayıdır ve Bölüm 3'teki aralıkta olmalıdır. Aynı değer gönderilirse değişiklik ve kayıt
   oluşmaz. İstekteki bir ayar hatalıysa hiçbiri kaydedilmez.
8. Ayar değişikliği sonraki istekte geçerlidir. Sınır düşürülünce mevcut araçlar ve rotalar silinmez; yalnızca yeni
   ekleme engellenir. Sınırı aşan kayıtlı rota hesaplanabilir; düzenlenip kaydedilirken güncel sınır geçerlidir.
9. Tablodaki değer eksik veya geçersizse varsayılan kullanılır ve `WARN` loglanır.
10. **İstatistik dönemi:** `days` son N gündür, bugün dahildir; hesaplaması olmayan gün 0 olarak döner. Gün sınırı sunucu
    saatidir (`Europe/Istanbul`). En çok kullanılan araçlar aynı dönemden, eşitlikte ada göre sıralanır; donanımı
    silinmiş kayıtlar listeye girmez.
11. İstatistikler toplu sayıdır; kişi bazında hesaplama listelenmez.
12. **Kullanıcı işlemleri:** `security/authorization.md` Bölüm 1.3. İşlem onayında etkisi yazılır: engellenen kullanıcının oturumları kapanır.

## 6. API detayları

| Metot ve yol | Yetki | İstek | Yanıt |
|---|---|---|---|
| `GET /api/admin/stats` | `STATS_VIEW` | `days` (7–90, varsayılan 30) | 200 `AdminStatsDto` |
| `GET /api/admin/audit-logs` | `AUDIT_VIEW` | `action?`, `from?`, `to?` (tarih, ikisi de dahil), `page`, `size` | 200 `PageResponseDto<AuditLogDto>` |
| `GET /api/admin/settings` | `SETTINGS_EDIT` | — | 200 `AdminSettingDto[]` (Bölüm 3 sırası) |
| `PUT /api/admin/settings` | `SETTINGS_EDIT` | `SettingsUpdateRequestDto` | 200 `AdminSettingDto[]` |
| `GET /api/app-config` | `CATALOG_READ` (misafir dahil) | — | 200 `AppConfigDto` |

Kullanıcı uçları: `security/authorization.md` Bölüm 2 (`GET /api/admin/users`, `/{id}`, `/{id}/block`, `/{id}/unblock`, `/{id}/role`).

DTO alanları:

- `AdminStatsDto`: `totalUsers`, `newUsersLast7Days`, `blockedUsers`, `pendingSuggestions`, `calculationsToday`, `calculationsInPeriod`, `days`, `dailyCalculations` (`DailyCountDto[]`), `topVehicles` (`TopVehicleDto[]`, en çok 5).
- `DailyCountDto`: `date`, `count`. `TopVehicleDto`: `trimId`, `brandName`, `modelName`, `trimName`, `year`, `count`.
- `AuditLogDto`: `id`, `action`, `actorUserId?`, `actorName?`, `targetType?`, `targetId?`, `targetName?`, `details?` (`AuditDetails`), `createdAt`.
- `targetName`: kullanıcı hedefinde güncel görünen ad, diğer hedeflerde `details.name`; yakıt fiyatı ve ayarda boş.
- `AuditDetails`: `operation?`, `name?`, `from?`, `to?` (metin); boş alanlar yazılmaz.
- `AdminSettingDto`: `key`, `value`, `defaultValue`, `min`, `max`, `updatedAt`, `updatedByName?`.
- `SettingsUpdateRequestDto`: `settings` (`SettingUpdateItemDto[]`: `key`, `value`; en az 1, anahtar tekrarsız).
- `AppConfigDto`: `maxVehiclesPerUser`, `maxRouteStops`.

## 7. Authentication ve Authorization

Her uç `@PreAuthorize` ile yetki kodunu denetler. `ADMIN` denetim kaydını ve ayarları göremez, rol atayamaz; bu
girişler mobilde listelenmez, uç `403` döner. Kısayolun gizlenmesi güvenlik önlemi sayılmaz.

## 8. Hata yönetimi ve doğrulama

| HTTP | `error` | Durum |
|---|---|---|
| 400 | `INVALID_REQUEST` | `days` aralığı, bilinmeyen `action`, `from` > `to`, bilinmeyen veya tekrar eden ayar, aralık dışı değer (`fields` içinde anahtar) |
| 401 / 403 | `UNAUTHORIZED` / `FORBIDDEN` | Token veya yetki yok |
| 404 / 409 | `RESOURCE_NOT_FOUND` / `LAST_SUPER_ADMIN` | Kullanıcı işlemleri |

Mobil, `app-config` alınamazsa Bölüm 3'teki varsayılanları kullanır; sınır denetimini yine backend yapar.

## 9. Diğer modüllerle ilişkiler

| Modül | İlişki |
|---|---|
| Kimlik | Kullanıcı yönetimi uçları; giriş, çıkış, parola ve hesap olayları |
| Araç | `max_vehicles_per_user`; katalog ve öneri olayları; bekleyen öneri sayısı |
| Hesaplama | `max_route_stops`; `route_calculations` istatistik kaynağı |
| Yakıt fiyatı | `fuel_price_max_age_days`; fiyat olayları |
| Geçiş ücretleri | Tarife olayları |
| Kayıtlı rotalar | `max_route_stops`; bakım görevi istatistik ve denetim kaydı temizliği |

## 10. Beklenen test senaryoları

Backend birim: ayar varsayılanı (eksik, sayı olmayan, aralık dışı değer), önbelleğin değişiklikten sonra yenilenmesi,
günlük serinin boş günlerle doldurulması, bakım görevinin ayardaki süreyi kullanması.

Backend entegrasyon (`*IT`):

| # | Senaryo | Beklenen |
|---|---|---|
| A1 | `USER` ve tokensız istek: dört yönetim ucu | 403 / 401 |
| A2 | `ADMIN`: istatistik; denetim ve ayarlar | 200; 403 |
| A3 | Kullanıcı, öneri ve üç güne yayılmış hesaplamalar varken istatistik | Doğru sayılar, boş günler 0, araç sırası |
| A4 | Giriş, hatalı giriş (kayıtlı ve kayıtsız e-posta), çıkış, parola değişikliği | Kayıtlar; kayıtsız e-posta kayıt üretmez |
| A5 | Rol atama, engelleme, fiyat, katalog, tarife, öneri, ayar değişikliği | Doğru hedef ve `details` |
| A6 | Geri alınan işlem (ör. 409) | Kayıt yok |
| A7 | Hesap silme | Kayıtlar kalır, yapan boş |
| A8 | Olay ve tarih filtresi, sayfalama, hatalı filtre | Doğru satırlar; 400 |
| A9 | Araç sınırı 2 yapılır; üçüncü araç | 409; mevcut araçlar durur |
| A10 | Durak sınırı 3; 4 duraklı hesap ve rota kaydı | 400 |
| A11 | Fiyat eskime günü 1 | İki günlük fiyat "güncel değil" |
| A12 | Biri hatalı iki ayar; aynı değer | 400, ikisi de değişmez; kayıt oluşmaz |
| A13 | `app-config` misafir | 200, güncel değerler |
| A14 | Bakım: ayardaki süre ve 12 aydan eski denetim kaydı | Yalnızca eskiler silinir |
| A15 | Denetim tablosunda e-posta, parola ve token araması | Yok |

Mobil: yetkiye göre girişler (USER, ADMIN, SUPER_ADMIN), S22 sayıları, grafik ve boş durum, S23 arama ve filtre, S24
izinli ve izinsiz hedefler, onay pencereleri, S29 filtre ve metinler, S30 aralık doğrulaması ve yalnızca değişenlerin
gönderilmesi, sınırların `app-config`'ten okunması ve hata durumunda varsayılan.

## 11. Kodlama standartları ve mimari kurallar

`07-coding-standards.md` geçerlidir. Bu modüle özgü kararlar:

1. Servisler denetim tablosuna doğrudan yazmaz; yalnızca `AuditService` kullanır.
2. Ayar anahtarları, varsayılanları ve aralıkları tek yerdedir (`AppSettingKey`); başka sınıfta sayı sabiti olarak
   tekrarlanmaz.
3. İstatistikler veritabanında toplanır; satırlar belleğe çekilip sayılmaz.
4. Grafik, uygulamanın kendi bileşenidir; grafik kütüphanesi eklenmez. Değerler ekran okuyucuya metin olarak verilir.
