# 01 — Proje Genel Bakış

| Alan | Değer |
|---|---|
| Proje adı | Yakıt Pusulası |
| Platform | Android (Flutter / Dart). iOS kapsam dışı. |
| Backend | Spring Boot 3.3.1 (Java 17) REST API |
| Veritabanı | PostgreSQL (geliştirmede 14.x) |
| İlk sürüm hedefi | 4 Ocak 2027 |
| Doküman sürümü | 1.0 — 19 Aralık 2026 |

## 1. Amaç

Yakıt Pusulası, bir yolculuğun **cepten çıkacak toplam maliyetini** önceden gösteren bir
mobil uygulamadır. Kullanıcı başlangıç noktasını, varış noktasını ve isterse ara
durakları seçer; uygulama seçilen aracın tüketim verisine ve rotanın şehir içi / otoyol
dağılımına göre yakıt miktarını ve maliyetini, köprü ve otoyol geçiş ücretleriyle
birlikte hesaplar.

## 2. Çözülen sorun

- Yolculuk maliyeti çoğu zaman tahminle bulunur; araca, yola ve güncel yakıt fiyatına göre gerçekçi bir hesap yapan basit bir araç yoktur.
- Türkiye'de köprü ve otoyol ücretleri maliyetin büyük bölümünü oluşturabilir ve yılda birkaç kez değişir.
- Araçların gerçek tüketimi fabrika değerinden farklıdır; kullanıcı kendi verisiyle düzeltebilmelidir.

## 3. Kullanıcılar ve roller

| Rol | Kim | Özet |
|---|---|---|
| `SUPER_ADMIN` | Uygulamanın geliştiricisi (1 kişi) | Her şey: rol atama, denetim kayıtları, ayarlar, tüm yönetim ekranları |
| `ADMIN` | Seçilmiş az sayıda kullanıcı | Yakıt fiyatı, araç kataloğu ve öneri onayı, geçiş ücretleri, kullanıcı engelleme |
| `USER` | Kayıtlı kullanıcı | Araç, rota ve yakıt defteri kaydı; bildirimler |
| `GUEST` | Hesapsız ziyaretçi | Hesaplama yapar, kataloğu görür; **kayıt yapamaz** |

Topluluk özelliği eklenirse topluluk içi roller (yönetici / üye) global rollerden ayrı bir seviyede tutulur.
Ayrıntı: `security/authorization.md`.

## 4. Kapsam özeti

Gereksinimler üç öncelik katmanında tutulur (ayrıntı: `02-functional-requirements.md`):

- **Zorunlu (M):** Kimlik doğrulama, roller ve yetkiler, araç kataloğu ve kullanıcı araçları, ara duraklı rota hesabı, kayıtlı rotalar, yakıt defteri ve kişisel tüketim, yönetim paneli ve istatistikler, bildirim ekranı, hesap silme, gizlilik politikası.
- **Değer katan (S):** Köprü/tünel/otoyol geçiş ücretleri, Maps/Yandex'e rota aktarma, Türkçe/İngilizce, kişi başı maliyet, CO₂, zam bildirimi.
- **İsteğe bağlı (C):** Otoyollu/otoyolsuz karşılaştırma, araç karşılaştırma, il bazlı fiyat, çevrimdışı önbellek, topluluk ve sohbet.

### Kapsam dışı

EV şarj planlaması, yük/yolcu/klima etkisi, fiyat geçmişi grafiği, rota üzerinde en ucuz istasyon bulma, diğer ulaşım araçlarıyla fiyat karşılaştırması, fiş okuma (OCR), yolculuk ortağı ilanı, Almanca dil desteği, anonim cihaz kimliğinden hesaba veri taşıma, parola sıfırlama e-postası, iOS.

## 5. Mimari özet

```
Flutter mobil uygulama ──HTTPS/JSON──▶ Spring Boot REST API ──▶ PostgreSQL
 (Riverpod, Dio)                         │ (Spring Security + JWT)
                                         ├──▶ OSRM (rota)
                                         ├──▶ Nominatim (adres arama)
                                         └──▶ Firebase Cloud Messaging (push)
```

Ayrıntı: `03-technical-architecture.md`.

## 6. Ücretsiz çalışma altyapısı

| İhtiyaç | Seçim | Sınırlama |
|---|---|---|
| Backend barındırma | Render (ücretsiz web servisi) | 15 dk işlemsizlikte uyur; ilk istek ~1 dk sürebilir |
| Veritabanı | Neon (ücretsiz Postgres, 1 GB) | Bağlantı SSL ister; boştayken uyur |
| Zamanlanmış iş | GitHub Actions | Ücretsiz |
| Push bildirim | Firebase Cloud Messaging | Yalnızca FCM kullanılır |
| Rota ve adres | OSRM demo, Nominatim | Genel demo sunucuları; yalnızca geliştirme ve ön yayın. Üretimde kendi barındırılan örnek gerekir. Nominatim: 1 istek/sn sınırı |
| Çoklu dil | Flutter `gen-l10n` | Yerleşik |
| Geçiş ücreti verisi | Admin ekranından güncellenen tarife tablosu | Resmi ücretsiz API bulunamadı |

## 7. Teknik hedefler

| Hedef | Karşılığı |
|---|---|
| Veri modeli | 22 tablo (`04-database-design.md`) |
| Ekranlar | 30 ekran (21 kullanıcı, 9 yönetim) (`05-ui-ux-guidelines.md`) |
| Online backend | Spring Boot + Neon, tüm veri merkezi |
| Kimlik doğrulama, oturum | E-posta + parola, JWT (erişim + yenileme) |
| Çoklu rol, backend yetkilendirme | 4 global rol, merkezi `roles` / `permissions` tabloları, her uç noktada yetki denetimi |
| Loading / Error / Empty durumları | Standartlarda zorunlu kural (`07-coding-standards.md` Bölüm 5.3) |
| Responsive tasarım | Küçük/büyük ekran ve yatay mod |
| Dokümantasyon | `docs/` yapısı, `docs/prompts/` indeksi, gereksinimden koda izlenebilirlik |

## 8. İlk sürümün kapsamı

| Konu | Durum |
|---|---|
| Kimlik | E-posta ve parola, JWT, 4 rol, 18 yetki |
| Veri modeli | 22 tablo, 15 Flyway migration (V1–V15) |
| Ekranlar | 30 ekran (`05-ui-ux-guidelines.md` Bölüm 2) |
| Hesap motoru | Ara duraklar, gidiş-dönüş, LPG, PHEV, geçiş ücretleri, kişisel tüketim |
| Yayın | Render, Neon ve imzalı APK (`08-deployment.md`) |
| Testler | 418 birim, 217 entegrasyon, 471 mobil test |
| Sonraki sürüm | İl bazlı fiyat, push bildirim, topluluk, çevrimdışı kullanım, rota ve araç karşılaştırması |

## 9. Doküman haritası

| Dosya | Konu |
|---|---|
| `01-project-overview.md` | Amaç, kapsam, roller |
| `02-functional-requirements.md` | İşlevsel gereksinimler |
| `03-technical-architecture.md` | Teknik mimari |
| `04-database-design.md` | Veritabanı tasarımı |
| `05-ui-ux-guidelines.md` | Ekranlar ve görsel dil |
| `security/authentication.md` | Kimlik doğrulama: giriş, oturum, parola |
| `security/authorization.md` | Yetkilendirme: roller, yetkiler, uç nokta erişimi |
| `07-coding-standards.md` | Kodlama standartları |
| `08-deployment.md` | Yayın ve işletim |
| `modules/*.md` | Modül dokümanları |
| `prompts/` | Modül klasörlerine ayrılmış prompt'lar, indeks ve ekler |
| `raporlar/` | Her prompt'un uygulama ve test sonucu |
