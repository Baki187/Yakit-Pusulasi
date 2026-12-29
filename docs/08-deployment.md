# 08 — Yayın ve İşletim

Sürüm 1.0 — 23 Aralık 2026. Mimari karar: `03-technical-architecture.md` Bölüm 4. Bu doküman canlı ortamın nasıl
kurulduğunu, doğrulandığını ve işletildiğini tanımlar.

## 1. Canlı ortam

| Parça | Hizmet | Ayar | Sınır |
|---|---|---|---|
| Backend | Render web servisi (ücretsiz) | Docker, Frankfurt, `render.yaml` | 512 MB bellek, 0,1 CPU; 15 dk istek gelmezse uyur; ayda 750 saat |
| Veritabanı | Neon Postgres (ücretsiz) | PostgreSQL 16, Frankfurt (`aws-eu-central-1`) | 1 GB; ayda 100 CU-saat; 5 dk boşta kalınca uyur |
| Günlük bakım | GitHub Actions | `.github/workflows/daily-maintenance.yml`, her gün 03:30 (Türkiye) | — |
| Mobil | İmzalı Android APK | `API_BASE_URL` = Render adresi | — |

## 2. Yapılandırma

| Değişken | Render'daki değer | Kaynak |
|---|---|---|
| `SPRING_PROFILES_ACTIVE` | `prod` | `render.yaml` |
| `TZ` | `Europe/Istanbul` | `render.yaml` |
| `TRUSTED_PROXY_HOPS` | `1` (Bölüm 5 ile doğrulanır) | `render.yaml` |
| `JWT_SECRET`, `MAINTENANCE_TOKEN` | Render'ın ürettiği rastgele değer | `render.yaml` (`generateValue`) |
| `DB_URL` | `jdbc:postgresql://<sunucu>/<veritabanı>?sslmode=require` | Elle; Neon'un **doğrudan** (havuzsuz) adresi |
| `DB_USERNAME`, `DB_PASSWORD` | Neon rolü ve parolası | Elle |
| `BOOTSTRAP_ADMIN_EMAIL`, `BOOTSTRAP_ADMIN_PASSWORD` | İlk yönetici | Elle; hesap oluşunca silinir |
| `APP_CONTACT` | İletişim e-postası | Elle |
| `GEOAPIFY_API_KEY` | Adres arama için Geoapify anahtarı (ücretsiz plan: günde 3.000 istek) | Elle |
| `STADIA_API_KEY` | Rota yedeği için Stadia Maps anahtarı (isteğe bağlı; ücretsiz plan, ticari olmayan kullanım) | Elle |

1. Canlı ortamın parolaları ve anahtarları yerel ortamdakilerden farklıdır; repoya, loga veya rapora yazılmaz.
2. `DB_URL` içinde kullanıcı adı ve parola bulunmaz.
3. Havuzlu adres (`-pooler`) kullanılmaz: Flyway'in kilidi oturuma bağlıdır; uygulama kendi küçük havuzunu kullanır.

## 3. Sağlık uçları

| Uç | Veritabanı | Kullanan |
|---|---|---|
| `GET /api/health/live` | Dokunmaz; uygulama ayaktaysa 200 `{"status":"UP"}` | Render sağlık kontrolü, mobil uyandırma |
| `GET /api/health` | `SELECT 1`; ulaşılamazsa 503 | Yayın doğrulaması, izleme |

Render birkaç saniyede bir kontrol yaptığı için veritabanına dokunan uç kullanılmaz: veritabanı hiç uyuyamaz ve aylık
kota tükenir. Aynı nedenle bağlantı havuzu boşta bağlantı tutmaz.

## 4. İlk kurulum

1. **Neon:** proje oluştur (PostgreSQL 16, Frankfurt). Bağlantı penceresinde havuzlama kapalıyken sunucu, veritabanı, rol
   ve parolayı al.
2. **Render:** GitHub deposunu bağla, **New → Blueprint** ile `render.yaml`'ı uygula; elle girilecek değerleri yaz.
   Blueprint kullanılamıyorsa **New → Web Service**: Root Directory `backend`, Language `Docker`, Region `Frankfurt`,
   Instance Type `Free`, Health Check Path `/api/health/live` ve Bölüm 2'deki değişkenler (iki gizli değeri panelde üret).
3. Logda `Successfully applied 15 migrations` (veya sürüm sayısı kadar) ve `İlk SUPER_ADMIN hesabı oluşturuldu` satırlarını
   gör. Giriş yaptıktan sonra `BOOTSTRAP_*` değişkenlerini sil.
4. **GitHub:** depo ayarlarında **Secrets and variables → Actions**: gizli değer `MAINTENANCE_TOKEN` (Render'daki değer),
   değişken `API_URL` (Render adresi, sonda `/` olmadan). İş akışını bir kez elle çalıştır.
5. Yönetici hesabıyla yakıt fiyatlarını (S27) ve geçiş ücretlerini (S28) güncelle.

## 5. Yayın doğrulaması

| # | Kontrol | Beklenen |
|---|---|---|
| Y1 | `GET /api/health/live`, `GET /api/health` | 200, `UP` |
| Y2 | `GET /api/vehicles/brands`, `/api/fuel/prices`, `/api/app-config` | 200, dolu yanıt |
| Y3 | Misafir rota hesabı (iki bilinen koordinat) | 200; mesafe, yakıt ve geçiş ücreti |
| Y3b | Misafir adres araması (`GET /api/geocode/search?q=Malatya`) | 200, dolu liste |
| Y4 | Tokensız `GET /api/admin/stats` | 401 standart hata |
| Y5 | Bozuk gövdeli `POST /api/auth/login` | 400 standart hata; yığın izi yok |
| Y6 | Aynı adresten dakikada 30'dan çok misafir isteği, her istekte farklı sahte `X-Forwarded-For` | 31. istekten sonra 429 (sınır sahte başlıkla aşılamaz) |
| Y7 | Sahte başlık olmadan sınır aşımı; Render logundaki vekil zinciri uzunluğu | `TRUSTED_PROXY_HOPS` ile aynı sayı; değilse değişken bu sayıya ayarlanır |
| Y8 | Günlük bakım iş akışı | Başarılı; yanıt gövdesinde silinen satır sayıları |

## 6. Mobil sürüm

1. **İmza anahtarı** bir kez üretilir, repo dışında saklanır ve yedeklenir. `mobile_app/android/key.properties` dosyası
   (`storeFile`, `storePassword`, `keyAlias`, `keyPassword`) git'e girmez. Dosya yoksa sürüm derlemesi hata ayıklama
   anahtarıyla imzalanır ve dağıtılmaz.
2. Derleme: `flutter build apk --release --dart-define=API_BASE_URL=https://<servis>.onrender.com --dart-define=CONTACT_EMAIL=<e-posta>`
3. Sürüm derlemesi yalnızca HTTPS kullanır; şifresiz trafik izni yalnızca hata ayıklama derlemesindedir.
4. Her dağıtımda `pubspec.yaml` sürüm numarası artırılır.

## 7. İşletim

1. **Yeni sürüm:** `main` dalına giren ve `backend/` klasörünü değiştiren commit kendiliğinden yayınlanır. Yeni sürüm
   sağlıklı olmadan eskisi kapatılmaz.
2. **Uyanma:** uyuyan sunucunun ilk yanıtı birkaç dakika sürebilir. Mobil açılışta bekler ve "Sunucu uyanıyor…" gösterir.
   Sunumdan önce uygulama bir kez açılır.
3. **Geri alma:** Render panelinde önceki yayına dönülür. Migration geri alınmaz; düzeltme yeni migration ile yapılır.
4. **Yedek:** Neon'un geçmişe dönme özelliği kısa süreyi kapsar; önemli değişiklikten önce `pg_dump` alınır.
5. **Anahtar değişimi:** `JWT_SECRET` değişince açık oturumların erişim token'ları geçersiz olur, uygulama kendiliğinden
   yeniler. `MAINTENANCE_TOKEN` Render ve GitHub'da birlikte değiştirilir.
6. **Dış servisler:** OSRM ve Nominatim genel sunucuları garanti vermez. Rota için sırayla iki sunucu denenir
   (`router.project-osrm.org`, `routing.openstreetmap.de/routed-car`); logdaki `Rota servisi yanıt vermedi` satırı sunucu
   adını ve hatanın türünü verir. Bu iki adres aynı makinede olduğundan bağımsız yedek Stadia Maps'tir. Adres aramada ilk
   servis Geoapify'dır; Render'ın ortak çıkış adresleri Nominatim ve Photon tarafından reddedilebildiği için bu ikisi tek
   başına yeterli değildir. Canlı kullanım büyürse `OSRM_URL` ve `NOMINATIM_URL` ile kendi barındırılan örneğe geçilir.
