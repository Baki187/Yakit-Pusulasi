# P16 — Bildirimler (backend ve mobil; V14, S16)

| Alan | Değer |
|---|---|
| ID | P16 |
| Modül | Bildirimler (backend ve mobil) |
| Bağımlılık | P11, P12, P15 |
| Girdi dokümanları | docs/modules/notification.md, docs/modules/fuel.md (Bölüm 5 kural 3), docs/modules/vehicle.md (Bölüm 5 kural 6), docs/modules/route.md (Bölüm 5 kural 8), docs/04-database-design.md (Bölüm 4.7), docs/05-ui-ux-guidelines.md (Bölüm 2, 3, 4, 7), docs/07-coding-standards.md |
| Hedef | Yakıt fiyatı değişince ve araç önerisi sonuçlanınca ilgili kullanıcıya uygulama içi bildirim yazılır; kullanıcı zil simgesi ve S16 ile bildirimleri görür, okundu işaretler, siler ve fiyat bildirimlerini kapatabilir |

## 1. Amaç ve kapsam

Bu prompt bildirim modülünü backend ve mobilde `docs/modules/notification.md` ile birebir kurar:

1. V14 tabloları, fiyat ve öneri olaylarından bildirim üretimi, okuma ve tercih uçları, eski bildirimlerin temizliği.
2. Zil ve okunmamış rozeti, S16 Bildirimler ekranı, S19'da bildirim tercihi.

**Bu prompt'ta yoktur:** push bildirim (FR-NOTIF-02, 03), `device_tokens` tablosu, e-posta bildirimi.

Bu prompt hedef durumu tarif eder. Hedefin bir parçası zaten varsa yeniden yazma; kabul kriterini çalıştır,
uyuyorsa "zaten sağlanıyordu" yaz, uymuyorsa yalnızca farkı düzelt. `V1`–`V13` migration dosyalarına dokunulmaz.

## 2. Girdi dokümanları

1. `docs/modules/notification.md` (tüm bölümler)
2. `docs/modules/fuel.md` Bölüm 5 kural 3 (`FuelPriceChangedEvent`), `docs/modules/vehicle.md` Bölüm 5 kural 6 (öneri inceleme)
3. `docs/modules/route.md` Bölüm 5 kural 8 (bakım görevi)
4. `docs/04-database-design.md` Bölüm 4.7
5. `docs/05-ui-ux-guidelines.md` Bölüm 2, 3, 4, 7
6. `docs/07-coding-standards.md` ve `docs/prompts/README.md`
7. Kod: `FuelPriceService`, `VehicleSuggestionService`, `MaintenanceService`, `it/FuelPriceEventRecorder`; mobilde `core/navigation/home_shell.dart`, beş ana sekme ekranı, `settings_screen.dart`, `features/vehicle` (S07, S10), `features/fuel` (S11)

## 3. Kısıtlar

### 3.1 Sabit sürümler ve ayarlar

| Öğe | Değer |
|---|---|
| Yeni bağımlılık | Yok (backend ve mobil) |
| Migration | `V14__notifications.sql` (ilk satır `-- V14: Bildirimler`) |
| Bildirim saklama | 90 gün (servis sabiti) |
| Sayfa boyutu | Varsayılan 20, en çok 100 |
| Rozet yenileme aralığı | En sık 60 saniye |
| Silmede geri alma süresi | 4 saniye |

### 3.2 Kararlar

| Konu | Karar |
|---|---|
| Öneri olayı | `VehicleSuggestionService` onay ve rette `SuggestionReviewedEvent(suggestionId, userId, approved, brandName, modelName, trimId, adminNote)` yayınlar; `userId` boşsa yayınlamaz |
| Toplu yazım | Fiyat bildirimi tek `INSERT … SELECT DISTINCT` sorgusudur; kullanıcılar belleğe yüklenmez |
| Tercih satırı | Kayıt sırasında oluşturulmaz; satır yoksa varsayılan `true`. `PUT` satırı oluşturur veya günceller |
| Bakım sonucu | `MaintenanceResultDto`'ya `deletedNotifications` eklenir |
| Zilin yeri | S04'te uygulama çubuğu eklenmez; zil harita üstünde sağ üst köşede yuvarlak zeminle durur; harita kaynak gösterimini örtmez. Diğer dört sekmede uygulama çubuğunun eylemidir |
| Silme akışı | Öğe listeden hemen kalkar; süre dolunca veya ekrandan çıkınca `DELETE` gider. İstek başarısız olursa öğe geri gelir ve snackbar gösterilir |
| Yönlendirme | Onaylanan öneride S07, arama alanı marka ve model adıyla dolu açılır |
| Katalog araması | `TrimRepository` araması "marka model" birleşimini de eşler (ör. "Ford Focus") |
| Yüzde | İstemcide `(yeni − eski) / eski × 100`, 1 ondalık; yalnızca gösterim |

### 3.3 YAPMA listesi

1. Veritabanına, API'ye veya loga bildirim metni, kullanıcı adı ya da e-posta yazma.
2. Bildirim hatasının fiyat güncellemesini veya öneri incelemesini geri almasına izin verme.
3. Fiyat ve araç servislerini bildirim servisine doğrudan bağlama; yalnızca olay kullan.
4. Arka planda zamanlayıcıyla istek atma.
5. `Map<String, Object>` ile veri; mobilde sabit metin veya sabit renk; rol adına göre karar.
6. Yeni bağımlılık ekleme; testlerde gerçek ağ kullanma.
7. `V1`–`V13` dosyalarını değiştirme; P04–P15 kabul davranışını bozma.

## 4. Adımlar

1. **[AJAN] V14 migration** (`notification.md` Bölüm 3), entity ve repository'ler.

2. **[AJAN] Olaylar**: `SuggestionReviewedEvent` ve yayını; `NotificationEventListener` (`notification.md` Bölüm 5 kural 1–3, Bölüm 11 madde 2).

3. **[AJAN] Okuma ve tercih**: `NotificationService`, DTO'lar, mapper, iki controller (`notification.md` Bölüm 6); her metot `@PreAuthorize`.

4. **[AJAN] Bakım görevi**: 90 günden eski bildirimlerin silinmesi ve `deletedNotifications`. `backend/README.md` migration aralığı ve bakım bölümü güncellenir.

5. **[AJAN] Backend testleri**: `notification.md` Bölüm 10 birim listesi ve `it/NotificationIT` (N1–N9). Mevcut testler geçmeye devam eder.

6. **[AJAN] Mobil altyapı** (`lib/features/notification/`): modeller, `notification_api.dart`, `notification_providers.dart` (liste, okunmamış sayısı, tercih; oturum değişince temizlenir), `notification_text.dart`; `AppPermission`'a `NOTIFICATION_OWN_READ`.

7. **[AJAN] Zil**: `notification_bell.dart` ve beş sekmeye eklenmesi (Bölüm 3.2); sayının yenilenmesi `notification.md` Bölüm 5 kural 9.

8. **[AJAN] S16 ve S19**: `notifications_screen.dart` (`notification.md` Bölüm 4, Bölüm 3.2 silme ve yönlendirme); Ayarlar'da "Yakıt fiyatı bildirimleri" anahtarı (yalnızca yetki varken; hata olursa önceki değere döner). Tüm metinler `app_tr.arb` ve `app_en.arb`.

9. **[AJAN] Mobil testler**: `notification_text_test.dart`, `notification_bell_test.dart`, `notifications_screen_test.dart`, `settings_screen_test.dart` (tercih), `home_shell_test.dart` (misafirde zil ve istek yok); `notification.md` Bölüm 10 mobil listesi. Yeni ekranın 360 dp genişlik ve 1,3 metin ölçeğinde yerleşim testi. Mevcut testler geçmeye devam eder.

10. **[AJAN] Doğrulama**: Bölüm 5'teki komutları sırayla çalıştır, gerçek çıktıyı rapora işle. DB parolasını kullanıcıdan iste; hiçbir dosyaya, loga veya rapora yazma. Geçici değerler yalnızca komut oturumunda. Gerçek veritabanında veri silinmez.

11. **[İNSAN] Emülatör denemesi** (backend IntelliJ'de yeniden başlatılmış, `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080`):
    1. Deneme hesabında aktif yakıtı benzin olan bir araç olsun. Yönetici hesabıyla benzin fiyatını yükselt.
    2. Deneme hesabıyla gir: zilde "1"; S16'da "Benzine zam geldi", eski ve yeni fiyat.
    3. Bildirime dokun → Yakıt fiyatları ekranı; geri dönünce rozet yok.
    4. Ayarlar'da fiyat bildirimlerini kapat; yönetici fiyatı düşürsün → yeni bildirim gelmez. Tercihi aç.
    5. Deneme hesabından araç önerisi gönder, yönetici notla reddetsin → "Araç önerin reddedildi" ve not.
    6. Bir bildirimi kaydırarak sil, "Geri al" → geri gelir. "Tümünü okundu işaretle" çalışır.
    7. Misafirde zil yok. Dil English ve koyu tema: S16 İngilizce ve okunur.

## 5. Kabul kriterleri

| K | Bağlı adım | Komut | Beklenen |
|---|---|---|---|
| K1 | 1–4 | `backend/` içinde `mvn -q -DskipTests package` | Hatasız |
| K2 | 5 | Ortam değişkeni yokken `mvn test` | Başarısız 0; yeni test sayısı raporda |
| K3 | 5 | `TEST_*` değişkenleriyle `mvn verify -Pit` | `BUILD SUCCESS`; N1–N9 eşleme tablosu raporda |
| K4 | 1 | Gerçek veritabanına karşı uygulamayı başlat | `Successfully validated 14 migrations`; `users` ve `saved_routes` sayıları önce ve sonra aynı |
| K5 | 3.3 | `grep -rn "NotificationService\|NotificationRepository" backend/src/main/java/com/yolhesaplayici/service/FuelPrice*.java backend/src/main/java/com/yolhesaplayici/service/VehicleSuggestionService.java` ve `grep -rln "Map<String" backend/src/main/java --include=*Notification*.java` | Eşleşme yok |
| K6 | 6–9 | `mobile_app/` içinde `flutter analyze` ve `flutter test` | `No issues found!`; başarısız 0; yeni test sayısı raporda |
| K7 | 6–8 | `flutter build apk --debug --dart-define=API_BASE_URL=http://10.0.2.2:8080` | `Built build\app\outputs\flutter-apk\app-debug.apk` |
| K8 | 6–8 | `mobile_app/` içinde `grep -rnE "Colors\.\|Color\(0x" lib/features/notification` ve `grep -rnE "Text\('[A-ZÇĞİÖŞÜa-zçğıöşü]\|Timer.periodic" lib/features/notification` | Yalnızca `Colors.transparent` (varsa); ikinci komutta eşleşme yok |
| K9 | 10 | DB parolası ve geçici değerlerin repoda araması (`git grep -c -F "<değer>"`, değer basılmadan) | Hiçbiri bulunmaz |
| K10 | 11 | Emülatör denemesi (İNSAN) | Adım 11'deki yedi madde beklenen gibi; raporda "bekliyor" olarak bırakılır |

K3 ve K4 için veritabanı veya parola yoksa "çalıştırılmadı" yaz.

## 6. Bitiş raporu

`docs/prompts/README.md` Bölüm 4 şablonuyla `docs/prompts/raporlar/P16_rapor.md`. Ek: backend ve mobil için ayrı yeni ve değişen dosya sayıları; test sayıları; N1–N9 eşleme tablosu; veritabanındaki toplam tablo sayısı; uygulamadaki toplam ekran sayısı ve listesi (S kodlarıyla).

## Sürüm notları

- v2 (2026-12-22): zil biçimi, katalog araması ve `backend/README.md` güncellemesi netleştirildi.
- v1 (2026-12-22): ilk yazım.
