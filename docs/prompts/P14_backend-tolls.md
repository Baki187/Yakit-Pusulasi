# P14 — Backend Geçiş Ücretleri (V13)

| Alan | Değer |
|---|---|
| ID | P14 |
| Modül | Geçiş ücretleri (backend) |
| Bağımlılık | P12 |
| Girdi dokümanları | docs/modules/toll.md, docs/modules/calculation.md (Bölüm 5, 6), docs/03-technical-architecture.md (Bölüm 2.4), docs/04-database-design.md (Bölüm 4.6), docs/06-authentication-authorization.md (Bölüm 3), docs/07-coding-standards.md |
| Hedef | Rotanın geçtiği ücretli köprü, tünel ve otoyollar bulunur ve hesaplamaya eklenir; otoyol ücreti kullanılan mesafeyle orantılıdır; tarifeler V13 ile yüklenir ve yönetici uçlarından güncellenir |

## 1. Amaç ve kapsam

Bu prompt geçiş ücretleri modülünün backend tarafını `docs/modules/toll.md` ile birebir kurar:

1. `toll_points` ve `toll_roads` tabloları ve başlangıç tarifeleri (V13).
2. `TollCalculator`: rota geometrisinden köprü ve tünel, adım yol kodlarından otoyol tespiti.
3. Hesaplama yanıtının geçiş ücretlerini içermesi (`tolls`, `tollCostTl`, `tollsIncluded`, `tollsPartial`, toplam, kişi başı, aylık maliyet, istatistik).
4. Tarife okuma ve yönetim uçları.

**Bu prompt'ta yoktur:** mobil ekranlar (P15), otomobil dışı araç sınıfları, saate bağlı tarife.

Bu prompt hedef durumu tarif eder. Hedefin bir parçası zaten varsa yeniden yazma; kabul kriterini çalıştır,
uyuyorsa "zaten sağlanıyordu" yaz, uymuyorsa yalnızca farkı düzelt. `V1`–`V12` migration dosyalarına dokunulmaz.

## 2. Girdi dokümanları

1. `docs/modules/toll.md` (tüm bölümler)
2. `docs/modules/calculation.md` Bölüm 5 ve 6
3. `docs/03-technical-architecture.md` Bölüm 2.4
4. `docs/04-database-design.md` Bölüm 4.6
5. `docs/06-authentication-authorization.md` Bölüm 3
6. `docs/07-coding-standards.md` ve `docs/prompts/README.md`
7. Kod: `RoutingService`, `RoutingResult`, `CalculationEngineService`, `TollItemDto`, `RouteCostResponseDto`, `SavedRouteService`

## 3. Kısıtlar

### 3.1 Sabit sürümler ve ayarlar

| Öğe | Değer |
|---|---|
| Yeni bağımlılık | Yok |
| Migration | `V13__tolls.sql` (ilk satır `-- V13: Geçiş ücretleri`) |
| En kısa otoyol kullanımı | 2 km |
| Tarife önbelleği | Caffeine, 10 dakika |
| Ölçüm istekleri | Yalnızca Adım 1'de, `osrm.base-url` adresine en çok 40 istek, saniyede en çok 1, `User-Agent: YakitPusulasi/1.0` |
| Uzunluk ölçümü | `length_km` 1 ondalık |

### 3.2 Kararlar

| Konu | Karar |
|---|---|
| Başlangıç verisi | Ad, ücret, tarife tarihi ve yarıçap `toll.md` Bölüm 3'ten birebir. Konum, yol kodu, sınır ve uzunluk Adım 1'deki ölçümle doğrulanır |
| Ölçümle düzeltme | Köprü veya tünel noktası rotaya 100 m'den uzaksa nokta, rotanın su üstündeki orta noktasına taşınır. Yol kodu veya sınır gerçek veriyle uyuşmuyorsa ölçülen değer kullanılır. Ücretler ölçümle değiştirilmez |
| Uzunluk denetimi | Bilinen uzunluklar: Mahmutbey–Edirne 211,9; Çamlıca–Akıncı 380,7; Niğde–Adana 168,5; Adana–Gaziantep 157; Gaziantep–Şanlıurfa 120; İzmir–Aydın 99,6; İzmir–Çeşme 56,3 km. Ölçüm bunlardan %15'ten fazla saparsa eşleme incelenir; giderilemeyen fark raporda yazılır |
| Doğrulanamayan otoyol | OSRM'de yol kodu ve adla eşleşmeyen hat pasif (`active = false`) yüklenir ve raporda belirtilir |
| Migration bağımsızlığı | V13 yalnızca sabit değer içerir; uygulama veya migration çalışırken ölçüm yapılmaz |
| Rota verisi | `RoutingResult.Step`'e `name`, `ref` ve `geometry` eklenir; tespit sadeleştirilmemiş geometriyle yapılır, istemciye giden geometri 500 nokta sınırını korur |
| `TollItemDto` | Bacak başına ayrı kalem; `direction` alanı bacağı gösterir. Eski istemciler yeni alanları yok sayabilir |

### 3.3 YAPMA listesi

1. Birim ve entegrasyon testlerinde gerçek dış servise istek atma.
2. Rota geometrisini veya koordinatlarını loglama, veritabanına yazma. Adım 1'in ham yanıtlarını repoya koyma.
3. Yol kodunu "içerir" araması ile eşleştirme (`O-4`, `O-41` ile karışır); parçalara ayırıp tam eşitlik kullan.
4. Bulunamayan ücreti tahmin ederek ekleme veya `toll.md`'deki ücretleri değiştirme.
5. `Map<String, Object>` ile istek, yanıt veya dış servis ayrıştırması.
6. `V1`–`V12` dosyalarını değiştirme; mobil koda dokunma; P04–P12 kabul davranışını bozma.

## 4. Adımlar

1. **[AJAN] Eşleme ölçümü**: repo dışındaki geçici bir klasörde, OSRM'e `steps=true&overview=full&geometries=geojson` ile istek atan geçici bir betik yaz. `toll.md` Bölüm 3.1'deki altı geçiş için karşı kıyılar arasında, Bölüm 3.2'deki on beş otoyol için otoyolun iki ucu arasında birer rota al (otoyolun adındaki uçlar; `O-5` Gebze – İzmir, `O-6` Malkara – Lapseki). Her otoyolda adımların `ref` ve `name` değerlerini, Bölüm 5 kural 3 ile ölçülen km'yi; her geçişte noktaya en kısa uzaklığı ve kıyıdan giden bir yolun yarıçapa girip girmediğini tabloya yaz. Bölüm 3.2 kurallarına göre kesin seed değerlerini belirle. Betiği ve ham yanıtları iş bitince sil.

2. **[AJAN] V13 migration**: iki tablo (`docs/04-database-design.md` Bölüm 4.6, kısıt adları `toll.md` Bölüm 3) ve Adım 1'in değerleriyle başlangıç kayıtları. `TollPoint`, `TollRoad` entity ve repository'leri.

3. **[AJAN] Rota verisi**: `RoutingService` ve `RoutingResult.Step` genişletmesi (Bölüm 3.2). Mevcut şehir içi / otoyol ayrımı aynı sonucu verir.

4. **[AJAN] Tespit**: `GeoMath` (iki nokta uzaklığı, noktanın doğru parçasına uzaklığı), `TollTariffCache`, `TollCalculator` (`toll.md` Bölüm 5 kural 1–8). `CalculationEngineService` içindeki haversine hesabı `GeoMath`'e taşınır.

5. **[AJAN] Hesaplamaya bağlama**: `CalculationEngineService` her bacak için `TollCalculator`'ı çağırır; `tolls`, `tollCostTl`, `tollsIncluded = true`, `tollsPartial`, `totalCostTl`, `perPersonTl` ve istatistik kaydı güncellenir. Kayıtlı rotanın aylık maliyeti yeni toplamı kullanır.

6. **[AJAN] Uçlar**: DTO'lar, `TollMapper`, `TollController`, `TollAdminService` (`toll.md` Bölüm 5 kural 9), `AdminTollController`; `TollNameExistsException` → `409 TOLL_NAME_EXISTS` (`GlobalExceptionHandler` ve testi). `GET /api/tolls` misafire açılır.

7. **[AJAN] Birim testleri**: `toll.md` Bölüm 10 birim listesi (`TollCalculatorTest`, `GeoMathTest`); `CalculationEngineServiceTest`'e geçişli rota.

8. **[AJAN] Entegrasyon testleri**: `it/TollIT` (G1–G8). `tollsIncluded = false` bekleyen mevcut testler yeni kurala uyarlanır.

9. **[AJAN] Doküman**: `docs/05-ui-ux-guidelines.md` Bölüm 6 tablosuna `TOLL_NAME_EXISTS` satırı.

10. **[AJAN] Doğrulama**: Bölüm 5'teki komutları sırayla çalıştır, gerçek çıktıyı rapora işle. DB parolasını kullanıcıdan iste; hiçbir dosyaya, loga veya rapora yazma. Geçici değerler yalnızca komut oturumunda. Gerçek veritabanında veri silinmez.

## 5. Kabul kriterleri

| K | Bağlı adım | Komut (`backend/` içinde) | Beklenen |
|---|---|---|---|
| K1 | 2–6 | `mvn -q -DskipTests package` | Hatasız |
| K2 | 7 | Ortam değişkeni yokken `mvn test` | Başarısız 0; yeni test sayısı raporda |
| K3 | 8 | `TEST_*` değişkenleriyle `mvn verify -Pit` | `BUILD SUCCESS`; G1–G8 eşleme tablosu raporda |
| K4 | 2 | Gerçek veritabanına karşı uygulamayı başlat | `Successfully validated 13 migrations`; `toll_points` 6, `toll_roads` 15 satır; `users` ve `saved_routes` sayıları önce ve sonra aynı |
| K5 | 1, 5 | Çalışan uygulamada tokensız dört hesaplama: Kadıköy → Beşiktaş (15 Temmuz Köprüsü üzerinden), Gebze → Bursa, Çamlıca → Akıncı (`O-4` üzerinde iki durakla), Üsküdar → Beykoz (sahil) | Sırasıyla: tek köprü 59 ₺; Osmangazi 1170 ₺ ve `O-5` kısmi ücret; `O-4` ücreti 432 ₺'ye ±%3; hiç geçiş yok. Farklı rota gelirse rota ve sonuç raporda açıklanır |
| K6 | 6 | `GET /api/tolls` tokensız; `GET /api/admin/tolls` tokensız | 200; 401 |
| K7 | 3.3 | `git status --short` ve `grep -rn "Map<String" src/main/java --include=*Toll*.java` | Geçici betik ve ham yanıt yok, `mobile_app/` altında bu prompt'tan değişiklik yok; grep eşleşmesi yok |
| K8 | 10 | DB parolası ve geçici değerlerin repoda araması (`git grep -c -F "<değer>"`, değer basılmadan) | Hiçbiri bulunmaz |

K3–K6 için veritabanı, parola veya ağ yoksa "çalıştırılmadı" yaz.

## 6. Bitiş raporu

`docs/prompts/README.md` Bölüm 4 şablonuyla `docs/prompts/raporlar/P14_rapor.md`. Ek: Adım 1'in ölçüm tablosu (ad, bulunan yol kodu, ölçülen km, noktaya uzaklık, `toll.md`'den farklı kullanılan değerler); V13'e yazılan kesin değerler; pasif yüklenen hatlar; test sayıları; G1–G8 eşleme tablosu; K5'in dört sonucunun dökümü.

## Sürüm notları

- v1 (2026-12-22): ilk yazım.
- v2 (2026-12-22): `toll.md` Bölüm 3.2 ölçülen yol kodu, sınır ve uzunluklarla güncellendi; K5'te Çamlıca → Akıncı rotası `O-4` üzerinde iki durakla denenir (duraksız istekte rota Kuzey Marmara Otoyolu'nu seçer). Üretilen kod ve V13 bu değerleri içerir.
