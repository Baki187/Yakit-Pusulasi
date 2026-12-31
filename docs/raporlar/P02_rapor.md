# P02 Raporu
Tarih: 2026-12-21
Prompt sürümü: v2

Durum: **TAMAMLANDI** — K1–K10 geçti.

## Adım sonuçları

| Adım | Sonuç (geçti / kaldı / atlandı) | Not |
|---|---|---|
| 1 pom.xml | geçti | Zaten sağlanıyordu; dokunulmadı. |
| 2 Paketler, `BackendApplication` | geçti | Zaten sağlanıyordu; dokunulmadı. |
| 3 application.properties | geçti | Zaten sağlanıyordu; dokunulmadı. Mevcut modüllerin ek anahtarları (önbellek, OSRM, CollectAPI, admin) korundu. |
| 4 `RequiredEnvironmentCheck` | geçti | Zaten sağlanıyordu. |
| 5 `CorsConfig` | geçti | `X-User-ID` exposed header satırı kaldırıldı (v1 çalıştırması). |
| 6 `ResourceNotFoundException` | geçti | Zaten sağlanıyordu. |
| 7 `ApiErrorDto` | geçti | v2: `fields`, `NON_NULL` ve üç alanlı yapıcı eklendi. |
| 8 `GlobalExceptionHandler` | geçti | v2 tablosunun tüm satırları uygulandı. 5xx `ResponseStatusException` kendi durum kodunu korur, gerekçesi yanıta konmaz. |
| 9 Health | geçti | `HealthService`, `HealthController`; gerçek veritabanıyla doğrulandı (K5). |
| 10 Testler | geçti | 3 test sınıfı, 16 yeni test. |
| 11 Destek dosyaları | geçti | `.env.example`: `DB_USERNAME=postgres`. `README.md`: JDK 17, PostgreSQL 14, veritabanı oluşturma bölümü. `reset_db.sql`: uyarı ve şema silme. `.gitignore` zaten uygundu (`backend/target/`, `.env`). |
| 12 Doğrulama | geçti | Aşağıdaki tablo. |

## Kabul kriterleri

| K | Komut | Beklenen | Gerçekleşen | Sonuç |
|---|---|---|---|---|
| K1 | `mvn -q -DskipTests package` | Hatasız, jar oluşur | Hatasız, `target/backend-1.0-SNAPSHOT.jar` oluştu | GEÇTİ |
| K2 | `mvn test` (`DB_*` tanımsız) | Başarısız 0 | `Tests run: 29, Failures: 0, Errors: 0, Skipped: 0`, `BUILD SUCCESS` | GEÇTİ |
| K3 | `java -jar ...` (`DB_*` tanımsız) | Başlamaz, üç ad mesajda | Çıkış kodu 1, `IllegalStateException: ... DB_URL, DB_USERNAME, DB_PASSWORD. ...` | GEÇTİ |
| K4 | Aynı komut, değişkenler tanımlı | `Started BackendApplication`, `Successfully validated` | `Successfully validated 6 migrations`, `Started BackendApplication in 9.771 seconds` | GEÇTİ |
| K5 | `GET /api/health` | `200`, `{"status":"UP"}` | `200`, `{"status":"UP"}` | GEÇTİ |
| K6 | `GET /api/olmayan-yol` | `404`, `RESOURCE_NOT_FOUND` | `404`, `{"error":"RESOURCE_NOT_FOUND","message":"Kaynak bulunamadı","timestamp":"..."}` | GEÇTİ |
| K7 | `grep -rn "password" .../application.properties` | Yalnızca `${DB_PASSWORD}` | Tek satır: `spring.datasource.password=${DB_PASSWORD}` | GEÇTİ |
| K8 | `grep -n "spring-boot-starter-security\|jjwt" pom.xml` | Eşleşme yok | Eşleşme yok | GEÇTİ |
| K9 | `mvn test` içinde `GlobalExceptionHandlerTest` | Hepsi geçer | `Tests run: 12, Failures: 0`; 405, 415, eksik/hatalı parametre, `ResponseStatusException` 404/422/503 ve `fields` dahil | GEÇTİ |
| K10 | `grep -c "DROP SCHEMA public CASCADE" reset_db.sql`; `grep "DB_USERNAME" .env.example` | `1`; `DB_USERNAME=postgres` | `1`; `DB_USERNAME=postgres` | GEÇTİ |

`mvn test` toplamı 29: 16 yeni (`RequiredEnvironmentCheckTest` 2, `HealthControllerTest` 2, `GlobalExceptionHandlerTest` 12), 13 mevcut.

Ek denemeler (çalışan uygulamada): `POST /api/health` → 405 `METHOD_NOT_ALLOWED`; parametresiz `GET /api/geocode/search` → 400; boş gövdeli `POST /api/calculate/route-cost` → 400 ve dolu `fields`.

`reset_db.sql` çalıştırılmadı (tüm veriyi siler); yalnızca içeriği kontrol edildi.

## Değişen ve oluşan dosyalar

İki çalıştırmanın (v1 + v2) toplamı: 6 yeni kaynak/test dosyası (ve bu rapor), 5 değişen dosya.

- Yeni (`backend/src/`): `main/.../dto/ApiErrorDto.java`, `main/.../service/HealthService.java`, `main/.../controller/HealthController.java`, `test/.../config/RequiredEnvironmentCheckTest.java`, `test/.../controller/HealthControllerTest.java`, `test/.../exception/GlobalExceptionHandlerTest.java`
- Değişen: `backend/src/main/.../config/CorsConfig.java`, `backend/src/main/.../exception/GlobalExceptionHandler.java`, `backend/README.md`, `backend/reset_db.sql`, `.env.example`

Commit atılmadı.

## Prompt'tan sapmalar ve sebepleri

1. **Projede bu prompt'ta geçmeyen parçalar var** (entity, migration, filtreler vb.). Önceki geliştirmeden geliyorlar; dokunulmadı.
2. **İstenenden fazla test:** 415, hatalı parametre tipi ve 5xx `ResponseStatusException` satırları da test edildi.

## Açık sorular ve sorunlar

1. **`CalculateController` iki hatayı hâlâ düz metin döndürüyor** (`RouteNotFoundException` 422, `OsrmServiceException` 503). Hedefteki "tüm hatalar standart JSON" ifadesiyle uyuşmuyor. v2 tablosunda olmadıkları ve `03` Bölüm 7'de ayrı kodlarla planlandıkları için değiştirilmedi.
2. **`GeocodingController.resolveSharedLink`** 400 ve 404'ü gövdesiz döndürüyor; aynı hedefle uyuşmuyor, aynı sebeple değiştirilmedi.
3. **`07` Bölüm 3.5'teki hata kodu listesinde** `METHOD_NOT_ALLOWED` ve `INTERNAL_ERROR` yok; dokümana eklenmesi önerilir.
4. **405 yanıtında `Allow` başlığı yok.** Prompt istemediği için eklenmedi; HTTP standardı bu başlığı ister.
5. **Araç sınırı yanıtından (409) `limit` alanı çıktı** (`ApiErrorDto` kuralı gereği). Mobil kod bu alanı okumuyor.
6. **Yerel veritabanı parolası zayıf;** değiştirilmesi önerilir (P00 notu hâlâ geçerli).
