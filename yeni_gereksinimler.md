# Yeni Gereksinimler (Aday Liste)

Hazırlanma: 02.12.2026
Bu dosya **aday** özellikleri içerir. İstemediklerini sil, kalanlar projenin yeni gereksinimleri olsun.
Her maddede: kısa açıklama, projeye neden uyduğu, **Zorluk** (Kolay / Orta / Zor) ve varsa **Ön koşul**.

> ⚠️ **Önemli not:** Şu an kullanıcılar hesapsız; cihaz `X-User-ID` ile rastgele bir UUID gönderiyor. Sohbet, yorum, paylaşım gibi **topluluk özelliklerinin hepsi** önce gerçek bir kullanıcı hesabı sistemi gerektirir (bkz. **0. madde**). Topluluk maddelerinden en az birini tutarsan 0. maddeyi de tut.

---

## 0. Temel Altyapı (topluluk özelliklerinin ön koşulu)

### 0.1 Kullanıcı hesabı ve giriş
- E-posta + şifre ve/veya Google / Apple ile giriş. JWT ile kimlik doğrulama (Spring Security).
- Mevcut anonim UUID'deki araçlar, kullanıcı hesap açınca hesabına taşınsın (kayıt zorunlu olmasın; hesapsız hesaplama çalışmaya devam etsin).
- Kullanıcı adı / takma ad, profil fotoğrafı.
- Cihazlar arası senkron (telefon değişince araçlar kaybolmaz).
- **Zorluk:** Orta · Ayrıca `düzeltilmesiGerekenler.md` → 3 ve 7 numaralı güvenlik sorunlarını da kendiliğinden çözer.

### 0.2 Bildirim altyapısı (push)
- Firebase Cloud Messaging ile push bildirim. Zam bildirimi, sohbet mesajı, hatırlatıcı gibi birçok maddenin ön koşulu.
- **Zorluk:** Orta

---

## 1. Topluluk / Sosyal

### 1.1 Aynı araç sahipleri sohbet grupları 💬 *(senin önerin)*
- Her **model** için otomatik bir grup (ör. "Fiat Egea Sahipleri"); isteğe bağlı olarak **trim / motor** alt grupları (ör. "Egea 1.3 Multijet").
- Kullanıcı garajına araç eklediğinde ilgili gruba katılma teklifi gelir; garajında o araç olmayan da "ilgilenen" olarak okuyabilir ama yazamaz (ya da yazabilir — karar ver).
- Mesaj, fotoğraf, yanıtlama, sabitlenmiş mesajlar (ör. "Bu motorda dikkat edilmesi gerekenler").
- Moderasyon: şikayet et, kullanıcıyı engelle, küfür filtresi, admin tarafından mesaj silme.
- Teknik: Spring WebSocket + STOMP (veya Firebase Firestore); mesajlar PostgreSQL'de.
- **Zorluk:** Zor · **Ön koşul:** 0.1, 0.2

### 1.2 Topluluk tüketim ortalaması (gerçek tüketim)
- Kullanıcılar aracının gerçek tüketimini girer (ör. "şehir içi 7,8 L, otoyol 5,4 L").
- Trim detayında **fabrika değeri** ile **topluluk ortalaması** yan yana gösterilir ("Bu aracı kullanan 143 kişinin ortalaması: 6,9 L/100 km").
- Hesaplamada "fabrika değeriyle hesapla / gerçek kullanıcı ortalamasıyla hesapla" seçeneği.
- Projenin çekirdeğini (hesap doğruluğu) doğrudan güçlendirir.
- **Zorluk:** Orta · **Ön koşul:** 0.1 (sahte veriye karşı)

### 1.3 Araç değerlendirme ve yorumları
- Model/trim için puan (konfor, yakıt, sorunsuzluk) + yorum. Sohbet grubundan daha yapılandırılmış, kalıcı bilgi.
- **Zorluk:** Orta · **Ön koşul:** 0.1

### 1.4 Topluluk yakıt fiyatı bildirimi
- Kullanıcı bir istasyondaki fiyatı bildirir / onaylar ("Bu fiyat doğru mu?"). Birden çok onay alan fiyat güvenilir sayılır.
- **Zorluk:** Orta · **Ön koşul:** 0.1


---

## 2. Hesaplama Geliştirmeleri

### 2.1 Köprü, otoyol ve tünel geçiş ücretleri 🛣️
- Rota üzerindeki ücretli geçişler (Osmangazi, Yavuz Sultan Selim, 1915 Çanakkale köprüleri, Avrasya Tüneli, Kuzey Marmara ve diğer otoyollar) maliyete eklenir.
- Sonuç ekranında: "Yakıt 995 ₺ + Geçiş ücreti 395 ₺ = 1.390 ₺".
- Araç sınıfına göre ücret (otomobil / hafif ticari).
- Türkiye'de yol masrafının büyük kısmı burada olduğu için **hesabın doğruluğu için çok önemli**.
- **Zorluk:** Orta-Zor (ücret tablosu elle tutulup admin panelinden güncellenebilir)

### 2.2 Otoyollu / otoyolsuz rota karşılaştırması
- Aynı yolculuk için 2 rota: "Otoyoldan: 4s 10dk, 1.390 ₺" vs "Devlet yolundan: 5s 05dk, 1.050 ₺". Kullanıcı süre / para dengesine göre seçer.
- OSRM `alternatives=true` veya ücretli yolları hariç tutma ile.
- **Zorluk:** Orta · 2.1 ile birlikte anlamlı


### 2.4 Ara duraklar (çoklu nokta)
- Kalkış → Durak 1 → Durak 2 → Varış. Tatil rotaları, iş ziyaretleri için.
- **Zorluk:** Orta

### 2.5 Kişisel tüketim düzeltmesi
- Kullanıcı kendi aracı için "Benim aracım fabrika değerinden %10 fazla yakıyor" ya da doğrudan kendi L/100 km değerini girer. Hesaplar bu değerle yapılır.
- **Zorluk:** Kolay

### 2.6 Yük, yolcu ve klima etkisi
- "Bagaj dolu / 4 yolcu / klima açık / tavan bagajı" seçenekleri tüketime yüzde olarak etki eder.
- **Zorluk:** Kolay-Orta (katsayılar yaklaşık olur, kullanıcıya "tahmini" diye belirtilmeli)

### 2.7 İl bazlı yakıt fiyatı
- Türkiye'de akaryakıt fiyatı ilden ile farklı (İstanbul, Ankara, doğu illeri arasında fark var). Kalkış iline göre fiyat otomatik seçilsin; uzun yolda yolun geçtiği illerin ortalaması kullanılabilir.
- **Zorluk:** Orta

### 2.8 Araç karşılaştırma
- Aynı rota için 2-3 aracı yan yana hesapla ("Egea dizel: 610 ₺, Clio benzin: 840 ₺, Togg: 290 ₺").
- **Araç almayı düşünenler için** yıllık maliyet: "Yılda 20.000 km yaparsan farkı: 18.400 ₺".
- **Zorluk:** Kolay-Orta (hesap motoru zaten var)

### 2.9 Elektrikli araç (EV) şarj planlaması
- Menzil yetmiyorsa rota üzerinde şarj istasyonu önerisi ve şarj süresi.
- Ev şarjı / AC / DC hızlı şarj için ayrı kWh fiyatı (DC şarj çok daha pahalı).
- **Zorluk:** Zor (istasyon verisi gerekir — Open Charge Map API)

### 2.10 Diğer ulaşım yollarıyla karşılaştırma
- "Arabayla 1.390 ₺ · Otobüsle 2 kişi 1.100 ₺ · Uçakla ~2.400 ₺" gibi yaklaşık karşılaştırma.
- **Zorluk:** Zor (güncel bilet fiyatı verisi zor bulunur; sabit yaklaşık değerlerle başlanabilir)


---

## 3. Kayıt, Takip ve İstatistik

### 3.1 Yolculuk geçmişi
- Yapılan hesaplar kaydedilir; tekrar aç, tekrar hesapla (güncel fiyatla).
- **Zorluk:** Kolay-Orta

### 3.2 Favori / kayıtlı rotalar
- "Ev → İş", "Ev → Memleket" gibi isimli rotalar; tek dokunuşla hesap.
- Günlük işe gidiş için **aylık maliyet**: "Haftada 5 gün → ayda 3.250 ₺".
- **Zorluk:** Kolay

### 3.3 Yakıt alım kaydı (yakıt defteri)
- Her depo dolumunda: litre, tutar, kilometre sayacı. Uygulama aracın **gerçek** tüketimini hesaplar (ve 1.2 / 2.5 maddelerini otomatik besler).
- Fiş fotoğrafından okuma (OCR) ileride eklenebilir. ya da kullanıcı el ile de girebilmeli
- **Zorluk:** Orta

### 3.4 Masraf istatistikleri
- Aylık / yıllık yakıt harcaması grafikleri, km başı maliyet, en pahalı yolculuklar.
- **Zorluk:** Orta · 3.1 / 3.3 verisine bağlı

### 3.5 Araç bakım ve evrak hatırlatıcıları
- Muayene, trafik sigortası, kasko, yağ / filtre değişimi (km veya tarih bazlı), lastik değişimi (yaz / kış), MTV dönemleri (Ocak / Temmuz).
- **Zorluk:** Kolay-Orta · Bildirim için 0.2 gerekli (yerel bildirimle de başlanabilir)

---

## 4. Akaryakıt Fiyatları

### 4.1 Zam / indirim bildirimi ⛽
- "Yarın gece yarısından itibaren motorine 1,25 ₺ zam" bildirimi. Türkiye'de çok ilgi gören bir özellik; uygulamayı sık açtırır.
- Kullanıcı yalnızca kendi aracının yakıt türü için bildirim alabilsin.
- **Zorluk:** Orta · **Ön koşul:** 0.2 ve güvenilir fiyat kaynağı (EPDK / dağıtıcı firmalar)

### 4.2 Fiyat geçmişi grafiği
- Benzin / motorin / LPG / elektrik fiyatının son 3-6-12 aydaki değişimi.
- **Zorluk:** Kolay-Orta (fiyat tablosunda geçmiş tutulmaya başlanırsa)

### 4.3 Rota üzerindeki / yakındaki istasyonlar
- Haritada akaryakıt istasyonları ve (varsa) fiyatları; rota üzerindeki en ucuz istasyon önerisi.
- **Zorluk:** Zor (istasyon bazlı fiyat verisi gerekir; 1.4 ile beslenebilir)

---

## 5. Paylaşım ve Kullanım Kolaylığı

### 5.1 Sonucu paylaş
- Hesap sonucunu WhatsApp vb. ile paylaş: güzel bir görsel kart ("Ankara → İzmir · Egea 1.3 Multijet · 610 ₺ · kişi başı 153 ₺") veya metin.
- Uygulamayı yaymanın en ucuz yolu.
- **Zorluk:** Kolay ✅ (hızlı kazanım)

### 5.2 Başka uygulamadan konum paylaşımı
- Google Maps / Yandex'ten "Paylaş → Yol Hesaplayıcı" denince varış noktası otomatik dolsun (backend'deki link çözümleme zaten var, mobil tarafı Android share intent).
- **Zorluk:** Kolay-Orta

### 5.3 Navigasyona aktar
- Hesaptan sonra "Yola çık" → rotayı Google Maps / Yandex Navigasyon'da aç.
- **Zorluk:** Kolay ✅

### 5.5 Çoklu dil
- Türkçe + İngilizce (yabancı turistler / Türkiye'de yaşayan yabancılar). ek olarak almanca 
- **Zorluk:** Kolay-Orta (`flutter_localizations` + `intl`)

### 5.6 Çevrimdışı çalışma
- Son fiyatlar ve garajdaki araçlar önbellekte; internet yokken son bilinen değerlerle yaklaşık hesap.
- **Zorluk:** Orta

---

## 6. Yönetim (Admin)

### 6.1 Web admin paneli
- Araç önerilerini onaylama, yakıt fiyatı ve geçiş ücreti güncelleme, sohbet şikayetlerini inceleme, kullanıcı engelleme.
- Şu an bu işler yalnızca korumasız REST endpoint'leriyle yapılıyor.
- **Zorluk:** Orta · Topluluk özellikleri tutulursa moderasyon için **gerekli**

### 6.2 Otomatik fiyat güncelleme
- Yakıt fiyatlarının günlük olarak otomatik çekilmesi (zamanlanmış görev, `@Scheduled`).
- **Zorluk:** Orta (kaynağın kullanım koşullarına dikkat)

---

## Hızlı Özet Tablosu (değiştirdiklerim var yukarda ama bu kısmı düzeltmedim ona göre bakarızclc)

| #    | Özellik                               | Zorluk     | Ön koşul   |
|------|---------------------------------------|------------|------------|
| 0.1  | Kullanıcı hesabı                      | Orta       | —          |
| 0.2  | Push bildirim                         | Orta       | —          |
| 1.1  | Araç sahipleri sohbet grupları        | Zor        | 0.1, 0.2   |
| 1.2  | Topluluk tüketim ortalaması           | Orta       | 0.1        |
| 1.3  | Araç yorumları                        | Orta       | 0.1        |
| 1.4  | Topluluk yakıt fiyatı bildirimi       | Orta       | 0.1        |
| 1.5  | Yolculuk ortağı ilanı                 | Zor        | 0.1, 0.2   |
| 2.1  | Köprü / otoyol ücretleri              | Orta-Zor   | —          |
| 2.2  | Otoyollu / otoyolsuz karşılaştırma    | Orta       | 2.1        |
| 2.3  | Kişi başı maliyet                     | Kolay      | —          |
| 2.4  | Ara duraklar                          | Orta       | —          |
| 2.5  | Kişisel tüketim düzeltmesi            | Kolay      | —          |
| 2.6  | Yük / yolcu / klima etkisi            | Kolay-Orta | —          |
| 2.7  | İl bazlı yakıt fiyatı                 | Orta       | —          |
| 2.8  | Araç karşılaştırma                    | Kolay-Orta | —          |
| 2.9  | EV şarj planlaması                    | Zor        | —          |
| 2.10 | Diğer ulaşım yollarıyla karşılaştırma | Zor        | —          |
| 2.11 | CO₂ salınımı                          | Kolay      | —          |
| 3.1  | Yolculuk geçmişi                      | Kolay-Orta | —          |
| 3.2  | Favori rotalar + aylık maliyet        | Kolay      | —          |
| 3.3  | Yakıt defteri                         | Orta       | —          |
| 3.4  | Masraf istatistikleri                 | Orta       | 3.1 / 3.3  |
| 3.5  | Bakım / evrak hatırlatıcıları         | Kolay-Orta | (0.2)      |
| 4.1  | Zam / indirim bildirimi               | Orta       | 0.2        |
| 4.2  | Fiyat geçmişi grafiği                 | Kolay-Orta | —          |
| 4.3  | Rota üzerindeki istasyonlar           | Zor        | —          |
| 5.1  | Sonucu paylaş                         | Kolay      | —          |
| 5.2  | Başka uygulamadan konum paylaşımı     | Kolay-Orta | —          |
| 5.3  | Navigasyona aktar                     | Kolay      | —          |
| 5.4  | Ana ekran widget'ı                    | Orta       | —          |
| 5.5  | Çoklu dil                             | Kolay-Orta | —          |
| 5.6  | Çevrimdışı çalışma                    | Orta       | —          |
| 6.1  | Web admin paneli                      | Orta       | —          |
| 6.2  | Otomatik fiyat güncelleme             | Orta       | —          |

### Benim önerim (seçerken yardımcı olsun diye)
- **Hızlı kazanımlar (az emek, çok fayda):** 2.3 Kişi başı maliyet, 5.1 Sonucu paylaş, 5.3 Navigasyona aktar, 3.2 Favori rotalar, 2.11 CO₂.
- **Hesabın doğruluğu için en önemlisi:** 2.1 Köprü / otoyol ücretleri.
- **Uygulamayı farklılaştıran topluluk paketi:** 0.1 + 1.1 Sohbet grupları + 1.2 Topluluk tüketim ortalaması + 6.1 Admin paneli (moderasyon). Sohbet tek başına "boş oda" riski taşır; 1.2 ile birlikte olursa grupların içi daha kolay dolar.
