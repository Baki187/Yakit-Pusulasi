# P11 — Yakıt Fiyatı Modülü (backend ve mobil; V11, S11, S27)

| Alan | Değer |
|---|---|
| ID | P11 |
| Modül | Yakıt fiyatı (backend ve mobil) |
| Bağımlılık | P09, P10 |
| Girdi dokümanları | docs/modules/fuel.md, docs/modules/calculation.md (Bölüm 4, 5 kural 6), docs/03-technical-architecture.md (zaman aşımı), docs/05-ui-ux-guidelines.md (Bölüm 2, 4, 6, 7), docs/07-coding-standards.md |
| Hedef | Yakıt fiyatı modülü backend ve mobilde `fuel.md` ile birebir hâle gelir (V11, okuma ve yönetim uçları, fiyat değişikliği olayı, isteğe bağlı otomatik kaynak, S11, S27); ayrıca misafir için özel fiyat alanı, mobil zaman aşımlarının belgedeki değerlere çekilmesi ve haritalarda OpenStreetMap kaynak gösterimi |

## 1. Amaç ve kapsam

Bu prompt yakıt fiyatı modülünü `docs/modules/fuel.md` ile birebir kurar: dört yakıt türü için ulusal fiyatın
okunması ve eskime uyarısı, yöneticinin fiyatları güncellemesi veya teyit etmesi, fiyat değişikliğinin bir
uygulama olayı olarak yayınlanması, isteğe bağlı otomatik fiyat kaynağı, S11 Yakıt fiyatları ve S27 Yakıt fiyatı
güncelle ekranları. Modül küçük olduğu için backend ve mobil aynı prompt'tadır.

Aynı prompt üç küçük mobil tamamlamayı da içerir: misafirin S04'te kendi yakıt fiyatını girebilmesi
(`fuel.md` Bölüm 4), API istemcisinin zaman aşımlarının `03-technical-architecture.md`'deki değerlere
çekilmesi ve tüm haritalarda OpenStreetMap kaynak gösterimi.

**Bu prompt'ta yoktur:** zam/indirim bildirimi (bildirim modülü olayı dinler), il bazlı fiyat (FR-FUEL-05, C
katmanı), `app_settings` ile eskime süresi (yönetim modülü; şimdilik `fuel.price.max-age-days`).

Bu prompt hedef durumu tarif eder. Hedefin bir parçası zaten varsa yeniden yazma; kabul kriterini çalıştır,
uyuyorsa "zaten sağlanıyordu" yaz, uymuyorsa yalnızca farkı düzelt. `V1`–`V10` migration dosyalarına dokunulmaz.

## 2. Girdi dokümanları

1. `docs/modules/fuel.md` (tüm bölümler)
2. `docs/modules/calculation.md` Bölüm 4 (S04 araç özeti satırı) ve Bölüm 5 kural 6 (fiyat seçimi)
3. `docs/03-technical-architecture.md` (mobil API istemcisi zaman aşımı değerleri)
4. `docs/05-ui-ux-guidelines.md` Bölüm 2, 4, 6, 7
5. `docs/07-coding-standards.md` ve `docs/prompts/README.md`
6. Kod: `FuelController`, `AdminController` (yakıt uçları), `FuelPriceService`, `FuelPrice*` DTO ve mapper; mobilde `features/fuel/`, `core/network/api_client.dart`, `features/calculation/` (S04, `route_map.dart`), `core/navigation/admin_shortcuts.dart`

## 3. Kısıtlar

### 3.1 Sabit sürümler ve ayarlar

| Öğe | Değer |
|---|---|
| Yeni bağımlılık | Yok (backend ve mobil) |
| Migration | `V11__fuel_prices_admin.sql` (ilk satır `-- V11: Yakıt fiyatı yönetimi`) |
| Ayarlar | `collectapi.base-url=${COLLECTAPI_URL:https://api.collectapi.com}`, `collectapi.key=${COLLECTAPI_KEY:}` (mevcut), `fuel.price.max-age-days=${FUEL_PRICE_MAX_AGE_DAYS:7}` (mevcut) |
| Zamanlanmış görev | `cron = "0 0 8 * * *"`, `zone = "Europe/Istanbul"` |
| Fiyat | `BigDecimal`, 0 < x ≤ 1000, en çok 3 ondalık |
| Mobil zaman aşımı | `connectTimeout` 60 sn, `receiveTimeout` 30 sn (`03-technical-architecture.md` ile aynı; değer `AppConfig`'te sabit) |
| Harita kaynak metni | "© OpenStreetMap katkıda bulunanlar" / "© OpenStreetMap contributors"; dokununca `https://www.openstreetmap.org/copyright` dış tarayıcıda açılır |

### 3.2 Kararlar

| Konu | Karar |
|---|---|
| Yönetim controller'ı | Yakıt uçları `AdminController`'dan `AdminFuelController`'a (`/api/admin/fuel`) taşınır; `AdminController` boş kalırsa silinir. Yollar `fuel.md` Bölüm 6 ile birebir |
| Güncelleme gövdesi | `PUT /api/admin/fuel/prices` gövdesi artık `{items: [...]}` (`FuelPriceUpdateRequestDto`); düz dizi kabul edilmez |
| Olay | `FuelPriceChangedEvent` bir `record`; `ApplicationEventPublisher` ile transaction içinde yayınlanır, dinleyiciler `@TransactionalEventListener(phase = AFTER_COMMIT)` kullanır. Bu prompt'ta üretimde dinleyici yoktur; testte sahte dinleyici olayı doğrular |
| Otomatik kaynak | `FuelPriceSyncService`; yanıt tipli sınıflara ayrıştırılır; `autoSyncEnabled` = anahtar dolu |
| S11 dosya adı | Mobilde `fuel_price_screen.dart` → `fuel_prices_screen.dart` (`fuel.md` Bölüm 2); sekme ve diğer girişler yeni ekranı açar |
| Kullanıcının S11'e erişimi | S04'te araç özeti altındaki "kullanılan fiyat" bilgisine ve S06'daki fiyat satırına dokununca S11 açılır |
| Misafir özel fiyat | S04'te kaydedilmemiş araç seçiliyken araç özetinin altında isteğe bağlı sayı alanı (0 < x ≤ 1000, birim seçili yakıta göre); doluysa istekte `vehicle.customFuelPrice`; form durumunda (`trip_form_provider`) tutulur, araç değişince temizlenir |
| Kaynak gösterimi | `route_map.dart` ve uygulamadaki diğer tüm `TileLayer` kullanan haritalarda `flutter_map`'in hazır kaynak gösterim widget'ı (`RichAttributionWidget` veya `SimpleAttributionWidget`) |

### 3.3 YAPMA listesi

1. Fiyat satırı ekleme veya silme; yalnızca dört sabit satır güncellenir.
2. Otomatik kaynağı anahtarsız çağırma; kodda sabit dış adres yazma.
3. `Map<String, Object>` ile istek veya dış servis yanıtı ayrıştırma.
4. Bildirim üretme (bildirim modülü işi); yalnızca olay yayınla.
5. Rol adına göre karar verme; yetki koduyla (`FUEL_PRICE_UPDATE`).
6. Mobilde sabit metin veya sabit renk; tüm metinler `app_tr.arb` / `app_en.arb`.
7. Testlerde gerçek ağ (CollectAPI dahil).
8. `V1`–`V10` dosyalarını değiştirme; P04–P10 kabul davranışını bozma.

## 4. Adımlar

1. **[AJAN] V11 migration** (`fuel.md` Bölüm 3) ve `FuelPrice` entity'ye `updatedBy` (`Long`).

2. **[AJAN] Backend servisleri**: `FuelPriceService` (okuma, `stale`, sabit sıra, güncelleme ve teyit `fuel.md` Bölüm 5 kural 2, olay kural 3, denetim kural 4); `FuelPriceSyncService` (kural 5, açılış ve zamanlanmış çalışma, elle tetikleme); `FuelSyncUnavailableException` → `503 FUEL_SYNC_UNAVAILABLE` (`GlobalExceptionHandler` ve testi).

3. **[AJAN] DTO, mapper, controller'lar**: `fuel.md` Bölüm 6 DTO'ları (Bean Validation, Türkçe mesajlar; tekrar eden tür denetimi sınıf düzeyinde); `FuelController` (`unit` alanı, geçersiz türde 404); `AdminFuelController`; her metot `@PreAuthorize`. `application.properties` ve `backend/README.md` / `.env.example`'a `COLLECTAPI_URL` (isteğe bağlı).

4. **[AJAN] Backend testleri**: birim (`fuel.md` Bölüm 10 birim listesi) ve entegrasyon `it/FuelPriceIT` (F1–F7; CollectAPI `@MockBean` veya sahte HTTP; olay için test dinleyicisi). Mevcut testler (`CalculationIT` dahil) geçmeye devam eder.

5. **[AJAN] Mobil modül** (`lib/features/fuel/`, `fuel.md` Bölüm 2): modeller, `fuel_api.dart`, provider'lar, `fuel_price_card.dart`, `stale_price_banner.dart`, S11 `fuel_prices_screen.dart`, S27 `admin_fuel_prices_screen.dart` (`fuel.md` Bölüm 4 davranışları), `admin_shortcuts.dart`'a S27 kısayolu (`FUEL_PRICE_UPDATE`). Eski fiyat ekranı ve modeli kaldırılır; `home_shell.dart` ve diğer girişler yeni ekrana bağlanır. `api_error_text.dart`'a `FUEL_SYNC_UNAVAILABLE`.

6. **[AJAN] S04 ve S06 eklemeleri**: misafir özel fiyat alanı ve S11'e geçişler (Bölüm 3.2).

7. **[AJAN] Zaman aşımı ve kaynak gösterimi**: `AppConfig`'te iki zaman aşımı sabiti ve `api_client.dart`'ta kullanımı; P06'daki açılış isteğinin 60 sn kuralı korunur; tüm haritalara kaynak gösterimi (Bölüm 3.2).

8. **[AJAN] Mobil testler**: `fuel_prices_screen_test.dart` (dört kart, birimler, eskime şeridi, göreli tarih), `admin_fuel_prices_screen_test.dart` (0 ve 4 ondalık doğrulaması, yalnızca değişen alanların `items`'a girmesi, otomatik düğmenin `autoSyncEnabled`'a göre görünmesi, `FUEL_SYNC_UNAVAILABLE` metni), `trip_form_provider_test.dart`'a misafir özel fiyatının istek gövdesine girmesi ve araç değişince temizlenmesi, `admin_shortcuts_test.dart`'a S27 kısayolu, `route_map` kaynak metninin görünmesi. Mevcut testler geçmeye devam eder.

9. **[AJAN] Dokümantasyon**: `docs/05-ui-ux-guidelines.md` Bölüm 6 tablosuna `FUEL_SYNC_UNAVAILABLE` satırı (`fuel.md` Bölüm 8 metni).

10. **[AJAN] Doğrulama**: Bölüm 5'teki komutları sırayla çalıştır, gerçek çıktıyı rapora işle. DB parolasını kullanıcıdan iste; hiçbir dosyaya, loga veya rapora yazma. Geçici değerler yalnızca komut oturumunda. Gerçek veritabanında veri silinmez.

11. **[İNSAN] Emülatör denemesi** (backend IntelliJ'de çalışırken):
    1. Misafir: Fiyatlar sekmesinde dört kart, birimler ve son güncelleme; fiyatlar eskiyse sarı şerit.
    2. Misafir: S04'te araç seçip "Kendi yakıt fiyatın" alanına bir değer gir, hesapla; S06'daki kullanılan fiyat girilen değer ve kaynak "özel".
    3. Yönetici hesabıyla: Hesabım → Yönetim → Yakıt fiyatı güncelle; benzin fiyatını değiştir, motorini aynı bırakıp teyit et, kaydet; S11'de iki türün tarihi yeni, eskime şeridi kalktı.
    4. Kullanıcı: S04'teki fiyat bilgisine dokununca S11 açılıyor.
    5. Haritada sağ altta OpenStreetMap kaynak metni; dokununca tarayıcıda telif sayfası.
    6. Dil English ve koyu tema: S11 ve S27 İngilizce ve okunur.

## 5. Kabul kriterleri

| K | Bağlı adım | Komut | Beklenen |
|---|---|---|---|
| K1 | 1–3 | `backend/` içinde `mvn -q -DskipTests package` | Hatasız |
| K2 | 4 | Ortam değişkeni yokken `mvn test` | Başarısız 0; yeni test sayısı raporda |
| K3 | 4 | `TEST_*` değişkenleriyle `mvn verify -Pit` | `BUILD SUCCESS`; F1–F7 eşleme tablosu raporda |
| K4 | 1 | Gerçek veritabanına karşı uygulamayı başlat | `Successfully validated 11 migrations`; `SELECT COUNT(*) FROM fuel_prices;` = 4; `users` sayısı önce ve sonra aynı |
| K5 | 3 | `grep -rnE "https?://" backend/src/main/java` ve `grep -rn "Map<String" backend/src/main/java/com/yolhesaplayici/service/FuelPrice*.java backend/src/main/java/com/yolhesaplayici/controller/*Fuel*.java` | Dış adres yok (izinli: paylaşılan bağlantı alan adı listesi); `Map<String` yok |
| K6 | 5–8 | `mobile_app/` içinde `flutter analyze` | `No issues found!` |
| K7 | 8 | `mobile_app/` içinde `flutter test` | Başarısız 0; yeni test sayısı raporda |
| K8 | 5–7 | `flutter build apk --debug --dart-define=API_BASE_URL=http://10.0.2.2:8080` | APK oluşur |
| K9 | 5, 7 | `grep -rnE "Colors\.\|Color\(0x" mobile_app/lib/features/fuel` ve `grep -rnE "Text\('[A-ZÇĞİÖŞÜa-zçğıöşü]" mobile_app/lib/features/fuel`; `grep -rn "TileLayer" mobile_app/lib` ile her haritada kaynak gösterimi | Sabit renk ve metin yok; her `TileLayer` kullanılan dosyada kaynak gösterimi var |
| K10 | 10 | DB parolası ve geçici değerlerin repoda araması (`git grep -c -F "<değer>"`, değer basılmadan) | Hiçbiri bulunmaz |
| K11 | 11 | Emülatör denemesi (İNSAN) | Adım 11'deki altı madde; raporda "bekliyor" olarak bırakılır |

K3–K4 için veritabanı veya parola yoksa "çalıştırılmadı" yaz.

## 6. Bitiş raporu

`docs/prompts/README.md` Bölüm 4 şablonuyla `docs/prompts/raporlar/P11_rapor.md`. Ek: backend ve mobil için ayrı yeni, değişen ve silinen dosya sayıları; test sayıları; F1–F7 eşleme tablosu; uygulamadaki toplam ekran sayısı ve listesi (S kodlarıyla).

## Sürüm notları

- v1 (2026-12-22): ilk yazım.
