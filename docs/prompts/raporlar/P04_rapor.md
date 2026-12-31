# P04 Raporu
Tarih: 2026-12-21
Prompt sürümü: v2

Durum: **TAMAMLANDI** — K1–K16 geçti.

## v2 ile gelen farklar

Kod sıfırdan yazılmadı; v1 çalıştırmasının üzerine yalnızca şunlar uygulandı:

| Adım | Değişiklik |
|---|---|
| 2.2, 11.2, 11.4, 12 | Giriş kilidi yalnızca e-postaya bağlı; `forward-headers-strategy` ve IP parametresi kaldırıldı |
| 2.4 | Hibernate `SqlExceptionHelper` günlüğü kapatıldı |
| 8 | `LoginRequestDto.password`: yalnızca `@NotBlank` ve `@Size(max=200)` |
| 10.4 | Filtre `/api/auth/**` yollarında devre dışı; filtre içi beklenmeyen hata standart JSON ile 500 `INTERNAL_ERROR` |
| 13 | `setPrimary` zaten ana olan aracı değiştirmeden döndürüyor |
| 14 | `JwtAuthenticationFilterTest` (10 test) ve `UserVehicleServiceTest` (3 test) eklendi; `LoginThrottleServiceTest` ve `AuthServiceTest` yeni kurala uyarlandı |

## Adım sonuçları

| Adım | Sonuç (geçti / kaldı / atlandı) | Not |
|---|---|---|
| 1 `pom.xml` | geçti | Security, jjwt 0.12.6 ve `spring-security-test` eklendi. |
| 2 `application.properties` | geçti | "KİMLİK DOĞRULAMA" bölümü ve SQL günlük ayarı eklendi, "ADMIN" bölümü silindi. |
| 3 Ortam değişkeni denetimi | geçti | Dört değişken; test, `.env.example` ve `backend/README.md` güncellendi. |
| 4 V7 | geçti | 6 tablo, 4 rol, 18 yetki, 43 eşleşme (2 / 8 / 15 / 18). |
| 5 V8 | geçti | v1 çalıştırmasında uygulandı: gerçek veritabanında 2 anonim araç satırı silindi, öneri satırı yoktu. |
| 6 Entity ve repository | geçti | |
| 7 İstisnalar | geçti | |
| 8 DTO'lar | geçti | |
| 9 `UserMapper` | geçti | |
| 10 `security/` | geçti | `filter/` paketi silindi. |
| 11 Servisler | geçti | |
| 12 `AuthController` | geçti | |
| 13 Controller'ların taşınması | geçti | |
| 14 Testler | geçti | P04 öncesine göre 47 yeni test (v1: 34, v2: 13). |
| 15 Doğrulama | geçti | Aşağıdaki tablo. |
| 16 IntelliJ Run Configuration | geçti | Kullanıcı `JWT_SECRET`'ı ekledi ve uygulamanın başladığını bildirdi. |

Zaten sağlanan parçalar: `CorsConfig` (bean adı `corsFilter`), Caffeine ve doğrulama bağımlılıkları. Bunlara dokunulmadı.

## Kabul kriterleri

| K | Komut | Beklenen | Gerçekleşen | Sonuç |
|---|---|---|---|---|
| K1 | `mvn -q -DskipTests package` | Hatasız, jar oluşur | Hatasız, `target/backend-1.0-SNAPSHOT.jar` oluştu | GEÇTİ |
| K2 | `mvn test` (değişkenler tanımsız) | Başarısız 0 | `Tests run: 76, Failures: 0, Errors: 0, Skipped: 0`, `BUILD SUCCESS` | GEÇTİ |
| K3 | `java -jar ...` (değişkenler tanımsız) | Başlamaz, dört ad mesajda | Çıkış kodu 1, `... DB_URL, DB_USERNAME, DB_PASSWORD, JWT_SECRET. ...` | GEÇTİ |
| K4 | Aynı komut, değişkenler tanımlı | 8 migration doğrulanır, uygulama başlar | `Successfully validated 8 migrations`, `Started BackendApplication in 10.149 seconds` (V7 ve V8 v1 çalıştırmasında uygulanmıştı) | GEÇTİ |
| K5 | `psql` ile üç `COUNT(*)` | 4, 18, 43 | 4, 18, 43 | GEÇTİ |
| K6 | `register`, sonra farklı harflerle tekrar | 201 ve `USER`; 409 | 201, `user.role` = `USER`; 409 `EMAIL_ALREADY_EXISTS` | GEÇTİ |
| K7 | `login` doğru / yanlış / olmayan e-posta | 200 / 401 / aynı 401 | 200 / 401 `INVALID_CREDENTIALS` / aynı kod ve mesaj | GEÇTİ |
| K8 | `brands` tokensız; `/api/me/vehicles` tokensız ve token'lı | 200; 401; 200 boş liste | 200 (12 marka); 401 `UNAUTHORIZED`; 200 `[]` | GEÇTİ |
| K9 | Yönetim ucu `USER` ile; öneri tokensız | 403; 401 | 403 `FORBIDDEN`; 401 `UNAUTHORIZED` | GEÇTİ |
| K10 | `refresh`, eskiyi tekrar kullan, yeniyi kullan | 200; 401; 401 | 200; 401 `REFRESH_TOKEN_INVALID`; 401. Veritabanında iptal edilmemiş token kalmadı | GEÇTİ |
| K11 | `logout` sonrası `refresh`; eski başlıklar | 204, 401; 401 | 204, 401 `REFRESH_TOKEN_INVALID`; iki korumalı yol da 401 | GEÇTİ |
| K12 | Eski ad taraması | Eşleşme yok | Eşleşme yok | GEÇTİ |
| K13 | `JWT_SECRET` ve sabit değer taraması | Yalnızca `${JWT_SECRET}` | `jwt.secret=${JWT_SECRET}` ve bir yorum satırı; sabit değer yok | GEÇTİ |
| K14 | Aynı e-postaya farklı sahte `X-Forwarded-For` ile 6 yanlış giriş | 6. istek 429 | 401, 401, 401, 401, 401, 429 `TOO_MANY_REQUESTS` | GEÇTİ |
| K15 | Geçerli refresh token + süresi dolmuş veya bozuk `Authorization` | 200 yeni çift | İkisinde de 200, yeni çift | GEÇTİ |
| K16 | Zaten ana olan araca `PATCH .../primary` | 200; ana araç yerinde | 200; sonraki listede aynı araç hâlâ ana. Yanıttaki `isPrimary` değeri `UserVehicleServiceTest` ile doğrulandı | GEÇTİ |

Tüm kriterler v2 koduyla yeniden çalıştırıldı. K4 ve K5 gerçek `yolhesaplayici` veritabanında, K6–K11 ve K14–K16 geçici bir veritabanında (V1–V8 sıfırdan uygulandı) denendi. Geçici veritabanı silindi; gerçek veritabanında deneme hesabı yok.

Ek denemeler (çalışan uygulamada):

- Kayıtta zayıf parola (7 karakter, rakamsız, 73 bayt) ve eksik görünen ad: 400.
- Girişte 3 karakterlik yanlış parola: 401 ve deneme sayılıyor (6. istek 429). 201 karakter ve boş parola: 400.
- Kilitli e-postaya doğru parolayla giriş: 429; başka e-posta etkilenmiyor.
- Aynı e-postayla 6 eşzamanlı kayıt: bir 201, beş 409. Logda SQL hatası ve e-posta yok.
- Engelli hesap: giriş ve yenileme 403 `ACCOUNT_BLOCKED`, tüm token'ları iptal. Engelli hesabın eski erişim token'ı `JwtAuthenticationFilterTest` ile doğrulandı, canlı denenmedi.
- Süresi dolmuş erişim token'ıyla korumalı yol: 401 `TOKEN_EXPIRED`. Bozuk `Authorization` ile `logout`: 204.
- Başkasının aracı (`PUT`, `PATCH`, `DELETE`): 404.
- Yol atlatma (`authorization.md` T20'nin beş biçimi, `/api/admin/suggestions` üzerinde): 400, 401, 403 veya 404; hiçbiri 200 değil.
- Veritabanı kapalıyken: `GET /api/vehicles/brands` 500 ve standart JSON (`INTERNAL_ERROR`), `GET /api/health` 503 `DOWN`.
- Uygulama loglarında deneme parolası, erişim ve yenileme token'ı, DB parolası ve `JWT_SECRET` arandı: bulunmadı.
- Var olan ve olmayan e-postada yanıt süresi: 83 ms ve 85 ms (medyan; v1 çalıştırmasında ölçüldü, v2'de yeniden ölçülmedi).

## Değişen ve oluşan dosyalar

P04 toplamı (v1 + v2): 45 yeni, 21 değişen, 3 silinen dosya (bu rapor hariç).

- **Yeni, `backend/src/main` (38):** `security/` (10), `dto/` (6), `exception/` (5), `service/` (5), `entity/` (4), `repository/` (4), `mapper/UserMapper`, `controller/AuthController`, `V7__create_auth_tables.sql`, `V8__user_vehicles_identity.sql`
- **Yeni, `backend/src/test` (7):** `JwtServiceTest` (6 test), `JwtAuthenticationFilterTest` (10), `UserVehicleServiceTest` (3), `PreAuthorizeCoverageTest` (1), `AuthServiceTest` (10), `LoginThrottleServiceTest` (4), `RefreshTokenServiceTest` (6)
- **Değişen (21):** `.env.example`, `backend/README.md`, `pom.xml`, `application.properties`, `BackendApplication`, `RequiredEnvironmentCheck`, 6 controller, 2 DTO, 2 entity, `GlobalExceptionHandler`, `UserVehicleRepository`, `UserVehicleService`, `RequiredEnvironmentCheckTest`, `GlobalExceptionHandlerTest` (+7 test)
- **Silinen (3):** `filter/AdminKeyFilter`, `filter/UserIdFilter`, `filter/FilterErrors`

`V1`–`V6` değişmedi. Commit atılmadı.

Prompt'un sorduğu ek bilgiler:

- **Misafir yetkisi:** `AnonymousAuthenticationToken` ile `hasAuthority` çalışıyor (K8, ayrıca yakıt fiyatı ve hesaplama uçları).
- **Eski kodda başka `userId` kullanımı:** backend'de tabloda sayılan yerler dışında yok. Mobilde `api_client.dart` ve `user_identity_service.dart` hâlâ `X-User-ID` kullanıyor (P06'nın işi).

## Prompt'tan sapmalar ve sebepleri

1. **`UserDetailsServiceAutoConfiguration` kapatıldı** (`BackendApplication`). Açık kalsaydı Spring kullanılmayan bir parola üretip loga yazardı.
2. **Hazır `/logout` yolu kapatıldı.** Spring Security bu yolu kendiliğinden açar; varsayılan ret kuralının dışında kalırdı.
3. **Kapsayıcının iç hata yönlendirmesine (`DispatcherType.ERROR`) izin verildi.** Verilmezse gerçek bir 500 istemciye 401 görünür ve mobil uygulama oturumu kapatabilir. Dışarıdan `/error` isteği yine token ister.
4. **`GET /api/health` için misafir yetkisi yüklenmiyor.** Yüklenseydi veritabanı kapalıyken uç 503 yerine 500 dönerdi (P02 davranışı korunuyor).
5. **`TokenExpiredAuthException`, `InvalidTokenAuthException`'dan türüyor;** ikisi de `AuthenticationException` alt sınıfı olarak kalıyor.
6. **`rotate` token sahibini de, `revoke` ise varsa sahibini döndürüyor.** Yanıt ve `LOGOUT` kaydı için gerekli.
7. **`password` ve `displayName` alanlarına `@NotBlank`, kırpılmış görünen ada en az 2 karakter denetimi eklendi.** `@Size` boş (`null`) değeri geçirdiği için eksik alan yanlışlıkla 409'a dönerdi.
8. **İstenenden fazla test yazıldı:** eşzamanlı kayıt, giriş kilidi, engelli hesapla yenileme, görünen ad, bilinmeyen token'ın iptali, filtrede `Bearer` olmayan başlık, silinmiş kullanıcı, sağlık ucu ve misafirde önbellek hatası, `setPrimary`'nin normal akışı.

## Açık sorular ve sorunlar

v1 raporundaki kilit aşma, ana araç kaybı, süresi dolmuş token'la `refresh`, girişte parola biçimi, logda e-posta ve filtre hatası biçimi maddeleri v2 ile; T20 ve `ADMIN_DISABLED` maddeleri doküman güncellemesiyle kapandı.

1. **Kilit artık başkası tarafından tetiklenebilir.** Bir e-postayı bilen herkes 5 yanlış denemeyle o hesabın girişini 15 dakika kapatabilir. Açık oturumlar etkilenmez. IP'siz kilidin bilinen bedelidir; rahatsızlık yaratırsa parola sıfırlama veya doğrulama adımıyla birlikte ele alınmalı.
2. **Misafir istek sınırı (IP başına dakikada 30) hâlâ IP'ye dayanıyor** (`authorization.md` Bölüm 2.1). `forward-headers-strategy` olmadığı için vekil (Render) arkasında bütün misafirler aynı IP'den geliyor görünebilir. İlgili modül prompt'unda güvenilir IP kaynağı kararlaştırılmalı.
3. **`SqlExceptionHelper` tamamen kapalı** (prompt 2.4). Yakalanmayan veritabanı hataları `GlobalExceptionHandler` üzerinden yine loga yazılır; o kayıtlardaki istisna mesajı veri içerebilir.
4. **Mobil uygulama P06'ya kadar bu backend ile araç kaydı ve öneri işlemlerini yapamaz;** eski yolu ve `X-User-ID`'yi kullanıyor. Katalog, fiyat, adres arama ve hesaplama misafire açık.
5. **`docs/prompts/README.md` indeksinde P04 durumu hâlâ "Taslak";** prompt istemediği için değiştirilmedi.
6. **Yerel veritabanı parolası zayıf;** değiştirilmesi önerilir (P00 ve P02 notu hâlâ geçerli).
