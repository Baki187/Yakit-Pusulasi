# P20 — Uygulama kimliği, gizlilik politikası ve son rötuşlar

| Alan | Değer |
|---|---|
| ID | P20 |
| Modül | Uygulama kimliği ve bilgi (mobil) |
| Bağımlılık | P18, P19 |
| Girdi dokümanları | docs/modules/app-info.md, docs/05-ui-ux-guidelines.md (Bölüm 2, 7, 10, 11), docs/08-deployment.md (Bölüm 6), docs/07-coding-standards.md |
| Hedef | Uygulama kendi simgesi ve açılış görünümüyle açılır, giriş ekranında yol çizimi vardır, gizlilik politikası ve hakkında bilgisi uygulamadan okunur, depo kök README ile tanıtılır |

## 1. Amaç ve kapsam

Bu prompt `docs/modules/app-info.md` ile birebir şunları kurar:

1. Uygulama simgesi ve açılış görünümü.
2. S02 giriş ekranında yol çizimi.
3. S20 Gizlilik politikası; S19'da "Gizlilik politikası" ve "Hakkında".
4. Kök `README.md` ve eksik çeviri denetimi.

**Bu prompt'ta yoktur:** backend değişikliği, video, yeni ekran akışı, mağaza yayını.

Bu prompt hedef durumu tarif eder. Hedefin bir parçası zaten varsa yeniden yazma; kabul kriterini çalıştır,
uyuyorsa "zaten sağlanıyordu" yaz, uymuyorsa yalnızca farkı düzelt.

## 2. Girdi dokümanları

1. `docs/modules/app-info.md` (tüm bölümler)
2. `docs/05-ui-ux-guidelines.md` Bölüm 2, 7, 10, 11
3. `docs/08-deployment.md` Bölüm 6
4. `docs/07-coding-standards.md` ve `docs/prompts/README.md`
5. `docs/prompts/ekler/app_icon/` (`app_icon.svg`, `app_icon.png`, `app_icon_foreground.png`, `app_icon_monochrome.png`)
6. Kod: `login_screen.dart`, `register_screen.dart`, `auth_form.dart`, `splash_screen.dart`, `settings_screen.dart`, `guest_account_screen.dart`, `core/theme/`, Android `res/` klasörü

## 3. Kısıtlar

### 3.1 Sabit sürümler ve ayarlar

| Öğe | Değer |
|---|---|
| Yeni bağımlılık | Yalnızca `dev_dependencies`: `flutter_launcher_icons` (kararlı son sürüm; `pubspec.lock` ile sabitlenir). Uygulamaya giren bağımlılık yok |
| Uygulama sürümü | `1.0.0+2` |
| Simge zemini | `#0E1B2E` |
| Açılış zemini | Açık tema `#F1F4F9`, koyu tema `#0A1220` |
| Yol çizimi | 140 dp, 4 sn, bir kez |

### 3.2 Kararlar

| Konu | Karar |
|---|---|
| Simge üretimi | Dosyalar değiştirilmeden `mobile_app/assets/` altına kopyalanır; Android simgeleri `flutter_launcher_icons` ile üretilir (`adaptive_icon_background`, `adaptive_icon_foreground`, `adaptive_icon_monochrome`). iOS simgesi üretilmez |
| Uygulama içi dosya | Yalnızca `assets/app_icon.png` uygulama paketine eklenir; diğerleri simge üretimi içindir ve pakete girmez |
| Açılış görünümü | `launch_background.xml` ve `LaunchTheme` zemin rengi `values/colors.xml` ve `values-night/colors.xml` içinden gelir; siyah veya beyaz parlama olmaz |
| Yol çizimi | Tek seferlik `AnimationController` (döngü yok): test, pil ve erişilebilirlik için sonlu. `RepaintBoundary` içinde; form yeniden çizilmez |
| Gizleme | Koşullar `app-info.md` Bölüm 4; gizlenince yer tutmaz |
| Bilgi satırları | S19'daki satırlar misafire ve kullanıcıya açıktır; "Açık kaynak lisansları" `showLicensePage` ile |
| Kök README | Kısa tanıtım: ne yapar, temel özellikler, teknolojiler, klasörler, yerel çalıştırma bağlantıları (`backend/README.md`, `mobile_app/README.md`), doküman haritası, canlı mimari. Parola, kişisel bilgi ve canlı adres içermez |
| Çeviri denetimi | `app_tr.arb` ve `app_en.arb` anahtarları aynı; `app_en.arb` içinde Türkçe kalmış metin yok; kullanılmayan anahtar silinir |

### 3.3 YAPMA listesi

1. Video, Lottie, GIF veya animasyon paketi ekleme.
2. Simge dosyalarını yeniden çizme veya değiştirme.
3. S02 ve S03'teki form davranışını, doğrulamayı veya yönlendirmeyi değiştirme.
4. Gizlilik metnine `app-info.md` Bölüm 5'te olmayan bir iddia ekleme.
5. Sabit metin veya sabit renk yazma (çizim dahil).
6. Backend dosyalarını değiştirme; testlerde gerçek ağ kullanma; `key.properties` içeriğini okuma.
7. P06–P19 kabul davranışını bozma.

## 4. Adımlar

1. **[AJAN] Simge ve açılış görünümü**: Bölüm 3.2; S01'de `Icons.local_gas_station` yerine `assets/app_icon.png`.

2. **[AJAN] Yol çizimi**: `road_scene.dart` ve S02'ye eklenmesi.

3. **[AJAN] S20**: `privacy_policy_screen.dart`, metinler (TR ve EN); S03'teki bilgilendirme ve bağlantı.

4. **[AJAN] Hakkında**: `app_info.dart`, `about_section.dart`, S19 ve misafir akışı.

5. **[AJAN] Çeviri denetimi**: Bölüm 3.2.

6. **[AJAN] README ve sürüm**: kök `README.md`; `mobile_app/README.md` içinde `CONTACT_EMAIL` ve simge üretimi; `pubspec.yaml` sürümü.

7. **[AJAN] Testler**: `app-info.md` Bölüm 10. Mevcut testler geçmeye devam eder.

8. **[AJAN] Doğrulama**: Bölüm 5'teki komutları sırayla çalıştır, gerçek çıktıyı rapora işle. Canlı adresi ve iletişim e-postasını kullanıcıdan iste; rapora e-postayı yazma.

9. **[İNSAN] Telefonda deneme** (yeni APK eskisinin üzerine kurulur):
    1. Ana ekranda yeni simge; açılışta aynı simge, renk parlaması yok.
    2. Giriş ekranında araba yolu geçip iğnenin yanında durur; e-posta alanına dokununca çizim kaybolur, alanlar görünür.
    3. Kayıt ekranındaki bağlantı ve misafirken Ayarlar → Gizlilik politikası açılır.
    4. Hakkında'da sürüm 1.0.0; lisanslar açılır.
    5. Dil English ve koyu tema: giriş, gizlilik ve hakkında İngilizce ve okunur.
    6. Güncellemeden sonra oturum açık kalır, rota hesabı çalışır.

## 5. Kabul kriterleri

| K | Bağlı adım | Komut | Beklenen |
|---|---|---|---|
| K1 | 1–7 | `mobile_app/` içinde `flutter analyze` | `No issues found!` |
| K2 | 7 | `flutter test` | Başarısız 0; yeni test sayısı raporda |
| K3 | 1 | `cmp` ile `docs/prompts/ekler/app_icon/app_icon.png` ve `mobile_app/assets/app_icon.png` karşılaştırması; `ls android/app/src/main/res/mipmap-anydpi-v26` | Dosyalar aynı; `ic_launcher.xml` var |
| K4 | 2–4 | `grep -rnE "Colors\.\|Color\(0x" lib/features/app_info` ve `grep -rnE "Text\('[A-ZÇĞİÖŞÜa-zçğıöşü]" lib/features` | Yalnızca `Colors.transparent` (varsa); ikinci komutta eşleşme yok |
| K5 | 5 | İki `.arb` dosyasının anahtar karşılaştırması | Fark 0; anahtar sayısı raporda |
| K6 | 8 | `flutter build apk --release --dart-define=API_BASE_URL=<canlı adres> --dart-define=CONTACT_EMAIL=<e-posta>` ve `apksigner verify --print-certs` | APK oluşur; imza P19'daki ile aynı; boyut P19'dan en çok 2 MB fazla |
| K7 | 8 | `git status --short backend` | Değişiklik yok |
| K8 | 9 | Telefonda deneme (İNSAN) | Adım 9'daki altı madde beklenen gibi; raporda "bekliyor" olarak bırakılır |

## 6. Bitiş raporu

`docs/prompts/README.md` Bölüm 4 şablonuyla `docs/prompts/raporlar/P20_rapor.md`. Ek: yeni ve değişen dosya sayıları; test sayıları; APK boyutu; uygulamadaki toplam ekran sayısı ve listesi (S kodlarıyla).

## Sürüm notları

- v2 (2026-12-23): gizlilik metninde araç önerilerinin durumu netleştirildi (`app-info.md` Bölüm 5 kural 1).
- v1 (2026-12-23): ilk yazım.
