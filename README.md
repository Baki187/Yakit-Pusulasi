# Yakıt Pusulası

Bir yolculuğun cepten çıkacak toplam maliyetini önceden gösteren Android uygulaması. Başlangıç, varış ve ara duraklar
seçilir; seçilen aracın tüketimine, rotanın şehir içi / otoyol dağılımına ve güncel yakıt fiyatına göre yakıt maliyeti,
köprü ve otoyol ücretleriyle birlikte hesaplanır.

## Özellikler

- **Hesaplama:** ara duraklı rota, gidiş-dönüş, kişi başı maliyet, CO₂, geçiş ücretleri; hesap açmadan da kullanılır
- **Araçlar:** marka / model / donanım kataloğu, kişisel tüketim ayarı, katalogda olmayan aracı önerme
- **Kayıtlı rotalar:** aylık maliyet, güncel fiyatla yeniden hesaplama
- **Yakıt defteri:** gerçek tüketim ve aylık harcama
- **Bildirimler:** yakıt fiyatı değişimi, araç önerisi sonucu
- **Yönetim:** istatistikler, kullanıcılar, katalog, fiyat ve tarifeler, denetim kaydı, uygulama ayarları
- Türkçe ve İngilizce, açık ve koyu tema

## Teknolojiler

| Katman | Kullanılan |
|---|---|
| Mobil | Flutter, Riverpod, Dio, flutter_map |
| Backend | Java 17, Spring Boot 3.3, Spring Security (JWT), Flyway, MapStruct |
| Veritabanı | PostgreSQL |
| Dış servisler | OSRM (rota; yedek Stadia Maps), Geoapify (adres arama; yedek Nominatim ve Photon), OpenStreetMap (harita) |

## Klasörler

| Klasör | İçerik |
|---|---|
| `backend/` | REST API |
| `mobile_app/` | Flutter uygulaması |
| `docs/` | Gereksinim, mimari, modül ve yayın dokümanları; yapay zekâ prompt'ları ve raporları |
| `.github/workflows/` | Günlük bakım görevi |
| `render.yaml` | Backend yayın tanımı |

## Yerel çalıştırma

1. Backend: [`backend/README.md`](backend/README.md)
2. Mobil: [`mobile_app/README.md`](mobile_app/README.md)

Gerekli ortam değişkenlerinin listesi [`.env.example`](.env.example) dosyasındadır; gerçek değerler depoya girmez.

## Canlı mimari

```
Android uygulaması ──HTTPS──▶ Render (Spring Boot, Docker) ──▶ Neon (PostgreSQL)
        │                          │
        │                          ├──▶ OSRM, yedek Stadia Maps (rota)
        │                          └──▶ Geoapify, yedek Nominatim ve Photon (adres arama)
        └──▶ OpenStreetMap (harita görüntüsü)

GitHub Actions ──günlük bakım──▶ Render
```

Render'ın ücretsiz planında sunucu kullanılmayınca uyur; uygulama açılışta uyanmasını bekler. Kurulum ve işletim:
[`docs/08-deployment.md`](docs/08-deployment.md).

## Dokümanlar

| Doküman | Konu |
|---|---|
| [`01-project-overview.md`](docs/01-project-overview.md) | Amaç, kapsam, roller |
| [`02-functional-requirements.md`](docs/02-functional-requirements.md) | İşlevsel gereksinimler |
| [`03-technical-architecture.md`](docs/03-technical-architecture.md) | Teknik mimari |
| [`04-database-design.md`](docs/04-database-design.md) | Veritabanı tasarımı |
| [`05-ui-ux-guidelines.md`](docs/05-ui-ux-guidelines.md) | Ekranlar ve görsel dil |
| [`security/authentication.md`](docs/security/authentication.md) | Kimlik doğrulama: giriş, oturum, parola |
| [`security/authorization.md`](docs/security/authorization.md) | Yetkilendirme: roller, yetkiler, uç nokta erişimi |
| [`07-coding-standards.md`](docs/07-coding-standards.md) | Kodlama standartları |
| [`08-deployment.md`](docs/08-deployment.md) | Yayın ve işletim |
| [`modules/`](docs/modules/) | Modül dokümanları |
| [`prompts/`](docs/prompts/README.md) | Modül klasörlerine ayrılmış prompt'lar ve indeks |
| [`raporlar/`](docs/raporlar/README.md) | Her prompt'un uygulama ve test sonucu |
