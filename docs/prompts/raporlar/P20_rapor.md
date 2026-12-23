# P20 Raporu
Tarih: 2026-12-23

Durum: **TAMAMLANDI.** K1–K8 geçti.

**v2 (aynı gün):** `app-info.md` Bölüm 5 kural 1 güncellendiği için "Verilerini silme" metni (TR ve EN) artık araç önerilerinin hesapla bağının kaldırıldığını da söylüyor. K1, K2 ve K6 bu değişiklikten sonra yeniden çalıştırıldı; tablodaki değerler son çalıştırmanındır.

## Adım sonuçları

| Adım | Sonuç (geçti / kaldı / atlandı) | Not |
|---|---|---|
| 1 Simge ve açılış görünümü | geçti | `flutter_launcher_icons` 0.14.4; açılış zemini `colors.xml` içinden; S01'de `assets/app_icon.png` |
| 2 Yol çizimi | geçti | `road_scene.dart`, S02'de uygulama adının üstünde |
| 3 S20 | geçti | TR ve EN metin; S03'te bilgilendirme ve bağlantı |
| 4 Hakkında | geçti | S19'da misafire ve kullanıcıya açık; misafir Hesap → Ayarlar yoluyla ulaşır |
| 5 Çeviri denetimi | geçti | Kullanılmayan tek anahtar `offlineBanner` silindi; `app_en.arb` içinde Türkçe kalmış metin yok (`languageTurkish` = "Türkçe" dil adıdır) |
| 6 README ve sürüm | geçti | Kök `README.md` yeni; sürüm `1.0.0+2` |
| 7 Testler | geçti | +20 test |
| 8 Doğrulama | geçti | Aşağıdaki tablo; iletişim e-postası kullanıcıdan alındı, yalnızca derleme komutuna verildi |
| 9 Telefonda deneme | geçti | [İNSAN] |

## Kabul kriterleri

| K | Komut | Beklenen | Gerçekleşen | Sonuç |
|---|---|---|---|---|
| K1 | `flutter analyze` | `No issues found!` | `No issues found!` | GEÇTİ |
| K2 | `flutter test` | Başarısız 0 | İki parça hâlinde: `+246` ve `+220`, ikisi de `All tests passed!`; toplam 466 (P19: 446; yeni 20) | GEÇTİ |
| K3 | `cmp` ve `ls mipmap-anydpi-v26` | Dosyalar aynı; `ic_launcher.xml` var | Dört simge dosyası da kaynakla aynı; `ic_launcher.xml` var | GEÇTİ |
| K4 | İki `grep` | Yalnızca `Colors.transparent` (varsa); ikincide eşleşme yok | İkisinde de eşleşme yok | GEÇTİ |
| K5 | `.arb` anahtar karşılaştırması | Fark 0 | Fark 0; 549 anahtar (önce 525: −1, +25) | GEÇTİ |
| K6 | `flutter build apk --release` (canlı adres ve `CONTACT_EMAIL` ile), `apksigner verify --print-certs` | APK oluşur; imza P19 ile aynı; en çok 2 MB büyür | Oluştu, 61.051.657 bayt (58,2 MB); P19'dan 777.164 bayt (0,74 MB) büyük. İmzalayan `CN=Yakit Pusulasi`, sertifika özeti P19 APK'sıyla aynı | GEÇTİ |
| K7 | `git status --short backend` | Değişiklik yok | Çıktı boş | GEÇTİ |
| K8 | Telefonda deneme (İNSAN) | Altı madde | Beklenen gibi | GEÇTİ |

- **K2:** Paket, süreyi kısaltmak için `--total-shards 2` ile bölünüp aynı anda çalıştırıldı; birlikte tüm testleri kapsar. Testler gerçek ağa çıkmaz.
- **K6:** Sürüm `1.0.0`, sürüm kodu 2. Üç işlemci mimarisinde de canlı adres gömülü, `10.0.2.2` yok; manifestte `usesCleartextTraffic` yok. Pakete `assets/` klasöründen yalnızca `app_icon.png` girdi. `key.properties` içeriği okunmadı.
- **v2 APK:** Üç mimaride de yeni silme metni TR ve EN olarak var, eski metin yok. Boyut v1 ile aynı. Sürüm kodu 2 olarak kaldı: v1 APK'sı dağıtılmadıysa artırmak gerekmez.
- APK: `mobile_app/build/app/outputs/flutter-apk/app-release.apk`.
- Giriş, gizlilik ve ayarlar ekranları açık (TR) ve koyu (EN) temada geçici bir görüntü testiyle çizilip gözle kontrol edildi; dosyaları silindi. Simge ve açılış görünümü cihazda veya emülatörde görülmedi.

### Yeni testler (20)

| Dosya | Test | Kapsam |
|---|---|---|
| `app_info_test.dart` | 11 | Sürüm eşitliği, S20 TR ve EN, e-posta boşken bölüm yok, e-posta ve bağlantı açma ve hataları, taşma, misafir yolu, S03 bağlantısı, Hakkında, S01 simgesi |
| `road_scene_test.dart` | 9 | 4 sn'de biter ve durur, animasyonlar kapalı, klavye, kısa ve yatay ekran, ekran okuyucu, S02 taşma |

### Ekranlar (30)

| Grup | Ekranlar |
|---|---|
| Giriş ve hesap (6) | S01 Açılış, S02 Giriş, S03 Kayıt, S17 Profil, S18 Parola değiştir, S21 Hesabı sil |
| Hesaplama (5) | S04 Ana ekran, S05 Adres arama, S06 Sonuç, S07 Araç seçimi, S11 Yakıt fiyatları |
| Kayıtlı veriler (10) | S08 Araçlarım, S09 Araç düzenle, S10 Araç öner, S12 Kayıtlı rotalar, S13 Rota detayı, S14 Yakıt defteri, S15 Yakıt kaydı, S16 Bildirimler, S19 Ayarlar, S20 Gizlilik politikası |
| Yönetim (9) | S22 Yönetim paneli, S23 Kullanıcılar, S24 Kullanıcı detayı, S25 Araç önerileri, S26 Katalog yönetimi, S27 Yakıt fiyatı güncelle, S28 Geçiş tarifeleri, S29 Denetim kaydı, S30 Uygulama ayarları |

S kodu olmayan üç yardımcı ekran sayıya dahil değildir: misafirin Hesap sekmesi ve S28'in iki tarife formu.

## Değişen ve oluşan dosyalar

**Yeni (24):** kök `README.md`; `app_info/` altında `privacy_policy_screen`, `about_section`, `road_scene`, `app_info`; `assets/` altında dört simge dosyası; `app_info_test`, `road_scene_test`; Android `res/`: `values/colors.xml`, `values-night/colors.xml`, `mipmap-anydpi-v26/ic_launcher.xml` ve üretilen on `drawable-*` görseli.

**Değişen (22):** `splash_screen`, `login_screen`, `register_screen`, `settings_screen`, `share_service`; `app_tr.arb`, `app_en.arb` ve üretilen üç `app_localizations*.dart`; `pubspec.yaml`, `pubspec.lock`, `mobile_app/README.md`; Android `res/`: iki `launch_background.xml`, iki `styles.xml`, beş `mipmap-*/ic_launcher.png`.

**v2 farkı (5):** `app_tr.arb`, `app_en.arb` ve üretilen üç `app_localizations*.dart`; hepsi yukarıdaki sayılara dahildir.

Bu rapor sayılara dahil değildir. `pubspec.lock` dosyasında mevcut paketlerin sürümü değişmedi; simge aracı ve onun bağımlılıkları eklendi. Commit atılmadı.

## Prompt'tan sapmalar ve sebepleri

1. **`share_service.dart` değişti:** Dışarı bağlantı açma işlevi (`openLink`) ve OpenStreetMap telif adresi, yeni ekranlar da kullansın diye herkese açık yapıldı. Davranışı aynıdır.
2. **Android 12 ve sonrası:** `LaunchTheme` içine `windowSplashScreenBackground` eklendi; bu sürümlerde açılışı sistem çizer. `NormalTheme` zemini de aynı renge bağlandı, yoksa açılış ile ilk kare arasında beyaz veya siyah görünebilirdi.
3. **"Kullanılabilir yükseklik" yorumu:** Sistem çubukları ve uygulama çubuğu çıkarıldıktan sonra kalan yükseklik alındı. 360×640 ekranda çizim bu yüzden görünmez.
4. **Kayıt sürerken S20 bağlantısı kapalıdır:** açık olsaydı kayıt bitince S03 yerine S20 kapanırdı.
5. **Simge payı:** Kaynak görsel güvenli alan payını içerdiği için aracın varsayılan %16 payı 0 yapıldı; yoksa simge küçük kalırdı.

## Açık sorular ve sorunlar

1. **Çözüldü (v2):** Gizlilik metni, hesap silinince araç önerilerinin kaldığını ve yalnızca hesapla bağının koptuğunu söylemiyordu.
2. **Uygulama içi tema seçimi:** Android açılış zemini telefonun temasını izler. Uygulamada telefondan farklı bir tema seçilirse açılıştan ilk ekrana geçişte renk değişir.
3. **İletişim e-postası APK'dan okunabilir:** Gizlilik ekranında zaten gösterilir; dağıtılan her APK'da bulunur.
4. **Kotlin uyarısı:** Derleme, bir eklentinin eski Kotlin Gradle yapısını kullandığını bildiriyor. APK'yı etkilemiyor; ileriki Flutter sürümlerinde eklenti güncellemesi gerekebilir.
5. **İndeks:** `docs/prompts/README.md` içindeki P20 durumu kural 8 gereği değiştirilmedi.
