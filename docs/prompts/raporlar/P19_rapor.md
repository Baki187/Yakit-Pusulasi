# P19 Raporu
Tarih: 2026-12-23

Durum: **Adım 9 bekliyor.** İlk oturum (Adım 1–8) tamamlandı, K1–K8 geçti. K9–K11 canlı adres verilince yapılacak.

## Adım sonuçları

| Adım | Sonuç (geçti / kaldı / atlandı) | Not |
|---|---|---|
| 1 Canlı profil | geçti | `application-prod.properties`; `prod` profilinde `MAINTENANCE_TOKEN` yoksa veya boşsa uygulama durur |
| 2 Sağlık ucu ve vekil logu | geçti | `/api/health/live` kimlik filtresini de atlar: token gönderilse bile veritabanına gidilmez |
| 3 Konteyner ve Render | geçti | `render.yaml` Render'ın yayımladığı JSON şemasıyla doğrulandı |
| 4 Bakım iş akışı | geçti | İki betik yerelde sahte sunucuyla denendi; GitHub'da çalıştırılmadı (Y8) |
| 5 Mobil uyanma | geçti | `ServerWaker`; zaman aşımı 60 sn / 120 sn |
| 6 Android sürümü | geçti | İki imza dalı da denendi (aşağıda) |
| 7 Testler ve README | geçti | +7 birim, +1 entegrasyon, +4 mobil test |
| 8 Yerel doğrulama | geçti | Aşağıdaki tablo |
| 9 Kurulum | bekliyor | [İNSAN] |
| 10 Canlı doğrulama | bekliyor | Canlı adres gerekir |
| 11 İmzalı APK | bekliyor | Canlı adres ve `key.properties` gerekir |
| 12 Telefonda deneme | bekliyor | [İNSAN] |

## Kabul kriterleri

| K | Komut | Beklenen | Gerçekleşen | Sonuç |
|---|---|---|---|---|
| K1 | `mvn test` (ortam değişkensiz) | Başarısız 0 | `Tests run: 379, Failures: 0, Errors: 0, Skipped: 0` (P17: 372; yeni 7) | GEÇTİ |
| K2 | `mvn verify -Pit` (`TEST_*` ile) | `BUILD SUCCESS` | `Tests run: 217, Failures: 0, Errors: 0, Skipped: 0`, `BUILD SUCCESS` (P17: 216; yeni 1) | GEÇTİ |
| K3 | Jar, Bölüm 3.1 JVM seçenekleri, `prod`, yerel veritabanı | Üç uç 200; RSS < 450 MB | Üçü 200; RSS **299 MB** (Windows çalışma kümesi) | GEÇTİ |
| K4 | `prod`, `MAINTENANCE_TOKEN` yok | Başlamaz; mesajda adı | Çıkış 1: `Zorunlu ortam değişkenleri tanımlı değil: MAINTENANCE_TOKEN.` | GEÇTİ |
| K5 | `docker build backend` | Başarılı | Başarılı (Docker 29.2.0); uygulama `app` kullanıcısıyla çalışıyor | GEÇTİ |
| K6 | `flutter analyze`, `flutter test` | `No issues found!`; başarısız 0 | `No issues found!`; `+446: All tests passed!` (P18: 442; yeni 4) | GEÇTİ |
| K7 | `grep -rln "usesCleartextTraffic" android/app/src` | Yalnızca `debug` ve `profile` | Yalnızca `debug` ve `profile` | GEÇTİ |
| K8 | `git status --short`; `git grep` | Gizli dosya ve değer yok | Gizli dosya yok; değer sızmamış, not aşağıda | GEÇTİ |
| K9 | `08` Bölüm 5 Y1–Y8 | — | Çalıştırılmadı (ikinci oturum) | BEKLİYOR |
| K10 | İmzalı sürüm APK'sı | — | Çalıştırılmadı (ikinci oturum) | BEKLİYOR |
| K11 | Telefonda deneme (İNSAN) | — | Çalıştırılmadı | BEKLİYOR |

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

Tümü bekliyor (Adım 10).

## Değişen ve oluşan dosyalar

**Yeni (7):** `.github/workflows/daily-maintenance.yml`, `render.yaml`, `backend/Dockerfile`, `backend/.dockerignore`, `application-prod.properties`, `ProductionProfileTest`, `mobile_app/lib/core/network/server_waker.dart`.

**Değişen, backend (12):** `RequiredEnvironmentCheck`, `HealthController`, `SecurityConfig`, `JwtAuthenticationFilter`, `ClientIpResolver`, `GuestRateLimiter`, `README.md`; testler: `RequiredEnvironmentCheckTest`, `HealthControllerTest`, `ClientIpResolverTest`, `GuestRateLimiterTest`, `GuestAccessIT`.

**Değişen, mobil (19):** `splash_screen`, `api_client`, `app_config`, `auth_controller`, `auth_api`, `app_tr.arb`, `app_en.arb` ve üretilen üç `app_localizations*.dart`; `build.gradle.kts`, üç `AndroidManifest.xml`; `README.md`; testler: `auth_flow_test`, `auth_controller_test`, `api_exception_test`, `calculate_screen_test`.

Bu rapor sayılara dahil değildir. Yeni bağımlılık yok, migration dosyaları değişmedi, commit atılmadı.

`docs/01`, `docs/03`, `docs/06`, `docs/08`, `docs/prompts/README.md`, `P19_deployment.md` ve `P18_rapor.md` oturum başlamadan önce de commit edilmemişti; bu oturum onlara dokunmadı.

## Prompt'tan sapmalar ve sebepleri

1. **Uyarı metni:** "Sunucu uyanıyor, birkaç **saniye** sürebilir…" metni "birkaç **dakika**" oldu (TR ve EN). Bekleme artık 4 dakikaya kadar sürebiliyor. Aynı metin hesaplama ve rota ayrıntısı ekranlarında da görünür.
2. **Açılıştaki özel zaman aşımı kaldırıldı:** `bootstrapTimeout` (60 sn) eskiden genel sınırdan uzundu, 120 sn'lik yeni sınırdan kısa kalıyordu. Oturum denetimi artık genel sınırı kullanır.
3. **Değiştirilen eski testler:** `auth_flow_test` içindeki "5 sn sonra uyarı, ağ hatasında Tekrar dene" testi yeni akışa göre ayrı testlere bölündü. Zaman aşımı ve uyarı metni bekleyen üç test yeni değerlere güncellendi.
4. **K3 jar'ı** `docker build` ile paketlenen jar'dır; `mvn verify` aynı anda `target` klasörünü kullandığı için oradan alınmadı.
5. **İmza denemesi:** `key.properties` dalını denemek için Android'in herkesçe bilinen hata ayıklama anahtarını gösteren geçici bir dosya oluşturuldu ve hemen silindi. Anahtar üretilmedi; öncesinde dosya yoktu.

## Açık sorular ve sorunlar

1. **HTTPS güvencesi adrese bağlı:** Manifestteki izin Android'in kendi ağ katmanını bağlar. Flutter'ın ağ kodu (`dart:io`) bildiğim kadarıyla bu ayarı uygulamaz; bu denenmedi. Sürüm derlemesinde `API_BASE_URL` unutulursa uygulama varsayılan `http://10.0.2.2:8080` adresine gider ve derleme hata vermez. Adım 11'de adres açıkça verilecek.
2. **Süre dolunca görünen metin:** 4 dakika sonunda genel hata ("Bir şeyler ters gitti. Tekrar dene.") ve "Tekrar dene" düğmesi çıkar; prompt ayrı bir metin tanımlamıyor.
3. **Vekil sayısı:** `TRUSTED_PROXY_HOPS=3` canlıda doğrulanmadı (Y7).
4. **Derleme klasöründeki APK dağıtılmamalı:** `build/app/outputs/flutter-apk/app-release.apk` deneme çıktısıdır; geçersiz bir adres ve hata ayıklama imzası taşır. Adım 11 üzerine yazar.
5. **İndeks:** `docs/prompts/README.md` içindeki P19 durumu kural 8 gereği değiştirilmedi.
