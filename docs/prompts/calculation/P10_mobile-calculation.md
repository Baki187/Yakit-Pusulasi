# P10 — Mobil Hesaplama ve Adres (S04, S05, S06)

| Alan | Değer |
|---|---|
| ID | P10 |
| Modül | Hesaplama ve adres (mobil) |
| Bağımlılık | P08, P09 |
| Girdi dokümanları | docs/modules/calculation.md, docs/modules/vehicle.md (Bölüm 4), docs/05-ui-ux-guidelines.md (Bölüm 2.2, 3, 4, 6, 7, duyarlı yerleşim), docs/07-coding-standards.md |
| Hedef | Hesaplama modülünün mobil tarafı `calculation.md` ile birebir hâle gelir: yeni S04 Hesapla (en çok 8 ara durak, kişi sayısı, gidiş-dönüş, araç özeti), S05 Adres arama (son aramalar, haritadan seçim, konumum), S06 Sonuç (döküm, kişi başı, CO₂, paylaşma, Google Maps / Yandex'te açma); paylaşılan konumun varış noktası olması; P09'un yeni API biçimi |

## 1. Amaç ve kapsam

Bu prompt hesaplama ve adres modülünün mobil tarafını `docs/modules/calculation.md` ile **birebir** kurar:
en çok 8 ara duraklı S04 Hesapla, S05 Adres arama ve S06 Sonuç ekranları, paylaşılan konumun varış noktası
olması ve P09'daki API biçimi. Modülün yerine geçen eski dosyalar (farklı adlarla) varsa kaldırılır.

**Bu prompt'ta yoktur:** backend değişikliği, rota kaydetme (S06'daki "Kaydet" kayıtlı rotalar modülünde
eklenir), geçiş ücreti gösteriminin içeriği (alanlar boş geldiği için "henüz dahil değil" notu gösterilir),
yakıt fiyatı ekranı S11 (yakıt fiyatı modülü), FR-CALC-11 ve 12.

Bu prompt hedef durumu tarif eder. Hedefin bir parçası zaten varsa yeniden yazma; kabul kriterini çalıştır,
uyuyorsa "zaten sağlanıyordu" yaz, uymuyorsa yalnızca farkı düzelt.

## 2. Girdi dokümanları

1. `docs/modules/calculation.md` (Bölüm 2 mobil dosyalar, 4 ekranlar, 5 kurallar, 6 API ve DTO alanları, 8 hata kodları, 10 mobil testler)
2. `docs/modules/vehicle.md` Bölüm 4 (S07 ile geçiş) ve P08'in `selectedVehicleProvider`'ı
3. `docs/05-ui-ux-guidelines.md` Bölüm 2.2, 3 (sekme ve akışlar), 4 (durumlar, sunucu uyanıyor), 6 (hata metinleri), 7 (renk rolleri, toplam tutar tipografisi, grafik serileri), duyarlı yerleşim bölümü
4. `docs/07-coding-standards.md` ve `docs/prompts/README.md`
5. Mevcut kod: `features/map/` (harita ekranı, adres arama çubuğu, paylaşım dinleyicisi), `features/fuel/screens/route_result_screen.dart` (eski sonuç ekranı), `core/services/geocoding_service.dart`, `core/models/models.dart` içindeki hesaplama modelleri, `core/navigation/home_shell.dart`

## 3. Kısıtlar

### 3.1 Sabit sürümler ve ayarlar

| Öğe | Değer |
|---|---|
| Yeni paketler | `share_plus` (paylaşım), `url_launcher` (harita uygulamasında açma). Ekleme anındaki en güncel kararlı sürüm, `pubspec.yaml`'da `^` ile; sürümler raporda |
| Diğer paketler | Mevcut: `flutter_map`, `latlong2`, `geolocator`, `receive_sharing_intent`, `shared_preferences`, `intl`. `geocoding` paketi kullanılmıyorsa kaldırılır (adres işlemleri backend üzerinden) |
| Ara durak | En çok 8 |
| Kişi sayısı | 1–9, varsayılan 1 |
| Adres arama | En az 2 karakter, 500 ms gecikme; eski istek sonucu yeni sonucu ezmez |
| Son aramalar | Cihazda `shared_preferences` anahtarı `recent_searches`, en çok 10 (etiket ve koordinat); "Temizle" ile silinir |
| Harita | OSM karo adresi P03'teki gibi; işaretler numaralı (B, 1…8, V); rota çizgisi gidiş vurgu rengi, dönüş ikinci grafik rengi |
| Sayı biçimi | `intl` `NumberFormat`, uygulama diline göre (`tr`: `1.871,03 ₺`, `en`: `₺1,871.03`); mesafe 1 ondalık, yakıt 2 ondalık |
| Google Maps bağlantısı | `https://www.google.com/maps/dir/?api=1&origin=LAT,LON&destination=LAT,LON&waypoints=LAT,LON\|LAT,LON&travelmode=driving` |
| Yandex bağlantısı | `https://yandex.com.tr/harita/?rtext=LAT,LON~LAT,LON~...&rtt=auto` |

### 3.2 Kararlar

| Konu | Karar |
|---|---|
| Form durumu | `trip_form_provider.dart` (Riverpod `Notifier`): başlangıç, duraklar, varış (her biri `GeoPoint` + etiket), gidiş-dönüş, kişi sayısı. Sekme değişince kaybolmaz; uygulama kapanınca saklanmaz |
| Araç girdisi | `selectedVehicleProvider` kaydedilmiş araçsa `{userVehicleId}`, kaydedilmemiş (misafir) seçimse `{trimId, activeFuelType}` gönderilir |
| Hesapla sonrası | Başarıda S06 açılır (push); S04 haritasında son rota çizili kalır. Form değişince haritadaki eski rota silinir |
| Paylaşılan konum | `lib/features/calculation/services/shared_location_listener.dart`: uygulama açıkken veya paylaşımla açılınca bağlantıyı `resolve-shared-link` ile çözer, varış noktasına yazar ve Hesapla sekmesine geçer. Çözülemezse snackbar. `map_screen.dart`'taki mevcut dinleyici buraya taşınır |
| Konumum | `geolocator` ile izin istenir; reddedilirse "Konum izni yok; noktayı aramayla veya haritadan seçebilirsin" ipucu, kalıcı reddedilmişse ayarları açma eylemi. Konum yalnızca o an kullanılır, saklanmaz |
| Haritada uzun basma | Alt sayfa: "Başlangıç yap / Durak ekle / Varış yap"; etiket `GET /api/geocode/reverse` ile doldurulur, yanıt gelene kadar koordinat gösterilir |
| Durak sıralama | `ReorderableListView` (sürükleme tutamacı); başlangıç ve varış sabit, yalnızca duraklar sıralanır; "Başlangıç ile varışı değiştir" düğmesi |
| Geçiş ücreti satırı | `tollsIncluded=false` iken "Geçiş ücretleri henüz hesaba dahil değil" notu; `true` olduğunda (geçiş modülü) liste ve "tahmini" rozeti — widget her iki durumu destekler |
| Eski dosyalar | Yeni ekranlar çalışınca `features/map/` klasörü, `route_result_screen.dart`, `core/services/geocoding_service.dart` ve `core/models/models.dart` içindeki hesaplama modelleri kaldırılır; `home_shell.dart` Hesapla sekmesi `CalculateScreen`'i açar |

### 3.3 YAPMA listesi

1. Backend'e dokunma.
2. Konum, adres veya rotayı sunucuya hesaplama isteği dışında gönderme; loglama (`print`/`debugPrint` dahil).
3. Backend `message` metnini gösterme; hata kodları `apiErrorText` ile.
4. Ekranlarda sabit metin veya sabit renk (`Colors.*`, `Color(0x...)`; `Colors.transparent` hariç).
5. Doğrudan Nominatim veya OSRM'e istek atma; tüm adres ve rota işlemleri backend üzerinden.
6. Henüz olmayan özellik için düğme gösterme ("Kaydet" yok).
7. Testlerde gerçek ağ, gerçek konum veya gerçek `url_launcher`/`share_plus` çağrısı (sahte uygulamalar enjekte edilir).

## 4. Adımlar

1. **[AJAN] Paketler**: `share_plus`, `url_launcher` eklenir; kullanılmıyorsa `geocoding` kaldırılır. Android için `AndroidManifest.xml`'e `https` bağlantıları açabilmek üzere gerekli `<queries>` girdisi eklenir.

2. **[AJAN] Modeller** (`lib/features/calculation/models/`, her model kendi dosyasında): `GeoPoint` (lat, lon, label), `RouteCostRequest` (`toJson`, `calculation.md` Bölüm 6 alanları), `RouteCostResult` (yanıtın tamamı: `legs`, mesafeler, süre, `fuel`, maliyetler, `tolls`, `tollsIncluded`, kişi başı, CO₂, `vehicle`), `RouteLeg`, `GeocodeResult`; gereken alt modeller (`FuelUsage`, `TollItem`, `RouteVehicleSummary`) kendi dosyalarında.

3. **[AJAN] Servisler** (`lib/features/calculation/services/`, `dioProvider`'dan `Dio`):
   - `calculation_api.dart`: `calculate(RouteCostRequest)`.
   - `geocoding_api.dart`: `search(q, lang)`, `reverse(lat, lon, lang)`, `resolveSharedLink(url)`.
   - `share_service.dart`: paylaşım metni oluşturma (yerelleştirilmiş, Bölüm 4.6) ve harita bağlantıları (Bölüm 3.1); `share_plus` ve `url_launcher` soyut arayüz arkasında (testte sahte).
   - `recent_searches_store.dart`.
   - `shared_location_listener.dart` (Bölüm 3.2).

4. **[AJAN] Provider'lar** (`lib/features/calculation/providers/`): `trip_form_provider.dart`, `calculation_provider.dart` (istek durumu: boş, yükleniyor, sonuç, hata; 5 sn aşılınca "sunucu uyanıyor" bayrağı), `geocoding_providers.dart` (arama, gecikme ve iptal).

5. **[AJAN] Widget'lar** (`lib/features/calculation/widgets/`): `trip_points_editor.dart` (başlangıç, duraklar, varış; ekle/sil/sırala; 8'de "Durak ekle" devre dışı ve açıklama), `vehicle_summary_tile.dart` (seçili araç adı, yakıt rozeti, etkin tüketim; dokununca S07; girişli kullanıcıda "Araçlarım" kısayolu), `route_map.dart` (işaretler, bacak çizgileri, rotaya sığdırma), `cost_breakdown_card.dart`, `estimated_badge.dart`.

6. **[AJAN] Ekranlar** (`calculation.md` Bölüm 4 tablosu birebir):
   6.1. **S04 `calculate_screen.dart`**: dar ekranda harita üstte, form altta (kaydırılabilir kart); ≥ 600 dp'de form solda, harita sağda. "Hesapla" başlangıç, varış ve araç seçili değilken devre dışı; tıklanınca düğmede gösterge. Hatalar: `ROUTE_NOT_FOUND` formun üstünde hata şeridi; `ROUTING_UNAVAILABLE` ve ağ hatası "Tekrar dene"li şerit; `TOO_MANY_REQUESTS`, `FUEL_PRICE_MISSING` snackbar; `INVALID_REQUEST` (ör. aynı nokta) şerit.
   6.2. **S05 `address_search_screen.dart`**: hangi noktanın seçildiği başlıkta (Başlangıç / Durak n / Varış); arama, sonuç listesi, "Konumum", "Haritadan seç" (ortada sabit işaret, "Bu noktayı seç"), son aramalar ve "Temizle". `GEOCODING_UNAVAILABLE` "Tekrar dene"li hata; boş: "Sonuç bulunamadı".
   6.3. **S06 `result_screen.dart`**: üstte büyük toplam (`displayMedium`, ağırlık 800, vurgu rengi), altında kişi başı (kişi sayısı > 1 ise); döküm kartı (yakıt, geçiş satırı Bölüm 3.2, toplam); mesafe çubuğu (şehir içi / otoyol oranı, renk + etiket); süre; yakıt miktarı (L veya kWh; PHEV'de iki ayrı satır); CO₂ ("tahmini"; elektrikte "Egzoz salınımı yok"); kullanılan fiyat, kaynağı (özel / güncel) ve tarihi; eskime uyarısı (`priceStale`) sarı uyarı şeridi; gidiş ve dönüş ayrı satırlar; rota haritası; eylemler: Paylaş, Google Maps'te aç, Yandex Haritalar'da aç (açılamazsa snackbar).
   6.4. Paylaşım metni (TR örneği; EN karşılığı `app_en.arb`'da):
   ```
   Yakıt Pusulası · Kadıköy → Bolu → Kızılay (gidiş-dönüş)
   Mesafe: 870,9 km · Süre: 9 sa 12 dk
   Yakıt: 44,54 L · 1.871,03 ₺
   Geçiş ücretleri: henüz dahil değil
   Toplam: 1.871,03 ₺ · Kişi başı: 623,68 ₺ (3 kişi)
   Araç: Ford Focus 1.6 (LPG)
   ```

7. **[AJAN] Gezinme ve temizlik**: `home_shell.dart` Hesapla sekmesi `CalculateScreen`; uygulama kökünde `shared_location_listener` başlatılır; Bölüm 3.2'deki eski dosyalar kaldırılır; kalan importlar düzeltilir.

8. **[AJAN] Hata metinleri ve yerelleştirme**: `api_error_text.dart`'ta `ROUTE_NOT_FOUND`, `ROUTING_UNAVAILABLE`, `GEOCODING_UNAVAILABLE`, `FUEL_PRICE_MISSING` (metinler `05` Bölüm 6). S04, S05, S06 ve paylaşım metninin tüm metinleri `app_tr.arb` ve `app_en.arb` anahtarı.

9. **[AJAN] Testler** (`test/`, sahte HTTP adaptörü, sahte konum, sahte paylaşım ve bağlantı açıcı):
   - `trip_form_provider_test.dart`: 8 durak sınırı, sıralama, başlangıç–varış değiştirme, istek gövdesi (kayıtlı araçta `userVehicleId`, misafirde `trimId` + `activeFuelType`; `stops`, `roundTrip`, `passengerCount`).
   - `calculate_screen_test.dart`: "Hesapla" etkinlik koşulu; `ROUTE_NOT_FOUND` şeridi; 5 sn sonra "Sunucu uyanıyor" metni (sahte gecikme, `fakeAsync`).
   - `address_search_screen_test.dart`: 1 karakterde istek yok, 2 karakterde gecikmeden sonra tek istek; son aramalar listesi ve temizleme; `GEOCODING_UNAVAILABLE` metni.
   - `result_screen_test.dart`: `tollsIncluded=false` notu; kişi başı yalnızca kişi > 1'de; PHEV'de iki miktar; eskime şeridi; TR ve EN sayı biçimi.
   - `share_service_test.dart`: paylaşım metni (TR ve EN) ve iki harita bağlantısının biçimi (durakların sırası ve ayırıcılar).
   - Mevcut testler geçmeye devam eder; eski ekranlara ait testler yeni ekranlara uyarlanır veya kaldırılır (raporda listelenir).

10. **[AJAN] Doğrulama**: Bölüm 5'teki komutları sırayla çalıştır, gerçek çıktıyı rapora işle.

11. **[İNSAN] Emülatör denemesi** (backend IntelliJ'de çalışırken, `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080`):
    1. Misafir: Başlangıç "Kadıköy", Varış "Kızılay" (aramayla); bir araç seç; Hesapla → S06 açılır; toplam, mesafe, şehir içi/otoyol çubuğu, CO₂ görünür; geçiş notu "henüz dahil değil".
    2. Bir ara durak ekle (Bolu), gidiş-dönüşü aç, kişi sayısı 3 → yeniden hesapla: dönüş satırı ve kişi başı tutar görünür.
    3. Haritaya uzun bas → "Durak ekle"; durakları sürükleyerek sırala; 8 durakta ekleme kapanır.
    4. "Konumum": emülatörün konumu (Extended controls → Location) başlangıç olur; izni reddedince ipucu çıkar.
    5. Girişli kullanıcı: S09'da yüzde +10 girilmiş araçla hesapla; S06'daki tüketim değeri düzeltilmiş değer.
    6. Paylaş (metin), Google Maps'te aç, Yandex'te aç (tarayıcıda açılması yeterli).
    7. Dil English ve koyu tema: S04, S05, S06 İngilizce ve okunur; sayı biçimi İngilizce.

## 5. Kabul kriterleri

| K | Bağlı adım | Komut (`mobile_app/` içinde) | Beklenen |
|---|---|---|---|
| K1 | 1, 8 | `flutter pub get` ve `flutter gen-l10n` | Hatasız |
| K2 | 1–9 | `flutter analyze` | `No issues found!` |
| K3 | 9 | `flutter test` | Başarısız 0; toplam ve yeni test sayısı raporda |
| K4 | 1–8 | `flutter build apk --debug --dart-define=API_BASE_URL=http://10.0.2.2:8080` | `Built build\app\outputs\flutter-apk\app-debug.apk` |
| K5 | 7 | `ls lib/features/map lib/features/fuel/screens/route_result_screen.dart lib/core/services/geocoding_service.dart` ve `grep -nE "class (RouteCost\|RouteLeg)" lib/core/models/models.dart` | Dosyalar yok; grep eşleşmesi yok |
| K6 | 3 | `grep -rnE "nominatim\|osrm\|project-osrm" lib --include=*.dart` | Eşleşme yok |
| K7 | 6 | `grep -rnE "Colors\.\|Color\(0x" lib/features/calculation` ve `grep -rnE "Text\('[A-ZÇĞİÖŞÜa-zçğıöşü]" lib/features/calculation` | Yalnızca `Colors.transparent` (varsa); sabit metin yok |
| K8 | 3.3 | `grep -rnE "print\(\|debugPrint\(" lib/features/calculation` | Eşleşme yok |
| K9 | 8 | `flutter test test/l10n_keys_test.dart` | Geçer |
| K10 | 11 | Emülatör denemesi (İNSAN) | Adım 11'deki yedi madde beklenen gibi; raporda "bekliyor" olarak bırakılır |

## 6. Bitiş raporu

`docs/prompts/README.md` Bölüm 4 şablonuyla `docs/prompts/raporlar/P10_rapor.md`. Ek: yeni, değişen ve silinen dosya sayısı; eklenen paketler ve sürümleri; `flutter test` toplam ve yeni test sayısı; kaldırılan veya uyarlanan eski testler; uygulamadaki toplam ekran sayısı ve listesi (S kodlarıyla).

## Sürüm notları

- v1 (2026-12-22): ilk yazım.
- v2 (2026-12-22): Metin düzenlemesi: Bölüm 1 yalnızca hedef durumu anlatacak şekilde yeniden yazıldı; kod ve kurallar değişmedi.
