# P19 Raporu
Tarih: 2026-12-23

Durum: **Adım 10 kaldı (K9); düzeltmeler hazır, push ve yeniden doğrulama bekliyor.** v2 farkı (yedek rota sunucusu, ayrıntılı hata logu, `TRUSTED_PROXY_HOPS=1`) uygulandı, K1 ve K2 yeniden geçti. Y3 riski sürüyor: iki rota sunucusu aynı makinede (Açık sorular 1). K11 bekliyor.

Canlı adres: https://yakit-pusulasi.onrender.com

## Adım sonuçları

| Adım | Sonuç (geçti / kaldı / atlandı) | Not |
|---|---|---|
| 1 Canlı profil | geçti | `application-prod.properties`; `prod` profilinde `MAINTENANCE_TOKEN` yoksa veya boşsa uygulama durur |
| 2 Sağlık ucu, vekil logu ve yedek rota sunucusu | geçti | `/api/health/live` kimlik filtresini de atlar: token gönderilse bile veritabanına gidilmez. v2: `RoutingService` sunucu listesi ve hata logu |
| 3 Konteyner ve Render | geçti | `render.yaml` Render'ın yayımladığı JSON şemasıyla doğrulandı |
| 4 Bakım iş akışı | geçti | İki betik yerelde sahte sunucuyla denendi; GitHub'da çalıştırılmadı (Y8) |
| 5 Mobil uyanma | geçti | `ServerWaker`; zaman aşımı 60 sn / 120 sn |
| 6 Android sürümü | geçti | İki imza dalı da denendi (aşağıda) |
| 7 Testler ve README | geçti | +7 birim, +1 entegrasyon, +4 mobil test; v2: +6 birim test (rota sunucuları) |
| 8 Yerel doğrulama | geçti | Aşağıdaki tablo |
| 9 Kurulum | geçti | [İNSAN] Kullanıcı beyanı: Neon ve Render kuruldu, servis Live, imza anahtarı hazır |
| 10 Canlı doğrulama | kaldı | Y1, Y2, Y4, Y5, Y8 geçti; Y3, Y6, Y7 kaldı |
| 11 İmzalı APK | geçti | Sürüm imzası, 57,5 MB |
| 12 Telefonda deneme | bekliyor | [İNSAN] |

## Kabul kriterleri

| K | Komut | Beklenen | Gerçekleşen | Sonuç |
|---|---|---|---|---|
| K1 | `mvn test` (ortam değişkensiz) | Başarısız 0 | v2: `Tests run: 385, Failures: 0, Errors: 0, Skipped: 0` (v1: 379; yeni 6) | GEÇTİ |
| K2 | `mvn verify -Pit` (`TEST_*` ile) | `BUILD SUCCESS` | v2: 385 birim + `Tests run: 217, Failures: 0, Errors: 0, Skipped: 0`, `BUILD SUCCESS` | GEÇTİ |
| K3 | Jar, Bölüm 3.1 JVM seçenekleri, `prod`, yerel veritabanı | Üç uç 200; RSS < 450 MB | Üçü 200; RSS **299 MB** (Windows çalışma kümesi) | GEÇTİ |
| K4 | `prod`, `MAINTENANCE_TOKEN` yok | Başlamaz; mesajda adı | Çıkış 1: `Zorunlu ortam değişkenleri tanımlı değil: MAINTENANCE_TOKEN.` | GEÇTİ |
| K5 | `docker build backend` | Başarılı | Başarılı (Docker 29.2.0); uygulama `app` kullanıcısıyla çalışıyor | GEÇTİ |
| K6 | `flutter analyze`, `flutter test` | `No issues found!`; başarısız 0 | `No issues found!`; `+446: All tests passed!` (P18: 442; yeni 4) | GEÇTİ |
| K7 | `grep -rln "usesCleartextTraffic" android/app/src` | Yalnızca `debug` ve `profile` | Yalnızca `debug` ve `profile` | GEÇTİ |
| K8 | `git status --short`; `git grep` | Gizli dosya ve değer yok | Gizli dosya yok; değer sızmamış, not aşağıda | GEÇTİ |
| K9 | `08` Bölüm 5 Y1–Y8 | Beklenen gibi | Y3, Y6, Y7 kaldı; tablo aşağıda | KALDI |
| K10 | `flutter build apk --release --dart-define=API_BASE_URL=https://yakit-pusulasi.onrender.com` | APK oluşur; hata ayıklama imzası değil | Oluştu, 60.274.493 bayt (57,5 MB); imzalayan `CN=Yakit Pusulasi` (hata ayıklama APK'sı: `CN=Android Debug`) | GEÇTİ |
| K11 | Telefonda deneme (İNSAN) | — | Çalıştırılmadı | BEKLİYOR |

- **K2 (v2):** `postgres:16` imajıyla, rastgele parolalı tek kullanımlık bir test veritabanında çalıştı ve veritabanı silindi; DB parolası gerekmedi.
- **K3–K8** v2 değişikliğinden sonra yeniden çalıştırılmadı.
- **K3:** Gerçek veritabanında `Successfully validated 15 migrations`. `users`, `user_vehicles`, `saved_routes`, `route_calculations`, `audit_logs` sayıları önce ve sonra aynı.
- **K6:** Tam paketten sonra yalnızca `splash_screen.dart` içindeki bir yorum satırı bölündü; ardından analiz ve iki kimlik testi dosyası (26 test) yeniden çalıştırıldı, tam paket çalıştırılmadı.
- **K8:** DB parolası bu prompt'un değişikliklerinde geçmiyor. Arama, yalnızca önceden var olan iki mobil test dosyasında başka sayıların parçası olarak eşleşiyor. JWT ve bakım anahtarları denemelerde rastgele üretildi, saklanmadı; bu yüzden ayrıca aranmadı.

### Ölçümler

| Ortam | Açılış | Bellek |
|---|---|---|
| Yerel jar, Windows, 201 istekten sonra | 13,2 sn | 299 MB çalışma kümesi, 419 MB ayrılmış özel bellek |
| Konteyner, 512 MB, 1 CPU | 15,4 sn | 242 MB RSS |
| Konteyner, 512 MB, **0,1 CPU** (Render'daki pay), test veritabanı | **80,5 sn** (süreç: 86,9 sn) | 229 MB RSS |

0,1 CPU'daki süre mobilin 4 dakikalık ve iş akışının 5 dakikalık beklemesine sığıyor. Render'ın kendi başlatma payı ve işlemci farkı bu ölçümde yoktur; gerçek süre Adım 12'de görülecek.

### Ek denemeler

| Deneme | Sonuç |
|---|---|
| 170 sn boyunca yalnızca `/api/health/live` | Açık veritabanı bağlantısı 0'a indi; sonraki `/api/health` 200 |
| Tokensız `/api/admin/stats`; bozuk gövdeli `/api/auth/login` | 401; 400 standart hata, yığın izi yok |
| `CORS_ORIGINS` tanımsızken `Origin` başlıklı istek | 403 |
| `gzip` isteyen istemci | `Content-Encoding: gzip` |
| Farklı sahte `X-Forwarded-For` ile 33 misafir isteği (`TRUSTED_PROXY_HOPS=3`) | 31. istekten itibaren 429; logda tek satır, yalnızca `öğe sayısı: 4`, IP yok |
| Konteyneri durdurma | `Graceful shutdown complete`; bellek yetersizliği yok |
| İş akışı betikleri (sahte sunucu) | 503 sonrası 200, doğru token, yanlış token, eksik token, eksik adres, uyanmayan ve ulaşılamayan sunucu: çıkış kodları beklenen gibi |
| `key.properties` yokken sürüm APK'sı | Oluştu (57,5 MB), hata ayıklama anahtarıyla imzalı; birleşmiş manifestte `usesCleartextTraffic` yok |
| `key.properties` varken imza yapılandırması | `release` seçiliyor; alan eksikse derleme alanın adını söyleyerek duruyor |

### Y1–Y8

Saatler Türkiye saatidir (23 Aralık 2026).

| # | Gerçekleşen | Sonuç |
|---|---|---|
| Y1 | İkisi de 200 `{"status":"UP"}` (0,18 sn; veritabanlı uç 0,94 sn) | GEÇTİ |
| Y2 | Üçü de 200, dolu: 12 marka, 4 yakıt fiyatı, araç ve durak sınırları | GEÇTİ |
| Y3 | Taksim → Kızılay, 11:14:22, 11:14:49 ve 11:20:09: üçünde de 503 `ROUTING_UNAVAILABLE`, 0,2–0,9 sn içinde | **KALDI** |
| Y4 | 401 `UNAUTHORIZED`, standart hata | GEÇTİ |
| Y5 | 400 `INVALID_REQUEST`, standart hata, yığın izi yok | GEÇTİ |
| Y6 | Ayrı bağlantılarla 34 istekte hiç 429 yok; tek bağlantıyla 45 istekte ilk 429 34. istekte, sonra bir 400 daha | **KALDI** |
| Y7 | Logdaki öğe sayısı **1** (sahte başlıkla 2); canlıdaki `TRUSTED_PROXY_HOPS` 3 | **KALDI** |
| Y8 | Kullanıcı beyanı: elle çalıştırıldı, 19 saniyede başarılı. Silinen satır sayıları bildirilmedi | GEÇTİ |

- **Y3 inceleme:** Render logunda neden olarak yalnızca `ResourceAccessException` var (kullanıcı okudu). Hata hızlı geldiği için 10 sn'lik zaman aşımı değil. Aynı servise bu bilgisayardan, hem `curl` hem `eclipse-temurin:17-jre` imajındaki Java ile bağlantı 200 döndü. Sorun Render ile `router.project-osrm.org` arasındaki bağlantıda; bağlantının neden koptuğu bilinmiyor.
- **Y6 ve Y7 nedeni:** Başlıkta 3 öğe olmadığı için `ClientIpResolver` bağlantı adresine, yani Render'ın iç vekil adresine düşüyor. Bu adres istekten isteğe değişebiliyor ve farklı kullanıcılarda aynı olabilir: sınır bazen hiç işlemez, bazen de bir kullanıcının istekleri başkasını engeller. Sahte başlıktaki adres bu ayarla sayaç anahtarı olmadı.
- **Y6 ve Y7 istekleri** `GET /api/geocode/search` (`q` parametresiz) idi: sayaca girer, 400 döner, dış servise gitmez, veri yazmaz.
- **Düzeltme:** `render.yaml` içinde `TRUSTED_PROXY_HOPS` 3'ten 1'e alındı. Yayında değil; push veya panelden değiştirme sonrası Y6 ve Y7 yeniden çalıştırılmalı. Tek öğenin gerçekten istemci adresi olduğu da o zaman doğrulanacak.

Bu tablo v2 değişikliğinden önceki yayına aittir; push sonrası Y3, Y6 ve Y7 yeniden çalıştırılacak.

### Yedek rota sunucusu (v2)

- Sunucular `OSRM_URL` sırasıyla denenir. Bağlantı hatası, zaman aşımı, 4xx veya 5xx olursa sıradakine geçilir; "rota yok" yanıtında geçilmez. Yanıt vermeyen sunucu 10 dakika atlanır, hepsi atlanmışsa tümü yeniden denenir.
- Log örneği: `Rota servisi yanıt vermedi (osrm.test): ResourceAccessException, kök neden ConnectException`. Koordinat, istek adresi ve istisna iletisi yazılmaz (testli).
- Testler sahte sunucu kullanır, gerçek ağa çıkmaz. Yedek adres bu bilgisayardan `curl` ile bir kez denendi: 200.

### İmzalı APK (Adım 11)

- Dosya: `mobile_app/build/app/outputs/flutter-apk/app-release.apk`, sürüm 1.0.0 (1).
- Üç işlemci mimarisinde de canlı adres gömülü, yerel `10.0.2.2` adresi yok; manifestte `usesCleartextTraffic` yok.
- Rota hesabı sunucu tarafında çalışmadığı için Adım 12'deki rota akışları Y3 çözülmeden başarısız olur. Çözüm sunucudaysa APK yeniden derlenmez.

## Değişen ve oluşan dosyalar

**Yeni (7):** `.github/workflows/daily-maintenance.yml`, `render.yaml`, `backend/Dockerfile`, `backend/.dockerignore`, `application-prod.properties`, `ProductionProfileTest`, `mobile_app/lib/core/network/server_waker.dart`.

**Değişen, backend (12):** `RequiredEnvironmentCheck`, `HealthController`, `SecurityConfig`, `JwtAuthenticationFilter`, `ClientIpResolver`, `GuestRateLimiter`, `README.md`; testler: `RequiredEnvironmentCheckTest`, `HealthControllerTest`, `ClientIpResolverTest`, `GuestRateLimiterTest`, `GuestAccessIT`.

**Değişen, mobil (19):** `splash_screen`, `api_client`, `app_config`, `auth_controller`, `auth_api`, `app_tr.arb`, `app_en.arb` ve üretilen üç `app_localizations*.dart`; `build.gradle.kts`, üç `AndroidManifest.xml`; `README.md`; testler: `auth_flow_test`, `auth_controller_test`, `api_exception_test`, `calculate_screen_test`.

**İkinci oturum (1):** `render.yaml` (`TRUSTED_PROXY_HOPS`).

**v2 farkı (5):** `RoutingService`, `RoutingServiceTest`, `application.properties`, `backend/README.md`, `.env.example`.

Bu rapor sayılara dahil değildir. Yeni bağımlılık yok, migration dosyaları değişmedi, commit atılmadı.

`docs/01`, `docs/03`, `docs/06`, `docs/08`, `docs/prompts/README.md`, `P19_deployment.md` ve `P18_rapor.md` oturum başlamadan önce de commit edilmemişti; bu oturum onlara dokunmadı.

## Prompt'tan sapmalar ve sebepleri

1. **Uyarı metni:** "Sunucu uyanıyor, birkaç **saniye** sürebilir…" metni "birkaç **dakika**" oldu (TR ve EN). Bekleme artık 4 dakikaya kadar sürebiliyor. Aynı metin hesaplama ve rota ayrıntısı ekranlarında da görünür.
2. **Açılıştaki özel zaman aşımı kaldırıldı:** `bootstrapTimeout` (60 sn) eskiden genel sınırdan uzundu, 120 sn'lik yeni sınırdan kısa kalıyordu. Oturum denetimi artık genel sınırı kullanır.
3. **Değiştirilen eski testler:** `auth_flow_test` içindeki "5 sn sonra uyarı, ağ hatasında Tekrar dene" testi yeni akışa göre ayrı testlere bölündü. Zaman aşımı ve uyarı metni bekleyen üç test yeni değerlere güncellendi.
4. **K3 jar'ı** `docker build` ile paketlenen jar'dır; `mvn verify` aynı anda `target` klasörünü kullandığı için oradan alınmadı.
5. **İmza denemesi:** `key.properties` dalını denemek için Android'in herkesçe bilinen hata ayıklama anahtarını gösteren geçici bir dosya oluşturuldu ve hemen silindi. Anahtar üretilmedi; öncesinde dosya yoktu.
6. **Y3'te fazladan istek:** İlk Y3 isteğinde `activeFuelType` eksikti ve 400 döndü; düzeltilip yinelendi. Uygun donanımı bulmak için Renault modelleri ve donanım listesi de okundu (Bölüm 5'te yazmayan iki `GET`).
7. **Prompt'ta yazmayan iki rota durumu:** Boş, bozuk veya eksik yanıt da "yanıt vermedi" sayılır ve sıradaki sunucu denenir. İstek sırası doluysa (3 sn) sıradaki sunucu denenmez, `503` döner ve sunucu atlanmaz.

## Açık sorular ve sorunlar

1. **Yedek sunucu Y3'ü çözmeyebilir.** DNS'te `router.project-osrm.org`, `routing.openstreetmap.de` adının takma adıdır; ikisi de `5.148.170.168` (IPv6 `2a02:418:39aa:8::7`) adresine gider. Render bu makineye ulaşamıyorsa yedeğe de ulaşamaz; yedek yalnızca sorun alan adına özgüyse işe yarar. Push sonrası Y3 yine 503 verirse logdaki kök neden sınıfı yazılmalı ve `OSRM_URL` başka bir makinedeki OSRM sunucusuna (ör. kendi barındırılan) çevrilmelidir; bunun için kod değişmez.
2. **Misafir sınırı (Y6, Y7):** `TRUSTED_PROXY_HOPS=1` yayınlanınca yeniden denenmeli.
3. **Render ayarı:** `OSRM_URL` Render panelinde tanımlıysa yeni varsayılanın yerine geçer; tanımsız kalmalıdır. Yerel `.env` içindeki tek adres de geçerlidir ama yedeği kapatır.
4. **Adres araması canlıda denenmedi:** Nominatim'e giden gerçek arama `08` Bölüm 5'te yok. Aynı bağlantı sorunu onda da olabilir; Adım 12'de bakılmalı.
5. **HTTPS güvencesi adrese bağlı:** `API_BASE_URL` unutulursa sürüm derlemesi hata vermeden `http://10.0.2.2:8080` adresine gider. Bu APK'da canlı adres doğrulandı; sonraki derlemelerde de verilmelidir.
6. **Süre dolunca görünen metin:** 4 dakika sonunda genel hata ve "Tekrar dene" düğmesi çıkar; prompt ayrı bir metin tanımlamıyor.
7. **İndeks:** `docs/prompts/README.md` içindeki P19 durumu kural 8 gereği değiştirilmedi.
