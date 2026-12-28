# 05 — Arayüz ve Kullanıcı Deneyimi

Sürüm 1.0 — 19 Aralık 2026. İlgili gereksinimler: FR-UX-01..04, FR-CALC, FR-ROUTE,
FR-LOG, FR-NOTIF, FR-ADMIN, FR-I18N. Yetkiler: `06-authentication-authorization.md`.
Mobil yapı: `03-technical-architecture.md` Bölüm 3.

## 1. Tasarım ilkeleri

1. **Tek bakışta maliyet:** Kullanıcının asıl sorusu "bu yol bana ne kadara patlar?" Sonuç ekranı toplam tutarı en üstte, dökümü altında gösterir.
2. **Az adım:** Başlangıç, varış ve araç seçili ise hesaplama tek dokunuşla yapılır. Son kullanılan araç ve rota varsayılan gelir.
3. **Dürüst sunum:** Kesin olmayan tutar (otoyol ücreti, eski yakıt fiyatı) açıkça "tahmini" etiketi ve tarih taşır; kesinmiş gibi gösterilmez.
4. **Her durum tasarlanır:** Yükleniyor, hata, boş ve dolu durumları her veri ekranında vardır (FR-UX-01).
5. **Misafir engellenmez:** Hesaplama ve katalog giriş istemeden çalışır; yalnızca kayıt gerektiren eylemde nazik bir yönlendirme çıkar.
6. **Yetkisiz seçenek görünmez:** Menü ve düğmeler yetkiye göre gösterilir; asıl denetim backend'dedir.

## 2. Ekran listesi

Toplam 30 ekran: 21 kullanıcı ekranı, 9 yönetim ekranı. Rol sütunu ekrana erişebilen en düşük rolü
gösterir (`G` misafir, `U` kullanıcı, `A` ADMIN, `S` SUPER_ADMIN).

### 2.1 Giriş ve hesap

| ID | Ekran | Rol | Amaç | Boş durum | FR |
|---|---|---|---|---|---|
| S01 | Açılış | G | Marka gösterimi; oturum denetimi ve token yenileme; yönlendirme | — | FR-AUTH-04 |
| S02 | Giriş | G | E-posta + parola; "Misafir olarak devam et"; kayıt bağlantısı | — | FR-AUTH-02, 06 |
| S03 | Kayıt | G | E-posta, parola, görünen ad; parola kuralı ipucu | — | FR-AUTH-01 |
| S17 | Profil | U | Görünen ad, e-posta, rol bilgisi; düzenleme; çıkış | — | FR-AUTH-08 |
| S18 | Parola değiştir | U | Mevcut + yeni parola | — | FR-AUTH-08 |
| S21 | Hesabı sil | U | Etkisini açıklar, parola ister, geri alınamaz uyarısı | — | FR-AUTH-07 |

### 2.2 Hesaplama

| ID | Ekran | Rol | Amaç | Boş durum | FR |
|---|---|---|---|---|---|
| S04 | Ana ekran (harita + hesaplama) | G | Harita, başlangıç/varış/ara duraklar (en çok 8), araç özeti, gidiş-dönüş, kişi sayısı, "Hesapla" | Konum izni yoksa elle seçim ipucu | FR-CALC-01..03, 06, 08, 09 |
| S05 | Adres arama | G | Arama tuşuyla başlayan arama, son aramalar, haritadan seç, paylaşılan konumu alma | "Sonuç bulunamadı" | FR-CALC-08, FR-SHARE-03 |
| S06 | Sonuç | G | Toplam, yakıt, geçiş ücretleri (tahmini), mesafe (şehir içi / otoyol), CO₂, kişi başı; kaydet, paylaş, haritada aç | — | FR-CALC-05..07, FR-TOLL-04, FR-SHARE-01, 02 |
| S07 | Araç seçimi | G | Marka → model → donanım adımları; arama; "Aracım yok" → öneri bağlantısı | "Bu markada model yok" | FR-VEH-01 |
| S11 | Yakıt fiyatları | G | Benzin, motorin, LPG, elektrik; son güncelleme tarihi; eskime uyarısı | "Fiyat verisi yok" | FR-FUEL-01, 04 |

### 2.3 Kayıtlı veriler

| ID | Ekran | Rol | Amaç | Boş durum | FR |
|---|---|---|---|---|---|
| S08 | Araçlarım | U | Araç kartları, ana araç işareti, en çok 5; ekle | "Henüz araç eklemedin" + Ekle düğmesi | FR-VEH-02, 03 |
| S09 | Araç düzenle | U | Takma ad, aktif yakıt, özel fiyat, kişisel tüketim (yüzde veya doğrudan), ana araç, sil | — | FR-VEH-03, 07 |
| S10 | Araç öner | U | Katalogda olmayan araç için form; önerilerim ve durumları | "Henüz öneri göndermedin" | FR-VEH-04 |
| S12 | Kayıtlı rotalar | U | Liste, arama, saklama süresi bilgisi | "Kayıtlı rota yok; bir rota hesaplayıp kaydet" | FR-ROUTE-02, 05 |
| S13 | Rota detayı | U | Noktalar, duraklar (sıralama), araç, haftalık kullanım → aylık maliyet; güncel fiyatla yeniden hesapla; yeniden adlandır, sil | — | FR-ROUTE-01..04 |
| S14 | Yakıt defteri | U | Araç seçici, kayıt listesi, gerçek ortalama tüketim ve maliyet özeti | "İlk yakıt alımını ekle" | FR-LOG-01..05 |
| S15 | Yakıt kaydı ekle/düzenle | U | Tarih, yakıt türü, litre, tutar, km sayacı, depo doldu işareti | — | FR-LOG-01, 02 |
| S16 | Bildirimler | U | Zam/indirim ve araç önerisi sonucu bildirimleri; okundu, sil | "Yeni bildirimin yok" | FR-NOTIF-01, 04 |
| S19 | Ayarlar | G/U | Dil, tema, bildirim tercihi, rota saklama süresi, gizlilik, hakkında, hesabı sil | — | FR-UX-04, FR-I18N-01, FR-NOTIF-05, FR-ROUTE-05 |
| S20 | Gizlilik politikası | G | Hangi veri toplanır, nasıl kullanılır, silme hakkı | — | FR-UX-03 |

### 2.4 Yönetim

| ID | Ekran | Rol | Amaç | Boş durum | FR |
|---|---|---|---|---|---|
| S22 | Yönetim paneli | A | İstatistikler (kullanıcı, günlük hesaplama, popüler araçlar) ve yönetim ekranlarına kısayollar | "Henüz veri yok" | FR-ADMIN-01, 03 |
| S23 | Kullanıcılar | A | Liste, arama, durum filtresi | "Kullanıcı bulunamadı" | FR-ADMIN-02 |
| S24 | Kullanıcı detayı | A | Bilgi, engelle / engeli kaldır; rol atama yalnızca `S` | — | FR-ADMIN-02, FR-ROLE-05, 07 |
| S25 | Araç önerileri | A | Bekleyen öneriler; onayla (kataloğa ekler) / reddet + not | "Bekleyen öneri yok" | FR-VEH-05 |
| S26 | Katalog yönetimi | A | Marka, model, donanım ekle/düzenle/sil | "Kayıt yok" | FR-VEH-06 |
| S27 | Yakıt fiyatı güncelle | A | Dört yakıt türü için fiyat girişi; değişen türler için bildirim üretildiği bilgisi | — | FR-FUEL-02, FR-NOTIF-04 |
| S28 | Geçiş tarifeleri | A | Köprü/tünel ve otoyol listesi; tutar, tarife tarihi, aktif/pasif | "Tarife yok" | FR-TOLL-03 |
| S29 | Denetim kaydı | S | Olay listesi, olay türü ve tarih filtresi | "Kayıt yok" | FR-ADMIN-04 |
| S30 | Uygulama ayarları | S | Araç sınırı, durak sınırı, fiyat eskime günü, istatistik saklama süresi | — | FR-ADMIN-05 |

C katmanı (topluluk) ekranları ayrı tanımlanır ve yukarıdaki sayıya dahil değildir.

## 3. Gezinme yapısı

### 3.1 Ana gezinme

| Rol | Alt gezinme sekmeleri |
|---|---|
| Misafir | Hesapla (S04) · Fiyatlar (S11) · Hesap (S02 giriş istemi, S19 ayarlar) |
| Kullanıcı | Hesapla (S04) · Rotalar (S12) · Defter (S14) · Araçlarım (S08) · Hesabım (S17) |
| ADMIN / SUPER_ADMIN | Kullanıcı sekmeleri; **Hesabım** içinde ek olarak "Yönetim" girişi (S22) |

1. Sekmeler `IndexedStack` ile durumunu korur; sekme değiştirince harita ve form girdileri kaybolmaz.
2. Bildirimler, uygulama çubuğundaki zil simgesinden açılır (S16); okunmamış sayısı rozetle gösterilir.
3. Ayarlar (S19) Hesabım içinden açılır; misafirde Hesap sekmesinden.
4. Yönetim ekranları S22'den açılır; ADMIN'in göremediği ekranlar (S29, S30, rol atama) hiç listelenmez.
5. Geri tuşu bir üst ekrana döner; kök sekmede ilk basışta "Çıkmak için tekrar bas" uyarısı çıkar, 3 saniye içinde ikinci basış uygulamadan çıkar.

### 3.2 Kritik akışlar

**Hesapla:** S04 → araç seçilmemişse S07 → noktalar seçilir (S05) → Hesapla → S06 → (kullanıcıysa) Kaydet → S12.
**Misafir kaydetmek isterse:** S06'da Kaydet → "Rotalarını kaydetmek için giriş yap" alt sayfası → S02 → girişten sonra S06'ya dönülür, hesap korunur.
**Araç ekle:** S08 → S07 → S09 (yakıt ve tüketim ayarı) → kaydet. Katalogda yoksa S07 → S10.
**Zam bildirimi:** Zil → S16 → bildirime dokunma → S11.
**Hesap silme:** S19 → S21 → parola → onay → S02.

## 4. Ekran durumları (FR-UX-01)

Veri çeken her ekran dört durumu uygular; ortak widget'lar `core/widgets` altındadır.

| Durum | Görünüm | Kural |
|---|---|---|
| Yükleniyor | Liste ekranlarında iskelet (skeleton) satırlar, form ekranlarında ortada gösterge; düğmede gösterge ve düğme devre dışı | 300 ms'den kısa yüklemede gösterge çıkmaz (titreme olmasın) |
| Hata | Simge + kısa açıklama + **Tekrar dene** düğmesi; hata koduna göre metin (bölüm 6) | Önceki veri varsa silinmez, üstte hata şeridi gösterilir |
| Boş | Simge + tek cümle açıklama + (varsa) birincil eylem düğmesi | Boş durum hata gibi görünmez |
| Dolu | Normal içerik; yenilemek için aşağı çekme | |

1. **Sunucu uyanıyor:** İstek 5 sn'yi aşarsa ekran üstünde "Sunucu uyanıyor, birkaç dakika sürebilir…" şeridi çıkar; yanıt gelince kaybolur (NFR-05).
2. **Çevrimdışı (C):** Bağlantı yoksa son önbellek gösterilir, "Çevrimdışısın" şeridi çıkar; yazma eylemleri devre dışı kalır.
3. **Eskimiş fiyat:** Yakıt fiyatı ayarlanan günden eskiyse sonuç ve fiyat ekranında sarı uyarı şeridi gösterilir.

## 5. Bileşenler ve kalıplar

### 5.1 Ortak bileşenler

| Bileşen | Kullanım |
|---|---|
| `AsyncStateView` | `AsyncValue`'u dört duruma çevirir; ekranlar tek satırla kullanır |
| `ErrorView`, `EmptyView`, `LoadingList` | Hata, boş ve iskelet görünümleri |
| `StatusBanner` | Sunucu uyanıyor, çevrimdışı, eskimiş fiyat şeritleri |
| `MoneyText` | Para biçimi (₺1.234,56); "tahmini" etiketi seçeneği |
| `EstimatedChip` | "Tahmini" rozeti; dokununca tarife tarihini gösterir |
| `ConfirmDialog` | Yıkıcı eylem onayı |
| `GuestPrompt` | Misafir kısıtlı eylemde alt sayfa |
| `PermissionGate` | Yetki yoksa içeriği hiç oluşturmaz |

### 5.2 Formlar

1. Doğrulama alanın altında, alan terk edilince ve gönderimde gösterilir; mesajlar çevrilmiş anahtarlardan gelir.
2. Gönderim sırasında düğme devre dışıdır (çift gönderimi önler).
3. Backend `INVALID_REQUEST` ile alan listesi döndürürse ilgili alanın altında gösterilir.
4. Parola alanında göster/gizle düğmesi; yapıştırmaya izin verilir.
5. Sayısal alanlar uygun klavyeyi açar; ondalık ayırıcı dil ayarına uyar.

### 5.3 Geri bildirim

| Durum | Bileşen |
|---|---|
| Başarılı kısa eylem (kaydedildi) | Snackbar, 3 sn |
| Geri alınabilir silme | Snackbar + **Geri al** (5 sn) |
| Geri alınamaz eylem (hesap, rota silme) | `ConfirmDialog` |
| Form hatası | Alan altı mesaj |
| Ekran düzeyi hata | `ErrorView` veya hata şeridi |

### 5.4 Maliyet sonucunun düzeni (S06)

```
┌ Toplam                      ₺ 1.240,00 ┐   büyük, en üstte
├ Yakıt (benzin, 38,4 L)        ₺ 1.045,00
├ Köprü: Osmangazi              ₺ 1.170,00      kesin tarife, tarih gösterilir
├ Otoyol: Kuzey Marmara  [tahmini]   ₺ 220,00   EstimatedChip
├ Mesafe: 412 km (şehir içi 38 · otoyol 374)
├ Kişi başı (4 kişi)            ₺ 310,00
└ CO₂: 71 kg (tahmini)
  [Kaydet] [Paylaş] [Haritada aç]
```

Geçiş ücretleri yakıttan ayrı kalemlerdir. Otoyol kalemleri her zaman "tahmini" etiketlidir ve tarife tarihi görünür. Geçiş verisi eksikse (`tollsPartial`) kalemlerin altında "Geçiş ücretleri eksik olabilir" notu çıkar.

## 6. Hata mesajları

Backend `message` metni gösterilmez; mobil `error` kodunu `app_tr.arb` / `app_en.arb` anahtarına çevirir (FR-I18N-02). Bilinmeyen kod genel hata metnine düşer.

| Kod | Türkçe metin | Davranış |
|---|---|---|
| `INVALID_CREDENTIALS` | E-posta veya parola hatalı. | Formda kal |
| `EMAIL_ALREADY_EXISTS` | Bu e-posta ile zaten bir hesap var. | E-posta alanı altında |
| `ACCOUNT_BLOCKED` | Hesabın erişime kapatılmış. | Giriş ekranına dön |
| `TOKEN_EXPIRED` / `REFRESH_TOKEN_INVALID` | Oturumun sona erdi, tekrar giriş yap. | Sessiz yenileme; olmazsa giriş ekranı |
| `FORBIDDEN` | Bu işlem için yetkin yok. | Snackbar |
| `RESOURCE_NOT_FOUND` | Aradığın kayıt bulunamadı. | `ErrorView` |
| `MAX_VEHICLE_LIMIT_REACHED` | Araç sınırına ulaştın. | Snackbar |
| `ROUTE_NOT_FOUND` | Bu noktalar arasında rota bulunamadı. | S04'te hata |
| `ROUTING_UNAVAILABLE` | Rota servisine şu an ulaşılamıyor, birazdan tekrar dene. | Tekrar dene |
| `FUEL_PRICE_MISSING` | Yakıt fiyatı bulunamadı; araç ayarlarından özel fiyat girebilirsin. | S04'te hata |
| `FUEL_SYNC_UNAVAILABLE` | Otomatik fiyat kaynağına şu an ulaşılamıyor; fiyatları elle girebilirsin. | Snackbar |
| `GEOCODING_UNAVAILABLE` | Adres arama şu an çalışmıyor. | S05'te hata |
| `TOO_MANY_REQUESTS` | Çok fazla istek gönderdin, biraz bekle. | Snackbar |
| `LAST_SUPER_ADMIN` | Son yönetici hesabı üzerinde bu işlem yapılamaz. | Dialog |
| `SUGGESTION_LIMIT_REACHED` | En fazla 5 bekleyen önerin olabilir. | Snackbar |
| `SUGGESTION_ALREADY_REVIEWED` | Bu öneri zaten incelenmiş. | Snackbar |
| `CATALOG_DUPLICATE` | Bu adla bir kayıt zaten var. | Snackbar |
| `CATALOG_IN_USE` | Bu kayıt kullanıcı araçlarında kullanıldığı için silinemez. | Snackbar |
| `ROUTE_NAME_EXISTS` | Bu adla kayıtlı bir rotan var. | Ad alanı altında |
| `ROUTE_LIMIT_REACHED` | En fazla 50 rota kaydedebilirsin. | Snackbar |
| `TOLL_NAME_EXISTS` | Bu adla bir tarife zaten var. | Ad alanı altında |
| `ROUTE_VEHICLE_MISSING` | Bu rotanın aracı silinmiş; hesaplamak için bir araç seç. | S13'te araç seçimi |
| `REAL_CONSUMPTION_UNAVAILABLE` | Gerçek tüketim için yeterli 'depo doldu' kaydı yok. | Snackbar |
| `INVALID_REQUEST` | Girdiğin bilgileri kontrol et. | Alan altı mesajlar |
| `INTERNAL_ERROR` ve bilinmeyen | Bir şeyler ters gitti. Tekrar dene. | Tekrar dene |
| Ağ yok / zaman aşımı | İnternet bağlantını kontrol et. | Tekrar dene |

Metin tonu: kısa, doğrudan, suçlamayan ("sen" diliyle); teknik terim ve hata kodu kullanıcıya gösterilmez.

## 7. Görsel dil

1. **Malzeme (Material 3)** bileşenleri üzerine özel renk ve bileşen dili. İki tema vardır: **açık** ve **koyu**. Ayarlar'da seçenekler **Sistem / Açık / Koyu**'dur; varsayılan Sistem'dir. Seçim cihazda saklanır.
2. Renkler `core/theme` altında tek yerde, iki `ColorScheme` olarak tanımlanır; ekranlarda sabit renk kodu yazılmaz.
3. Kimlik: yol ve yakıt göstergesi çağrışımı; simge ve giriş ekranı çizimi `modules/app-info.md`. Açık temada koyu lacivert yazı ve yanık turuncu vurgu, koyu temada gece laciverti zemin ve kehribar sarısı vurgu kullanılır.

### 7.1 Renk rolleri

| Rol | Açık tema | Koyu tema | Kullanım |
|---|---|---|---|
| Zemin | `#F1F4F9` | `#0A1220` | Ekran arka planı |
| Yüzey | `#FFFFFF` | `#131E32` | Kartlar, form alanları |
| İkincil yüzey | `#E7ECF4` | `#1B2942` | Segment kontrolü, çubuk izleri |
| Kenarlık | `#D5DCE8` | `#26344F` | Kart ve ayırıcı çizgileri |
| Metin | `#0E1B2E` | `#EAF0FA` | Ana metin |
| Soluk metin | `#55657D` | `#9AA9C2` | Açıklama, etiket |
| Vurgu | `#C2410C` | `#FFB020` | Ana düğme, seçili sekme, toplam tutar |
| Vurgu üstü metin | `#FFFFFF` | `#1A1200` | Vurgu rengi üzerindeki yazı |
| Vurgu yüzeyi | `#FFF1E8` | `#3A2A08` | Rozet, seçili sekme zemini |
| Uyarı zemini / metni | `#FEF3C7` / `#78350F` | `#3A2C0A` / `#FCD98A` | Eskimiş fiyat, "tahmini" rozeti, tüketim uyarısı |
| Grafik 2 (otoyol, köprü) | `#2563EB` | `#60A5FA` | Grafik ve çubuklarda ikinci seri |
| Grafik 3 (otoyol ücreti) | `#B45309` | `#FB923C` | Grafikte üçüncü seri |
| Başarı | `#0F766E` | `#34D399` | Onay, günlük rota rozeti |
| Hata | `#B91C1C` | `#F87171` | Hata durumları, yıkıcı eylemler, bildirim noktası |

Metin ve arka plan çiftleri her iki temada en az 4,5:1 kontrast sağlar (bölüm 10).

### 7.2 Kalıplar

1. Yakıt türleri renk ve simge ile birlikte gösterilir; yalnızca renge dayanılmaz.
2. Toplam maliyet büyük (`displayMedium`), ağırlık 800; para değerleri sağa hizalı ve kalındır.
3. Kartlar 20 dp köşe yarıçaplı; açık temada hafif gölge, koyu temada gölge yerine kenarlık kullanılır.
4. Ana eylem düğmesi 52 dp yüksekliğinde, vurgu rengi dolgulu; ikincil eylem çerçeveli.
5. Alt gezinmede seçili sekme, vurgu yüzeyi renginde hap biçimli zemin ve kalın etiketle belirtilir.
6. Grafikler (halka, çizgi, çubuk) en çok üç seri kullanır; seriler renk dışında etiketle de ayırt edilir.
7. Tipografi Material 3 ölçeği, sistem yazı tipi (Android'de Roboto); boşluk ölçeği 4 dp katları, ekran kenar boşluğu 16 dp.
8. Örnek ekran taslakları tasarım tuvalinde tutulur; ekran kodlarıyla (S02, S04, S06, S08, S12, S14, S19, S22) bu dokümandaki listeye karşılık gelir.

## 8. Duyarlı tasarım (FR-UX-02)

| Genişlik | Düzen |
|---|---|
| < 600 dp (telefon) | Alt gezinme çubuğu, tek sütun |
| 600–1024 dp (tablet / yatay telefon) | Sol `NavigationRail`; S04'te form solda, harita sağda |
| > 1024 dp | Rail + içerik en çok 840 dp genişlikte ortalanır |

1. Yatay modda S04 form ve haritayı yan yana gösterir; dikey modda harita üstte, form alt sayfada.
2. Hiçbir ekran sabit piksel yüksekliğe/genişliğe bağlı değildir; taşma yerine kaydırma kullanılır. Klavye açıldığında form alanları görünür kalır.
3. Metin ölçeği %200'e kadar bozulmadan çalışır.
4. Listeler çok sütunlu ızgarayı yalnızca ≥ 600 dp'de kullanır.
5. Her yeni ekran küçük (360×640), büyük telefon ve yatay boyutlarda widget testinde denenir.

## 9. Yerelleştirme ve biçimler

1. Dil: Türkçe (varsayılan), İngilizce; sistem dili Türkçe veya İngilizce değilse Türkçe açılır.
2. Ekranlarda sabit metin yoktur; tüm metinler `.arb` dosyalarındadır, çoğul ve değişkenli metinler ICU biçimindedir.
3. Para: `₺1.234,56` (TR), `₺1,234.56` (EN); mesafe km; tüketim L/100 km (elektrik kWh/100 km).
4. Tarih: `19 Ara 2026` (TR), `Dec 19, 2026` (EN). Saat 24 saatlik.
5. Katalog verisi (marka, model) çevrilmez; olduğu gibi gösterilir.

## 10. Erişilebilirlik

1. Dokunma hedefleri en az 48×48 dp.
2. Metin ve arka plan kontrastı en az 4,5:1 (açık ve koyu temada).
3. Tüm simge düğmelerin `Semantics` etiketi vardır; harita eylemlerinin (başlangıç/varış belirle) metin karşılığı vardır.
4. Bilgi yalnızca renkle verilmez (hata alanı kırmızı + simge + metin).
5. Odak sırası görsel sırayı izler; formda "İleri" tuşu bir sonraki alana geçer.

## 11. İzinler ve gizlilik arayüzü

1. **Konum izni** ilk kullanımda, bağlam açıklaması gösterildikten sonra istenir ("Başlangıç noktanı otomatik seçmek için"). Reddedilirse uygulama çalışmaya devam eder; elle seçim sunulur.
2. **Bildirim izni** istenmez; bildirimler uygulama içindedir. Push bildirim eklenirse izin, ilk tercih açılışında istenir.
3. Konum yalnızca rota hesabı sırasında kullanılır ve kaydedilmez (S20 bunu belirtir).
4. S20 gizlilik politikası; toplanan veriyi (hesap bilgisi, araçlar, kayıtlı rotalar, yakıt kayıtları), kullanılmayanı (konum geçmişi), silme hakkını ve iletişim bilgisini içerir.

## 12. Ekran test beklentileri

Her ekran için widget testi, o ekranın geçerli durumlarını doğrular:

| Ekran grubu | Doğrulanacak |
|---|---|
| Liste ekranları (S08, S12, S14, S16, S23, S25, S28, S29) | Yükleniyor, boş, hata + Tekrar dene, dolu |
| Form ekranları (S02, S03, S09, S10, S15, S18, S27) | Alan doğrulaması, gönderimde düğme devre dışı, sunucu hatası gösterimi |
| S04 / S06 | Misafir ve kullanıcı görünümü, "tahmini" etiketi, eksik geçiş notu |
| Yönetim ekranları | Yetkisiz rolde ekranın hiç oluşturulmaması |
| Tümü | 360×640 dikey ve yatay boyutta taşma olmaması |
