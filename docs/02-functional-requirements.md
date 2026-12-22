# 02 — Fonksiyonel Gereksinimler

Taslak v1 — 19 Aralık 2026.

**Öncelik:** M = Zorunlu, S = Değer katan, C = İsteğe bağlı (zaman kalırsa).
**Durum:** Mevcut = kodda var, Değişecek = var ama değişmesi gerekiyor, Yeni = yok.

Her gereksinim kodu (FR-…) ileride modül dokümanlarında, prompt'larda ve testlerde
aynen anılır; izlenebilirlik bu kodlarla kurulur.

## 1. Kimlik doğrulama (AUTH)

| Kod | Gereksinim | Öncelik | Durum |
|---|---|---|---|
| FR-AUTH-01 | Kullanıcı e-posta, parola ve görünen ad ile kayıt olabilir. E-posta benzersizdir. | M | Yeni |
| FR-AUTH-02 | Kullanıcı e-posta ve parola ile giriş yapabilir. | M | Yeni |
| FR-AUTH-03 | Kullanıcı çıkış yapabilir; yenileme token'ı geçersiz kılınır. | M | Yeni |
| FR-AUTH-04 | Oturum kısa ömürlü erişim token'ı ve uzun ömürlü yenileme token'ı ile yönetilir; mobil, süresi dolan erişim token'ını sessizce yeniler. | M | Yeni |
| FR-AUTH-05 | Parolalar yalnızca geri döndürülemez özet (hash) olarak saklanır; parola kuralları doğrulanır. | M | Yeni |
| FR-AUTH-06 | Hesapsız kullanıcı misafir olarak uygulamayı kullanabilir (`GUEST`). | M | Yeni |
| FR-AUTH-07 | Kullanıcı hesabını ve ona bağlı verileri silebilir. | M | Yeni |
| FR-AUTH-08 | Kullanıcı profilini görüntüleyip görünen adını ve parolasını değiştirebilir. | M | Yeni |
| FR-AUTH-09 | Parola sıfırlama e-postası. | C | Kapsam dışı (ilk sürüm) |

## 2. Roller ve yetkiler (ROLE)

| Kod | Gereksinim | Öncelik | Durum |
|---|---|---|---|
| FR-ROLE-01 | Sistemde `SUPER_ADMIN`, `ADMIN`, `USER`, `GUEST` rolleri vardır. | M | Yeni |
| FR-ROLE-02 | Roller ve yetkileri merkezi tablolarda (`roles`, `permissions`, `role_permissions`) tanımlanır; kodda sabit değildir. | M | Yeni |
| FR-ROLE-03 | Her korumalı uç nokta yetkiyi backend'de doğrular; mobilde gizlemek tek başına yeterli sayılmaz. | M | Değişecek |
| FR-ROLE-04 | Mobil uygulama menü ve ekranları kullanıcının rolüne göre gösterir. | M | Yeni |
| FR-ROLE-05 | `SUPER_ADMIN` kullanıcılara rol atayıp rolü geri alabilir. | M | Yeni |
| FR-ROLE-06 | İlk `SUPER_ADMIN` hesabı, `SUPER_ADMIN` yoksa uygulama ilk açılışta ortam değişkenlerinden (e-posta, parola) bir kez oluşturur; uygulama ekranlarından oluşturulamaz. | M | Yeni |
| FR-ROLE-07 | `ADMIN` ve `SUPER_ADMIN` kullanıcıyı engelleyebilir; engelli kullanıcı giriş yapamaz. | M | Yeni |

## 3. Araç kataloğu ve kullanıcı araçları (VEH)

| Kod | Gereksinim | Öncelik | Durum |
|---|---|---|---|
| FR-VEH-01 | Marka, model ve donanım (trim) listelenir; donanım detayı fabrika tüketimini ve yakıt türünü içerir. | M | Mevcut |
| FR-VEH-02 | Kullanıcı kendi araçlarını ekler, listeler, günceller, siler ve birini ana araç seçer. Kullanıcı başına en fazla 5 araç. Araçlar kullanıcı hesabına bağlıdır. | M | Değişecek |
| FR-VEH-03 | Aracın fabrika yakıt türü ile kullanıcının aktif yakıt türü ayrı tutulur ve izin verilen eşleşmeler doğrulanır (dizel→dizel; benzin→benzin/LPG; elektrik→elektrik; PHEV→benzin/elektrik; HEV→benzin). | M | Mevcut |
| FR-VEH-04 | Kullanıcı katalogda olmayan araç için öneri gönderir. | M | Mevcut |
| FR-VEH-05 | `ADMIN` öneriyi onaylar veya reddeder; onaylanan öneri kataloğa donanım olarak eklenir. | M | Değişecek |
| FR-VEH-06 | `ADMIN` marka, model ve donanımı ekler, günceller, siler. | M | Yeni |
| FR-VEH-07 | Kullanıcı kendi aracı için tüketim düzeltmesi girer (yüzde farkı veya doğrudan L/100 km); hesap bu değerle yapılır. | M | Yeni |

## 4. Rota ve maliyet hesabı (CALC)

| Kod | Gereksinim | Öncelik | Durum |
|---|---|---|---|
| FR-CALC-01 | Başlangıç ve varış noktasına göre rota hesaplanır; yol şehir içi ve otoyol olarak ayrılır. | M | Mevcut |
| FR-CALC-02 | Kullanıcı rotaya en fazla 8 ara durak ekleyip sıralayabilir. | M | Yeni |
| FR-CALC-03 | Gidiş-dönüş seçeneğinde dönüş rotası ayrıca sorgulanır, gidişin iki katı alınmaz. | M | Mevcut |
| FR-CALC-04 | Yakıt maliyeti aracın tüketimi ve yakıt fiyatıyla hesaplanır (LPG tüketimi +%20; PHEV'de önce elektrik menzili, kalanı benzin). | M | Mevcut |
| FR-CALC-05 | Sonuç, yakıt ve geçiş ücretlerini ayrı ayrı gösterir ve toplamı verir. | S | Yeni |
| FR-CALC-06 | Kişi sayısı girilirse kişi başı maliyet gösterilir. | S | Yeni |
| FR-CALC-07 | Rota için tahmini CO₂ salınımı gösterilir. | S | Yeni |
| FR-CALC-08 | Adres arama, haritadan seçim ve başka uygulamadan paylaşılan konumu alma desteklenir. | M | Mevcut |
| FR-CALC-09 | Misafir kullanıcı hesaplama yapabilir. | M | Yeni |
| FR-CALC-10 | Her hesaplama olayı (kullanıcı, donanım, mesafe, maliyet, zaman) istatistik için kaydedilir. | M | Yeni |
| FR-CALC-11 | Otoyollu ve otoyolsuz rota karşılaştırması. | C | Yeni |
| FR-CALC-12 | Aynı rota için 2–3 aracın maliyet karşılaştırması. | C | Yeni |

## 5. Geçiş ücretleri (TOLL)

| Kod | Gereksinim | Öncelik | Durum |
|---|---|---|---|
| FR-TOLL-01 | Köprü ve tüneller (sabit ücretli geçişler) için tarife tablosu tutulur; rota bir geçişin yakınından geçiyorsa ücret maliyete eklenir. Yalnızca otomobil sınıfı. | S | Yeni |
| FR-TOLL-02 | Ücretli otoyollar için hat bazında tam parkur ücreti ve uzunluk tutulur; rotanın o hatta gittiği mesafeyle orantılı **tahmini** ücret maliyete eklenir. Hatlar yol kodu veya rota adım adı ile eşlenir. | S | Yeni |
| FR-TOLL-03 | `ADMIN` geçiş tarifelerini (ücret, geçerlilik tarihi) bir ekrandan günceller. | S | Yeni |
| FR-TOLL-04 | Sonuç ekranı geçiş ücretlerini **"tahmini"** olarak etiketler ve tarifenin son güncelleme tarihini gösterir. Ücretler kesin tutar gibi sunulmaz. | S | Yeni |

## 6. Yakıt fiyatları (FUEL)

| Kod | Gereksinim | Öncelik | Durum |
|---|---|---|---|
| FR-FUEL-01 | Güncel benzin, motorin, LPG ve elektrik fiyatları görüntülenir. | M | Mevcut |
| FR-FUEL-02 | `ADMIN` yakıt fiyatlarını bir ekrandan günceller. | M | Değişecek |
| FR-FUEL-03 | Kullanıcı aracı için özel yakıt fiyatı girebilir; boşsa güncel fiyat kullanılır. | M | Mevcut |
| FR-FUEL-04 | Fiyat belirlenen süreden eskiyse kullanıcı uyarılır. | M | Mevcut |
| FR-FUEL-05 | İl bazlı fiyat: kalkış iline göre fiyat seçilir; verisi olmayan il ulusal ortalamayı kullanır. İlk veri 3–5 büyük il. | C | Yeni |
| FR-FUEL-06 | Fiyatların otomatik kaynaktan düzenli çekilmesi. | C | Yeni |

## 7. Kayıtlı rotalar (ROUTE)

| Kod | Gereksinim | Öncelik | Durum |
|---|---|---|---|
| FR-ROUTE-01 | Kullanıcı rotayı (noktalar, duraklar, araç) isim vererek kaydeder. | M | Yeni |
| FR-ROUTE-02 | Kullanıcı kayıtlı rotaları listeler, açar ve güncel fiyatla yeniden hesaplar. | M | Yeni |
| FR-ROUTE-03 | Kullanıcı kayıtlı rotayı yeniden adlandırır veya siler. | M | Yeni |
| FR-ROUTE-04 | Haftada kaç gün kullanıldığı girilirse aylık maliyet tahmini gösterilir. | S | Yeni |
| FR-ROUTE-05 | Kullanıcı kayıtlı rotalarının saklama süresini seçer: 1 ay, 3 ay, 12 ay veya sınırsız (varsayılan: sınırsız). Süresi dolan rotalar otomatik silinir. | S | Yeni |

## 8. Yakıt defteri (LOG)

| Kod | Gereksinim | Öncelik | Durum |
|---|---|---|---|
| FR-LOG-01 | Kullanıcı yakıt alımı ekler: araç, tarih, litre, tutar, kilometre sayacı, depo doldu mu. | M | Yeni |
| FR-LOG-02 | Kullanıcı kayıtlarını listeler, düzenler, siler. | M | Yeni |
| FR-LOG-03 | Ardışık "depo doldu" kayıtlarından aracın gerçek tüketimi hesaplanır. | M | Yeni |
| FR-LOG-04 | Sistem hesaplanan gerçek tüketimi araç tüketimi olarak kullanmayı önerir; kullanıcı onaylarsa FR-VEH-07 değeri güncellenir. | M | Yeni |
| FR-LOG-05 | Aylık yakıt harcaması özeti gösterilir. | S | Yeni |

## 9. Bildirimler (NOTIF)

| Kod | Gereksinim | Öncelik | Durum |
|---|---|---|---|
| FR-NOTIF-01 | Uygulama içi bildirim listesi; okundu işaretleme. | M | Yeni |
| FR-NOTIF-02 | Cihaz, push bildirim için FCM token'ını kullanıcıya kaydeder. | C | Yeni |
| FR-NOTIF-03 | Sistem seçilen kullanıcılara push bildirim gönderir. | C | Yeni |
| FR-NOTIF-04 | Yakıt fiyatı güncellenip değiştiğinde, o yakıt türünü kullanan araçların sahiplerine zam/indirim bildirimi oluşturulur. Eski değer yalnızca karşılaştırma için kullanılır, fiyat geçmişi tutulmaz. | S | Yeni |
| FR-NOTIF-05 | Kullanıcı bildirim tercihlerini (zam bildirimi açık/kapalı) ayarlar. | S | Yeni |

## 10. Yönetim paneli (ADMIN)

| Kod | Gereksinim | Öncelik | Durum |
|---|---|---|---|
| FR-ADMIN-01 | Yönetim ekranları yalnızca yetkili rollere görünür ve backend'de korunur. | M | Yeni |
| FR-ADMIN-02 | Kullanıcı listesi, arama, engelleme ve engeli kaldırma. | M | Yeni |
| FR-ADMIN-03 | İstatistik ekranı: toplam kullanıcı, günlük hesaplama sayısı, en çok kullanılan araçlar. | M | Yeni |
| FR-ADMIN-04 | `SUPER_ADMIN` güvenlik olaylarının denetim kaydını görüntüler (giriş, rol değişikliği, yönetici işlemleri). Konum geçmişi ve mesaj içeriği kaydedilmez. | M | Yeni |
| FR-ADMIN-05 | `SUPER_ADMIN` uygulama ayarlarını (ör. araç sınırı, fiyat eskime günü) düzenler. | S | Yeni |

Öneri onayı FR-VEH-05, katalog yönetimi FR-VEH-06, fiyat güncelleme FR-FUEL-02, tarife yönetimi FR-TOLL-03 altında tanımlıdır; yönetim panelinde bu işlevlerin ekranları yer alır.

## 11. Paylaşım ve entegrasyon (SHARE)

| Kod | Gereksinim | Öncelik | Durum |
|---|---|---|---|
| FR-SHARE-01 | Hesap sonucu metin olarak paylaşılabilir. | S | Yeni |
| FR-SHARE-02 | Rota (ara duraklar dahil) Google Maps veya Yandex Haritalar'da açılabilir. | S | Yeni |
| FR-SHARE-03 | Başka bir uygulamadan paylaşılan konum, varış noktası olarak alınır. | M | Mevcut |

## 12. Dil ve çevrimdışı (I18N, OFF)

| Kod | Gereksinim | Öncelik | Durum |
|---|---|---|---|
| FR-I18N-01 | Uygulama Türkçe ve İngilizce çalışır; dil ayarlardan değiştirilir. | S | Yeni |
| FR-I18N-02 | Mobil uygulama backend hata kodlarını kendi diline çevirir; backend mesaj metni ekranda gösterilmez. | S | Yeni |
| FR-OFF-01 | İnternet yokken son önbelleğe alınan araç ve fiyat verileri gösterilir, "çevrimdışı" uyarısı çıkar. | C | Yeni |

## 13. Ortak kullanıcı deneyimi (UX)

| Kod | Gereksinim | Öncelik | Durum |
|---|---|---|---|
| FR-UX-01 | Veri çeken her ekran yükleniyor, hata ve boş durumlarını ele alır. | M | Yeni |
| FR-UX-02 | Ekranlar küçük ve büyük ekran boyutlarına ve yatay moda uyar. | M | Yeni |
| FR-UX-03 | Gizlilik politikası ekranı bulunur. | M | Yeni |
| FR-UX-04 | Ayarlar ekranı: dil, bildirim tercihi, hesap silme, gizlilik politikası, hakkında. | M | Yeni |

## 14. Topluluk (COM) — isteğe bağlı

Çekirdek tamamlandıktan sonra, zaman kalırsa.

| Kod | Gereksinim | Öncelik | Durum |
|---|---|---|---|
| FR-COM-01 | Kullanıcı topluluk oluşturur ve oluşturan topluluk yöneticisi olur. | C | Yeni |
| FR-COM-02 | Kullanıcı topluluğa katılır veya ayrılır. | C | Yeni |
| FR-COM-03 | Üyeler toplulukta mesaj gönderip listeler (ilk sürümde periyodik sorgu ile). | C | Yeni |
| FR-COM-04 | Topluluk yöneticisi üye çıkarır ve mesaj siler. | C | Yeni |
| FR-COM-05 | Kullanıcı mesajı şikayet eder, başka kullanıcıyı engeller. | C | Yeni |

## 15. Fonksiyonel olmayan gereksinimler (NFR)

| Kod | Gereksinim |
|---|---|
| NFR-01 | Yetki kontrolü backend'de yapılır; mobil gizleme tek başına yetkilendirme sayılmaz. |
| NFR-02 | Parola, anahtar ve token koda veya repoya yazılmaz; ortam değişkeninden okunur. |
| NFR-03 | Mobil–backend iletişimi canlıda HTTPS üzerindendir. |
| NFR-04 | Tüm çalışma altyapısı ücretsiz katmanlarda çalışır (`01-project-overview.md` Bölüm 6). |
| NFR-05 | Ücretsiz sunucu uyuyabildiği için mobil, ilk istekte uzun zaman aşımı kullanır ve kullanıcıya "sunucu uyanıyor" bilgisi gösterir. |
| NFR-06 | Dış servisler (OSRM, Nominatim) hata verirse kullanıcıya anlaşılır hata kodu dönülür; uygulama çökmez. |
| NFR-07 | Her modül için backend birim/entegrasyon testi ve mobil widget testi bulunur. |

## 16. Özet sayılar

| Katman | Gereksinim sayısı |
|---|---|
| Zorunlu (M) | 50 |
| Değer katan (S) | 19 |
| İsteğe bağlı (C) | 11 (5'i topluluk) |
| Toplam | 80 |
