# 03 — Teknik Mimari

Taslak v1 — 19 Aralık 2026. Sürümler ve kodlama kuralları: `07-coding-standards.md`.
Tablolar: `04-database-design.md`. Kimlik ve yetki: `06-authentication-authorization.md`.

## 1. Genel yapı

```
                    ┌────────────────────────────────────────────┐
                    │              Spring Boot REST API          │
 Flutter mobil      │  ┌──────────┐  ┌─────────┐  ┌───────────┐  │      PostgreSQL
 uygulama   ─HTTPS─▶│  │Controller│─▶│ Service │─▶│Repository │──┼───▶  (Neon)
 (Riverpod, Dio)    │  └──────────┘  └────┬────┘  └───────────┘  │
                    │   Spring Security   │                      │
                    │   + JWT             ├──▶ OSRM   (rota)     │
                    └─────────────────────┼──▶ Nominatim (adres) │
                                          └──▶ FCM    (push)     │
                    └────────────────────────────────────────────┘
 Zamanlanmış dış çağrı (cron-job.org / GitHub Actions) ──▶ /api/health, /api/internal/maintenance/cleanup
```

1. Mobil uygulama yalnızca kendi backend'ine konuşur; OSRM, Nominatim ve FCM'ye doğrudan istek atmaz (FCM token alma hariç).
2. Backend durumsuzdur (stateless): oturum belleği yoktur, her istek token ile kimliklenir. Bellek içi yalnızca önbellek ve sayaçlar tutulur; sunucu yeniden başlarsa bunlar sıfırlanır, veri kaybı olmaz.
3. Kalıcı veri yalnızca PostgreSQL'dedir.

## 2. Backend

### 2.1 Katmanlar ve paketler

Kök paket: `com.yolhesaplayici`.

| Paket | Sorumluluk | Kural |
|---|---|---|
| `controller` | HTTP uç noktaları, istek doğrulama (`@Valid`), yanıt kodu | İş kuralı içermez; yalnızca servis çağırır |
| `service` | İş kuralları, işlem sınırı (`@Transactional`), dış servis çağrıları | Controller'a özgü sınıf (ör. `HttpServletRequest`) bilmez |
| `repository` | Spring Data JPA erişimi | Yalnızca veri erişimi |
| `entity` | JPA varlıkları (tablolarla bire bir) | API'ye doğrudan dönmez |
| `dto` | İstek/yanıt nesneleri (`record`) | Doğrulama anotasyonları burada |
| `mapper` | Entity ↔ DTO (MapStruct) | Controller içinde elle kopyalama yok |
| `config` | Bean ve yapılandırma sınıfları, önbellek, istemciler | |
| `security` | **Yeni.** JWT, filtre zinciri, yetki yükleme | `06` dokümanı |
| `exception` | Alan istisnaları ve `@RestControllerAdvice` | Standart hata JSON'u |

`filter` paketi (`AdminKeyFilter`, `UserIdFilter`) kimlik doğrulama modülünde kaldırılır.

İstek akışı: `Controller → Service → Repository → DB`. Bir servis başka bir servisi çağırabilir; controller doğrudan repository'ye erişmez; repository servise bağımlı olmaz.

### 2.2 Modüller

Her modül kendi controller, service, repository, entity ve DTO sınıflarına sahiptir. Ayrıntılı modül dokümanları `docs/modules/` altındadır.

| Modül | Kapsam | Başlıca tablolar |
|---|---|---|
| `auth` | Kayıt, giriş, token, profil, hesap silme | `users`, `refresh_tokens` |
| `access` | Roller, yetkiler, rol atama, kullanıcı yönetimi | `roles`, `permissions`, `role_permissions`, `user_roles` |
| `catalog` | Marka/model/donanım, öneriler | `brands`, `models`, `trims`, `vehicle_suggestions` |
| `vehicle` | Kullanıcı araçları, kişisel tüketim | `user_vehicles` |
| `calculation` | Rota maliyet motoru, OSRM, geçiş ücreti tespiti | `route_calculations` |
| `geocode` | Adres arama, ters arama, paylaşılan bağlantı çözme | — |
| `fuelprice` | Yakıt fiyatları, güncelleme, zam bildirimi tetikleme | `fuel_prices` (+ C: il fiyatları) |
| `toll` | Köprü/tünel ve otoyol tarifeleri | `toll_points`, `toll_roads` |
| `route` | Kayıtlı rotalar, durak sırası, saklama süresi | `saved_routes`, `saved_route_stops` |
| `fuellog` | Yakıt defteri, gerçek tüketim | `fuel_logs` |
| `notification` | Uygulama içi bildirim, cihaz token, tercih, push | `notifications`, `device_tokens`, `notification_preferences` |
| `admin` | İstatistik, denetim kaydı, uygulama ayarları | `audit_logs`, `app_settings` |
| `community` (C) | Topluluk ve sohbet | topluluk tabloları |

Paket düzeni mevcut katman-bazlı yapıyı korur (modül başına alt paket açılmaz); modül adı sınıf adının ön ekidir (`RouteService`, `FuelLogController`).

### 2.3 Maliyet motoru

`calculation` modülünün akışı (`POST /api/calculate/route-cost`):

```
1. İstek doğrulanır (noktalar, en çok 8 ara durak, araç/donanım, yakıt)
2. OSRM'den rota alınır (başlangıç → duraklar → varış)  ── gidiş-dönüş ise dönüş için ayrı sorgu
3. Rota adımları şehir içi / otoyol olarak sınıflandırılır → city_km, highway_km
4. Yakıt maliyeti hesaplanır:
     litre = city_km/100 × tüketim_şehir + highway_km/100 × tüketim_otoyol
     maliyet = litre × birim fiyat        (elektrik: kWh, PHEV: menzil kuralı, LPG: tüketim +%20)
5. Geçiş ücretleri tespit edilir (bölüm 2.4)
6. Sonuç: yakıt + geçiş + toplam (+ kişi başı, CO₂); olay `route_calculations`'a yazılır (kullanıcı varsa)
```

Tüketim değeri önceliği: aracın doğrudan girilmiş değeri → yüzde farkı uygulanmış fabrika değeri → fabrika değeri (`04-database-design.md` Bölüm 4.2). Birim fiyat önceliği: aracın özel fiyatı → (C) kalkış ili fiyatı → ulusal fiyat.

Gidiş-dönüş iki ayrı OSRM sorgusudur; her yönün geçiş ücreti ayrı hesaplanır. Para değerleri `BigDecimal` ile hesaplanır; yuvarlama yalnızca son adımda, 2 ondalık, `HALF_UP`.

### 2.4 Geçiş ücreti tespiti

1. **Köprü / tünel (`toll_points`):** OSRM rota geometrisi (`overview=full`) alınır. Rota çizgisinin noktaya en yakın mesafesi `detection_radius_m` içindeyse ücret eklenir. Köprüler iki yönde ücretlidir; gidiş ve dönüş ayrı sayılır (`modules/toll.md`).
2. **Ücretli otoyol (`toll_roads`):** OSRM adımlarındaki yol kodu (`ref`) veya adı (`name`) kayıttaki `road_ref` / `name_pattern` ile eşleşirse, hattın tam parkur ücretinin rotada kullanılan mesafeye düşen payı eklenir.
3. Pasif (`active = false`) kayıtlar yok sayılır. Tarifeler Caffeine önbelleğinde tutulur ve admin güncellemesinde temizlenir.
4. Sonuçta her kalem adı, tutarı ve tarife tarihiyle döner; tüm kalemler `estimated: true` işaretlidir, mobil bunu "tahmini" olarak etiketler (FR-TOLL-04).
5. OSRM'den adım bilgisi gelmezse otoyol ücreti eklenmez ve yanıtta `tollsPartial: true` döner; mobil "geçiş ücretleri eksik olabilir" uyarısı gösterir.

### 2.5 Dış servisler

| Servis | Kullanım | İstemci | Zaman aşımı | Hata davranışı |
|---|---|---|---|---|
| OSRM (demo) | Rota, mesafe, adımlar, geometri | `WebClient` | bağlantı 5 sn, yanıt 15 sn | Servis hatası `503 ROUTING_UNAVAILABLE`; rota bulunamazsa `404 ROUTE_NOT_FOUND` |
| Nominatim | Adres arama, ters arama | `RestTemplate` | 10 sn | `503 GEOCODING_UNAVAILABLE`; 1 istek/sn sınırına uyulur |
| FCM (C) | Push bildirim | Firebase Admin SDK | 10 sn | Hata loglanır; uygulama içi bildirim yine yazılır |
| Yakıt fiyatı kaynağı (C) | `FR-FUEL-06` otomatik çekme | `WebClient` | 15 sn | Eski fiyat korunur, uyarı loglanır |

1. Dış servis hatası uygulamayı çökertmez; standart hata JSON'u ile kod döner (NFR-06).
2. Nominatim sonuçları Caffeine önbelleğinde tutulur (aynı sorgu, kısa süre) ve kullanıcı agent'ı proje adıyla gönderilir.
3. OSRM ve Nominatim genel demo sunucularıdır; canlıya çıkışta kendi barındırılan örnek veya kota uyumlu bir sağlayıcı değerlendirilir. Misafir istek sınırı (`06` Bölüm 3.1) kotayı korur.

### 2.6 Zamanlanmış işler

Render ücretsiz katmanı uyuyabildiği için `@Scheduled` güvenilir değildir; işler dış zamanlayıcıdan HTTP ile tetiklenir.

| İş | Tetikleyen | Sıklık | Ne yapar |
|---|---|---|---|
| Uyandırma | Mobil açılış ekranı | Her açılışta | `GET /api/health/live` |
| Temizlik | GitHub Actions | Günlük | `POST /api/internal/maintenance/cleanup`: süresi dolan kayıtlı rotaları, süresi geçmiş / iptal edilmiş yenileme token'larını ve 12 aydan eski `route_calculations` kayıtlarını siler |

Temizlik uç noktası `MAINTENANCE_TOKEN` ile korunur (`06` Bölüm 3.3) ve tekrar çağrılsa aynı sonucu verir (idempotent).

### 2.7 Fiyat güncelleme ve bildirim akışı

1. Yönetici fiyatı günceller; fiyatı gerçekten değişen her yakıt türü için `FuelPriceChangedEvent` yayınlanır.
2. İşlem tamamlandıktan sonra bildirim modülü olayı dinler ve ayrı bir işlemde, o yakıtı kullanan aracı olan ve fiyat
   bildirimi açık kullanıcılara `notifications` satırı yazar (`payload = {fuelType, oldPrice, newPrice}`).
3. Mobil, okunmamış sayısını zilde gösterir; metin istemcide seçili dilde üretilir.

Bildirim hatası fiyat güncellemesini geri almaz. Push bildirim (FCM) C katmanındadır; eklendiğinde aynı olayın ikinci
dinleyicisi olur. Ayrıntı: `modules/notification.md`.

### 2.8 Önbellek

| Önbellek | Anahtar | Süre | Temizleme |
|---|---|---|---|
| Kullanıcı + yetkiler | kullanıcı id | 60 sn | Rol değişikliği, engelleme, hesap silme |
| Geçiş tarifeleri | tümü | 10 dk | Admin tarife güncellemesi |
| Yakıt fiyatları | yakıt türü | 5 dk | Admin fiyat güncellemesi |
| Araç kataloğu (marka/model listesi) | uç nokta + parametre | 30 dk | Katalog değişikliği |
| Adres arama | sorgu metni | 10 dk | Süre dolumu |

Önbellek Caffeine ile bellek içidir; çoklu örnek (instance) senaryosu bu sürümün kapsamı dışındadır.

### 2.9 Hata yönetimi

1. Tek bir `@RestControllerAdvice` tüm istisnaları standart JSON'a çevirir: `{error, message, timestamp}` (`07-coding-standards.md`).
2. `message` Türkçedir ve ekranda gösterilmez; mobil `error` kodunu kendi dilinde gösterir (FR-I18N-02).
3. Beklenmeyen istisna `500 INTERNAL_ERROR` döner; yanıtta yığın izi (stack trace) veya iç ayrıntı bulunmaz. Ayrıntı yalnızca sunucu logundadır.
4. Doğrulama hataları `400 INVALID_REQUEST`; hatalı alan adları `fields` listesinde döner.

### 2.10 Veritabanı erişimi

1. Hibernate `ddl-auto=validate`; şemayı yalnızca Flyway değiştirir. Uygulanmış migration dosyası değiştirilmez.
2. Bağlantı havuzu (HikariCP) ücretsiz katmana uygun küçük tutulur (en çok 5 bağlantı).
3. Neon bağlantısı SSL ister (`sslmode=require`); boştaki veritabanının uyanması nedeniyle bağlantı zaman aşımı 30 sn'dir.
4. Birden fazla tabloya yazan işlemler tek `@Transactional` sınırındadır (`04-database-design.md` Bölüm 6).

## 3. Mobil uygulama

### 3.1 Katmanlar

Flutter, Riverpod ile durum yönetimi, Dio ile ağ. Dizin düzeni:

```
lib/
├── main.dart
├── app/                     (yönlendirme, tema bağlama, kök widget)
├── core/
│   ├── network/             (ApiClient, interceptor'lar, hata eşleme)
│   ├── models/              (veri modelleri; her model kendi dosyasında)
│   ├── storage/             (güvenli token deposu, önbellek)
│   ├── theme/
│   └── widgets/             (ortak: yükleniyor, hata, boş durum)
├── l10n/                    (gen-l10n: app_tr.arb, app_en.arb)
└── features/
    ├── auth/  vehicle/  map/  calculation/  routes/  fuel/  fuel_log/
    ├── notifications/  profile/  settings/  admin/  community/(C)
        └── her özellik: data/ (repository) · providers/ · presentation/ (ekran, widget)
```

| Katman | Sorumluluk |
|---|---|
| `presentation` | Ekran ve widget'lar; yalnızca provider'ı izler, doğrudan ağ çağrısı yapmaz |
| `providers` | Riverpod `Notifier`/`AsyncNotifier`; ekranın durumunu (yükleniyor, hata, boş, dolu) üretir |
| `data` (repository) | API çağrısı + model dönüşümü; hataları alan hatasına çevirir |
| `core/network` | `ApiClient` (Dio), token ekleme/yenileme, zaman aşımı |

### 3.2 Ağ ve yapılandırma

1. API adresi derleme zamanında verilir: `--dart-define=API_BASE_URL=...`; kodda sabit IP bulunmaz. Yerel geliştirme ve canlı için ayrı değerler kullanılır.
2. Zaman aşımı: bağlantı 60 sn, yanıt 120 sn (Render uyanması). Açılış ekranı sunucunun uyanmasını en çok 4 dk bekler; 5 sn'den uzun sürerse "Sunucu uyanıyor…" bilgisi gösterilir (NFR-05).
3. Interceptor sırası: kimlik (Bearer ekleme) → yeniden deneme / token yenileme → hata eşleme (`06` Bölüm 6).
4. Tüm istek ve yanıt modelleri `core/models` altındadır; JSON alanları camelCase.

### 3.3 Durum yönetimi ve ekran durumları

1. Veri çeken her provider `AsyncValue` döner; ekran dört durumu da ele alır: yükleniyor, hata (yeniden dene düğmeli), boş (açıklayıcı metin), dolu (FR-UX-01).
2. Ortak widget'lar (`core/widgets`) bu üç durumu tek yerde tanımlar; ekranlar tekrar yazmaz.
3. Kimlik durumu (`authProvider`) uygulama genelinde tek kaynaktır; token yenileme başarısızsa giriş ekranına yönlendirir.

### 3.4 Yönlendirme

`go_router` benzeri bildirimsel yönlendirme yerine mevcut `Navigator` düzeni korunur; yönlendirme koruması (misafir/giriş yapmış/yönetici) kök widget'ta kimlik durumuna göre yapılır. Yönetim ekranları yetki yoksa hiç oluşturulmaz.

### 3.5 Yerelleştirme, tema, erişilebilirlik

1. `gen-l10n` ile Türkçe (varsayılan) ve İngilizce; ekranlarda sabit metin yoktur. Dil `users.preferred_language` ile senkronlanır; misafirde yerelde saklanır.
2. Backend hata kodları `app_*.arb` içinde çevrilir; bilinmeyen kod genel hata metnine düşer.
3. Açık/koyu tema `ThemeData` ile; renkler `core/theme` altında tek yerde tanımlanır.
4. Düzen küçük ekran, büyük ekran ve yatay modda taşma yapmaz (FR-UX-02); metin ölçeklemeye dayanıklıdır.

### 3.6 Platform entegrasyonları

| İhtiyaç | Çözüm |
|---|---|
| Harita | `flutter_map` (OpenStreetMap karoları) |
| Konum | `geolocator` (izin ekranı, reddedilirse elle seçim) |
| Başka uygulamadan konum paylaşımı | Android `MainActivity` MethodChannel (P00 sonucuna göre) |
| Maps/Yandex'e aktarma | `url_launcher` (derin bağlantı, ara duraklarla) |
| Token saklama | `flutter_secure_storage` |
| Push (C) | `firebase_messaging` (yalnızca bildirim alma; token `POST /api/me/devices` ile kaydedilir) |

Yeni bağımlılık eklemek prompt'ta açıkça yazılır; `07-coding-standards.md` sürüm tablosu güncel tutulur.

## 4. Dağıtım ve ortamlar

| Ortam | Backend | Veritabanı | Mobil |
|---|---|---|---|
| Yerel | `mvn spring-boot:run`, Windows | Yerel PostgreSQL 14 | Emülatör veya cihaz, `API_BASE_URL` yerel ağ |
| Canlı | Render (ücretsiz web servisi) | Neon (ücretsiz) | Android release APK/AAB, `API_BASE_URL` Render adresi |

### 4.1 Yapılandırma (ortam değişkenleri)

| Değişken | Zorunlu | Anlam |
|---|---|---|
| `DB_URL`, `DB_USERNAME`, `DB_PASSWORD` | Evet | Veritabanı bağlantısı (mevcut adlar korunur; varsayılan parola yoktur) |
| `JWT_SECRET` | Evet | JWT imza anahtarı, en az 32 bayt |
| `BOOTSTRAP_ADMIN_EMAIL`, `BOOTSTRAP_ADMIN_PASSWORD` | İlk açılışta | İlk `SUPER_ADMIN` hesabı |
| `MAINTENANCE_TOKEN` | Yayında evet | Temizlik uç noktası gizli değeri; tanımsızsa uç nokta kapalıdır (her istek 401) |
| `TZ` | Yayında evet | `Europe/Istanbul`. Sunucunun yerel saati "bugün" denetimini (yakıt kaydı tarihi) ve kayıt zamanlarını belirler |
| `TRUSTED_PROXY_HOPS` | Yayında evet | Uygulamanın önündeki vekil sayısı (`08-deployment.md` Bölüm 5) |
| `APP_CONTACT` | Yayında evet | Dış servislere bildirilen iletişim e-postası |
| `FIREBASE_CREDENTIALS_JSON` | Push için (C) | FCM servis hesabı anahtarı (içerik, dosya yolu değil) |
| `PORT` | Canlıda | Render atar |
| `SPRING_PROFILES_ACTIVE` | Canlıda | `prod` |

1. Gizli değerlerin hiçbiri repoya yazılmaz; yerelde `.env` (git'e eklenmez), canlıda Render panelinden verilir. Repoda yalnızca `.env.example` bulunur.
2. `application-prod.properties`: küçük bağlantı havuzu, SQL logu kapalı, hata yanıtlarında ayrıntı yok. SSL, `DB_URL` içindeki `sslmode=require` ile zorunludur.
3. `ddl-auto=validate` ve `spring.flyway.clean-disabled=true` tüm ortamlarda geçerlidir.

### 4.2 Yayın akışı

Kurulum, doğrulama ve işletim adımları: `08-deployment.md`.

1. Değişiklik `main`'e girer; Render bağlı depodan otomatik derler ve yayınlar.
2. Flyway migration'ları uygulama açılışında çalışır; başarısız migration uygulamanın başlamasını engeller.
3. Sağlık kontrolü: Render `GET /api/health/live` yolunu kullanır (veritabanına dokunmaz, böylece Neon uyuyabilir). `GET /api/health` veritabanı bağlantısını da doğrular.
4. Mobil sürüm: `flutter build apk --release --dart-define=API_BASE_URL=...`; imzalama anahtarı repoya konmaz.

## 5. Gözlemlenebilirlik ve güvenlik özeti

1. Loglar: istek yolu, durum kodu, süre, ilişkilendirme kimliği. Parola, token, `Authorization` başlığı, koordinat ve e-posta yazılmaz.
2. Denetim kaydı güvenlik olaylarını tutar (`06` Bölüm 4.3); uygulama logu hata ayıklama içindir ve ayrıdır.
3. `GET /api/health` (`SELECT 1` ile veritabanını yoklar) ve `GET /api/health/live` basit bir `HealthController` ile sağlanır; yeni bağımlılık eklenmez.
4. Tüm iletişim canlıda HTTPS; yerel `http` yalnızca geliştirme içindir.
5. Bağımlılıklar `07-coding-standards.md` sürüm tablosundaki sürümlerde sabittir.

## 6. Test stratejisi

| Katman | Araç | Kapsam |
|---|---|---|
| Birim | JUnit 5, Mockito | Maliyet motoru, tüketim önceliği, geçiş tespiti, doğrulama kuralları |
| Entegrasyon | Spring Boot Test, MockMvc, gerçek PostgreSQL ile Flyway | Güvenlik (`06` Bölüm 8), uç noktalar, repository sorguları, cascade davranışı |
| Mobil birim | `flutter_test` | Provider mantığı, interceptor yenileme davranışı |
| Mobil widget | `flutter_test` | Her yeni ekran için ilgili durumlar (yükleniyor / hata / boş / dolu) |

1. Dış servisler (OSRM, Nominatim, FCM) testlerde taklit edilir; testler ağa çıkmaz.
2. Testler ortam değişkeni olmadan çalışır; gerekli değerler `src/test/resources` altındaki test yapılandırmasından gelir.
3. Her prompt'un kabul kriterleri çalıştırılabilir komuta bağlıdır (`prompts/README.md`).

## 7. Mevcut koddan hedefe geçiş

| Alan | Bugün | Hedef |
|---|---|---|
| Kimlik | `X-User-ID`, `X-Admin-Key` filtreleri | Spring Security + JWT (`06`) |
| Kullanıcı yolları | `/api/users/{userId}/vehicles` | `/api/me/vehicles` |
| Mobil API adresi | `ApiClient` içinde sabit yerel IP | `--dart-define=API_BASE_URL` |
| Mobil kimlik | `UserIdentityService` (UUID) | Güvenli depoda token, `authProvider` |
| Hesap motoru | Rota maliyeti, gidiş-dönüş, LPG, PHEV | + ara duraklar, geçiş ücretleri, kişisel tüketim |
| Veritabanı | 6 tablo, V1–V6 | 22 tablo, V7–V15 (`04` Bölüm 7) |
| Hata işleme | `OsrmServiceException` ve `RouteNotFoundException` için işleyici yok | Standart JSON'a çevrilir (`ROUTING_UNAVAILABLE`, `ROUTE_NOT_FOUND`, `GEOCODING_UNAVAILABLE`, `INTERNAL_ERROR`) |
| Sağlık kontrolü | Yok | `GET /api/health` |
| Yayın | Yerel | Render + Neon |
