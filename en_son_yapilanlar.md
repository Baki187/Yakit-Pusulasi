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
