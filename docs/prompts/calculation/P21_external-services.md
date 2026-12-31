# P21 — Dış servis dayanıklılığı: adres arama ve rota yedekleri

| Alan | Değer |
|---|---|
| ID | P21 |
| Modül | Hesaplama (backend ve mobil) |
| Bağımlılık | P19, P20 |
| Girdi dokümanları | docs/modules/calculation.md (Bölüm 4, 5 kural 3, 10, 12), docs/modules/app-info.md (Bölüm 5), docs/08-deployment.md (Bölüm 2, 7), docs/07-coding-standards.md |
| Hedef | Bir harita servisi yanıt vermediğinde adres arama ve rota hesabı bağımsız bir yedekle sürer; adres arama istekleri servisin kullanım kurallarına uyar |

## 1. Amaç ve kapsam

1. Adres arama yalnızca kullanıcı aramayı başlattığında istek gönderir (yazarken göndermez).
2. Adres aramada Nominatim yanıt vermezse Photon kullanılır.
3. Rota hesabında OSRM sunucuları yanıt vermezse Stadia Maps kullanılır (anahtar tanımlıysa).
4. Gizlilik metni ve veri kaynakları yeni servisleri içerir.

**Bu prompt'ta yoktur:** harita görüntüsü sağlayıcısının değişmesi, ücretli servis, yeni ekran.

Bu prompt hedef durumu tarif eder. Hedefin bir parçası zaten varsa yeniden yazma; kabul kriterini çalıştır,
uyuyorsa "zaten sağlanıyordu" yaz, uymuyorsa yalnızca farkı düzelt.

## 2. Girdi dokümanları

1. `docs/modules/calculation.md` Bölüm 4 (S05), Bölüm 5 kural 3, 10 ve 12
2. `docs/modules/app-info.md` Bölüm 5 kural 1 ve 5
3. `docs/08-deployment.md` Bölüm 2 ve 7
4. `docs/07-coding-standards.md` ve `docs/prompts/README.md`
5. Kod: `RoutingService`, `GeocodingService`, `ExternalCallThrottle`, `RoutingResult`, `RoadSplitter`, `TollCalculator`; mobilde `address_search_screen.dart`, `geocoding_providers.dart`, gizlilik metinleri, `about_section.dart`

## 3. Kısıtlar

### 3.1 Sabit sürümler ve ayarlar

| Öğe | Değer |
|---|---|
| Yeni bağımlılık | Yok (backend ve mobil) |
| `photon.base-url` | `${PHOTON_URL:https://photon.komoot.io}` |
| `stadia.base-url` | `${STADIA_URL:https://api-eu.stadiamaps.com}` |
| `stadia.api-key` | `${STADIA_API_KEY:}` (isteğe bağlı; boşsa Stadia yedeği kapalı) |
| Atlama süresi | Yanıt vermeyen sunucu 10 dk (rota ve adres için aynı kural) |
| Uygulama sürümü | `1.0.1+3` |

### 3.2 Kararlar

| Konu | Karar |
|---|---|
| Arama başlatma | Klavyedeki arama tuşu veya alandaki arama düğmesi. Metin değişince önceki sonuçlar silinir ve kısayollar (konumum, haritadan seç, son aramalar) görünür. En az 2 karakter kuralı kalır; 500 ms gecikmeli otomatik arama kaldırılır |
| Photon | Arama `/api/?q=&limit=8` (Türkiye merkezine yakınlık: `lat=39`, `lon=35`), ters arama `/reverse?lat=&lon=`. GeoJSON yanıtı aynı `GeocodeResultDto`'ya çevrilir; ad boşsa sokak ve kapı numarası, o da yoksa şehir kullanılır. `lang` gönderilmez |
| "Sonuç yok" | Nominatim'in boş sonucu geçerli yanıttır, yedeğe geçilmez. 2xx olup JSON olmayan yanıt hata sayılır |
| Stadia | `POST /route/v1`, anahtar `Authorization: Stadia-Auth <anahtar>` başlığında; gövde: `locations` (sıralı, `type: break`), `costing: auto`, `format: osrm`, `shape_format: polyline6` (Stadia GeoJSON kabul etmez), `units: kilometers`. Kodlanmış çizgi çözülür ve OSRM ile aynı `RoutingResult`'a çevrilir |
| Sıra | Rota: `OSRM_URL` listesi, sonra Stadia. Adres: Nominatim, sonra Photon |
| Ortak kural | Sunucu sırası, atlama süresi ve saniyede 1 istek mantığı rota ve adres için tek ortak sınıftadır; iki serviste tekrarlanmaz |
| Log | `… yanıt vermedi (<host>)`: HTTP kodu veya kök nedenin sınıf adı. Metin, koordinat, anahtar ve istek adresi yazılmaz |

### 3.3 YAPMA listesi

1. Kullanıcı yazarken adres isteği gönderme.
2. Stadia anahtarını dosyaya, loga, rapora veya mobil uygulamaya yazma; adres satırına (query) koyma.
3. Mobilden harita servislerine doğrudan rota veya adres isteği atma.
4. Kullanıcıya hangi sunucunun yanıt verdiğini gösterme; API yanıt biçimini değiştirme.
5. Otomatik testlerde gerçek ağ kullanma. Gerçek istek yalnızca Adım 7'de ve toplam 20'den azdır.
6. Yeni bağımlılık ekleme; migration ekleme; P09–P20 kabul davranışını bozma.

## 4. Adımlar

1. **[AJAN] Ortak yedek sırası**: `RoutingService` içindeki sunucu sırası ve atlama mantığının ortak sınıfa taşınması; davranış aynı kalır.

2. **[AJAN] Rota yedeği**: Stadia istemcisi ve yanıt dönüşümü.

3. **[AJAN] Adres yedeği**: Photon ile arama ve ters arama.

4. **[AJAN] Mobil arama**: S05'te kullanıcı başlatmalı arama (Bölüm 3.2).

5. **[AJAN] Metinler ve ayarlar**: gizlilik metni, veri kaynakları (TR ve EN), `application.properties`, `.env.example`, `backend/README.md`, `render.yaml` (`STADIA_API_KEY`, `sync: false`), uygulama sürümü.

6. **[AJAN] Testler**: rota (OSRM hatasında Stadia, anahtar yokken denenmez, Stadia hatasında 503, rota yok yanıtı, `ref` ve geometri dönüşümü, logda anahtar ve koordinat yok); adres (HTML yanıtta Photon, boş sonuçta Photon denenmez, ikisi hatalıysa 503, ters arama, atlama süresi); mobil (yazarken istek yok, arama tuşu ve düğmesi, metin değişince sonuçların silinmesi). Mevcut testler geçmeye devam eder.

7. **[AJAN] Gerçek karşılaştırma**: Stadia anahtarını kullanıcıdan iste, yalnızca komut oturumunda kullan. Taksim–Kızılay, Malatya–Adana ve Gebze–Bursa rotalarını önce OSRM, sonra (`OSRM_URL=http://127.0.0.1:9`) Stadia ile hesapla: mesafe farkı en çok %5; iki servisin ortak kullandığı köprü ve otoyol için aynı kalem çıkar. Servisler farklı güzergâh seçebilir; kalem farkı varsa güzergâhla açıklanır. `NOMINATIM_URL=http://127.0.0.1:9` ile "Kızılay" araması Photon'dan sonuç verir.

8. **[AJAN] Doğrulama**: Bölüm 5'teki komutları sırayla çalıştır. Test veritabanı gerekiyorsa DB parolasını kullanıcıdan iste; hiçbir yere yazma. Canlı adresi ve iletişim e-postasını APK için kullanıcıdan iste.

9. **[İNSAN] Yayın ve deneme**: Render'da `STADIA_API_KEY` tanımlanır, commit ve push yapılır, yeni APK kurulur. Adres araması klavyenin arama tuşuyla çalışır; rota hesaplanır; gizlilik sayfasında yeni servisler görünür.

## 5. Kabul kriterleri

| K | Bağlı adım | Komut | Beklenen |
|---|---|---|---|
| K1 | 1–3, 6 | `backend/` içinde `mvn test` (ortam değişkensiz) | Başarısız 0; yeni test sayısı raporda |
| K2 | 1–3, 6 | `TEST_*` değişkenleriyle `mvn verify -Pit` | `BUILD SUCCESS` |
| K3 | 4–6 | `mobile_app/` içinde `flutter analyze` ve `flutter test` | `No issues found!`; başarısız 0 |
| K4 | 4 | `grep -rn "addressSearchDelay" lib` | Eşleşme yok |
| K5 | 7 | Üç rota ve bir adres araması | Bölüm 4 adım 7'deki gibi; tablo raporda |
| K6 | 8 | `flutter build apk --release` (canlı adres ve iletişim e-postasıyla), `apksigner verify --print-certs` | APK oluşur; imza P20 ile aynı; sürüm 1.0.1 |
| K7 | 8 | `git grep -c -F "<anahtar>"` (değer basılmadan) | Bulunmaz |
| K8 | 9 | Canlı deneme (İNSAN) | Adım 9'daki gibi; raporda "bekliyor" olarak bırakılır |

## 6. Bitiş raporu

`docs/prompts/README.md` Bölüm 4 şablonuyla `docs/prompts/raporlar/P21_rapor.md`. Ek: yeni ve değişen dosya sayıları; test sayıları; Adım 7 karşılaştırma tablosu (mesafe, süre, geçiş ücreti kalemleri).

## Sürüm notları

- v2 (2026-12-28): Stadia geometri biçimi `polyline6`; Adım 7 ölçütü güzergâh farkını kapsar.
- v1 (2026-12-28): ilk yazım.
