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
