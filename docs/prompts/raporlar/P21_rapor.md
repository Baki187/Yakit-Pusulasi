# P21 Raporu
Tarih: 2026-12-28

Durum: **Ajan adımları (1–8) bitti; Adım 9 (K8) bekliyor.** K1–K4, K6 ve K7 geçti. K5 kısmen karşılandı: mesafeler sınırın içinde, geçiş ücreti kalemleri üç rotanın ikisinde farklı (nedeni aşağıda).

## Adım sonuçları

| Adım | Sonuç (geçti / kaldı / atlandı) | Not |
|---|---|---|
| 1 Ortak yedek sırası | geçti | `ExternalServerChain`: sunucu sırası, 10 dk atlama, sunucu başına saniyede 1 istek ve log tek yerde |
| 2 Rota yedeği | geçti | `StadiaServer`; anahtar yalnızca `Authorization` başlığında. Geometri biçimi prompt'tan farklı (sapma 1) |
| 3 Adres yedeği | geçti | `PhotonServer`: arama ve ters arama |
| 4 Mobil arama | geçti | İstek yalnızca arama tuşu veya alandaki arama düğmesiyle gider |
| 5 Metinler ve ayarlar | geçti | Gizlilik metninin güncelleme tarihi 28 Aralık 2026; sürüm `1.0.1+3` |
| 6 Testler | geçti | +11 backend birim, +4 mobil test |
| 7 Gerçek karşılaştırma | kısmen | Mesafe farkı en çok %2,6; geçiş kalemleri iki rotada farklı. Toplam 19 gerçek istek |
| 8 Doğrulama | geçti | Aşağıdaki tablo |
| 9 Yayın ve deneme | bekliyor | [İNSAN] |

## Kabul kriterleri

| K | Komut | Beklenen | Gerçekleşen | Sonuç |
|---|---|---|---|---|
| K1 | `mvn test` | Başarısız 0 | 396 test, başarısız 0 (yeni 11). Son kodla `package` ve `verify` içinde çalıştı | GEÇTİ |
| K2 | `mvn verify -Pit` | `BUILD SUCCESS` | `BUILD SUCCESS`; 396 birim + 217 entegrasyon testi | GEÇTİ |
| K3 | `flutter analyze`, `flutter test` | `No issues found!`; başarısız 0 | `No issues found!`; iki parça hâlinde 248 + 222 = 470 test, başarısız 0 (P20: 466) | GEÇTİ |
| K4 | `grep -rn "addressSearchDelay" lib` | Eşleşme yok | Eşleşme yok | GEÇTİ |
| K5 | Üç rota ve bir adres araması | Mesafe farkı en çok %5, kalemler aynı; Photon sonuç verir | Mesafe %1,8–2,6; Photon 8 sonuç verdi. Kalemler Malatya–Adana'da aynı, diğer ikisinde farklı | KISMEN |
| K6 | `flutter build apk --release`, `apksigner verify --print-certs` | APK oluşur; imza P20 ile aynı; sürüm 1.0.1 | 61.117.193 bayt; sertifika özeti P20 APK'sıyla aynı; sürüm 1.0.1, kod 3 | GEÇTİ |
| K7 | `git grep -c -F "<anahtar>"` | Bulunmaz | Bulunmadı (izlenmeyen dosyalar dahil) | GEÇTİ |
| K8 | Canlı deneme (İNSAN) | Adım 9'daki gibi | — | BEKLİYOR |

- **K6:** Üç işlemci mimarisinde de canlı adres gömülü; `10.0.2.2`, Stadia adresi ve anahtar yok. `key.properties` okunmadı.
- **K7:** Anahtar APK'da, backend derleme klasöründe ve uygulama logunda da arandı, bulunmadı. İletişim e-postası depoda yok; tasarım gereği yalnızca APK'da.

### Adım 7 karşılaştırması

Uygulama çalıştırılıp `POST /api/calculate/route-cost` ile ölçüldü (benzinli araç, tek yön, 1 kişi).

| Rota | Servis | Mesafe (km) | Süre (dk) | Şehir içi / otoyol (km) | Geçiş ücreti kalemleri | Geçiş toplamı (TL) |
|---|---|---|---|---|---|---|
| Taksim–Kızılay | OSRM | 441,26 | 274 | 49,81 / 391,45 | 15 Temmuz 59,00; Anadolu O. 284,86; KMO Kurnaköy–Akyazı 599,85 | 943,71 |
| | Stadia | 452,52 (+%2,6) | 292 | 64,22 / 388,30 | 15 Temmuz 59,00; Anadolu O. 267,98; KMO Kurnaköy–Akyazı 594,88; **KMO Odayeri–Kurnaköy 173,99** | 1.095,85 |
| Malatya–Adana | OSRM | 388,50 | 261 | 19,10 / 369,40 | Adana–Gaziantep O. 114,47 | 114,47 |
| | Stadia | 397,47 (+%2,3) | 270 | 16,93 / 380,54 | Adana–Gaziantep O. 114,83 | 114,83 |
| Gebze–Bursa | OSRM | 102,63 | 75 | 20,85 / 81,78 | Osmangazi 1.170,00; Gebze–Orhangazi–İzmir O. 256,01 | 1.426,01 |
| | Stadia | 100,75 (−%1,8) | 76 | 20,17 / 80,58 | Osmangazi 1.170,00; Gebze–Orhangazi–İzmir O. 261,14; **Anadolu O. 2,76** | 1.433,90 |

**Kalem farkının nedeni:** iki servis farklı yol seçiyor; yanıt çevirisi hatası bulunmadı. Rota adımları doğrudan incelendi:

- **Taksim–Kızılay:** OSRM, İstanbul içinde O-4'ten 23 km gidip Kuzey Marmara Otoyolu'na 29,33 boylamında giriyor. Stadia aynı otoyola daha batıda (29,12 boylamı) giriyor ve Odayeri–Kurnaköy kesiminin 27,8 km'sini de kullanıyor.
- **Gebze–Bursa:** Stadia, O-5'e geçmeden önce O-4'te 2,50 km gidiyor. OSRM sonucunda 2 km'lik alt sınırı geçen O-4 kullanımı yok.
- İncelenen otoyol adımlarında Stadia'nın çözülen geometri uzunluğu, bildirdiği adım mesafesiyle uyumlu (ör. 135,60 / 135,45 km); yol kodları OSRM ile aynı biçimde (`O-4`, `O-7`).

**Diğer gerçek yanıtlar:** Karadeniz ortasındaki bir nokta Stadia ile `422 ROUTE_NOT_FOUND` verdi. "Kızılay" araması Photon'dan 8 sonuç getirdi, ilki Çankaya, Ankara. Ters arama Kadıköy'ü buldu. Logda anahtar, koordinat ve arama metni yok.

**İstek sayısı (19):** OSRM 4, Stadia 11, Photon 4. Bunların 5'i, Stadia'nın `geojson` değerini reddettiği ilk denemededir.

## Değişen ve oluşan dosyalar

**Yeni (8):** `service/` altında `ExternalServerChain`, `RouteServer`, `OsrmServer`, `StadiaServer`, `OsrmResponse`, `AddressServer`, `NominatimServer`, `PhotonServer`.

**Değişen (21):**

- **Backend (8):** `RoutingService`, `GeocodingService`, `application.properties`, `backend/README.md`, `RoutingServiceTest`, `GeocodingServiceTest`, `AbstractIntegrationTest`, kökte `.env.example`
- **Yayın (1):** `render.yaml`
- **Mobil (12):** `address_search_screen`, `geocoding_providers`, `app_info`, `app_tr.arb`, `app_en.arb`, üretilen üç `app_localizations*.dart`, `pubspec.yaml`, `address_search_screen_test`, `app_info_test`, `auth_flow_test`

Bu rapor sayılara dahil değildir. `docs/` altındaki diğer değişiklikler bu çalışmadan önce vardı, dokunulmadı. Yeni bağımlılık ve migration yok. Commit atılmadı.

## Prompt'tan sapmalar ve sebepleri

1. **`shape_format: polyline6`:** Prompt `geojson` istiyor; Stadia bunu 400 ile reddediyor (yalnızca `polyline6` ve `polyline5`). Kodlanmış çizgi backend'de çözülüyor.
2. **Şehir alanı:** Photon'da `city` ilçedir. Nominatim sonucuyla aynı olsun diye Türkiye'de `state` (il) kullanılıyor.
3. **`auth_flow_test` düzeltildi:** Uzayan "Veri kaynakları" metni "Hesabı sil" satırını test ekranının dışına itti. Test artık satırı önce görünür yapıyor; doğruladığı davranış aynı.
4. **Adım 7 geçici veritabanında yapıldı:** Hesaplama istatistik satırı yazdığı için `yolhesaplayici` kullanılmadı. Kullanıcı onayıyla `yolhesaplayici_p21_test` oluşturuldu, iş bitince silindi.

## Açık sorular ve sorunlar

1. **Karar gerekiyor (K5):** "Kalemler aynı" beklentisi farklı güzergâh seçen iki serviste her rotada sağlanamaz. Yedek devredeyken geçiş ücreti farklı çıkabilir; ölçülen en büyük fark 152 TL (Taksim–Kızılay). Kriter "aynı yol için aynı kalem" olarak gevşetilebilir.
2. **Prompt düzeltmesi:** P21 Bölüm 3.2'deki `shape_format: geojson` değeri `polyline6` olmalı (v2 notu).
3. **Doküman çelişkisi:** `calculation.md` Bölüm 10 hâlâ "S05 arama gecikmesi" testinden söz ediyor; Bölüm 2 ve 8 yeni sınıfları ve yedek servisleri saymıyor. Kök `README.md` de yalnızca OSRM ve Nominatim'i yazıyor. Kural 8 gereği değiştirilmedi.
4. **Photon'un genel sunucusu** için erişilebilirlik garantisi verilmiyor ve yalnızca seyrek kullanım kabul ediliyor; yoğun kullanımda kendi örneği gerekir.
5. **İlk hatada bekleme:** Sunucu başına zaman aşımı 10 sn. İki OSRM sunucusu da zaman aşımına uğrarsa ilk rota isteği Stadia'ya yaklaşık 20 sn sonra ulaşır; sonraki 10 dakikada bekleme olmaz.
6. **Kapsam:** Yedeğe geçiş birim testlerinde ve Adım 7'de denendi; entegrasyon testlerinde yedekler ağa çıkmasın diye kapalıdır.
