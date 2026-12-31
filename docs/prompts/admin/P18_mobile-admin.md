# P18 — Mobil yönetim paneli (S22, S23, S24, S29, S30)

| Alan | Değer |
|---|---|
| ID | P18 |
| Modül | Yönetim (mobil) |
| Bağımlılık | P16, P17 |
| Girdi dokümanları | docs/modules/admin.md, docs/security/authorization.md (Bölüm 1, 4, 5), docs/security/authentication.md (Bölüm 5), docs/05-ui-ux-guidelines.md (Bölüm 2, 3, 4, 7), docs/07-coding-standards.md |
| Hedef | Yetkili kullanıcı tek bir panelden istatistikleri görür, kullanıcıları yönetir, denetim kaydını inceler ve uygulama ayarlarını değiştirir; araç ve durak sınırları uygulamanın her yerinde sunucudan okunur |

## 1. Amaç ve kapsam

Bu prompt yönetim modülünün mobil bölümünü `docs/modules/admin.md` ile birebir kurar:

1. S22 Yönetim paneli, S23 Kullanıcılar, S24 Kullanıcı detayı, S29 Denetim kaydı, S30 Uygulama ayarları.
2. Hesabım'daki yönetim girişlerinin tek girişte toplanması.
3. Araç ve durak sınırlarının `app-config` ucundan okunması.
4. S27'de fiyat değişikliğinin kullanıcılara bildirileceği bilgisi.

**Bu prompt'ta yoktur:** backend değişikliği, kullanıcı silme, denetim kaydını dışa aktarma.

Bu prompt hedef durumu tarif eder. Hedefin bir parçası zaten varsa yeniden yazma; kabul kriterini çalıştır,
uyuyorsa "zaten sağlanıyordu" yaz, uymuyorsa yalnızca farkı düzelt.

## 2. Girdi dokümanları

1. `docs/modules/admin.md` (Bölüm 2–10)
2. `docs/security/authorization.md` Bölüm 1 (yetkiler ve yönetim kuralları), 4 (olay adları), 5 (hata kodları); `docs/security/authentication.md` Bölüm 5 (hata kodları)
3. `docs/05-ui-ux-guidelines.md` Bölüm 2, 3, 4, 7
4. `docs/07-coding-standards.md` ve `docs/prompts/README.md`
5. Kod: `core/navigation/admin_shortcuts.dart`, `features/auth/screens/profile_screen.dart`, `permission_provider.dart`, `core/widgets/` (`permission_gate`, `async_state_view`, `confirm_dialog`, `date_field`), `features/fuel/screens/admin_fuel_prices_screen.dart`, `TripForm.maxStops` ve `maxVehiclesPerUser` kullanımları
6. Backend DTO'ları: `AdminStatsDto`, `AdminUserSummaryDto`, `AdminUserDetailDto`, `AuditLogDto`, `AdminSettingDto`, `AppConfigDto`

## 3. Kısıtlar

### 3.1 Sabit sürümler ve ayarlar

| Öğe | Değer |
|---|---|
| Yeni bağımlılık | Yok |
| Sayfa boyutu | 20 |
| Arama gecikmesi | 400 ms |
| İstatistik dönemi | 7 ve 30 gün; açılışta 30 |
| Sınır varsayılanları | Araç 5, durak 8 (yalnızca `app-config` alınamazsa) |

### 3.2 Kararlar

| Konu | Karar |
|---|---|
| Giriş | Hesabım'da "Yönetim paneli" satırı, kullanıcının en az bir yönetim yetkisi varsa görünür. Kısayollar S22'dedir: Kullanıcılar, Araç önerileri, Katalog, Yakıt fiyatları, Geçiş ücretleri, Denetim kaydı, Uygulama ayarları (`adminShortcutsFor`) |
| İstatistik bölümü | Yalnızca `STATS_VIEW` ile gösterilir ve istenir; alınamazsa kısayollar yine kullanılır |
| Grafik | Kendi bileşeni: gün başına bir çubuk, en yüksek değere göre ölçekli; ilk, orta ve son tarih etiketi. Çubuğa dokununca gün ve sayı görünür. 360 dp'de 30 çubuk taşmaz. Tüm değerler 0 ise "Henüz veri yok" |
| Kullanıcı işlemi | Başarılı işlemden sonra detay ve liste yenilenir. `409 LAST_SUPER_ADMIN` ve `403` kendi mesajıyla gösterilir |
| İzinsiz hedef | Kendi hesabı, `SUPER_ADMIN` hedef ve `ROLE_ASSIGN` yetkisi olmayan yöneticinin gördüğü `ADMIN` hedef için işlem düğmesi yerine kısa açıklama. Hedefin rolü veri olarak değerlendirilir; oturumdaki kullanıcı için rol adı değil yetki kodu kullanılır |
| Denetim metni | Olay, hedef türü, işlem, rol, yakıt ve ayar kodlarının her biri yerelleştirilir; tanınmayan kod olduğu gibi yazılır. Uygulama çökmez |
| Tarih filtresi | Başlangıç ve bitiş `date_field` ile; başlangıç bitişten sonraysa istek atılmaz, alan uyarısı gösterilir |
| Ayar kaydı | Kaydedince `app-config` ve ayar listesi yenilenir; değişen sınır uygulama yeniden başlatılmadan geçerlidir |
| Sınırlar | `app_config_provider.dart` tek kaynaktır; `TripForm.maxStops` ve `maxVehiclesPerUser` sabitleri kaldırılır. Yanıt gelene kadar ve hatada varsayılan kullanılır, hata gösterilmez |
| S27 bilgisi | Formun üstünde: "Fiyatı değişen yakıtı kullananlara bildirim gönderilir." |

### 3.3 YAPMA listesi

1. Oturumdaki kullanıcının rol adına göre ekran veya düğme gösterme; yalnızca yetki kodu kullan.
2. Kullanıcı engelleme ve rol değişikliğini onay penceresi olmadan gönderme.
3. Kullanıcı e-postasını veya denetim kaydını cihaza kaydetme ya da loga yazma.
4. Sabit metin, sabit renk veya yeni bağımlılık ekleme.
5. Backend dosyalarını değiştirme; testlerde gerçek ağ kullanma.
6. P06–P16 kabul davranışını bozma.

## 4. Adımlar

1. **[AJAN] Altyapı** (`lib/features/admin/`): modeller, `admin_api.dart`, `admin_providers.dart` (oturum değişince temizlenir); `AppPermission`'a `USER_VIEW`, `USER_BLOCK`, `STATS_VIEW`, `ROLE_ASSIGN`, `AUDIT_VIEW`, `SETTINGS_EDIT`.

2. **[AJAN] Uygulama sınırları**: `core/config/app_config_provider.dart` ve sabitlerin kaldırılması (Bölüm 3.2).

3. **[AJAN] S22 ve giriş**: `admin_home_screen.dart`, `stat_card.dart`, `daily_calculations_chart.dart`, `top_vehicles_list.dart`; `admin_shortcuts.dart` ve Hesabım güncellemesi.

4. **[AJAN] S23 ve S24**: `admin_users_screen.dart`, `admin_user_detail_screen.dart`.

5. **[AJAN] S29**: `audit_log_screen.dart` ve olay metinleri.

6. **[AJAN] S30 ve S27 bilgisi**: `app_settings_screen.dart`; `admin_fuel_prices_screen.dart` bilgi satırı. Tüm metinler `app_tr.arb` ve `app_en.arb`.

7. **[AJAN] Testler**: `admin.md` Bölüm 10 mobil listesi; her ekran için yükleniyor, boş, hata ve dolu durum; beş yeni ekranın 360 dp genişlik ve 1,3 metin ölçeğinde yerleşimi. Mevcut testler geçmeye devam eder.

8. **[AJAN] Doğrulama**: Bölüm 5'teki komutları sırayla çalıştır, gerçek çıktıyı rapora işle.

9. **[İNSAN] Emülatör denemesi** (backend IntelliJ'de yeniden başlatılmış, `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080`):
    1. SUPER_ADMIN ile Hesabım → "Yönetim paneli": kartlar, grafik, en çok kullanılan araçlar ve yedi kısayol. 7 gün seçilince grafik değişir.
    2. Kullanıcılar: deneme hesabını ara, detayını aç, engelle → bu hesapla giriş yapılamaz. Engeli kaldır → giriş yapılır.
    3. Deneme hesabını ADMIN yap ve onunla gir: panel var; Denetim kaydı, Uygulama ayarları ve rol seçimi yok. Sonra yeniden USER yap.
    4. Denetim kaydı: önceki adımların olayları görünür; olay türü filtresi çalışır.
    5. Uygulama ayarları: araç sınırını 1 yap → iki araçlı veya bir araçlı hesapta "Araç ekle" kapanır. Aralık dışı değer (0) kaydedilmez. Sınırı yeniden 5 yap.
    6. Deneme hesabı USER iken Hesabım'da yönetim girişi yok.
    7. Dil English ve koyu tema: panel ve denetim kaydı İngilizce ve okunur.

## 5. Kabul kriterleri

| K | Bağlı adım | Komut | Beklenen |
|---|---|---|---|
| K1 | 1–7 | `mobile_app/` içinde `flutter analyze` | `No issues found!` |
| K2 | 7 | `flutter test` | Başarısız 0; yeni test sayısı raporda |
| K3 | 1–6 | `flutter build apk --debug --dart-define=API_BASE_URL=http://10.0.2.2:8080` | `Built build\app\outputs\flutter-apk\app-debug.apk` |
| K4 | 2 | `grep -rnE "maxVehiclesPerUser = [0-9]\|maxStops = [0-9]" lib` | Yalnızca `core/config/app_config_provider.dart` veya eşleşme yok |
| K5 | 3–6 | `grep -rnE "Colors\.\|Color\(0x" lib/features/admin` ve `grep -rnE "Text\('[A-ZÇĞİÖŞÜa-zçğıöşü]" lib/features/admin` | Yalnızca `Colors.transparent` (varsa); ikinci komutta eşleşme yok |
| K6 | 3.3 | `grep -rnE "profile\.role ?(==\|!=)" lib` | Eşleşme yok |
| K7 | 8 | `git status --short backend` | Bu prompt'tan kaynaklanan değişiklik yok |
| K8 | 9 | Emülatör denemesi (İNSAN) | Adım 9'daki yedi madde beklenen gibi; raporda "bekliyor" olarak bırakılır |

## 6. Bitiş raporu

`docs/prompts/README.md` Bölüm 4 şablonuyla `docs/prompts/raporlar/P18_rapor.md`. Ek: yeni ve değişen dosya sayıları; test sayıları; yetki → görünen giriş tablosu; uygulamadaki toplam ekran sayısı ve listesi (S kodlarıyla).

## Sürüm notları

- v1 (2026-12-22): ilk yazım.
