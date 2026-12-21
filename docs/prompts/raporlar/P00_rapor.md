# P00 Raporu
Tarih: 2026-12-19

## Adım sonuçları
| Adım | Sonuç (geçti / kaldı / atlandı) | Not |
|---|---|---|
| 1 | geçti (zaten sağlanıyordu) | `application.properties` içinde `DB_URL`, `DB_USERNAME`, `DB_PASSWORD` varsayılansız. Değişiklik yapılmadı. |
| 2 | geçti (zaten sağlanıyordu) | `.env.example` kökte mevcut, tüm yer tutucular (`change_me`) içeriyor. Değişiklik yapılmadı. |
| 3 | geçti (zaten sağlanıyordu) | `.gitignore` içinde `.env` satırı var. |
| 4 | geçti (zaten sağlanıyordu) | `backend/README.md` mevcut; IntelliJ birincil, komut satırı ikincil yol olarak yazılı. |
| 5 | atlandı | Test sınıfları (`CalculationEngineServiceTest`, `GeocodingLinkParsingTest`) Spring bağlamı yüklemiyor; `src/test/resources` eklenmedi. |
| 6 | geçti | Git geçmişinde parola izi **bulundu** (commit `23e7e05`, `backend/src/main/resources`). Geçmiş yeniden yazılmadı. |
| 7 | geçti | `flutter clean`, `flutter pub get`, `flutter build apk --debug` hatasız bitti. Hata yeniden üretilemedi; uyarılar var (aşağıda). |
| 8 | atlandı | Adım 7 başarılı olduğu için `flutter pub outdated` yükseltmesi uygulanmadı. |
| 9 | atlandı | Adım 7 başarılı olduğu için `build.gradle.kts` değişikliği yapılmadı. |
| 10 | atlandı | Adım 7 başarılı olduğu için eklenti kaldırılmadı. |
| 11 | geçti | `ACTION_SEND` intent-filter'ına dokunulmadı (değişiklik yok). |
| 12 | geçti | Bu rapor yazıldı. |

## Kabul kriterleri
| K | Komut | Beklenen | Gerçekleşen | Sonuç |
|---|---|---|---|---|
| K1 | `grep -rn "1234" backend/src/main` | Parola olarak geçmiyor | Eşleşme yok (çıkış kodu 1) | geçti |
| K2 | `DB_*` tanımsızken `mvn spring-boot:run` (backend/) | Başlamıyor; hata `DB_PASSWORD` adını söylüyor | Başlamadı. Hata: `Zorunlu ortam değişkenleri tanımlı değil: DB_URL, DB_USERNAME, DB_PASSWORD. ... backend/README.md` | geçti |
| K3 | Ortam değişkenleri tanımlı, PostgreSQL açıksa uygulamayı başlat | Açılır, Flyway V1–V6 uygular | Ortam: `DB_URL=jdbc:postgresql://localhost:5432/yolhesaplayici`, `DB_USERNAME=postgres`, `DB_PASSWORD` yalnızca komutun ortamında verildi (dosyaya, log'a veya rapora yazılmadı). Konsol: `Flyway ... Database: jdbc:postgresql://localhost:5432/yolhesaplayici (PostgreSQL 14.19)`; `Successfully validated 6 migrations`; `Current version of schema "public": 6`. Yeni migration uygulanmadı (şema zaten V6'da); "Successfully applied" satırı yok. `Tomcat started on port 8080 (http)`; `Started BackendApplication in 4.447 seconds`. Uygulama başlatıldıktan sonra `GET http://localhost:8080/api/vehicles/brands` → **HTTP 200** (JSON marka listesi döndü). Durdurma: PID 22660 `taskkill` ile sonlandırıldı, port 8080 kapandı; Maven "BUILD FAILURE" satırı bu sonlandırmadan kaynaklanır, başlatma hatası değildir. | geçti |
| K4 | `mvn test` (backend/), ortam değişkeni yok | 13/13 | `CalculationEngineServiceTest` 6/6, `GeocodingLinkParsingTest` 7/7; toplam 13/13, hata 0, başarısız 0 | geçti |
| K5 | `flutter build apk --debug` (mobile_app/) | Hatasız, APK yolu raporda | Hatasız. APK: `mobile_app/build/app/outputs/flutter-apk/app-debug.apk` (~159 MB) | geçti |
| K6 | `flutter analyze` | 0 hata | 0 error, 0 warning, 33 info (`deprecated_member_use`: `RadioGroup`, `material.dart` vb.). Komut çıkış kodu 1 (info'lar nedeniyle). | geçti (0 hata) |
| K7 | `flutter test` | Geçiyor | "All tests passed!" (1 test, placeholder) | geçti |
| K8 | `adb shell am start -a android.intent.action.SEND -t text/plain --es android.intent.extra.TEXT "<bağlantı>" com.yolhesaplayici.mobile_app` | Açılır, bağlantı işlenir | Emülatör `emulator-5554` (Pixel_9, Android 15 / API 35) çalışırken `mobile_app/build/app/outputs/flutter-apk/app-debug.apk` (21:15 derlemesi, yeniden derlenmedi) `adb install -r` ile kuruldu: `Success`. Bağlantı: repodaki test örneği `https://www.google.com/maps/place/Anitkabir/@39.925,32.836,17z/...` (kısa `maps.app.goo.gl` bağlantısı elde yoktu). Sonuç: `am start` hatasız döndü; `MainActivity` öne geldi (`topResumedActivity`); paylaşım akışı başladı, ekranda "Konum çözümleniyor..." göründü (`map_screen.dart` `_handleSharedText`). Konum izni diyaloğu çıktı; "Only this time" ile geçildi. Ardından yükleme kapandı, "Bu konum paylaşıldı" kartı çıkmadı, "Hesapla" pasif kaldı. Sebep büyük olasılıkla backend'in kapalı olması: `localhost:8080` yanıt vermiyor (`resolveSharedLink` null dönüp SnackBar gösterir). SnackBar ekran görüntüsünde yakalanamadı. Logcat: "Intent verification failed ... sent by this app ... IGNORED in release builds" uyarısı (adb ile gönderilen intent; yalnızca debug'da işlenir). | KISMEN: akış başladı ve çözümleme denendi; sonuç kartı gelmedi (backend kapalı, DB parolası ajanda yok) |

## Değişen ve oluşan dosyalar
- Değiştirilen kaynak dosya yok (bu çalıştırmada).
- Oluşan: `docs/prompts/raporlar/P00_rapor.md` (bu dosya).
- Oluşan derleme çıktıları: `backend/target/`, `mobile_app/build/` (gitignore'da).
- K8 (2026-12-19): emülatöre `app-debug.apk` kuruldu (cihaz tarafında değişiklik; repoda dosya değişikliği yok). Test ekran görüntüleri repo dışı scratchpad'de: `k8_am_start.png`, `k8_sonuc.png`, `k8_r1.png`, `k8_r2.png`.
- Günlükler (repo dışı): scratchpad altında `build1.log`, `analyze.log`, `test.log`.
- Önceden çalışma dizininde bekleyen değişiklikler (`.env.example`, `application.properties`, `build.gradle.kts` vb.) bu çalıştırmada olduğu gibi bırakıldı. Commit atılmadı.

## Prompt'tan sapmalar ve sebepleri
- Adım 1–4 ve adım 11 zaten sağlanmış olduğu için yeniden uygulanmadı (prompt'un tekrar çalıştırılabilirlik kuralı).
- Adım 8–10 atlandı: Adım 7'deki derleme hatasız geçti.
- Adım 5 atlandı: test sınıfları Spring bağlamı yüklemiyor.
- `flutter clean` çıktısı `/tmp/fc.log` dosyasına yazıldı (işlem günlüğü, repo dışı).

## Açık sorular ve sorunlar
1. **K3 çözüldü** (yerel parola kullanıcı tarafından verildi). Parola yalnızca çalıştırma komutunda kullanıldı, hiçbir dosyaya yazılmadı. Yerel parolanın zayıf olduğu not edildi; canlı ortamda güçlü ve ayrı bir parola kullanılacak.
2. **Git geçmişinde parola izi bulundu** (commit `23e7e05`). Geçmiş yeniden yazılmadı. Bu parola gerçek bir parolaysa değiştirilmesi önerilir; geçmişten temizlik kararı sana aittir.
3. **K8 kısmen test edildi:** Emülatör çalışıyor, debug APK kuruldu, paylaşım intent'i uygulamayı açıp çözümleme akışını başlatıyor. Tam sonuç (konum kartı) için backend'in `localhost:8080` üzerinde çalışması gerekir; backend `DB_*` ortam değişkenlerine ihtiyaç duyar ve bu ajanın ortamında tanımlı değil (parola ajana verilmedi). Ayrıca `adb` ile gönderilen intent release derlemede yok sayılır; kesin doğrulama için paylaşımın Google Maps gibi başka bir uygulamadan yapılması gerekir.
   - Backend'i kullanıcı başlatıp K8'i yeniden çalıştırabilir; ajan aynı komutla tekrar test eder.
4. **Derleme uyarıları (hata değil):** `shared_preferences_android` ve `app/build.gradle.kts` Kotlin Gradle Plugin (KGP) kullanıyor; Flutter ileriki sürümlerde bunu başarısız sayabilir. Built-in Kotlin'e geçiş önerilir; bu prompt kapsamı dışında bırakıldı.
5. **Bağımlılık:** `flutter pub outdated` 53 paket için yeni sürüm olduğunu bildiriyor (kısıtlar nedeniyle). `receive_sharing_intent` sürümü değiştirilmedi.
6. **Açık soru (JDK):** `07-coding-standards.md` Java 17 öngörüyor. Makinede `java -version` 25 gösteriyor; `mvn test` hangi JDK ile çalıştı bu raporda doğrulanmadı (JDK 17/21 de kurulu).
