# Düzeltilmesi Gerekenler

Proje analizinde (13.11.2026) tespit edilen sorunlar. Öncelik sırasına göre dizilmiştir.

---

## 🔴 Yüksek Öncelik

### 1. Paylaşılan link çözümlemesinde `m.find()` hatası
- **Dosya:** `backend/src/main/java/com/yolhesaplayici/service/GeocodingService.java` → `resolveSharedLink()`
- **Sorun:** Regex eşleşmesi bulunduktan sonra `if (m.find())` ile `find()` ikinci kez çağrılıyor. İkinci çağrı bir *sonraki* eşleşmeyi aradığı için `false` dönüyor.
- **Sonuç:** Google Maps linklerindeki `!3d…!4d…` ve `@lat,lon` formatları hiç çalışmıyor; yalnızca `?q=lat,lon` formatı çalışıyor. Diğer linkler ya `/place/` fallback'ine düşüyor ya da boş sonuç dönüyor.
- **Çözüm önerisi:** Her pattern için `find()`'ı bir kez çağırıp sonucu bir boolean değişkende tutmak.

### 2. Flyway'in veritabanını silme riski
- **Dosya:** `backend/src/main/resources/application.properties`
- **Sorun:** `spring.flyway.clean-on-validation-error=true` ve `spring.flyway.clean-disabled=false` ayarları açık. Bir migration doğrulaması başarısız olursa **tüm veritabanı silinir** (kullanıcı araçları dahil).
- **Çözüm önerisi:** Bu ayarları yalnızca geliştirme profiline (`application-dev.properties`) taşımak; production'da `clean-disabled=true` yapmak.

### 3. Admin endpoint'leri korumasız
- **Dosya:** `backend/src/main/java/com/yolhesaplayici/controller/AdminController.java`
- **Sorun:** `/api/admin/*` (öneri onay/red, yakıt fiyatı güncelleme) hiçbir kimlik doğrulaması olmadan herkese açık.
- **Çözüm önerisi:** En azından bir API key header kontrolü veya Spring Security ile basit bir koruma eklemek.

---

## 🟠 Orta Öncelik

### 4. PHEV menzil aşımı hesabı eksik
- **Dosya:** `backend/src/main/java/com/yolhesaplayici/service/CalculationEngineService.java` → `calculateLegCost()`
- **Sorun:** PHEV elektrik modunda menzil aşıldığında `else` dalı ile `if` dalı aynı hesabı yapıyor; hesaplanan `electricRatio`/`petrolRatio` değerleri kullanılmıyor. Menzil aşan kısım benzin fiyatıyla ayrı fiyatlanmıyor.
- **Çözüm önerisi:** Menzil sonrası kısmı benzin tüketimi ve benzin fiyatı ile ayrı hesaplamak (gerekirse PHEV trim'leri için ayrı benzin tüketim kolonu eklemek).

### 5. `osrm.base-url` ayarı kullanılmıyor
- **Dosya:** `backend/src/main/java/com/yolhesaplayici/service/OsrmService.java`
- **Sorun:** `application.properties`'te `osrm.base-url` tanımlı ama `OsrmService` URL'yi koda sabit yazıyor (`https://router.project-osrm.org/...`).
- **Çözüm önerisi:** `@Value("${osrm.base-url}")` ile ayarı okumak.

### 6. Yakıt türü doğrulaması iki yerde tekrar ediyor
- **Dosyalar:** `FuelTypeValidator.java` ve `CalculationEngineService.validateFuelTypeConstraints()`
- **Sorun:** Aynı kural iki ayrı yerde yazılmış; biri değişirse diğeri eski kalır.
- **Çözüm önerisi:** `CalculationEngineService` içinde de `FuelTypeValidator` kullanmak.

### 7. Kullanıcı araçlarına erişim kontrolü zayıf
- **Dosya:** `UserVehicleController.java`
- **Sorun:** `userId` URL path'inden alınıyor; `X-User-ID` header'ı ile eşleşip eşleşmediği kontrol edilmiyor. UUID'yi bilen herkes başkasının araçlarını görebilir/silebilir.
- **Çözüm önerisi:** Path'teki `userId`'yi header'daki `userId` ile karşılaştırmak veya path'ten tamamen kaldırıp header'dan okumak.

---

## 🟡 Düşük Öncelik / Temizlik

### 8. `backend/target/` git'e eklenmiş
- Derleme çıktıları repoda. `.gitignore`'a `backend/target/` eklenip `git rm -r --cached backend/target` ile repodan çıkarılmalı. (`.idea/` de aynı şekilde ignore edilebilir.)

### 9. Varsayılan DB şifresi kodda
- `application.properties` → `DB_PASSWORD:1234`. Production'da mutlaka ortam değişkeniyle verilmeli.

### 10. Mobil uygulamada backend IP'si sabit
- **Dosya:** `mobile_app/lib/core/network/api_client.dart`
- `http://192.168.1.107:8080` koda gömülü. `--dart-define` ile build sırasında verilebilir hale getirilmeli.

### 11. `en_son_yapilanlar.md` güncel değil
- "Bir Sonraki Aşama" bölümündeki hesaplama motoru, adres arama ve sonuç ekranı zaten yapılmış. Dosya güncellenmeli.

---

# Flutter Kısmı

Flutter arayüz incelemesinde (13.11.2026) tespit edilen görsel ve kullanım eksikleri. Yeni tema/palet önerileri için bkz. `Öneriler.md`.

## 🔴 Yüksek Öncelik

### F1. Tema dosyası kullanılmıyor, renkler ekranlara gömülü
- **Dosyalar:** `lib/core/theme/app_theme.dart` ve tüm `features/**/screens/*.dart`
- **Sorun:** Tema dosyası var ama ekranlar renk/boyut değerlerini doğrudan yazıyor (~70 sabit değer). `Color(0xFF6C63FF)` 6 dosyada tekrar ediyor. Renk değiştirmek için her ekranı tek tek düzenlemek gerekiyor.
- **Çözüm önerisi:** Renk, boşluk, köşe ve yazı token'larını `core/theme/` altında toplamak; ekranlarda yalnızca `Theme.of(context)` / token kullanmak.

### F2. Kart / yüzey renkleri tutarsız
- **Sorun:** Yüzeyler için `0xFF1A1A2E`, `0xFF16162E`, `0xFF252542`, `rgba(26,26,46,0.95)` ve `rgba(26,26,46,0.97)` karışık kullanılıyor. Sonuç ekranındaki kartlar harita ekranındakilerden farklı tonda.

### F3. Seçili araç ana ekranda görünmüyor
- **Dosya:** `lib/features/map/screens/map_screen.dart`
- **Sorun:** Kullanıcı hangi araçla hesap yapacağını görmüyor; "Hesapla"ya basınca uyarı alıyor. Ana araç (`isPrimary`) otomatik seçilmiyor, her açılışta "Araçlarım"a gitmek gerekiyor.
- **Çözüm önerisi:** Uygulama açılışında birincil aracı `selectedUserVehicleProvider`'a atamak; alt panelde seçili aracı chip olarak göstermek.

### F4. Koyu paneller açık harita üzerinde
- **Sorun:** OSM karoları açık renkli, paneller koyu lacivert. Ekran bölük pörçük görünüyor, göz sürekli parlaklık değiştiriyor.
- **Çözüm önerisi:** Ya açık tema (harita ile uyumlu) ya da koyu harita karosu kullanmak. (Bkz. `Öneriler.md`)

### F5. Yakıt fiyatı ekranı ham koordinat gösteriyor
- **Dosya:** `lib/features/fuel/screens/fuel_price_screen.dart`
- **Sorun:** "Kalkış: 39.9334, 32.8597" gibi koordinatlar gösteriliyor; adres olmalı. "Araç" ve "Yakıt" satırları aynı benzin pompası ikonunu kullanıyor. Güncel API fiyatı ekranda hiç gösterilmiyor, kullanıcı neyi değiştirdiğini bilmiyor.

## 🟠 Orta Öncelik

### F6. Renklerin anlamı ekrandan ekrana değişiyor
- Haritada mor = konumum, turkuaz = varış. Sonuç ekranında turkuaz = şehir içi, mor = şehir dışı. Her rengin tek ve sabit bir anlamı olmalı.

### F7. Yazı ölçeği ve font yok
- 10, 12, 13, 14, 15, 16, 18, 24, 42 px boyutları rastgele kullanılmış. `titleMedium` kullanılıyor ama temada tanımlı değil. Font varsayılan Roboto.

### F8. Para ve sayı biçimi Türkçe değil
- **Dosya:** `lib/features/fuel/screens/route_result_screen.dart`
- `₺995.40` yazılıyor; Türkçe biçim `995,40 ₺` ve binlik ayraç nokta olmalı (`intl` paketi, `tr_TR`). "L/kWh" ve "₺ / L (veya kWh)" gibi belirsiz birimler yerine yakıt türüne göre tek birim yazılmalı.

### F9. Rota önizlemesi ve adres bilgisi yok
- Varış seçildiğinde ana haritada rota çizgisi çıkmıyor; rota ilk kez sonuç ekranında görülüyor. Kalkış/varış adresleri alt panelde yazmıyor.

### F10. OpenStreetMap atıf yazısı eksik
- OSM karo kullanım politikası "© OpenStreetMap contributors" atfı istiyor. Harita ekranlarına `RichAttributionWidget` eklenmeli.

### F11. Araç ekleme sihirbazında sorunlar
- **Dosya:** `lib/features/vehicle/screens/vehicle_selection_screen.dart`
- 4 adım var ama adım göstergesi yok. Marka listesinde arama yok.
- Telefonun geri tuşu adım geri almak yerine ekranı kapatıyor (`PopScope` yok).
- Kayıttan sonra `pushReplacement` ile yeni bir "Araçlarım" ekranı açılıyor; yığında iki "Araçlarım" kalıyor, geri basınca eski liste çıkıyor. `Navigator.pop` yeterli.

### F12. Hata mesajları ham / teknik
- "Hata: $e", "Hesaplama başarısız oldu: $e" gibi mesajlar kullanıcıya DioException metni gösteriyor. Yükleniyor/boş durumları yalnızca dönen çember.

### F13. Düşük kontrastlı metinler
- `Colors.white38` ve `white54` etiketler koyu zeminde WCAG AA sınırının altında. Boş garaj ikonu `white12` neredeyse görünmüyor.

## 🟡 Düşük Öncelik

### F14. Köşe ve boşluk değerleri tutarsız
- Köşe yuvarlaklığı: 6/10/12/14/16/20/24. Padding: 12/14/16/18/20/32. Bir sisteme bağlanmalı.

### F15. Sonuç ekranında sabit yükseklik ve eksik süre bilgisi
- Gidiş-dönüş sekmeleri sabit `height: 280`; küçük ekran veya büyük yazı ayarında taşabilir.
- Yolculuk süresi gösterilmiyor (OSRM süreyi veriyor ama `RouteLegCost` içine eklenmiyor).

### F16. Harita işaretçileri sade
- Kalkış ve varış aynı tip ikon; A/B etiketli, gölgeli işaretçilerle ayırt etmek kolaylaşır.

### F17. Küçük dokunma alanları / yazılar
- "Ana Araç" rozeti 10 px yazı; bazı ikonlar 48×48 dokunma alanının altında.

### F18. `withOpacity` deprecated
- Yeni Flutter sürümlerinde `withValues(alpha: ...)` kullanılmalı.
