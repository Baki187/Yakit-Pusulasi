# P22 Raporu
Tarih: 2026-12-28 (APK, prompt v3 değerlendirmesi ve canlı deneme 2026-12-29)

Durum: **Tamamlandı; K1–K7 geçti.** K4, prompt v3 ölçütüyle ve v2'de yapılan ölçümle değerlendirildi; yeni gerçek istek gönderilmedi.

## Adım sonuçları

| Adım | Sonuç (geçti / kaldı / atlandı) | Not |
|---|---|---|
| 1 Backend | geçti | v2 farkı: `ProvinceCenters`, il merkezi koordinatı, kısa adreste bölge yerine il |
| 2 Mobil | geçti | v2 farkı: veri kaynaklarına "İl merkezleri: GeoNames (CC BY 4.0)" (TR ve EN) |
| 3 Backend testleri | geçti | P21'e göre +22 birim test |
| 4 Mobil testler | geçti | +1 test; veri kaynağı testine GeoNames eklendi |
| 5 Gerçek deneme | geçti | İllerde en büyük fark 0,27 km; ilçelerde Akçadağ farkı 8,73 km (raporlandı) |
| 6 Doğrulama | geçti | Aşağıdaki tablo |
| 7 Yayın | geçti | [İNSAN] Render'da yayında |
| 8 Canlı deneme | geçti | [İNSAN] 2026-12-29 |

## Kabul kriterleri

| K | Komut | Beklenen | Gerçekleşen | Sonuç |
|---|---|---|---|---|
| K1 | `mvn test` | Başarısız 0 | 418 test, başarısız 0 (P21: 396; yeni 22). K2 ile aynı anda koşabilmesi için kaynakların geçici kopyasında çalıştı | GEÇTİ |
| K2 | `mvn verify -Pit` | `BUILD SUCCESS` | `BUILD SUCCESS`; 418 birim + 217 entegrasyon testi | GEÇTİ |
| K3 | `flutter analyze`, `flutter test` | `No issues found!`; başarısız 0 | `No issues found!`; 471 test, başarısız 0 (P21: 470) | GEÇTİ |
| K4 | Üç arama, bir ters arama, altı yer karşılaştırması | Alanlar dolu ve doğru; illerde fark en çok 5 km | Alanlar dolu ve doğru. İl merkezine göre Malatya 0,27 km, Konya 0,00 km, Hatay (Antakya) 0,00 km | GEÇTİ |
| K5 | `flutter build apk --release`, `apksigner verify --print-certs` | APK oluşur; imza P21 ile aynı; sürüm 1.0.2 | 61.117.193 bayt; sertifika özeti P21 APK'sıyla aynı; sürüm 1.0.2, kod 4 | GEÇTİ |
| K6 | `git grep -c -F "<anahtar>"` ve uygulama logunda aynı arama | Bulunmaz | Depoda (izlenmeyen dosyalar dahil), `backend/target` içinde ve K4 logunda bulunmadı | GEÇTİ |
| K7 | Canlı deneme (İNSAN) | Adım 8'deki gibi | Telefonda adres arama ve rota hesabı çalıştı; yayından sonra Render logunda `Adres servisi yanıt vermedi` satırı yok | GEÇTİ |

- **K5:** Üç işlemci mimarisinde de canlı adres, iletişim e-postası, GeoNames ve "Powered by Geoapify" metinleri var; `10.0.2.2` ve Geoapify anahtarı yok. `key.properties` okunmadı. E-posta depoda yok, yalnızca APK'da.

### K4: alanlar

Uygulama test veritabanıyla iki kez açıldı: biri Geoapify anahtarıyla, diğeri anahtarsız (Nominatim). İlk sonuçlar:

| İstek | Ad | Kısa adres | İl | Nominatim: il |
|---|---|---|---|---|
| Kızılay Ankara | Kızılay | Devlet Mahallesi, Çankaya, Kızılay, Ankara, Türkiye | Ankara | Ankara |
| Malatya | Malatya | Malatya, Türkiye | Malatya | Malatya |
| İnönü Üniversitesi | İnönü Üniversitesi | İnönü Üniversitesi, Güney Kuşak Yolu, Battalgazi, Malatya, Türkiye | Malatya | Malatya |
| Ters: 38,3552 / 38,3095 | Eczane Burcu | Eczane Burcu, Malatya-Elazığ yolu, 44060 Yeşilyurt, Malatya, Türkiye | Malatya | Malatya |

### K4: Nominatim ile karşılaştırma

İllerde Nominatim'in il merkezi sonucu, ilçelerde ilk sonucu esas alındı (prompt v3, Adım 5).

| Yer | Tür | Geoapify (uygulama) | Nominatim (esas alınan) | Fark (km) | Sonuç |
|---|---|---|---|---|---|
| Malatya | il | 38,3502 / 38,3167 | 38,3487 / 38,3191 (1. sonuç) | 0,27 | geçti |
| Konya | il | 37,8727 / 32,4924 | 37,8727 / 32,4924 (1. sonuç) | 0,00 | geçti |
| Hatay | il | 36,2025 / 36,1603 | 36,2025 / 36,1603 (2. sonuç, Antakya) | 0,00 | geçti |
| Tarsus | ilçe | 36,9165 / 34,8951 | 36,9165 / 34,8951 | 0,00 | — |
| Akçadağ | ilçe | 38,3444 / 37,9711 | 38,2909 / 38,0444 | 8,73 | raporlandı |
| Bodrum | ilçe | 37,0344 / 27,4307 | 37,0344 / 27,4307 | 0,00 | — |

- **Hatay:** Uygulamanın sonucu Antakya'dır. Nominatim'in ilk sonucu ilin kendisidir (36,3451 / 36,0748) ve 17,61 km uzaktadır; v2 ölçütünde bu yüzden sınır aşılmıştı. İkinci sonucu Antakya'dır ve uygulamanınkiyle aynı koordinattadır.
- **Akçadağ:** Nominatim'in ilk sonucu Karapınar Mahallesi'nde, Malatya–Kahramanmaraş yolu üzerinde bir nokta. İkinci sonucu uygulamanınkiyle aynı. İstendiği gibi düzeltme yapılmadı.
- **Hangi kural çalıştı:** Bu denemede il merkezi dosyası Malatya'da devreye girdi. Konya ve Hatay'da koordinat Geoapify'ın kendi şehir sonucudur; dosyadaki değerler değildir.

**Gerçek istek sayısı (28, sınır 40):** v1'de 10 (Geoapify 6, Nominatim 4), v2'de 18 (Geoapify 9, Nominatim 9).

## Değişen ve oluşan dosyalar

**Yeni (4), hepsi backend:** `GeoapifyServer.java`, `ProvinceCenters.java`, `ProvinceCentersTest.java`, `resources/data/il_merkezleri.csv` (ekteki dosyayla bayt bayt aynı)

**Değişen (18):**

- **Backend (5):** `GeocodingService`, `application.properties`, `backend/README.md`, `GeocodingServiceTest`, `AbstractIntegrationTest`
- **Kök (2):** `render.yaml`, `.env.example`
- **Mobil (11):** `address_search_screen`, `about_section`, `app_info`, `app_tr.arb`, `app_en.arb`, üretilen üç `app_localizations*.dart`, `pubspec.yaml`, `address_search_screen_test`, `app_info_test`

Bu rapor sayılara dahil değildir. Kök `README.md` ile `docs/` altındaki diğer değişiklikler bu çalışmaya ait değildir. Yeni bağımlılık ve migration yok. Commit atılmadı.

## Prompt'tan sapmalar ve sebepleri

1. **İl sonucu adıyla da eşlenir:** `result_type` = `county` tek başına yeterli sayılmadı; sonucun adı da il listesinde olmalı. Böylece bu türde bir ilçe gelirse il merkezine taşınmaz.
2. **`AbstractIntegrationTest` değişti:** Entegrasyon testleri geliştiricinin ortamındaki anahtarla gerçek ağa çıkmasın diye Geoapify orada kapatıldı.

## Açık sorular ve sorunlar

1. **İl merkezi yalnızca Geoapify sonucunda düzeltilir:** Yedek Nominatim, Hatay'da olduğu gibi ilk sırada ilin kendisini verebilir. Prompt yalnızca Geoapify'ı kapsıyor, `calculation.md` kural 10 ise servis ayırmıyor; dar yorum uygulandı.
2. **Kaynak gösterimi yedekte de görünür:** Yanıtı veren sunucu istemciye bildirilmediği için "Powered by Geoapify", sonuç Nominatim veya Photon'dan geldiğinde de çıkar.
