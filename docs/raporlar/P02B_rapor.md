# P02B Raporu
Tarih: 2026-12-31
Prompt sürümü: v1

Durum: **TAMAMLANDI** — K1–K6 geçti.

Bu prompt boş bir klasörde çalıştırılmadı; **mevcut proje üzerinde doğrulandı**. Hedefi projede zaten vardı (V1–V15 ve
sonraki modüller kurulu). README sabit kural 7'ye göre kod yeniden yazılmadı, kabul kriterleri çalıştırıldı. Tek fark
eksik olan `VehicleServiceTest` idi; kullanıcının isteğiyle eklendi.

## Adım sonuçları

| Adım | Sonuç (geçti / kaldı / atlandı) | Not |
|---|---|---|
| 1 V1 | geçti | Zaten sağlanıyordu; dokunulmadı. |
| 2 V2 | geçti | Zaten sağlanıyordu; dokunulmadı. |
| 3 V3 | geçti | Zaten sağlanıyordu; dokunulmadı. |
| 4 V4 | geçti | Zaten sağlanıyordu; dokunulmadı. |
| 5 V5 | geçti | Zaten sağlanıyordu; ek dosyayla aynı (K3). |
| 6 V6 | geçti | Zaten sağlanıyordu; `Golf GTE (PHEV)` değeri veritabanında `17.00`. |
| 7 Entity ve repository'ler | geçti | Zaten sağlanıyordu; `ddl-auto=validate` ile uygulama açıldı (K4). |
| 8 Servisler | geçti | Zaten sağlanıyordu. |
| 9 DTO, mapper ve uçlar | geçti | Zaten sağlanıyordu; üç uç K6'da denendi. |
| 10 Birim testleri | geçti | `FuelTypeValidatorTest` ve `FuelPriceServiceTest` vardı. `VehicleServiceTest` yoktu, eklendi (7 test). |
| 11 Doğrulama | geçti | Aşağıdaki tablo. |

## Kabul kriterleri

| K | Komut | Beklenen | Gerçekleşen | Sonuç |
|---|---|---|---|---|
| K1 | `mvn -q -DskipTests package` | Hatasız | Çıkış kodu 0, çıktı yok | GEÇTİ |
| K2 | `mvn test` (`DB_*` ve `JWT_SECRET` tanımsız) | Başarısız 0 | `Tests run: 425, Failures: 0, Errors: 0, Skipped: 0`, `BUILD SUCCESS` | GEÇTİ |
| K3 | `git diff --no-index docs/prompts/ekler/V5__seed_vehicles.sql backend/.../V5__seed_vehicles.sql` | Çıktı boş | Fark yok, çıkış kodu 0 (yalnızca Git'in LF/CRLF uyarısı) | GEÇTİ |
| K4 | Boş `yp_bos_test` veritabanına karşı `java -jar` | `Successfully applied 6 migrations` veya fazlası; `Started BackendApplication` | Başlangıçta 0 tablo; `Successfully applied 15 migrations to schema "public", now at version v15`; `Started BackendApplication in 8.455 seconds` | GEÇTİ |
| K5 | `psql` ile satır sayıları | 12, 21, 44, 4 | `brands` 12, `models` 21, `trims` 44, `fuel_prices` 4 | GEÇTİ |
| K6 | `GET /api/vehicles/brands` | 200, 12 marka | 200, 12 öğe | GEÇTİ |
| K6 | `GET /api/vehicles/brands/999999/models` | 404 `RESOURCE_NOT_FOUND` | 404, `{"error":"RESOURCE_NOT_FOUND","message":"Marka bulunamadı: 999999",...}` | GEÇTİ |
| K6 | `GET /api/fuel/prices` | 200, 4 öğe | 200, 4 öğe; sıra `petrol`, `diesel`, `lpg`, `electric` | GEÇTİ |

**Test sayısı:** 425. Ekleme öncesinde 418'di; fark `VehicleServiceTest`'in 7 testidir. Bu adımın sınıfları:
`VehicleServiceTest` 7, `FuelPriceServiceTest` 6, `FuelTypeValidatorTest` 6.

**`VehicleServiceTest` kapsamı:** marka ve modellerin ada, donanımların yıla azalan ve ada göre sırası; kimlikle donanım
okuma; olmayan marka, model ve donanımda `ResourceNotFoundException`. Mevcut davranışla uyuşmazlık çıkmadı. Geçici bir
kopyada servis bilerek bozuldu (sırasız marka sorgusu, kaldırılan marka ve model varlık kontrolü); ilgili 3 test kaldı.

**Veritabanı:** K4–K6, yerel PostgreSQL 14.19'da yeni oluşturulan `yp_bos_test` ile yapıldı. İş bitince yalnızca bu
veritabanı silindi; veritabanı listesi öncekiyle aynı. Gerçek `yolhesaplayici` veritabanında yalnızca P01 K5'in
`SELECT current_database();` sorgusu çalıştırıldı. Parolayı kullanıcı gizli girişle verdi; hiçbir dosyaya, loga veya
rapora yazılmadı.

## Zaten sağlanan parçalar

- `V1`–`V6` migration'ları ve başlangıç verisi
- Entity'ler: `Brand`, `CarModel`, `Trim`, `UserVehicle`, `FuelPrice`, `VehicleSuggestion` ve repository'leri
- `VehicleService`, `FuelPriceService`, `FuelTypeValidator`, `VehicleLimitExceededException`
- Dört DTO, `VehicleMapper`, `FuelPriceMapper`, `VehicleController`, `FuelController`
- MapStruct 1.5.5.Final ve `lombok-mapstruct-binding` 0.2.0
- `FuelTypeValidatorTest`, `FuelPriceServiceTest`

## Değişen ve oluşan dosyalar

- Yeni: `backend/src/test/java/com/yolhesaplayici/service/VehicleServiceTest.java`
- Yeni: `docs/raporlar/P02B_rapor.md` (bu dosya)
- Değişen: `docs/raporlar/P01_rapor.md` (K5 sonucu, durum ve bunlara bağlı notlar)

Uygulama kodu, migration'lar, prompt'lar ve girdi dokümanları değiştirilmedi. Commit atılmadı.

## Prompt'tan sapmalar ve sebepleri

1. **6 yerine 15 migration uygulandı.** Sonraki prompt'ların migration'ları da projede; K4 bunu kabul ediyor. Bu yüzden
   V1–V6'nın tek başına, V7 öncesi durumda çalıştığı ayrıca denenmedi.
2. **Kod prompt'un tarif ettiğinden geniş.** Sonraki prompt'lardan gelen sütunlar, arama ve öneri uçları ve
   `CATALOG_READ` yetki kontrolü var. K6 istekleri girişsiz (misafir) yapıldı.
3. **K4'ün jar'ı geçici bir kopyada derlendi.** Kopyanın `src` klasörü projeyle aynıydı (`diff -r` boş). Port 18080 kullanıldı.

## Açık sorular ve sorunlar

1. **Sıralama birim testiyle uçtan uca kanıtlanmaz.** Sıralamayı veritabanı yapar; Mockito testi servisin sıralı sorguyu
   kullandığını ve sırayı bozmadığını doğrular. K6'da da marka sırası değil, yalnızca sayısı kontrol edildi.
2. **`/models/{modelId}/trims`, `/trims/{trimId}` ve `/api/fuel/prices/{type}` uçları** K6'da olmadığı için canlı denenmedi.
