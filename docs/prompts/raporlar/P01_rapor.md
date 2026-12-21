# P01 Raporu
Tarih: 2026-12-19

Durum: **KISMİ** — yalnızca K5 bekliyor (veritabanı parolası; ajan parolayı bilmiyor ve rapora yazmıyor). Bu çalıştırma, kullanıcının ortam değişkenleri, IntelliJ ayarları ve emülatör kurulumundan sonra adım 10 (doğrulama) baştan yapılarak hazırlandı.

## Adım sonuçları

| Adım | Sonuç (geçti / kaldı / atlandı) | Not |
|---|---|---|
| 1 JDK 17 | geçti | `JAVA_HOME = C:\Program Files\Java\jdk-17` (kullanıcı ayarladı). `java -version` → 17.0.13. Diğer JDK'lar (21, 25) kaldırılmadı. |
| 2 Maven | geçti | Maven 3.9.11, `C:\apache-maven-3.9.11\bin` PATH'te. `mvn -v` artık `Java version: 17.0.13` gösteriyor. |
| 3 PostgreSQL 14 | kısmen (kaldı: 3.5 doğrudan sorgu) | PostgreSQL 14.19; `C:\Program Files\PostgreSQL\14\bin` PATH'te (`psql` bulunuyor). `yolhesaplayici` veritabanı var: P00 K3'te bu veritabanına Flyway ile bağlanıp şema V6'yı doğrulandı. Doğrudan sorgu (K5) parola gerektiriyor. |
| 4 Flutter | geçti | Flutter **3.50.3**, kanal `stable`, kurulum `C:\flutter`. Prompt'un v4 sürümüyle eşleşiyor. |
| 5 Android Studio / SDK | geçti (Android Studio sürümü doğrulanmadı) | `ANDROID_HOME = C:\Users\bakia\AppData\Local\Android\Sdk` (kullanıcı ayarladı); `platform-tools` PATH'te, `adb` çalışıyor. NDK `27.0.12077973` mevcut. |
| 6 Android lisansları | geçti | `flutter doctor -v`: "All Android licenses accepted." |
| 7 Emülatör | geçti | AVD `Pixel_9` (Android 15 / API 35) çalışıyor; `adb devices` → `emulator-5554 device`. Prompt'taki Pixel 7 / API 34 yerine Pixel 9 / API 35 kullanılıyor (v4 kabul ediyor). |
| 8 Git | geçti | Git 2.51.1.windows.1; `user.name` = Baki; `user.email` tanımlı (değer rapora yazılmadı). |
| 9 IDE eklentileri | geçti (kullanıcı beyanı) | Kullanıcı IntelliJ Project SDK (17), Language level (17) ve Maven Runner JRE (17) ayarlarını yaptığını bildirdi. Ajan ekran görüntüsüyle doğrulamadı. |
| 10 Doğrulama | yapıldı | Aşağıdaki kabul kriterleri tablosu. |

## Kabul kriterleri

| K | Komut | Beklenen | Gerçekleşen | Sonuç |
|---|---|---|---|---|
| K1 | `java -version` | `17.` ile başlayan sürüm | `java version "17.0.13" 2024-10-15 LTS` | GEÇTİ |
| K2 | `javac -version` | `javac 17.0.x` | `javac 17.0.13` | GEÇTİ |
| K3 | `mvn -v` | `Apache Maven 3.9.` ve `Java version: 17` | `Apache Maven 3.9.11`, `Java version: 17.0.13, ... runtime: C:\Program Files\Java\jdk-17` | GEÇTİ |
| K4 | `psql --version` | `psql (PostgreSQL) 14.` | `psql (PostgreSQL) 14.19` | GEÇTİ |
| K5 | `psql -h localhost -U postgres -d yolhesaplayici -c "SELECT current_database();"` | `yolhesaplayici` | Parola verilmedi (`-w`): `fe_sendauth: no password supplied`. `PGPASSWORD` ve `DB_PASSWORD` ortamda tanımlı değil. | BEKLİYOR (kullanıcı parolası) |
| K6 | `flutter --version` | `Flutter 3.50.3`, `channel stable` | `Flutter 3.50.3 • channel stable` | GEÇTİ |
| K7 | `flutter doctor -v` | `[✓] Flutter`, `[✓] Android toolchain`, lisans uyarısı yok | `[√] Flutter`, `[√] Android toolchain` (SDK 37.0.0, "All Android licenses accepted."). Chrome ✓. Visual Studio `[X]` (kabul edilen uyarı). | GEÇTİ |
| K8 | `adb --version` | `Android Debug Bridge version` | `Android Debug Bridge version 1.0.41` | GEÇTİ |
| K9 | `flutter emulators` / `flutter devices` | emülatör listesi; çalışan cihaz satırı | `emulators`: `Pixel_9`. `devices`: `sdk gphone64 x86 64 (mobile) • emulator-5554 • android-x64 • Android 15 (API 35) (emulator)` | GEÇTİ |
| K10 | `git --version`, `git config --global user.name` | ≥ 2.40, ad dolu | `git version 2.51.1.windows.1`; ad: `Baki` | GEÇTİ |
| K11 | `dir "%ANDROID_HOME%\ndk"` (eşdeğeri `ls "$ANDROID_HOME/ndk"`) | `27.0.12077973` var | `26.3.11579264`, `27.0.12077973`, `28.2.13676358` | GEÇTİ |
| K12 | IntelliJ Project Structure ve Maven Runner | ikisi de 17 | Kullanıcı beyanı: Project SDK 17, Language level 17, Maven Runner JRE 17 ayarlı. Ekran görüntüsü alınmadı. | GEÇTİ (beyan) |

## Araç sürüm tablosu (komut çıktılarından)

| Araç | Hedef | Bulunan | Komut çıktısı |
|---|---|---|---|
| JDK (varsayılan `java`) | 17 | 17.0.13 | `java version "17.0.13" 2024-10-15 LTS` |
| javac | 17 | 17.0.13 | `javac 17.0.13` |
| Maven | 3.9.x | 3.9.11 | `Apache Maven 3.9.11` (Java 17.0.13) |
| PostgreSQL | 14.x | 14.19 | `psql (PostgreSQL) 14.19` |
| Flutter | 3.50.3 | 3.50.3 | `Flutter 3.50.3 • channel stable` |
| Dart | Flutter ile | 3.14.3 | `flutter doctor -v` |
| Android SDK Platform | Flutter compileSdk | android-34/35/36/37 | `flutter doctor -v`: SDK 37.0.0 |
| Android Emulator | — | 36.6.11.0 | `flutter doctor -v` |
| Android NDK | 27.0.12077973 | 27.0.12077973 (+26.3, 28.2) | `ls ndk` |
| Android Debug Bridge | — | 1.0.41 | `Android Debug Bridge version 1.0.41` |
| Git | ≥ 2.40 | 2.51.1 | `git version 2.51.1.windows.1` |

## Değişen ve oluşan dosyalar

- Oluşturulan / güncellenen: `docs/prompts/raporlar/P01_rapor.md` (bu dosya).
- Depoda kaynak değişikliği yok. Sistem ortam değişkenleri, PATH, IntelliJ ayarları ve emülatör kullanıcı tarafından yapıldı; ajan bunları değiştirmedi.
- Commit atılmadı.

## Prompt'tan sapmalar ve sebepleri

1. **Maven yolu:** `C:\apache-maven-3.9.11` (prompt: `C:\tools\maven`). Sürüm hedefte; yol serbest.
2. **JDK 17 kaynağı:** `C:\Program Files\Java\jdk-17` (prompt: Temurin, `Eclipse Adoptium`). Sürüm 17.0.13; satıcı Oracle olarak görünüyor. Prompt "17 dağıtımı kabul" dediği için sapma sayılmadı.
3. **Flutter yolu:** `C:\flutter` (prompt: `C:\src\flutter`). Prompt'un v4 notu yolu serbest bırakıyor.
4. **Emülatör:** `Pixel_9` / Android 15 (API 35) (prompt: Pixel 7 / API 34). v4 "API 34 ve üstü Pixel" kabul ettiği için sapma sayılmadı.
5. **Birden fazla JDK:** 17, 21 ve 25 kurulu. `JAVA_HOME` ve PATH düzeltildi (adım 1.3); K1–K3 bu sayede geçiyor.

## Açık sorular ve sorunlar

1. **K5 (veritabanı sorgusu):** Ajan parolayı bilmiyor. Kullanıcı kendi terminalinde `! "C:\Program Files\PostgreSQL\14\bin\psql.exe" -h localhost -U postgres -d yolhesaplayici -c "SELECT current_database();"` komutunu çalıştırıp çıktıyı paylaşırsa K5 kapatılır. Alternatif: `PGPASSWORD` kullanıcı ortamına eklenirse ajan komutu yeniden çalıştırabilir (değer rapora yazılmaz).
2. **K12 ekran görüntüsü:** IntelliJ ayarları kullanıcı beyanıyla kabul edildi; ekran görüntüsüyle doğrulanmadı.
3. **Android Studio sürümü:** "son kararlı sürüm" koşulu ajan tarafından doğrulanmadı.
4. **Yerel parola güvenliği:** P00 raporunda belirtildiği gibi yerel `postgres` parolasının zayıf olduğu notu hâlâ geçerli.
