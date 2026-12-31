# P22 — Anahtarlı adres servisi (Geoapify)

| Alan | Değer |
|---|---|
| ID | P22 |
| Modül | Hesaplama (backend ve mobil) |
| Bağımlılık | P21 |
| Girdi dokümanları | docs/modules/calculation.md (Bölüm 4, 5 kural 10 ve 12), docs/modules/app-info.md (Bölüm 5), docs/08-deployment.md (Bölüm 2, 5, 7), docs/07-coding-standards.md |
| Hedef | Adres arama, istekleri sunucunun ağ adresine göre değil hesap anahtarına göre kabul eden bir servisle canlıda kesintisiz çalışır |

## 1. Amaç ve kapsam

Ortak çıkış adresi kullanan barındırma ağlarında anahtarsız genel adres sunucuları isteği reddedebilir. Bu prompt:

1. Adres aramada ilk sıraya Geoapify'ı ekler (anahtar tanımlıysa); Nominatim ve Photon yedek kalır.
2. S05'te Geoapify kaynak gösterimini, gizlilik metninde ve veri kaynaklarında servis adını ekler.

**Bu prompt'ta yoktur:** rota servisi değişikliği, yazarken arama, yeni ekran, migration.

Bu prompt hedef durumu tarif eder. Hedefin bir parçası zaten varsa yeniden yazma; kabul kriterini çalıştır,
uyuyorsa "zaten sağlanıyordu" yaz, uymuyorsa yalnızca farkı düzelt.

## 2. Girdi dokümanları

1. `docs/modules/calculation.md` Bölüm 4 (S05), Bölüm 5 kural 10 ve 12
2. `docs/modules/app-info.md` Bölüm 5 kural 1 ve 5
3. `docs/08-deployment.md` Bölüm 2, 5 ve 7
4. `docs/07-coding-standards.md` ve `docs/prompts/README.md`
5. Kod: `GeocodingService`, `AddressServer`, `NominatimServer`, `PhotonServer`, `ExternalServerChain`; mobilde `address_search_screen.dart`, `about_section.dart`, `app_info.dart`, gizlilik metinleri

## 3. Kısıtlar

### 3.1 Sabit sürümler ve ayarlar

| Öğe | Değer |
|---|---|
| Yeni bağımlılık | Yok (backend ve mobil) |
| `geoapify.base-url` | `${GEOAPIFY_URL:https://api.geoapify.com}` |
| `geoapify.api-key` | `${GEOAPIFY_API_KEY:}` (isteğe bağlı; boşsa Geoapify atlanır, sıra Nominatim'le başlar) |
| Uygulama sürümü | `1.0.2+4` |

### 3.2 Kararlar

| Konu | Karar |
|---|---|
| Arama | `GET /v1/geocode/search?text=&lang=&limit=8&format=json&bias=countrycode:tr&apiKey=`; yanıt `results` listesi. Boş liste geçerli yanıttır |
| Ters arama | `GET /v1/geocode/reverse?lat=&lon=&lang=&limit=1&format=json&apiKey=`; boş `results` → adres yok |
| Dönüşüm | `GeocodeResultDto`: ad `name`, yoksa `address_line1`; kısa adres `formatted`; şehir Türkiye'de il (`county`, yoksa `city`), diğer ülkelerde `city`; ülke `country`. Geoapify Türkiye'de `state` alanında coğrafi bölgeyi verir, il olarak kullanılmaz |
| Kısa adres | Türkiye'de `formatted` içindeki bölge adı (`state`) il adıyla değiştirilir; il zaten geçiyorsa bölge silinir; ikisi de yoksa il, ülkeden önce eklenir (ör. "Kızılay Mahallesi, Çankaya, Ankara, Türkiye") |
| İl merkezi | Türkiye'de sonuç ilin kendisiyse (`result_type` = `county`) Geoapify il sınırının ortasını verir. Bu sonucun koordinatı `il_merkezleri.csv`'deki il merkeziyle değiştirilir. İl adı büyük-küçük harf ve Türkçe karakter farkına duyarsız eşlenir; eşleşme yoksa koordinat değişmez |
| Veri dosyası | `docs/prompts/ekler/il_merkezleri.csv` değiştirilmeden `backend/src/main/resources/data/` altına kopyalanır; açılışta bir kez okunur, 81 satır değilse uygulama başlamaz. Kaynak: GeoNames (CC BY 4.0) |
| Anahtar | Geoapify anahtarı yalnızca adres satırında kabul eder. Bu yüzden istek adresi, istisna iletisi ve yığın izi hiçbir yerde loglanmaz; mevcut host ve hata türü logu yeterlidir |
| Kaynak gösterimi | S05'te sonuç listesinin altında "Powered by Geoapify" (dokununca `https://www.geoapify.com/`); sonuç yokken gösterilmez. Metin çevrilmez |

### 3.3 YAPMA listesi

1. Geoapify anahtarını dosyaya, loga, rapora veya mobil uygulamaya yazma.
2. API yanıt biçimini değiştirme; yanıtı veren sunucuyu istemciye bildirme.
3. Otomatik testlerde gerçek ağ kullanma. Gerçek istek yalnızca Adım 5'te ve en çok 40 tanedir.
4. Yazarken arama ekleme; P21 kabul davranışını bozma.

## 4. Adımlar

1. **[AJAN] Backend**: `GeoapifyServer` (`AddressServer`), `GeocodingService` sunucu sırası, `application.properties`, `render.yaml` (`GEOAPIFY_API_KEY`, `sync: false`), `.env.example`, `backend/README.md`.

2. **[AJAN] Mobil**: S05 kaynak gösterimi; gizlilik metni ve veri kaynakları (TR ve EN); sürüm.

3. **[AJAN] Backend testleri**: arama ve ters arama dönüşümü, anahtar yokken sıranın Nominatim'le başlaması, Geoapify hatasında (401, 429, bağlantı hatası, HTML yanıt) Nominatim'e geçiş, boş sonuçta geçmeme, logda anahtar ve arama metni bulunmaması; il sonucunda merkez koordinatı (Malatya, İstanbul, Iğdır), il olmayan sonuçta koordinatın değişmemesi, kısa adreste bölge yerine il, veri dosyasında 81 il.

4. **[AJAN] Mobil testler**: kaynak gösterimi sonuç varken görünür, yokken görünmez; gizlilik metni. Mevcut testler geçmeye devam eder.

5. **[AJAN] Gerçek deneme**: anahtarı kullanıcıdan iste, yalnızca komut oturumunda kullan. "Kızılay Ankara", "Malatya", "İnönü Üniversitesi" araması ve bir ters arama: ad, kısa adres ve il alanları dolu ve doğru. "Malatya", "Konya", "Hatay" illeri ile "Tarsus", "Akçadağ", "Bodrum" ilçelerinin ilk sonucu Nominatim ile karşılaştırılır (illerde il merkezinin, yani Hatay'da Antakya'nın sonucu esas alınır): illerde fark en çok 5 km; ilçelerde fark raporlanır.

6. **[AJAN] Doğrulama**: Bölüm 5'teki komutları sırayla çalıştır. Gerekirse DB parolasını, APK için iletişim e-postasını kullanıcıdan iste; hiçbir yere yazma.

7. **[İNSAN] Yayın**: Render'da `GEOAPIFY_API_KEY` tanımlanır, commit ve push yapılır.

8. **[İNSAN] Canlı deneme**: yeni APK ile üç farklı adres araması sonuç verir, rota hesaplanır. Render logunda o sırada `Adres servisi yanıt vermedi` satırı yoktur.

## 5. Kabul kriterleri

| K | Bağlı adım | Komut | Beklenen |
|---|---|---|---|
| K1 | 1, 3 | `backend/` içinde `mvn test` (ortam değişkensiz) | Başarısız 0; yeni test sayısı raporda |
| K2 | 1, 3 | `TEST_*` değişkenleriyle `mvn verify -Pit` | `BUILD SUCCESS` |
| K3 | 2, 4 | `mobile_app/` içinde `flutter analyze` ve `flutter test` | `No issues found!`; başarısız 0 |
| K4 | 5 | Üç arama, bir ters arama, altı yer karşılaştırması | Alanlar dolu ve doğru; illerde fark en çok 5 km; tablolar raporda |
| K5 | 6 | `flutter build apk --release` (canlı adres ve iletişim e-postasıyla), `apksigner verify --print-certs` | APK oluşur; imza P21 ile aynı; sürüm 1.0.2 |
| K6 | 6 | `git grep -c -F "<anahtar>"` (değer basılmadan) ve K4 sırasındaki uygulama logunda aynı arama | Bulunmaz |
| K7 | 8 | Canlı deneme (İNSAN) | Adım 8'deki gibi; raporda "bekliyor" olarak bırakılır |

## 6. Bitiş raporu

`docs/prompts/README.md` Bölüm 4 şablonuyla `docs/prompts/raporlar/P22_rapor.md`. Ek: yeni ve değişen dosya sayıları; test sayıları; K4 tablosu.

## Sürüm notları

- v3 (2026-12-28): Adım 5 karşılaştırmasında il merkezi esas alınır.
- v2 (2026-12-28): il alanı `county`; kısa adreste bölge yerine il; il sonuçlarında il merkezi koordinatı.
- v1 (2026-12-28): ilk yazım.
