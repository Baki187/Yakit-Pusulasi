# Yakıt Pusulası — Backend

Spring Boot 3.3.1 · Java 17 · PostgreSQL · Flyway

## Gereksinimler

- JDK 17
- Maven 3.9+
- PostgreSQL 14 (yerelde çalışıyor olmalı)

## Veritabanı oluşturma

Bir kez, boş veritabanını oluştur (parola sorulur). Tabloları Flyway ilk açılışta kurar:

```bash
psql -h localhost -U postgres -c "CREATE DATABASE yolhesaplayici;"
```

## Ortam değişkenleri

Veritabanı bilgileri ve JWT anahtarı **kodda varsayılan değer olarak yoktur.** Şu dört değişken
tanımlı değilse uygulama başlamaz ve hangi değişkenin eksik olduğunu söyler:

| Değişken | Açıklama | Örnek |
|---|---|---|
| `DB_URL` | JDBC bağlantı adresi | `jdbc:postgresql://localhost:5432/yolhesaplayici` |
| `DB_USERNAME` | Veritabanı kullanıcısı | `postgres` |
| `DB_PASSWORD` | Veritabanı parolası | (kendi parolan) |
| `JWT_SECRET` | Erişim token'ı imza anahtarı, en az 32 bayt | (ör. rastgele 48 karakter) |

İsteğe bağlı değişkenler (varsayılanı vardır):

| Değişken | Açıklama | Varsayılan |
|---|---|---|
| `OSRM_URL` | Rota sunucuları: virgülle ayrılmış, sırayla denenir (tek adres de geçerlidir). Yanıt vermeyen sunucu 10 dakika atlanır | `https://router.project-osrm.org,https://routing.openstreetmap.de/routed-car` |
| `STADIA_API_KEY` | Stadia Maps anahtarı: OSRM sunucuları yanıt vermezse rota yedeği olarak kullanılır. Yalnızca ortam değişkeninde durur | boş (yedek kapalı) |
| `STADIA_URL` | Stadia Maps adresi; yalnızca `STADIA_API_KEY` tanımlıysa kullanılır | `https://api-eu.stadiamaps.com` |
| `GEOAPIFY_API_KEY` | Geoapify anahtarı: tanımlıysa adres aramada ilk bu servis denenir. Yalnızca ortam değişkeninde durur | boş (sıra Nominatim'le başlar) |
| `GEOAPIFY_URL` | Geoapify adresi; yalnızca `GEOAPIFY_API_KEY` tanımlıysa kullanılır | `https://api.geoapify.com` |
| `NOMINATIM_URL` | Adres arama servisi adresi. Yanıt vermezse 10 dakika atlanır ve Photon kullanılır | `https://nominatim.openstreetmap.org` |
| `PHOTON_URL` | Adres arama yedeği (Photon) | `https://photon.komoot.io` |
| `COLLECTAPI_URL` | Otomatik yakıt fiyatı kaynağının adresi; yalnızca `COLLECTAPI_KEY` tanımlıysa kullanılır | `https://api.collectapi.com` |
| `TRUSTED_PROXY_HOPS` | Uygulamanın önündeki güvenilen vekil sayısı; misafir istek sınırı istemci IP'sini buna göre bulur | `0` (yerel); yayında vekil sayısı |
| `APP_CONTACT` | Dış servislere `User-Agent` içinde bildirilen iletişim; yayında bir e-posta tanımlanır | boş (yalnızca `YakitPusulasi/1.0`) |
| `MAINTENANCE_TOKEN` | Bakım ucunun gizli değeri; **`prod` profilinde zorunlu**, yoksa uygulama başlamaz (aşağıdaki "Bakım görevi") | boş (uç kapalı, her istek 401) |

Diğer isteğe bağlı değişkenler (`BOOTSTRAP_ADMIN_EMAIL`, `BOOTSTRAP_ADMIN_PASSWORD`, `COLLECTAPI_KEY`,
`CORS_ORIGINS`, `PORT`) için kök dizindeki
`.env.example` dosyasına bak.

## Yerel çalıştırma

### Birincil yol: IntelliJ IDEA

1. **Run → Edit Configurations…** → `BackendApplication` konfigürasyonunu aç
   (yoksa `+` → *Spring Boot* ile `com.yolhesaplayici.BackendApplication` ekle).
2. **Environment variables** alanına değerleri gir, örnek:
   `DB_URL=jdbc:postgresql://localhost:5432/yolhesaplayici;DB_USERNAME=postgres;DB_PASSWORD=<parolan>;JWT_SECRET=<anahtarın>`
3. `JWT_SECRET` için rastgele bir değer üret (aşağıda) ve aynı alana ekle: alanın
   sağındaki simgeye tıkla → `+` → *Name* `JWT_SECRET`, *Value* ürettiğin değer → **OK** → **Apply**.
   Değer `;` içermemelidir. PowerShell ile 48 karakterlik değer üretme:

   ```powershell
   $b = New-Object byte[] 36
   [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($b)
   [Convert]::ToBase64String($b)
   ```

4. Çalıştır. Flyway `V1`–`V15` migration'larını sırayla uygular.

> Anahtarı değiştirirsen eski erişim token'ları geçersiz olur.
>
> Parolayı ve anahtarı konfigürasyona yazmak yerelde kabul edilir; ancak bu konfigürasyon
> dosyasını (`.idea/workspace.xml` vb.) commit etme.

### İkincil yol: komut satırı

PowerShell:

```powershell
$env:DB_URL = "jdbc:postgresql://localhost:5432/yolhesaplayici"
$env:DB_USERNAME = "postgres"
$env:DB_PASSWORD = "<parolan>"
$env:JWT_SECRET = "<anahtarın>"
cd backend
mvn spring-boot:run
```

Git Bash / Linux / macOS:

```bash
export DB_URL="jdbc:postgresql://localhost:5432/yolhesaplayici"
export DB_USERNAME="postgres"
export DB_PASSWORD="<parolan>"
export JWT_SECRET="<anahtarın>"
cd backend && mvn spring-boot:run
```

## İlk yönetici hesabı

`SUPER_ADMIN` rolü uygulama üzerinden atanamaz; ilk hesap açılışta iki ortam değişkeninden oluşturulur.

1. IntelliJ → **Run → Edit Configurations…** → `BackendApplication` → **Environment variables** satırının
   sonuna ekle: `;BOOTSTRAP_ADMIN_EMAIL=<e-postan>;BOOTSTRAP_ADMIN_PASSWORD=<güçlü parola>`
   (8–72 karakter, en az bir harf ve bir rakam; veritabanı parolandan farklı; `;` içermemeli).
2. Uygulamayı bir kez çalıştır ve konsolda `İlk SUPER_ADMIN hesabı oluşturuldu` satırını gör.
3. İki değişkeni kaldırabilirsin. Hesap kalır; `SUPER_ADMIN` varken değişkenler zaten yok sayılır.

Değişkenlerden yalnızca biri tanımlıysa veya değer kurala uymuyorsa uygulama başlamaz ve hangi değişkenin
hatalı olduğunu söyler. E-posta başka bir hesapta kayıtlıysa hesap oluşturulmaz, uyarı loglanır.

## Uygulama ayarları

Araç sınırı, durak sınırı, yakıt fiyatının eskime günü ve istatistik saklama süresi ortam değişkeni değildir;
`app_settings` tablosundadır. `SUPER_ADMIN` bunları `PUT /api/admin/settings` ile değiştirir; değişiklik yeniden
başlatma gerektirmez ve denetim kaydına yazılır. Tabloyu elle değiştirirsen yeni değer en geç 10 dakikada geçerli olur.

## Bakım görevi

Her gün 03:30'da (Türkiye saati) süresi dolan kayıtlı rotalar, geçersiz yenileme token'ları, 90 günden eski
bildirimler, saklama süresi dolan hesaplama istatistikleri (varsayılan 12 ay, ayardan değişir) ve 12 aydan eski
denetim kayıtları silinir. Yayındaki sunucu o saatte uyuyor olabileceği için aynı iş dış bir
zamanlayıcıyla da günde bir kez tetiklenir; tekrar çalışması zararsızdır:

```bash
curl -X POST -H "X-Maintenance-Token: $MAINTENANCE_TOKEN" <sunucu>/api/internal/maintenance/cleanup
```

`MAINTENANCE_TOKEN` uzun, rastgele bir değerdir ve sunucu ile zamanlayıcıda aynı olmalıdır. Yerelde uygulama
bu değişken olmadan da başlar; o durumda uç nokta her isteği 401 ile reddeder. `prod` profilinde değişken yoksa
veya boşsa uygulama başlamaz.

Yayında zamanlayıcı `.github/workflows/daily-maintenance.yml` iş akışıdır.

## Yayın

Backend Render'da konteyner olarak (`Dockerfile`, kök dizindeki `render.yaml`), veritabanı Neon'da çalışır. Kurulum,
değişkenler, yayın doğrulaması ve işletim: [`docs/08-deployment.md`](../docs/08-deployment.md).

- `SPRING_PROFILES_ACTIVE=prod` ile `application-prod.properties` devreye girer: küçük bağlantı havuzu, ayrıntısız hata
  yanıtı, sıkıştırma ve düzgün kapanış. `CORS_ORIGINS` tanımsızsa hiçbir tarayıcı kökenine izin verilmez.
- `GET /api/health/live` veritabanına dokunmaz (Render sağlık kontrolü ve mobil uyandırma); `GET /api/health`
  veritabanını da yoklar.

## Testler

Birim testleri ortam değişkeni ve veritabanı gerektirmez:

```bash
cd backend
mvn test
```

## Entegrasyon testleri

`*IT` sınıfları gerçek güvenlik zinciri ve ayrı bir test veritabanıyla çalışır; `mvn test` bunları çalıştırmaz.

> **Uyarı:** testler veritabanındaki tüm kullanıcıları ve onlara bağlı verileri siler, yakıt fiyatlarını sıfırlar. Adı `_test` ile
> bitmeyen bir veritabanında çalışmayı reddederler.

Bir kez, test veritabanını oluştur (tabloları Flyway kurar):

```bash
psql -h localhost -U postgres -c "CREATE DATABASE yolhesaplayici_test;"
```

| Değişken | Örnek |
|---|---|
| `TEST_DB_URL` | `jdbc:postgresql://localhost:5432/yolhesaplayici_test` |
| `TEST_DB_USERNAME` | `postgres` |
| `TEST_DB_PASSWORD` | (kendi parolan) |
| `TEST_JWT_SECRET` | en az 32 bayt rastgele değer (yukarıdaki PowerShell komutuyla üretilebilir) |

Dördünü komut oturumunda tanımla, sonra:

```bash
cd backend
mvn verify -Pit
```

## Veritabanını sıfırlama (yalnızca geliştirme)

Flyway temizleme (`clean`) kapalıdır; veri yanlışlıkla silinmez. Sıfırlamak
gerekirse `reset_db.sql` dosyasını DBeaver'da elle çalıştır.
