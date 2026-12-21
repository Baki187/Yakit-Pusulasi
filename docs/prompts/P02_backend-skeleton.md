# P02 — Backend İskeleti

| Alan | Değer |
|---|---|
| ID | P02 |
| Modül | Altyapı (backend) |
| Bağımlılık | P01 |
| Girdi dokümanları | docs/07-coding-standards.md, docs/03-technical-architecture.md (Bölüm 2.9 hata yönetimi, sağlık kontrolü, ortam değişkenleri) |
| Hedef | `backend/` klasöründe Spring Boot iskeleti: derlenir, testleri ortam değişkeni olmadan geçer, değişkenlerle açılır, `GET /api/health` çalışır, tüm hatalar standart JSON döner |

## 1. Amaç ve kapsam

Sonraki tüm backend modüllerinin üzerine kurulacağı boş ama çalışan iskeleti oluşturmak:
proje dosyası, paket düzeni, yapılandırma, zorunlu ortam değişkeni denetimi, CORS, standart hata
yanıtı ve sağlık kontrolü. İş mantığı, entity, migration ve güvenlik (Spring Security) bu prompt'ta
**yoktur**; ilgili modül prompt'larında eklenir.

Bu prompt hedef durumu tarif eder. Hedefin bir parçası `backend/` içinde zaten varsa dosyayı
yeniden yazma; kabul kriterini çalıştır, uyuyorsa "zaten sağlanıyordu" yaz, uymuyorsa yalnızca farkı düzelt.
Klasör boşsa her şeyi oluştur.

## 2. Girdi dokümanları

1. `docs/07-coding-standards.md` (sürümler, paket düzeni, isimlendirme, hata biçimi)
2. `docs/03-technical-architecture.md` (hata yönetimi, sağlık kontrolü)
3. `docs/prompts/README.md` (ajan için sabit kurallar, rapor şablonu)

## 3. Kısıtlar

### 3.1 Sabit sürümler

| Bileşen | Sürüm |
|---|---|
| Java | 17 (`<java.version>17</java.version>`) |
| Spring Boot (parent) | 3.3.1 |
| MapStruct | 1.5.5.Final |
| `lombok-mapstruct-binding` | 0.2.0 |
| Lombok | 1.18.46 |

`groupId` `com.yolhesaplayici`, `artifactId` `backend`, `version` `1.0-SNAPSHOT`, `name` `Yakit Pusulasi Backend`.

### 3.2 pom.xml bağımlılıkları (yalnızca bunlar)

| artifactId | Not |
|---|---|
| `spring-boot-starter-cache`, `caffeine` (`com.github.ben-manes.caffeine`) | önbellek |
| `spring-boot-starter-web` | REST |
| `spring-boot-starter-data-jpa` | JPA |
| `spring-boot-starter-validation` | doğrulama |
| `postgresql` (`org.postgresql`) | scope `runtime` |
| `flyway-core`, `flyway-database-postgresql` (`org.flywaydb`) | migration |
| `lombok` | scope `provided`, sürüm 1.18.46 |
| `mapstruct` | sürüm 1.5.5.Final |
| `spring-boot-starter-webflux` | WebClient için |
| `spring-boot-starter-test` | scope `test` |

Eklentiler: `maven-compiler-plugin` (kaynak/hedef 17; `annotationProcessorPaths`: lombok, `mapstruct-processor`, `lombok-mapstruct-binding`),
`maven-surefire-plugin` (`argLine` = `-Dnet.bytebuddy.experimental=true`), `spring-boot-maven-plugin` (lombok hariç).

### 3.3 YAPMA listesi

1. `spring-boot-starter-security`, JWT kütüphanesi veya başka bağımlılık ekleme.
2. Entity, repository, mapper, migration (`V*.sql`) oluşturma. `db/migration` klasöründe zaten dosya varsa dokunma.
3. `application.properties` içinde DB değişkenleri için varsayılan değer yazma.
4. Gerçek parola, anahtar veya token'ı hiçbir dosyaya veya rapora yazma.
5. Testlerde Spring bağlamı yükleme (`@SpringBootTest`, `@WebMvcTest`). Sebep: `RequiredEnvironmentCheck` bağlam açılırken ortam değişkeni ister; testler değişkensiz çalışmalıdır.

## 4. Adımlar

1. **[AJAN] `backend/pom.xml`**: Bölüm 3.1 ve 3.2'ye göre oluştur.

2. **[AJAN] Paketler** (`backend/src/main/java/com/yolhesaplayici/`): `BackendApplication` sınıfı kökte, üzerinde `@SpringBootApplication`, `@EnableScheduling`, `@EnableCaching`. Diğer paketler (`config`, `controller`, `dto`, `exception`, `service`) yalnızca aşağıdaki sınıflarla oluşur.

3. **[AJAN] `src/main/resources/application.properties`** şu anahtarlarla, bu sırayla, Türkçe bölüm başlık yorumlarıyla:
   3.1. `spring.application.name=yakit-pusulasi-backend`
   3.2. `spring.datasource.url=${DB_URL}`, `spring.datasource.username=${DB_USERNAME}`, `spring.datasource.password=${DB_PASSWORD}`, `spring.datasource.driver-class-name=org.postgresql.Driver` (varsayılan değer yok)
   3.3. `spring.jpa.hibernate.ddl-auto=validate`, `spring.jpa.show-sql=false`, `spring.jpa.properties.hibernate.dialect=org.hibernate.dialect.PostgreSQLDialect`, `spring.jpa.properties.hibernate.format_sql=true`
   3.4. `spring.flyway.enabled=true`, `spring.flyway.locations=classpath:db/migration`, `spring.flyway.baseline-on-migrate=true`, `spring.flyway.clean-disabled=true` (yanına Türkçe yorum: Flyway veritabanını asla silmez; sıfırlama gerekirse elle `backend/reset_db.sql`)
   3.5. `server.port=${PORT:8080}`
   3.6. `cors.allowed-origins=${CORS_ORIGINS:*}`

4. **[AJAN] `config/RequiredEnvironmentCheck`** (`EnvironmentPostProcessor`): `DB_URL`, `DB_USERNAME`, `DB_PASSWORD` adlı değişkenlerden tanımsız olanları bulur. Eksik varsa `IllegalStateException` fırlatır; mesaj tam olarak: `Zorunlu ortam değişkenleri tanımlı değil: <virgülle ayrılmış adlar>. Yerel çalıştırma adımları için backend/README.md dosyasına bakın.` Kaydı `src/main/resources/META-INF/spring.factories` içinde: `org.springframework.boot.env.EnvironmentPostProcessor=com.yolhesaplayici.config.RequiredEnvironmentCheck`.

5. **[AJAN] `config/CorsConfig`**: `CorsFilter` bean'i; izin verilen kaynaklar `cors.allowed-origins` değeri (`setAllowedOriginPatterns`), yöntemler `GET, POST, PUT, PATCH, DELETE, OPTIONS`, başlıklar `*`, `allowCredentials=false`, yalnızca `/api/**` yoluna uygulanır. Dışa açılan başlık (exposed header) yok.

6. **[AJAN] `exception/ResourceNotFoundException`**: `RuntimeException`, `String` mesajla oluşturulur.

7. **[AJAN] `dto/ApiErrorDto`**: `record ApiErrorDto(String error, String message, String timestamp, List<String> fields)`; sınıfın üstünde `@JsonInclude(JsonInclude.Include.NON_NULL)`, böylece `fields` yalnızca doğrulama hatasında JSON'a girer. `timestamp` = `LocalDateTime.now().toString()`. `fields` dışındaki üç alanlı yapıcı (constructor) için `fields` = `null`.

8. **[AJAN] `exception/GlobalExceptionHandler`** (`@RestControllerAdvice`), tüm yanıtlar `ApiErrorDto`, mesajlar Türkçe:

   | İstisna | HTTP | `error` | `message` |
   |---|---|---|---|
   | `ResourceNotFoundException` | 404 | `RESOURCE_NOT_FOUND` | istisnanın mesajı |
   | `NoResourceFoundException` (bilinmeyen yol) | 404 | `RESOURCE_NOT_FOUND` | `Kaynak bulunamadı` |
   | `IllegalArgumentException` | 400 | `INVALID_REQUEST` | istisnanın mesajı |
   | `MethodArgumentNotValidException` | 400 | `INVALID_REQUEST` | ilk alan hatasının mesajı (`alanAdı: mesaj`); `fields` = hatalı alan adları listesi |
   | `HttpMessageNotReadableException` | 400 | `INVALID_REQUEST` | `İstek gövdesi okunamadı` |
   | `MissingServletRequestParameterException`, `MethodArgumentTypeMismatchException` | 400 | `INVALID_REQUEST` | `Geçersiz veya eksik istek parametresi` |
   | `HttpRequestMethodNotSupportedException` | 405 | `METHOD_NOT_ALLOWED` | `Bu yol için yöntem desteklenmiyor` |
   | `HttpMediaTypeNotSupportedException` | 415 | `INVALID_REQUEST` | `Desteklenmeyen içerik türü` |
   | `ResponseStatusException` | istisnanın durum kodu | 404 ise `RESOURCE_NOT_FOUND`, diğer 4xx için `INVALID_REQUEST`, 5xx için `INTERNAL_ERROR` | 4xx'te istisnanın gerekçesi (`getReason()`), boşsa durum kodunun standart açıklaması; 5xx'te `Beklenmeyen bir hata oluştu` |
   | `VehicleLimitExceededException` (projede varsa) | 409 | `MAX_VEHICLE_LIMIT_REACHED` | istisnanın mesajı |
   | `Exception` (diğer hepsi) | 500 | `INTERNAL_ERROR` | `Beklenmeyen bir hata oluştu` |

   Tabloda olmayan 4xx istemci hataları 500'e çevrilmez; yukarıdaki satırlar bunun içindir.

   500 durumunda yanıtta yığın izi veya iç ayrıntı olmaz; istisna yalnızca sunucu log'una (`@Slf4j`, `log.error`) yazılır.

9. **[AJAN] `service/HealthService`** (`@Service`): `JdbcTemplate` ile `SELECT 1` çalıştırır; başarılıysa `true`, istisna olursa `false` döner. **[AJAN] `controller/HealthController`**: `GET /api/health`; veritabanı sağlıklıysa `200` ve `{"status":"UP"}`, değilse `503` ve `{"status":"DOWN"}`. Controller `HealthService`'i çağırır, repository veya `JdbcTemplate` kullanmaz. Metodun üstünde tek satırlık Javadoc: `/** GET /api/health */`.

10. **[AJAN] Testler** (`src/test/java/com/yolhesaplayici/`), `MockMvcBuilders.standaloneSetup(...)` ile (Spring bağlamı yok):
    10.1. `controller/HealthControllerTest`: `HealthService` mock'u `true` → `200` ve `$.status == "UP"`; `false` → `503` ve `$.status == "DOWN"`.
    10.2. `exception/GlobalExceptionHandlerTest`: test sınıfı içinde küçük bir `@RestController` ile her istisnayı tetikle (`ResourceNotFoundException`, `IllegalArgumentException`, `@Valid` ihlali, bozuk JSON, `RuntimeException`) ve tabloda yazan durum kodunu, `error` kodunu doğrula. Ek durumlar: yanlış HTTP yöntemi (405), eksik sorgu parametresi (400), `ResponseStatusException` 404/422 (durum kodu korunur). `@Valid` ihlalinde yanıtta `fields` listesinin geldiğini, diğer hatalarda `fields` anahtarının hiç bulunmadığını doğrula. `RuntimeException` yanıtının gövdesinde istisna mesajının geçmediğini doğrula.
    10.3. `config/RequiredEnvironmentCheckTest`: `MockEnvironment` ile üç değişken eksikken `IllegalStateException` ve mesajda üç adın geçmesi; üçü tanımlıyken istisna olmaması.

11. **[AJAN] Destek dosyaları** (yoksa oluştur; varsa içeriği aşağıdaki maddelerle karşılaştır, eksik veya farklı olanı düzelt, diğer satırlara dokunma):
    11.1. Kökte `.env.example`: yer tutucular `DB_URL=jdbc:postgresql://localhost:5432/yolhesaplayici`, `DB_USERNAME=postgres`, `DB_PASSWORD=change_me`, `CORS_ORIGINS=*`.
    11.2. `.gitignore` içinde `.env`, `target/` satırları.
    11.3. `backend/README.md`: yerel çalıştırma adımları. Birincil yol IntelliJ IDEA Run Configuration → Environment variables; ikincil yol komut satırı. Bölümler: gereksinimler (JDK 17, Maven, PostgreSQL 14), veritabanı oluşturma, ortam değişkenleri tablosu, çalıştırma, test.
    11.4. `backend/reset_db.sql`: başında "YALNIZCA geliştirme: tüm veriyi siler" uyarısı olan, `public` şemasını silip yeniden oluşturan SQL (`DROP SCHEMA public CASCADE; CREATE SCHEMA public;`).

12. **[AJAN] Doğrulama**: Bölüm 5'teki komutları sırayla çalıştır ve gerçek çıktıyı rapora işle.

## 5. Kabul kriterleri

| K | Bağlı adım | Komut (`backend/` içinde) | Beklenen |
|---|---|---|---|
| K1 | 1–9 | `mvn -q -DskipTests package` | Hatasız biter, `target/backend-1.0-SNAPSHOT.jar` oluşur |
| K2 | 10 | Hiçbir ortam değişkeni tanımlı değilken `mvn test` | Tüm testler geçer, başarısız 0 (yeni testlerin sayısı raporda) |
| K3 | 4 | `DB_*` tanımsızken `java -jar target/backend-1.0-SNAPSHOT.jar` | Uygulama başlamaz; hata mesajı `DB_URL, DB_USERNAME, DB_PASSWORD` adlarını içerir |
| K4 | 3, 4 | Üç değişken tanımlı, yerelde PostgreSQL açıkken aynı komut | `Started BackendApplication` satırı, `Successfully validated` Flyway satırı |
| K5 | 9 | K4'teki uygulama çalışırken `GET http://localhost:8080/api/health` | `200`, gövde `{"status":"UP"}` |
| K6 | 8 | `GET http://localhost:8080/api/olmayan-yol` | `404`, gövde `error` alanı `RESOURCE_NOT_FOUND` olan standart JSON |
| K7 | 11 | `grep -rn "password" backend/src/main/resources/application.properties` | Yalnızca `${DB_PASSWORD}` biçimi; sabit değer yok |
| K8 | 2, 3.3 | `grep -n "spring-boot-starter-security\|jjwt" backend/pom.xml` | Eşleşme yok |
| K9 | 7, 8, 10 | `mvn test` çıktısında `GlobalExceptionHandlerTest` | 405, eksik parametre, `ResponseStatusException` ve `fields` senaryoları dahil hepsi geçer |
| K10 | 11 | `grep -c "DROP SCHEMA public CASCADE" backend/reset_db.sql` ve `grep "DB_USERNAME" .env.example` | Birincisi 1, ikincisi `DB_USERNAME=postgres` |

K4–K6 için yerelde PostgreSQL ve değişkenler yoksa "çalıştırılmadı" yaz. Parolayı kullanıcıdan iste, hiçbir yere yazma.

## 6. Bitiş raporu

`docs/prompts/README.md` Bölüm 4 şablonuyla `docs/prompts/raporlar/P02_rapor.md`. Ek: yeni oluşan ve değişen dosya sayısı, `mvn test` çıktısındaki test sayısı.

## Sürüm notları

- v1 (2026-12-19): ilk yazım.
- v2 (2026-12-21): P02 raporundan çıkan düzeltmeler. Hata tablosuna 400/405/415, `ResponseStatusException` ve araç sınırı satırları eklendi (4xx istemci hatası 500'e düşmesin). `ApiErrorDto`'ya yalnızca doğrulama hatasında dolan `fields` eklendi (`03` Bölüm 2.9). Destek dosyaları için "varsa dokunma" yerine "karşılaştır, farkı düzelt". K9 ve K10 eklendi.
