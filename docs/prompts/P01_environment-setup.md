# P01 — Ortam Kurulumu ve Doğrulama

| Alan | Değer |
|---|---|
| ID | P01 |
| Modül | Altyapı |
| Bağımlılık | yok |
| Girdi dokümanları | docs/07-coding-standards.md (Bölüm 2 sürüm tablosu) |
| Hedef | Geliştirme makinesi Yakıt Pusulası'nı derleyip çalıştırmaya hazır; her araç sabit sürümde ve komutla doğrulanmış |

## 1. Amaç ve kapsam

Projeyi sıfırdan yeniden yapacak bir kişinin makinesini hazırlamak. Bu prompt **proje kodu
içermez**; depo ve ilk derleme P02'dedir. Kapsam: JDK, Maven, PostgreSQL, Flutter,
Android SDK + emülatör, Git, IDE eklentileri. iOS/Xcode kapsam dışı.

Bu prompt'un iki türlü adımı vardır. **[İNSAN]** adımlarını ajan yapamaz (kurulum
sihirbazları, GUI); ajan bu adımlarda kullanıcıya talimat okur, "tamamladım" onayını
bekler ve devam eder. **[AJAN]** adımlarında komutları ajan çalıştırır.

Prompt tekrar çalıştırılabilir olmalıdır: makinede bir araç zaten doğru sürümde kuruluysa
ilgili **[İNSAN]** kurulum adımı atlanır, yalnızca doğrulama komutu çalıştırılır. Birden fazla
JDK kuruluysa varsayılan (`java -version` ve `JAVA_HOME`) 17 olmalıdır; adım 1.4 bunu sağlar.

## 2. Girdi dokümanları

1. `docs/07-coding-standards.md` — Bölüm 2 sürüm tablosu.

## 3. Kısıtlar

### 3.1 Desteklenen ortam

1. İşletim sistemi: **Windows 10 veya 11, x64**. Bu prompt yalnızca bu ortamda doğrulanmıştır.
2. macOS / Linux: aynı araçlar ve sürümler geçerli, kurulum komutları farklıdır; bu prompt yalnızca Windows'u kapsar.
3. RAM: en az 16 GB önerilir. Android derlemesi `mobile_app/android/gradle.properties` içinde `-Xmx8G` ister. Daha az RAM'de bu değer yerel olarak düşürülür; repoya işlenmez.
4. Boş disk: en az 25 GB.

### 3.2 Sabit sürümler

| Araç | Sürüm | Not |
|---|---|---|
| JDK | 17 (Eclipse Temurin 17 LTS önerilir; başka 17 dağıtımı kabul) | `JAVA_HOME` tanımlı olmalı |
| Maven | 3.9.x | `mvn` komutu PATH'te |
| PostgreSQL | 14.x (14.19 doğrulandı) | port 5432, kullanıcı `postgres`. Migration'lar düz SQL'dir; 14 ve üzeri uyumlu beklenir ama yalnızca 14 doğrulandı. |
| Flutter | 3.50.3, kanal `stable` | Dart, Flutter ile birlikte gelir. Projenin derleme, analiz ve testleri bu sürümle doğrulandı |
| Android Studio | son kararlı sürüm | yalnızca SDK ve emülatör yönetimi için |
| Android SDK Platform | Flutter 3.50.3'ün `compileSdk` değerine karşılık gelen en güncel kararlı platform | SDK Manager'dan |
| Android NDK | 27.0.12077973 | `android/app/build.gradle.kts` `ndkVersion` |
| Git | 2.40 veya üstü | |

Elle kurulmayacaklar (proje kendisi indirir): Gradle 8.12 (wrapper), Android Gradle
Plugin 8.7.3, Kotlin 2.1.0.

### 3.3 YAPMA listesi

1. Proje dosyası oluşturma, depo klonlama, `flutter create` çalıştırma (hepsi P02).
2. Listede olmayan araç kurma (Docker, Firebase CLI, Xcode vb.).
3. Flutter'ı OneDrive altına veya boşluk içeren bir yola kurma.
4. Veritabanı parolasını herhangi bir dosyaya yazma.

## 4. Adımlar

1. **[İNSAN] JDK 17 kur**
   1.1. `adoptium.net` adresinden Temurin 17 (Windows x64, `.msi`) indir.
   1.2. Kurulumda "Set JAVA_HOME variable" ve "Add to PATH" seçeneklerini işaretle.
   1.3. Makinede başka JDK'lar (ör. 21 veya daha yenisi) varsa kaldırmak gerekmez; ancak `JAVA_HOME` Temurin 17 klasörünü göstermeli (Ortam Değişkenleri → `JAVA_HOME` = `C:\Program Files\Eclipse Adoptium\jdk-17...`) ve `%JAVA_HOME%\bin` kullanıcı/sistem PATH'inde diğer JDK `bin` yollarından **önce** gelmeli.
   1.4. Açık tüm terminalleri ve IntelliJ'i kapat, yeni bir terminal aç.

2. **[İNSAN] Maven 3.9.x kur**
   2.1. Apache Maven 3.9.x ikili `zip` dosyasını indir, boşluksuz bir klasöre aç (ör. `C:\tools\maven`; başka bir yol da kabul).
   2.2. Maven'in `bin` klasörünü kullanıcı PATH'ine ekle (Sistem Özellikleri → Ortam Değişkenleri).

3. **[İNSAN] PostgreSQL 14 kur**
   3.1. EnterpriseDB Windows yükleyicisiyle 14.x sürümünü kur; bileşenlerde PostgreSQL Server, pgAdmin 4 ve Command Line Tools açık olsun.
   3.2. `postgres` kullanıcısı için bir parola belirle ve kendin sakla (dosyaya yazma).
   3.3. Port 5432 olarak kalsın.
   3.4. `C:\Program Files\PostgreSQL\14\bin` yolunu kullanıcı PATH'ine ekle.
   3.5. pgAdmin 4'ü aç → Servers → PostgreSQL 14 → Databases → sağ tık → Create → Database. Ad: `yolhesaplayici`, Owner: `postgres`. Kaydet.

4. **[İNSAN] Flutter 3.50.3 kur**
   4.1. `flutter.dev` sürüm arşivinden `flutter_windows_3.50.3-stable.zip` dosyasını indir.
   4.2. OneDrive dışında, boşluksuz bir klasöre aç (ör. `C:\flutter` veya `C:\src\flutter`).
   4.3. Flutter'ın `bin` klasörünü kullanıcı PATH'ine ekle.
   4.4. Yeni bir terminal aç.

5. **[İNSAN] Android Studio ve SDK kur**
   5.1. Android Studio'yu kur, ilk açılış sihirbazında "Standard" kurulumu seç.
   5.2. More Actions → SDK Manager → SDK Platforms: en güncel kararlı Android SDK Platform'u işaretle.
   5.3. SDK Manager → SDK Tools: **Android SDK Build-Tools**, **Android SDK Command-line Tools (latest)**, **Android SDK Platform-Tools**, **Android Emulator** işaretli olsun. "Show Package Details" aç, **NDK (Side by side) → 27.0.12077973** sürümünü işaretle. Apply ile indir.
   5.4. `ANDROID_HOME` kullanıcı ortam değişkenini SDK yoluna ayarla (varsayılan: `%LOCALAPPDATA%\Android\Sdk`).

6. **[AJAN] Android lisanslarını kabul ettir**
   6.1. `flutter doctor --android-licenses` komutunu çalıştır; kullanıcıdan hepsine `y` yanıtı vermesini iste.

7. **[İNSAN] Emülatör oluştur**
   7.1. Android Studio → Device Manager → Create Device → **Pixel** serisinden bir cihaz (ör. Pixel 7 veya Pixel 9) → sistem görüntüsü: **API 34 veya üstü, Google APIs, x86_64**.
   7.2. Alternatif: gerçek Android cihazda Geliştirici seçenekleri → USB hata ayıklamayı aç ve USB ile bağla.

8. **[İNSAN] Git kur ve kimliği tanımla**
   8.1. Git for Windows'u (2.40 veya üstü) kur.
   8.2. `git config --global user.name "<ad>"` ve `git config --global user.email "<e-posta>"` komutlarını çalıştır.

9. **[İNSAN] IDE eklentileri**
   9.1. Java için IntelliJ IDEA: kurulu olsun. File → Project Structure → Project → **SDK: 17**, **Language level: 17**.
   9.3. File → Settings → Build, Execution, Deployment → Build Tools → Maven → Runner → **JRE: 17**.
   9.2. Flutter için seçim serbest: IntelliJ IDEA + **Flutter** ve **Dart** eklentileri, ya da VS Code uyumlu bir IDE + **Dart** ve **Flutter** eklentileri.

10. **[AJAN] Doğrulama:** Aşağıdaki komutları sırayla çalıştır ve çıktıyı rapora işle (Bölüm 5).
    10.1. `java -version`
    10.2. `javac -version`
    10.3. `mvn -v`
    10.4. `psql --version`
    10.5. `psql -h localhost -U postgres -d yolhesaplayici -c "SELECT current_database();"` (parola istenirse kullanıcıdan iste, rapora yazma)
    10.6. `flutter --version`
    10.7. `flutter doctor -v`
    10.8. `adb --version`
    10.9. `flutter emulators` ve emülatör/cihaz çalışırken `flutter devices`
    10.10. `git --version` ve `git config --global user.name`
    10.11. NDK klasörünü listele: `dir "%ANDROID_HOME%\ndk"` (kabuk Windows komut satırı değilse eşdeğeri: `ls "$ANDROID_HOME/ndk"`).

## 5. Kabul kriterleri

| K | Bağlı adım | Komut | Beklenen |
|---|---|---|---|
| K1 | 1, 10.1 | `java -version` | Çıktıda `17.` ile başlayan sürüm (ör. `openjdk version "17.0.x"`) |
| K2 | 1, 10.2 | `javac -version` | `javac 17.0.x` |
| K3 | 2, 10.3 | `mvn -v` | `Apache Maven 3.9.` ile başlayan satır ve `Java version: 17` |
| K4 | 3.4, 10.4 | `psql --version` | `psql (PostgreSQL) 14.` |
| K5 | 3.5, 10.5 | `psql ... -c "SELECT current_database();"` | Sonuç satırı `yolhesaplayici` |
| K6 | 4, 10.6 | `flutter --version` | `Flutter 3.50.3` ve `channel stable` |
| K7 | 5, 6, 10.7 | `flutter doctor -v` | `[✓] Flutter` ve `[✓] Android toolchain` satırları; lisans uyarısı yok. Chrome ve Visual Studio satırlarındaki uyarılar kabul edilir (bu projede web/masaüstü hedefi yok). |
| K8 | 5, 10.8 | `adb --version` | `Android Debug Bridge version` |
| K9 | 7, 10.9 | `flutter emulators` / `flutter devices` | `emulators` en az bir emülatör listeler; `devices` en az bir çalışan emülatör veya cihaz satırı gösterir |
| K10 | 8, 10.10 | `git --version`, `git config --global user.name` | Sürüm 2.40 veya üstü; kullanıcı adı boş değil |
| K11 | 5.3, 10.11 | `dir "%ANDROID_HOME%\ndk"` | `27.0.12077973` klasörü var |
| K12 | 1.3, 9.1, 9.3 | **[İNSAN]** IntelliJ'de Project Structure ve Maven Runner ayarlarına bak | Her ikisi de 17; ajan bunu ekran görüntüsüyle veya kullanıcı beyanıyla raporlar |

## 6. Bitiş raporu

`docs/prompts/README.md` Bölüm 4 şablonuyla `docs/prompts/raporlar/P01_rapor.md` yaz. Ek olarak
rapora, K1–K11'in gerçek komut çıktılarından çıkarılmış bir **araç sürüm tablosu** ekle.
Parolaları ve kişisel e-posta adresini rapora yazma.

## Sürüm notları

- v1 (2026-12-18): ilk yazım. PostgreSQL 16 hedef sürüm olarak seçilmişti.
- v4 (2026-12-19): Flutter hedef sürümü 3.50.3 yapıldı (P00 derleme, analiz ve testleri bu sürümle geçti; makinedeki mevcut kurulum). Maven, Flutter yolları ve JDK 17 dağıtımı serbest bırakıldı, emülatör için API 34 ve üstü Pixel cihaz kabul edildi.
- v3 (2026-12-19): tekrar çalıştırılabilirlik notu; birden fazla JDK kurulu makine için `JAVA_HOME`/PATH adımı (1.3); IntelliJ proje SDK'sı ve Maven Runner JRE 17 (9.1, 9.3, K12). Sürüm kararı değişmedi (JDK 17).
- v2 (2026-12-19): geliştirme makinesinde pgAdmin `SELECT version();` ile PostgreSQL 14.19 görüldü; hedef sürüm 14.x yapıldı (sürüm tablosu, adım 3, K4).
