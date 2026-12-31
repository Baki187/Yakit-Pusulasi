# P19 — Yayın: Render, Neon ve imzalı APK

| Alan | Değer |
|---|---|
| ID | P19 |
| Modül | Yayın ve işletim (backend ve mobil) |
| Bağımlılık | P12, P17, P18 |
| Girdi dokümanları | docs/08-deployment.md, docs/03-technical-architecture.md (Bölüm 2.6, 2.10, 3.2, 4, 5), docs/security/authorization.md (Bölüm 2.1), docs/security/authentication.md (Bölüm 7), docs/07-coding-standards.md |
| Hedef | Backend Render'da, veritabanı Neon'da HTTPS üzerinden çalışır; mobil uygulama imzalı APK ile canlı sunucuya bağlanır ve uyuyan sunucuyu bekler |

## 1. Amaç ve kapsam

Bu prompt projeyi `docs/08-deployment.md` ile birebir yayına hazırlar ve yayını doğrular:

1. Canlı profil, konteyner, `render.yaml` ve günlük bakım iş akışı.
2. Veritabanını uyandırmayan sağlık ucu; sunucunun uyanmasını bekleyen mobil açılış.
3. Yalnızca HTTPS kullanan, kendi anahtarıyla imzalanan sürüm derlemesi.
4. Rota hesabı için yedek sunucu: bazı barındırma ağlarından ilk OSRM sunucusuna ulaşılamaz.
5. Canlı ortamın doğrulanması.

**Bu prompt'ta yoktur:** mağaza yayını, özel alan adı, iOS derlemesi, push bildirim.

Bu prompt hedef durumu tarif eder. Hedefin bir parçası zaten varsa yeniden yazma; kabul kriterini çalıştır,
uyuyorsa "zaten sağlanıyordu" yaz, uymuyorsa yalnızca farkı düzelt.

**İki oturumda çalışır:** Adım 1–8 ilk oturumdur. Adım 9 (İNSAN) tamamlanıp canlı adres verilince Adım 10–11 uygulanır.
Canlı adres verilmediyse Adım 8'den sonra dur.

## 2. Girdi dokümanları

1. `docs/08-deployment.md` (tüm bölümler)
2. `docs/03-technical-architecture.md` Bölüm 2.6, 2.10, 3.2, 4, 5
3. `docs/security/authorization.md` Bölüm 2.1 (misafir sınırı); `docs/security/authentication.md` Bölüm 7; `docs/modules/calculation.md` Bölüm 5 kural 12 (rota sunucuları)
4. `docs/07-coding-standards.md` ve `docs/prompts/README.md`
5. Kod: `application.properties`, `RequiredEnvironmentCheck`, `HealthController`, `SecurityConfig`, `CorsConfig`, `ClientIpResolver`, `GuestRateLimiter`; mobilde `splash_screen.dart`, `api_client.dart`, `app_config.dart`, `android/app/build.gradle.kts`, `AndroidManifest.xml` dosyaları

## 3. Kısıtlar

### 3.1 Sabit sürümler ve ayarlar

| Öğe | Değer |
|---|---|
| Yeni bağımlılık | Yok (backend ve mobil) |
| Derleme imajı / çalışma imajı | `maven:3.9-eclipse-temurin-17` / `eclipse-temurin:17-jre` |
| JVM seçenekleri | `-Xmx256m -XX:MaxMetaspaceSize=160m -Xss512k -XX:+UseSerialGC -XX:TieredStopAtLevel=1 -Dfile.encoding=UTF-8` |
| Bağlantı havuzu (`prod`) | En çok 5, boşta en az 0, boşta kalma 2 dk, bağlantı zaman aşımı 30 sn |
| Mobil zaman aşımı | Bağlantı 60 sn, yanıt 120 sn |
| Açılışta uyanma beklemesi | En çok 4 dk; denemeler arası 3 sn |

### 3.2 Kararlar

| Konu | Karar |
|---|---|
| `application-prod.properties` | Bağlantı havuzu, SQL logu kapalı, hata yanıtında ayrıntı yok, yanıt sıkıştırma açık, düzgün kapanış (graceful shutdown), `CORS_ORIGINS` tanımsızsa hiçbir köken |
| Zorunlu değişkenler | `prod` profilinde `MAINTENANCE_TOKEN` da zorunludur; eksikse uygulama adını söyleyerek durur |
| Konteyner | İki aşamalı `backend/Dockerfile` ve `backend/.dockerignore`; testler derlemede çalışmaz; uygulama kök olmayan kullanıcıyla çalışır |
| `render.yaml` | Kök dizinde; alanlar: `type: web`, `runtime: docker`, `plan: free`, `region: frankfurt`, `rootDir: backend`, `healthCheckPath: /api/health/live`, `TRUSTED_PROXY_HOPS` = 1, `autoDeployTrigger: commit`, `buildFilter` yalnızca `backend/**`. Gizli değerler `generateValue: true` veya `sync: false` |
| Sağlık ucu | `GET /api/health/live` veritabanına dokunmaz, herkese açıktır. `GET /api/health` davranışı değişmez |
| Vekil zinciri logu | Misafir sınırı aşılınca `WARN` ile yalnızca `X-Forwarded-For` öğe sayısı yazılır; IP adresi yazılmaz. Aynı istemci için dakikada en çok bir kez |
| Rota sunucuları | `calculation.md` Bölüm 5 kural 12. `OSRM_URL` varsayılanı: `https://router.project-osrm.org,https://routing.openstreetmap.de/routed-car`; tek adres de geçerlidir. Atlama süresi servis sabitidir, saat testte verilir |
| Rota hata logu | `Rota servisi yanıt vermedi` satırına sunucu adı (yalnızca host) ve kök nedenin sınıf adı eklenir; istek adresi, koordinat ve istisna iletisi yazılmaz |
| Bakım iş akışı | `schedule` (00:30 UTC) ve `workflow_dispatch`; önce `/api/health/live` ile uyandırır (en çok 5 dk), sonra bakım ucunu çağırır; 200 dışında başarısız olur. Token loga yazılmaz |
| Mobil uyanma | Açılış ekranı oturum denetiminden önce `/api/health/live` çağırır. Zaman aşımı veya 5xx: süre dolana kadar yeniden dener, 5 sn sonra "Sunucu uyanıyor…" gösterir. Bağlantı hatası (internet yok): beklemeden mevcut akışa geçer. Süre dolarsa hata ve "Tekrar dene" |
| Şifresiz trafik | `usesCleartextTraffic` ana manifestten kaldırılır; yalnızca `debug` ve `profile` manifestlerinde bulunur |
| İmza | `android/key.properties` varsa sürüm derlemesi onunla, yoksa hata ayıklama anahtarıyla imzalanır |
| Sürüm | `applicationId` değişmez; şablondan kalan `TODO` yorumları kaldırılır |

### 3.3 YAPMA listesi

1. Parola, anahtar, token veya bağlantı adresini hiçbir dosyaya, loga ya da rapora yazma; bunları kullanıcıdan isteme.
2. Render, Neon veya GitHub hesabında işlem yapma; bu adımlar İNSAN adımıdır.
3. Canlı ortama yazan istek gönderme (kayıt, giriş, güncelleme); doğrulama yalnızca `08` Bölüm 5'teki isteklerdir.
4. İmza anahtarı üretme, `key.properties` içeriğini okuma veya gösterme.
5. `V1`–`V15` dosyalarını değiştirme; P04–P18 kabul davranışını bozma.
6. Yeni bağımlılık ekleme; otomatik testlerde gerçek ağ kullanma (Adım 10 canlı doğrulaması hariç).

## 4. Adımlar

### İlk oturum

1. **[AJAN] Canlı profil**: `application-prod.properties` ve zorunlu değişken denetimi (Bölüm 3.2).

2. **[AJAN] Sağlık ucu, vekil logu ve yedek rota sunucusu**: `/api/health/live`, güvenlik izni; sınır aşımında zincir uzunluğu logu; `RoutingService` sunucu listesi ve hata logu (Bölüm 3.2).

3. **[AJAN] Konteyner ve Render**: `backend/Dockerfile`, `backend/.dockerignore`, `render.yaml` (`08` Bölüm 2).

4. **[AJAN] Bakım iş akışı**: `.github/workflows/daily-maintenance.yml`.

5. **[AJAN] Mobil uyanma**: açılış ekranı ve zaman aşımları.

6. **[AJAN] Android sürümü**: şifresiz trafik izninin taşınması ve imza yapılandırması.

7. **[AJAN] Testler ve README**: `prod` değişken denetimi, `/api/health/live` (veritabanı çağrısı yok, tokensız 200), log koşulu; rota sunucuları (ilki bağlanamaz veya 5xx → ikincisi, rota yok yanıtında ikincisi denenmez, ikisi de hatalı → 503, yanıt vermeyenin 10 dk atlanması, logda koordinat yok); mobilde uyanma (gecikme, 503 sonrası başarı, internet yok, süre dolması). `backend/README.md` ve `mobile_app/README.md` yayın bölümü `08`'e bağlantı verir.

8. **[AJAN] Yerel doğrulama**: K1–K8. DB parolasını kullanıcıdan iste; hiçbir dosyaya, loga veya rapora yazma. Rapora "Adım 9 bekliyor" yaz ve dur.

### Yayın

9. **[İNSAN] Kurulum**: commit ve push; `08` Bölüm 4 adım 1–4; imza anahtarı ve `key.properties` (`08` Bölüm 6). Ardından ajana yalnızca canlı adres verilir.

### İkinci oturum

10. **[AJAN] Canlı doğrulama**: `08` Bölüm 5 Y1–Y6. Render logu gereken Y7 ve GitHub'daki Y8 için sonucu kullanıcıdan iste.

11. **[AJAN] İmzalı APK**: canlı adresle sürüm derlemesi; imzanın hata ayıklama anahtarı olmadığının `apksigner verify --print-certs` ile denetimi.

12. **[İNSAN] Gerçek telefonda deneme**: APK kurulur; uygulama canlı sunucuya bağlanır. Kayıt, giriş, araç ekleme, rota hesabı, konum izni, rota kaydetme ve bildirim ekranı çalışır. 15 dakikadan uzun aradan sonra açılışta "Sunucu uyanıyor…" görünür ve uygulama açılır.

## 5. Kabul kriterleri

| K | Bağlı adım | Komut | Beklenen |
|---|---|---|---|
| K1 | 1, 2 | `backend/` içinde `mvn test` (ortam değişkensiz) | Başarısız 0; yeni test sayısı raporda |
| K2 | 1, 2 | `TEST_*` değişkenleriyle `mvn verify -Pit` | `BUILD SUCCESS` |
| K3 | 1, 3 | Paketlenen jar'ı Bölüm 3.1 JVM seçenekleri ve `prod` profiliyle yerel veritabanına karşı başlat; `/api/health/live`, `/api/health` ve `/api/fuel/prices` | Üçü 200; süreç belleği (RSS) 450 MB altında, değer raporda |
| K4 | 1 | `prod` profilinde `MAINTENANCE_TOKEN` olmadan başlat | Uygulama başlamaz; mesajda `MAINTENANCE_TOKEN` |
| K5 | 3 | `docker build backend` | Başarılı (Docker yoksa "çalıştırılmadı"; Render derlemesi Adım 9'da doğrular) |
| K6 | 5, 6 | `mobile_app/` içinde `flutter analyze` ve `flutter test` | `No issues found!`; başarısız 0 |
| K7 | 6 | `grep -rln "usesCleartextTraffic" android/app/src` | Yalnızca `debug` ve `profile` |
| K8 | 1–7 | `git status --short` ve gizli değer araması (`git grep -c -F "<değer>"`, değer basılmadan) | `key.properties`, `.env` ve anahtar dosyası listede yok; gizli değer bulunmaz |
| K9 | 10 | `08` Bölüm 5 Y1–Y8 | Beklenen gibi; sonuç tablosu raporda |
| K10 | 11 | `flutter build apk --release --dart-define=API_BASE_URL=<canlı adres>` | APK oluşur; imza hata ayıklama anahtarı değil; boyut raporda |
| K11 | 12 | Telefonda deneme (İNSAN) | Adım 12'deki akışlar çalışır; raporda "bekliyor" olarak bırakılır |

## 6. Bitiş raporu

`docs/prompts/README.md` Bölüm 4 şablonuyla `docs/prompts/raporlar/P19_rapor.md`; ikinci oturum aynı raporu günceller. Ek: yeni ve değişen dosyalar; açılış süresi ve bellek ölçümü; Y1–Y8 tablosu; APK boyutu.

## Sürüm notları

- v2 (2026-12-23): yedek rota sunucusu ve ayrıntılı hata logu; vekil sayısı 1.
- v1 (2026-12-23): ilk yazım.
