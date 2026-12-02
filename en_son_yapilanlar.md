# En Son Yapılanlar

## 02.12.2026

### Planlama
- **`yeni_gereksinimler.md` oluşturuldu:** Projeye eklenebilecek aday özellikler (sohbet grupları, köprü/otoyol ücretleri, yakıt defteri vb.) listelendi. Tutulacaklar bu dosyada seçildi.
- **Kritik eksik analizi yapıldı:** Dökümanlardaki ve kodda yeni bulunan sorunlar arasından en kritik 3 tanesi seçildi ve düzeltildi (aşağıda).

### 1. Yakıt fiyatları eski kalıyordu → takip ediliyor ve kullanıcı uyarılıyor
- **Sorun:** Veritabanındaki fiyatlar 06.07.2026'dan beri güncellenmemişti. `COLLECTAPI_KEY` tanımlı olmadığı için otomatik güncelleme hiç çalışmıyordu, elektrik fiyatı zaten hiç güncellenmiyordu. Kullanıcı fiyatın eski olduğunu göremiyordu.
- **Yapılan:**
  - `FuelPriceService`: Fiyat 7 günden eskiyse "güncel değil" sayılıyor (`fuel.price.max-age-days`, varsayılan 7). Uygulama açılışında fiyat senkronu hemen deneniyor ve eski fiyatlar log'a uyarı olarak yazılıyor.
  - `GET /api/fuel/prices` artık her fiyat için `stale` alanını dönüyor (`FuelPriceMapper` elle yazılan bir sınıfa çevrildi).
  - Hesap sonucu (`RouteCostResponse`) artık `fuelPriceUpdatedAt` ve `fuelPriceStale` alanlarını da içeriyor.
  - Flutter yakıt fiyatı ekranı: Sistemdeki fiyat ve son güncelleme tarihi gösteriliyor. Fiyat eskiyse turuncu uyarı çıkıyor ve kullanıcıya özel fiyat girmesi öneriliyor.
  - Flutter sonuç ekranı: Fiyat kaynağı "Sistem (06.07.2026)" şeklinde tarihiyle yazılıyor. Fiyat eskiyse uyarı satırı gösteriliyor.
- **Not:** Fiyatların gerçekten güncel olması için ya `COLLECTAPI_KEY` tanımlanmalı ya da fiyatlar admin API ile elle güncellenmeli. Elektrik fiyatı yalnızca admin API ile güncellenebiliyor.

### 2. Flyway veritabanını silebiliyordu → kapatıldı
- **Sorun:** `clean-on-validation-error=true` ayarı yüzünden migration doğrulaması başarısız olursa bütün veritabanı (kullanıcı araçları dahil) siliniyordu.
- **Yapılan:** `application.properties` içinde `clean-on-validation-error` kaldırıldı, `clean-disabled=true` yapıldı. Artık doğrulama hatasında uygulama durur, veri silinmez. Veritabanını sıfırlamak gerekirse `backend/reset_db.sql` elle çalıştırılır.

### 3. Endpoint'ler korumasızdı → admin anahtarı ve kullanıcı kontrolü eklendi
- **Sorun:** `/api/admin/*` herkese açıktı (herkes yakıt fiyatını değiştirebiliyordu). `/api/users/{userId}/vehicles` için de UUID'yi bilen herkes başkasının araçlarını görebiliyor, değiştirebiliyor ve silebiliyordu.
- **Yapılan:**
  - Yeni `AdminKeyFilter`: `/api/admin/*` istekleri `X-Admin-Key` header'ında `ADMIN_API_KEY` ortam değişkenindeki anahtarı göndermek zorunda. Anahtar yanlışsa **401** dönüyor. Anahtar tanımlı değilse admin API tamamen kapalı ve **503** dönüyor.
  - `UserIdFilter` güncellendi: `/api/users/{userId}/...` isteklerinde `X-User-ID` header'ı zorunlu ve path'teki `userId` ile aynı olmalı. Header yoksa **401**, farklıysa **403** dönüyor.
  - Ortak JSON hata çıktısı için `FilterErrors` yardımcı sınıfı eklendi.
- **Test edildi:** Anahtarsız / yanlış anahtar → 401, doğru anahtar → 200. Başka kullanıcının araçlarına GET ve DELETE → 403, kendi araçları → 200. Hesaplama, sistem fiyatı ve özel fiyatla doğru alanları dönüyor.

### 4. PHEV elektrik modunda maliyet 7-8 kat düşük çıkıyordu → elektrik ve benzin ayrı hesaplanıyor
- **Sorun:** PHEV'lerin tek tüketim değeri benzin tüketimiydi (L/100km) ama elektrik modunda kWh gibi kullanılıyordu. Menzil aşılınca da yolun tamamı elektrik fiyatıyla hesaplanıyordu. Golf GTE ile Ankara → İstanbul elektrik modunda yaklaşık 134 ₺ çıkıyordu.
- **Yapılan:**
  - `V6__phev_electric_consumption.sql`: `trims` tablosuna `consumption_electric_kwh_100km` kolonu eklendi, Golf GTE için 17 kWh/100km girildi (yaklaşık gerçek kullanım değeri).
  - `CalculationEngineService`: PHEV elektrik modunda menzile kadar olan kısım kWh × elektrik fiyatıyla, kalan kısım L × benzin fiyatıyla hesaplanıyor. Gidiş-dönüşte varışta şarj edilmediği varsayılıyor (dönüşte kalan menzil kullanılıyor). Elektrik tüketim verisi olmayan PHEV için anlaşılır bir hata (422) dönüyor.
  - Hesap sonucuna `electricKwh`, `petrolL` ve `petrolPriceUsed` alanları eklendi.
  - Flutter sonuç ekranı PHEV için "10,2 kWh + 21,4 L" ve "Elektrik ₺/kWh · Benzin ₺/L" şeklinde gösteriyor.
- **Sonuç:** Aynı yolculuk artık yaklaşık 954 ₺ çıkıyor (60 km elektrik + 381 km benzin).

### 5. Adres aramasında hatalı sonuçlar kalıcı olarak önbelleğe alınıyordu → düzeltildi
- **Sorun:** Nominatim bir kez hata verirse boş sonuç önbelleğe yazılıyor ve o arama sunucu yeniden başlatılana kadar hep boş dönüyordu. Önbelleğin boyut ve süre sınırı yoktu, bellek sürekli büyüyordu.
- **Yapılan:**
  - `GeocodingService`: `@Cacheable` içine `unless` koşulu eklendi; boş sonuçlar önbelleğe alınmıyor.
  - Caffeine önbelleği eklendi (`pom.xml`): en fazla 5000 kayıt, 24 saat sonra siliniyor (`application.properties` → `spring.cache.*`).
- **Not:** Nominatim'in saniyede 1 istek kuralı yüzünden yoğun kullanımda aramalar sırayla bekliyor. Bu ancak kendi sunucumuz veya ücretli bir servisle tamamen çözülür.

### 6. Google Maps linkleri çoğu zaman çözülemiyordu → düzeltildi
- **Sorun:** `find()` iki kez çağrıldığı için `!3d…!4d…` ve `@lat,lon` biçimindeki linkler hiç eşleşmiyordu. Ayrıca linkte "goo.gl" geçmesi yettiği için sunucu herhangi bir adrese istek atabiliyordu.
- **Yapılan:**
  - Koordinat çıkarma `extractCoordinates()` metoduna taşındı; her desen için `find()` bir kez çağrılıyor, enlem/boylam aralığı kontrol ediliyor. `/place/` adı URL-decode ediliyor.
  - `isGoogleShortLink()`: Sunucu yalnızca adresi tam olarak `goo.gl` veya `maps.app.goo.gl` olan linklere istek atıyor.

### Testler
- Backend'e ilk gerçek testler eklendi: `CalculationEngineServiceTest` (benzinli araç, PHEV menzil içi / menzil aşımı / gidiş-dönüş / veri eksik) ve `GeocodingLinkParsingTest` (link biçimleri ve kısa link adres kontrolü). 13 testin hepsi geçiyor.
- `pom.xml`: Mockito'nun Java 25 ile çalışması için surefire'a `-Dnet.bytebuddy.experimental=true` eklendi.
