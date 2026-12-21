# P00 — Temizlik: DB Parola Varsayılanı ve Android Derleme Hatası

| Alan | Değer |
|---|---|
| ID | P00 |
| Modül | Altyapı (backend + mobil), bakım prompt'u |
| Bağımlılık | yok |
| Girdi dokümanları | docs/07-coding-standards.md, docs/03-technical-architecture.md (Bölüm "Dağıtım ve ortam değişkenleri") |
| Hedef | Temiz bir klonda backend testleri ve Android debug APK hatasız derlenir; koda gömülü DB parolası kalmaz |

## 1. Amaç ve kapsam

Proje temiz bir klonda sorunsuz derlenip çalışmalı. Bu, sonraki prompt'ların aynı çıktıyı
üretebilmesi için ön koşuldur. İki sorun var: koda gömülü varsayılan DB parolası ve kırık
Android debug derlemesi. Bu prompt mevcut koda yapılan bir düzeltmedir; kapsamı bu iki sorunla sınırlıdır.

Prompt tekrar çalıştırılabilir olmalı: bir adımın sonucu zaten sağlanıyorsa (örneğin parola
varsayılanı daha önce kaldırılmışsa) adımı yeniden uygulama; yalnızca ilgili kabul kriterini
çalıştırıp raporda "zaten sağlanıyordu" yaz.

## 2. Girdi dokümanları

1. `docs/07-coding-standards.md`
2. `docs/03-technical-architecture.md`
3. `docs/prompts/README.md` (ajan için sabit kurallar ve rapor şablonu)

## 3. Kısıtlar

### 3.1 Mevcut durum (koddan doğrulandı)

   - `backend/src/main/resources/application.properties`: `spring.datasource.password=${DB_PASSWORD:1234}`, kullanıcı adı varsayılanı `postgres`, `DB_URL` için yerel varsayılan.
   - Aynı dosyada `OSRM_URL`, `COLLECTAPI_KEY`, `ADMIN_API_KEY`, `CORS_ORIGINS` değişkenleri okunuyor.
   - `mobile_app/pubspec.yaml`: `receive_sharing_intent: ^1.8.1`. Kullanım yeri: `lib/features/map/screens/map_screen.dart`.
   - `mobile_app/android/app/build.gradle.kts`: Java 11, Kotlin `jvmTarget` 11; `applicationId` `com.yolhesaplayici.mobile_app`. `android/settings.gradle.kts`: AGP 8.7.3, Kotlin 2.1.0. Gradle 8.12.
   - `mobile_app/android/build.gradle.kts` içinde `subprojects { project.evaluationDependsOn(":app") }` var; bu, alt projelerde `afterEvaluate` kullanımını bozabilir.
   - Son bilinen hata: `:receive_sharing_intent:compileDebugKotlin` aşamasında JVM-target uyuşmazlığı.

### 3.2 YAPMA listesi

   - `AdminKeyFilter` ve `UserIdFilter`: kimlik doğrulama modülünde değiştirilecek, dokunma. Bu yüzden `ADMIN_API_KEY` şimdilik `.env.example` içinde kalır.
   - `usesCleartextTraffic`, release imzalama, yayınlama ayarları.
   - Yeni özellik, yeniden düzenleme, Git geçmişini yeniden yazma.

Ajan için sabit kurallar: `docs/prompts/README.md` Bölüm 3 (commit atma, sürümleri değiştirme, gerçek sır yazma).

## 4. Adımlar

### Görev A — Varsayılan DB parolasını kaldır

1. **[AJAN]** `application.properties` içinde `DB_URL`, `DB_USERNAME`, `DB_PASSWORD` için varsayılan değerleri kaldır (`${DB_PASSWORD}` biçimi). Tanımsızsa uygulama açıklayıcı bir hatayla durmalı; istenen davranış budur.
2. **[AJAN]** Kökte `.env.example` oluştur (yoksa). Gerçek değer yok, yer tutucular var: `DB_URL`, `DB_USERNAME`, `DB_PASSWORD=change_me`, `ADMIN_API_KEY=change_me`, `OSRM_URL`, `COLLECTAPI_KEY`, `CORS_ORIGINS`.
3. **[AJAN]** `.env` dosyası `.gitignore` içinde değilse ekle.
4. **[AJAN]** `backend/README.md` yaz (yoksa): yerel çalıştırma adımları. Birincil yol IntelliJ IDEA, Run Configuration, Environment variables alanına değerlerin girilmesi. Komut satırı yolu ikincil ve kısa.
5. **[AJAN]** Test sınıfları Spring bağlamı yüklüyorsa `src/test/resources` altına test değerleri koy; yüklemiyorsa dokunma.
6. **[AJAN]** Git geçmişinde parola izi ara: `git log -p -S"1234" -- backend/src/main/resources`. Sonucu yalnızca raporla, geçmişi yeniden yazma. Çıktıda gerçek bir parola görürsen rapora yazma, "bulundu" de.

### Görev B — Android debug derlemesini onar

7. **[AJAN]** Hatayı yeniden üret: `flutter clean`, `flutter pub get`, `flutter build apk --debug` (`mobile_app/` içinde). Derleme zaten hatasızsa adım 8–10'u atla, K5'e geç. Hata varsa tam metni rapora kopyala; beklenenden farklıysa buna göre hareket et, aşağıdaki sırayı körü körüne uygulama.
8. **[AJAN]** Seçenek (a): `flutter pub outdated` ile `receive_sharing_intent` için daha yeni bir sürüm var mı bak. Varsa yükselt ve derle. İşe yaradıysa dur.
9. **[AJAN]** Seçenek (b), (a) işe yaramadıysa: `android/build.gradle.kts` içine yalnızca `receive_sharing_intent` alt projesi için Java ve Kotlin hedefini uygulamayla aynı (11) yapan bir blok ekle. Bloğu `evaluationDependsOn` satırından ÖNCE yaz veya `pluginManager.withPlugin("com.android.library")` kullan. İşe yaradıysa dur.
10. **[AJAN]** Seçenek (c), (b) de işe yaramadıysa: eklentiyi kaldır. `MainActivity.kt` içinde MethodChannel/EventChannel ile `ACTION_SEND` + `text/plain` intent'ini yakala (uygulama kapalıyken ve açıkken). Eklentiyi kullanan Dart dosyalarını önce `grep` ile bul. Paylaşılan bağlantıdan koordinat çözme akışının dış davranışı değişmemeli.
11. **[AJAN]** Manifest'teki `ACTION_SEND` intent-filter'ını koru.
12. **[AJAN]** Rapor dosyasını `docs/prompts/raporlar/P00_rapor.md` olarak yaz (klasör yoksa oluştur); aynı özeti oturuma da yaz.

## 5. Kabul kriterleri

| K | Bağlı adım | Komut / kontrol | Beklenen |
|---|---|---|---|
| K1 | 1 | `grep -rn "1234" backend/src/main` | Parola olarak geçmiyor |
| K2 | 1 | `DB_PASSWORD` tanımsız, `mvn spring-boot:run` (backend/) | Uygulama başlamıyor; hata mesajı eksik değişkeni (`DB_PASSWORD`) söylüyor |
| K3 | 1–5 | Ortam değişkenleri tanımlı ve yerelde PostgreSQL varsa uygulamayı başlat | Uygulama açılıyor, Flyway V1–V6'yı uyguluyor (PostgreSQL yoksa "çalıştırılmadı" yaz) |
| K4 | 5 | Hiçbir ortam değişkeni tanımlı değilken `mvn test` (backend/) | 13/13 geçiyor |
| K5 | 7–10 | `flutter build apk --debug` (mobile_app/) | Hatasız biter, APK yolu raporda |
| K6 | 7–10 | `flutter analyze` | 0 hata |
| K7 | 7–10 | `flutter test` | Geçiyor |
| K8 | 10–11 | `adb shell am start -a android.intent.action.SEND -t text/plain --es android.intent.extra.TEXT "<Google Maps kısa bağlantısı>" com.yolhesaplayici.mobile_app` | Uygulama açılıyor, bağlantı işleniyor (emülatör/cihaz yoksa "elle test edilmedi") |

## 6. Bitiş raporu

`docs/prompts/README.md` Bölüm 4'teki şablonla. Ek olarak:
1. Hatanın tam metni (adım 7) ve hangi seçeneğin (a/b/c) işe yaradığı.
2. Git geçmişi aramasının sonucu (adım 6): "iz bulundu / bulunmadı".
3. Hiçbir gerçek parola, anahtar veya token rapora ve log'a yazılmaz.
4. Commit atılmaz; değişiklikler çalışma dizininde bırakılır.

## Sürüm notları

- v2: Prompt yazım standardına uyarlandı (numaralı adımlar, K tablosu, rapor dosyası yolu), tekrar çalıştırılabilirlik notu eklendi, doküman referansları güncellendi. İçerik ve kapsam değişmedi.
