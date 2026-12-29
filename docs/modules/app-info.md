# Modül: Uygulama kimliği ve bilgi (`app_info`)

Sürüm 1.0 — 23 Aralık 2026. Kapsadığı gereksinimler: FR-UX-03, FR-UX-04 (gizlilik, hakkında).

## 1. Amaç ve kapsam

1. **Gizlilik politikası (S20):** hangi verinin neden tutulduğu, kime iletildiği ve nasıl silindiği.
2. **Hakkında:** sürüm, veri kaynakları ve açık kaynak lisansları.
3. **Görsel kimlik:** uygulama simgesi, açılış görünümü ve giriş ekranındaki yol çizimi.

## 2. Veri modelleri

Backend sınıfı yoktur. **Mobil** (`lib/features/app_info/`):

| Klasör | Dosya |
|---|---|
| `screens/` | `privacy_policy_screen.dart` (S20) |
| `widgets/` | `about_section.dart` (S19 içinde), `road_scene.dart` (giriş ekranı çizimi) |
| `utils/` | `app_info.dart` (`appVersion`, iletişim e-postası, kaynak bağlantıları) |

## 3. Veritabanı tabloları

Yoktur.

## 4. Ekranlar

| Ekran | Dosya | Rol | Davranış |
|---|---|---|---|
| S20 Gizlilik politikası | `privacy_policy_screen.dart` | G | Başlıklı kısa bölümler (Bölüm 5 kural 1), güncelleme tarihi, varsa iletişim e-postası (dokununca e-posta uygulaması). İnternet gerekmez |
| S19 eklemesi | `about_section.dart` | G/U | "Gizlilik politikası" → S20; "Hakkında": sürüm, veri kaynakları, "Açık kaynak lisansları" |
| S02, S03 eklemesi | `road_scene.dart` | G | S02'de uygulama adının üstünde yol çizimi. S03'te kayıt düğmesinin altında "Kayıt olarak gizlilik politikasını okuduğunu belirtirsin" ve S20 bağlantısı |
| S01 | `splash_screen.dart` | — | Uygulama simgesi (`assets/app_icon.png`) |

**Yol çizimi:** ufuk çizgisi, kesik çizgili yol, araba ve varış iğnesi. Ekran açılınca araba soldan girer ve 4 saniyede
iğnenin yanında durur; çizim sonra sabit kalır. Yükseklik 140 dp. Klavye açıkken, yatay modda ve kullanılabilir
yükseklik 600 dp'den azken gösterilmez. Cihazda "animasyonları kaldır" açıksa araba baştan varış noktasındadır.

## 5. Kullanıcı işlemleri ve iş kuralları

1. **Gizlilik metninin bölümleri ve içeriği:**

   | Bölüm | İçerik |
   |---|---|
   | Hangi bilgileri tutuyoruz | Ad, e-posta, parolanın geri çevrilemez özeti; eklediğin araçlar; kaydettiğin rotalar (konum noktalarıyla); yakıt kayıtların; araç önerilerin; bildirimlerin |
   | Konumun | Cihaz konumu yalnızca sen istediğinde okunur ve rota hesabı için kullanılır. Konum geçmişi tutulmaz. Bir konum yalnızca sen rotayı kaydedersen saklanır |
   | İstatistik ve güvenlik kayıtları | Hesaplama istatistiği (araç, mesafe, tutar; konumsuz) en çok ayarlardaki süre kadar; giriş ve yönetim olayları 12 ay; bildirimler 90 gün |
   | Kimlerle paylaşılıyor | Rota için noktalar OSRM veya Stadia Maps rota servisine, adres arama metni Geoapify, Nominatim veya Photon'a, harita görüntüsü isteği OpenStreetMap'e gider. Bu istekler hesap bilgini içermez. Veriler Render ve Neon'un Frankfurt'taki sunucularında durur. Reklam veya izleme aracı yoktur, veri satılmaz |
   | Verilerini silme | Ayarlar → Hesabı sil: hesap, araçlar, rotalar, yakıt kayıtları ve bildirimler hemen silinir. Araç önerilerinde, istatistik ve güvenlik kayıtlarında hesapla bağ kaldırılır |
   | Misafir kullanım | Hesap açmadan hesaplama yapılabilir; araç seçimi yalnızca cihazda durur |
   | İletişim | E-posta adresi |

2. Metin uygulamanın gerçek davranışını anlatır; veri toplama değişince metin ve güncelleme tarihi aynı değişiklikte
   güncellenir.
3. İletişim e-postası derlemede verilir (`--dart-define=CONTACT_EMAIL=...`); verilmezse iletişim bölümü gösterilmez.
4. Sürüm bilgisi `pubspec.yaml` ile aynıdır; eşitlik testle korunur.
5. **Veri kaynakları:** OpenStreetMap katkıda bulunanlar (ODbL), OSRM (FOSSGIS sunucusu), Geoapify, Nominatim, Photon (komoot), GeoNames (il merkezleri, CC BY 4.0), Stadia Maps (Valhalla); "Haritayı düzelt"
   bağlantısı (`https://www.openstreetmap.org/fixthemap`).
6. **Simge:** kaynak dosyalar `docs/prompts/ekler/app_icon/`. Lacivert zemin (`#0E1B2E`), açık renk pusula halkası, ibresi
   kehribar (`#FFB020`) yakıt damlası. Android uyarlanabilir (adaptive) ve tek renkli (monochrome) biçimleri vardır.

## 6. API detayları

Yoktur.

## 7. Authentication ve Authorization

S20 ve Hakkında misafire de açıktır.

## 8. Hata yönetimi ve doğrulama

Bağlantı veya e-posta uygulaması açılamazsa snackbar gösterilir. Ağ isteği olmadığı için yükleniyor, boş ve hata durumu
yoktur.

## 9. Diğer modüllerle ilişkiler

| Modül | İlişki |
|---|---|
| Kimlik | S02 ve S03 görünümü; hesap silme metni |
| Yayın | Simge, sürüm numarası, `CONTACT_EMAIL` |

## 10. Beklenen test senaryoları

S20 bölümleri TR ve EN; misafirken S19'dan S20'ye geçiş; S03'teki bağlantı; `CONTACT_EMAIL` boşken iletişim bölümü yok;
sürüm `pubspec.yaml` ile aynı; yol çizimi: animasyon biter ve durur, animasyonlar kapalıyken sabit, klavye açıkken ve kısa
ekranda gizli; S02 ve S20 360 dp genişlik ve 1,3 metin ölçeğinde taşmaz.

## 11. Kodlama standartları ve mimari kurallar

`07-coding-standards.md` geçerlidir. Bu modüle özgü kararlar:

1. Yol çizimi `CustomPainter` ile yapılır; görsel dosyası, video veya animasyon paketi kullanılmaz. Renkler temadan gelir.
2. Çizim ekran okuyucudan gizlenir ve form alanlarının odağını etkilemez.
3. Gizlilik metni `.arb` dosyalarındadır; ekranda sabit metin yoktur.
