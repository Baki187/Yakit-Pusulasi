# P19 Raporu
Tarih: 2026-12-23

Durum: **Adım 12 bekliyor [İNSAN].** K1–K10 geçti; v2 yayınlandıktan sonra Y3, Y6 ve Y7 canlıda yeniden çalıştırıldı ve geçti. Yalnızca K11 (telefonda deneme) kaldı.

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
| 10 Canlı doğrulama | geçti | Y1–Y8; Y3, Y6, Y7 v2 yayınından sonra ikinci denemede geçti |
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
| K9 | `08` Bölüm 5 Y1–Y8 | Beklenen gibi | Tümü geçti; tablo aşağıda | GEÇTİ |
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
| Y3 | v2, 11:50:43: Taksim → Kızılay 200, 4,5 sn; 441,26 km, yakıt 947,87 TL, geçiş 943,71 TL (köprü ve iki otoyol), toplam 1.891,58 TL. v1'de üç denemede 503 | GEÇTİ |
| Y4 | 401 `UNAUTHORIZED`, standart hata | GEÇTİ |
| Y5 | 400 `INVALID_REQUEST`, standart hata, yığın izi yok | GEÇTİ |
| Y6 | v2, 11:50:47: her istekte farklı sahte başlık, ayrı bağlantılar; 30.–36. istekler 429. Aynı penceredeki Y3 isteği de sayıldığı için sınır 30. istekte doldu | GEÇTİ |
| Y7 | v2, 11:51:58: sahte başlıksız 31. istekten itibaren 429; logdaki öğe sayısı 1 = `TRUSTED_PROXY_HOPS` (sayıyı kullanıcı okudu) | GEÇTİ |
| Y8 | Kullanıcı beyanı: elle çalıştırıldı, 19 saniyede başarılı. Silinen satır sayıları bildirilmedi | GEÇTİ |

- **Y3, v1 hatası:** Render logunda neden olarak yalnızca `ResourceAccessException` vardı; hata 0,2–0,9 sn içinde geldi, yani zaman aşımı değildi. Aynı servis aynı anda bu bilgisayardan 200 dönüyordu.
- **Y3, v2:** Başarılı istek sırasında logda `Rota servisi yanıt vermedi` satırı yok (kullanıcı baktı): yanıtı ilk sunucu (`router.project-osrm.org`) verdi, yedek devreye girmedi. Sorunu v2 kodunun giderdiği söylenemez; v1 hatasının nedeni bilinmiyor.
- **Y6 ve Y7, v1 hatası:** `TRUSTED_PROXY_HOPS` 3 iken başlıkta 3 öğe olmadığı için bağlantı adresi (Render'ın iç vekili) sayılıyordu; ayrı bağlantılarla hiç 429 gelmiyordu.
- **Y6 ve Y7 istekleri** `GET /api/geocode/search` (`q` parametresiz) idi: sayaca girer, 400 döner, dış servise gitmez, veri yazmaz.
- **Düzeltme:** `TRUSTED_PROXY_HOPS` 1 yapıldı. Sayaç artık ayrı bağlantılarda tutarlı artıyor ve sahte başlıkla aşılamıyor. Farklı bir ağdan ikinci istemciyle deneme yapılmadı.

Y1, Y2, Y4, Y5 ve Y8 v1 yayınında çalıştırıldı, v2 sonrası yinelenmedi (Y1'in `/api/health/live` kısmı yinelendi: 200).

### Yedek rota sunucusu (v2)

- Sunucular `OSRM_URL` sırasıyla denenir. Bağlantı hatası, zaman aşımı, 4xx veya 5xx olursa sıradakine geçilir; "rota yok" yanıtında geçilmez. Yanıt vermeyen sunucu 10 dakika atlanır, hepsi atlanmışsa tümü yeniden denenir.
- Log örneği: `Rota servisi yanıt vermedi (osrm.test): ResourceAccessException, kök neden ConnectException`. Koordinat, istek adresi ve istisna iletisi yazılmaz (testli).
- Testler sahte sunucu kullanır, gerçek ağa çıkmaz. Yedek adres bu bilgisayardan `curl` ile bir kez denendi: 200.

### İmzalı APK (Adım 11)

- Dosya: `mobile_app/build/app/outputs/flutter-apk/app-release.apk`, sürüm 1.0.0 (1).
- Üç işlemci mimarisinde de canlı adres gömülü, yerel `10.0.2.2` adresi yok; manifestte `usesCleartextTraffic` yok.
- APK v2'den önce derlendi; v2 yalnızca sunucuyu değiştirdiği için yeniden derlenmesi gerekmez.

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

1. **Rota servisi kesintisi yinelenebilir.** v1'deki bağlantı hatasının nedeni bilinmiyor. Yedek de aynı makinededir (`router.project-osrm.org`, `routing.openstreetmap.de` adının takma adıdır; ikisi de `5.148.170.168`), bu yüzden makineye ulaşılamazsa koruma sağlamaz. Yinelenirse logdaki sunucu adı ve kök neden okunmalı; gerekirse `OSRM_URL` başka bir makinedeki OSRM sunucusuna çevrilir, kod değişmez.
2. **Yedek sunucuya geçiş canlıda görülmedi:** yalnızca sahte sunuculu birim testleriyle doğrulandı.
3. **Render ayarı:** `OSRM_URL` Render panelinde tanımlıysa yeni varsayılanın yerine geçer; tanımsız kalmalıdır. Yerel `.env` içindeki tek adres de geçerlidir ama yedeği kapatır.
4. **Adres araması canlıda denenmedi:** Nominatim'e giden gerçek arama `08` Bölüm 5'te yok. Aynı bağlantı sorunu onda da olabilir; Adım 12'de bakılmalı.
5. **HTTPS güvencesi adrese bağlı:** `API_BASE_URL` unutulursa sürüm derlemesi hata vermeden `http://10.0.2.2:8080` adresine gider. Bu APK'da canlı adres doğrulandı; sonraki derlemelerde de verilmelidir.
6. **Süre dolunca görünen metin:** 4 dakika sonunda genel hata ve "Tekrar dene" düğmesi çıkar; prompt ayrı bir metin tanımlamıyor.
7. **İndeks:** `docs/prompts/README.md` içindeki P19 durumu kural 8 gereği değiştirilmedi.
