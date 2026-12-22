# P08 — Mobil Araç Modülü (S07–S10, S25, S26)

| Alan | Değer |
|---|---|
| ID | P08 |
| Modül | Araç (mobil) |
| Bağımlılık | P06, P07 |
| Girdi dokümanları | docs/modules/vehicle.md, docs/05-ui-ux-guidelines.md (Bölüm 2, 3, 4, 6, 7), docs/06-authentication-authorization.md (Bölüm 6), docs/07-coding-standards.md |
| Hedef | Araç modülünün mobil tarafı `vehicle.md` ile birebir hâle gelir: araç seçimi (adımlar ve arama), Araçlarım, araç düzenleme (kişisel tüketim dahil), araç önerisi ve önerilerim, yönetici için öneri inceleme ve katalog yönetimi; Hesabım'da yetkiye göre "Yönetim" bölümü |

## 1. Amaç ve kapsam

P07 sonrasında backend araç modülü tamam; mobildeki araç ekranları ise eski hâlinde (yalnızca Türkçe metinler,
kişisel tüketim yok, öneri ekranı yok, yönetici ekranı yok, modeller `core/models/models.dart` içinde).
Bu prompt araç modülünün mobil tarafını yeniden düzenler:

1. Kullanıcı ekranları: S07 Araç seçimi, S08 Araçlarım, S09 Araç düzenle, S10 Araç öner.
2. Yönetici ekranları: S25 Araç önerileri (`SUGGESTION_REVIEW`), S26 Katalog yönetimi (`CATALOG_MANAGE`).
3. Hesabım (S17) ekranında yetkisi olan kullanıcıya görünen "Yönetim" bölümü (kısayol listesi).
4. Araç modelleri, servisleri ve provider'ları `lib/features/vehicle/` altına taşınır (`vehicle.md` Bölüm 2).

**Bu prompt'ta yoktur:** backend değişikliği, hesaplama ekranlarının (S04, S06) yeniden tasarımı ve
hesaplamanın etkin tüketimi kullanması (hesaplama modülü), S22 Yönetim paneli (yönetim modülü), öneri sonucu
bildirimi (bildirim modülü).

Bu prompt hedef durumu tarif eder. Hedefin bir parçası `mobile_app/` içinde zaten varsa yeniden yazma;
kabul kriterini çalıştır, uyuyorsa "zaten sağlanıyordu" yaz, uymuyorsa yalnızca farkı düzelt.

## 2. Girdi dokümanları

1. `docs/modules/vehicle.md` (Bölüm 2 mobil dosyalar, 4 ekranlar, 5 iş kuralları, 6 API ve DTO alanları, 8 hata kodları ve mobil metinler, 10 mobil testler)
2. `docs/05-ui-ux-guidelines.md` (Bölüm 2 ekran listesi ve boş durum metinleri, 3 gezinme, 4 ekran durumları, 6 hata metinleri, 7 görsel dil ve kalıplar)
3. `docs/06-authentication-authorization.md` Bölüm 6 (misafir kısıtlı eylemler, yetkiye göre gösterim)
4. `docs/07-coding-standards.md` ve `docs/prompts/README.md`
5. P06'nın ürettiği kod: `permission_provider.dart`, `login_required_sheet.dart` (`requireSignIn`), `home_shell.dart`, `profile_screen.dart`, `api_error_text.dart`, `core/widgets/*`

## 3. Kısıtlar

### 3.1 Sabit sürümler ve ayarlar

| Öğe | Değer |
|---|---|
| Yeni paket | Yok |
| Arama | En az 2 karakter; yazmayı bıraktıktan 400 ms sonra istek (debounce); önceki istek sonucu gelen yeni sonucu ezmez |
| Araç sınırı (istemci gösterimi) | 5 |
| Yönetici öneri listesi | Sayfa boyutu 20, listenin sonunda "Daha fazla yükle" |
| Yakıt türü eşleşmesi (istemci) | `diesel`→`diesel`; `petrol`→`petrol`,`lpg`; `electric`→`electric`; `phev`→`petrol`,`electric`; `hev`→`petrol` (`vehicle.md` Bölüm 5 kural 2) |
| Tüketim birimi | Elektrikli ve PHEV elektrik modunda kWh/100 km, diğerlerinde L/100 km |

### 3.2 Kararlar

| Konu | Karar |
|---|---|
| Seçili araç | `selectedVehicleProvider` (`lib/features/vehicle/providers/selected_vehicle_provider.dart`) hesaplamada kullanılan aracı tutar. Kullanıcı girişliyken ve seçim yoksa ana araç otomatik seçilir; seçili araç silinirse seçim ana araca, ana araç yoksa boşa düşer. Misafirin kaydedilmemiş seçimi girişten sonra korunur, çıkışta silinir (P06 davranışı) |
| Etkin tüketim gösterimi | Kaydedilmiş araçta sunucunun döndürdüğü `effectiveConsumption*` değerleri gösterilir. S09'da kaydetmeden önceki önizleme için aynı formül istemcide `consumption_preview.dart` içinde uygulanır (yalnızca görüntü; kaydedilen değer sunucudan gelir) |
| S07 sonrası | Girişli kullanıcıda donanım ve yakıt türü seçilince araç kaydedilir, seçili araç olur, ekran kapanır ve "Araç eklendi" snackbar'ında "Düzenle" eylemi S09'u açar. Misafirde seçim kaydedilmeden seçili araç olur |
| S09 kaydetme | `PUT` tam değiştirmedir (`vehicle.md` Bölüm 5 kural 3): form tüm alanları gönderir; "Fabrika değeri" modunda üç tüketim alanı `null` gönderilir |
| Ana araç anahtarı | Ana olmayan araçta açılınca `PATCH .../primary`; ana araçta anahtar kapatılamaz (devre dışı, açıklama metniyle) |
| Yönetim bölümü | `lib/core/navigation/admin_shortcuts.dart`: kısayol tanımları listesi (gerekli yetki, simge, başlık anahtarı, ekran). Hesabım'da en az bir kısayol görünürse "Yönetim" başlığıyla bölüm çıkar. Bu prompt iki kısayol ekler: Araç önerileri (`SUGGESTION_REVIEW`), Katalog yönetimi (`CATALOG_MANAGE`). Sonraki modüller listeye ekler |
| Yönetici öneri onayı | Öneri detayından açılan onay ekranı `trim_form.dart`'ı kullanır; marka, model, yıl, yakıt türü ve tüketim öneriden önceden doldurulur, yönetici düzenleyip tamamlar. Ret: not zorunlu diyalog |
| Katalog yönetimi gezintisi | S26 marka listesi → marka seçilince model listesi → model seçilince donanım listesi (iç içe ekranlar, `Navigator`). Marka ve model formları diyalog; donanım formu tam ekran (`trim_form.dart`) |
| Silme onayı | Tüm silmeler `confirm_dialog.dart` ile; yıkıcı eylem rengi tema hata rengi |

### 3.3 YAPMA listesi

1. Backend'e dokunma.
2. Rol adına göre karar verme; kısayol ve düğme görünürlüğü yetki koduyla (`hasPermission`).
3. Backend `message` metnini gösterme; hata kodları `apiErrorText` ile.
4. Ekranlarda sabit metin, sabit renk (`Colors.*`, `Color(0x...)`; `Colors.transparent` hariç) kullanma.
5. Yeni paket ekleme.
6. Hesaplama ekranlarının (S04, S06) düzenini değiştirme; yalnızca seçili araç provider'ının adı ve kaynağı değişir, harita ekranı derlenir ve eskisi gibi çalışır.
7. Yer tutucu ekran veya "Yakında" kısayolu ekleme.
8. Testlerde gerçek ağ kullanma.

## 4. Adımlar

1. **[AJAN] Modellerin taşınması** (`lib/features/vehicle/models/`, her model kendi dosyasında, `fromJson`, gerekenlerde `toJson`): `Brand`, `CarModel`, `Trim` (P07'deki yeni alanlar `co2GKm`, `dataSource`, `verified` dahil), `TrimSearchResult`, `UserVehicle` (P07 yanıt alanlarının tamamı: kişisel tüketim ve `effectiveConsumption*` dahil; P06'daki `unsaved` kurucu korunur), `VehicleSuggestion` (`consumption` alt nesnesiyle; yönetici görünümü için `submittedBy`, `reviewedBy`). Bu sınıflar `core/models/models.dart`'tan çıkarılır; kalan modeller (yakıt fiyatı, hesaplama) yerinde kalır. Tüm importlar güncellenir.

2. **[AJAN] Yardımcılar** (`lib/features/vehicle/`):
   2.1. `utils/fuel_type_rules.dart`: izinli aktif yakıt türleri (Bölüm 3.1), yakıt türü → l10n etiket anahtarı ve simge.
   2.2. `utils/consumption_preview.dart`: `vehicle.md` Bölüm 5 kural 4'ün istemci kopyası (önizleme için).

3. **[AJAN] Servisler** (`lib/features/vehicle/services/`, `dioProvider`'dan `Dio`):
   - `vehicle_api.dart`: katalog okuma (`brands`, `models`, `trims`, `trim`, `search`), kullanıcı araçları (`list`, `add`, `update`, `setPrimary`, `delete`).
   - `suggestion_api.dart`: `submit`, `mySuggestions`, yönetici `list(status, page, size)`, `approve`, `reject`.
   - `catalog_admin_api.dart`: marka, model, donanım ekle/güncelle/sil.
   Uç noktalar ve gövde alanları `vehicle.md` Bölüm 6 ile birebir. Eski `VehicleRepository` kaldırılır veya bu servislere yönlendirilir; uygulamada tek kaynak kalır.

4. **[AJAN] Provider'lar** (`lib/features/vehicle/providers/`): `catalog_providers.dart` (markalar, markaya göre modeller, modele göre donanımlar, arama), `user_vehicles_provider.dart` (P06'daki misafir ve kullanıcı değişimi davranışı korunur), `selected_vehicle_provider.dart` (Bölüm 3.2), `suggestion_providers.dart` (önerilerim, yönetici listesi ve sayfalama durumu). Eski `core/providers/providers.dart` içindeki karşılıkları kaldırılır.

5. **[AJAN] Ortak widget'lar** (`lib/features/vehicle/widgets/`): `vehicle_card.dart` (takma ad veya marka-model-yıl, yakıt rozeti, ana araç işareti, etkin tüketim), `fuel_type_chip.dart` (renk + simge + etiket; yalnızca renge dayanmaz), `consumption_editor.dart` (üç mod: Fabrika değeri / Yüzde fark / Kendi değerim; fabrika ve etkin değer yan yana; birim gösterimi), `trim_form.dart` (yakıt türüne göre zorunlu alanlar `vehicle.md` Bölüm 5 kural 8 ile; istemci doğrulaması aynı sınırlar).

6. **[AJAN] Kullanıcı ekranları** (`vehicle.md` Bölüm 4 tablosu ve Bölüm 3.2 kararları):
   6.1. **S07 `vehicle_selection_screen.dart`**: üstte arama alanı (sonuçta donanım seçilince doğrudan yakıt türü adımı); aramasızken marka → model → donanım adımları (başlıkta seçim yolu, geri ile bir adım geri); donanım kartlarında yakıt türü rozeti ve şehir içi / otoyol tüketimi; yakıt türü seçimi (izinli türler; tek seçenekse otomatik); "Aracım listede yok" → S10 (misafirde `requireSignIn`). Boş durum "Bu markada model yok".
   6.2. **S08 `my_vehicles_screen.dart`**: araç kartları (ana araç önce); kart menüsü: ana araç yap, düzenle (S09), sil (onay); "Araç ekle" (5 araçta devre dışı ve "En fazla 5 araç ekleyebilirsin" açıklaması); üst çubukta "Önerilerim" → S10. Boş durum "Henüz araç eklemedin" + Ekle düğmesi. Aşağı çekerek yenileme. P06'daki sekme kullanımı korunur.
   6.3. **S09 `vehicle_edit_screen.dart`**: takma ad, aktif yakıt türü (izinli türler), özel yakıt fiyatı (boş = güncel fiyat), `consumption_editor`, ana araç anahtarı, sil. Kaydetme Bölüm 3.2'ye göre. Değişiklik varken geri çıkışta "Değişiklikler kaydedilmedi" onayı.
   6.4. **S10 `vehicle_suggestion_screen.dart`**: form (marka, model zorunlu; yıl, motor bilgisi, yakıt türü, üç tüketim alanı isteğe bağlı); altında "Önerilerim" listesi, durum rozetleri (bekliyor / onaylandı / reddedildi) ve reddedilende yönetici notu. Boş durum "Henüz öneri göndermedin". `SUGGESTION_LIMIT_REACHED` snackbar.

7. **[AJAN] Yönetici ekranları**:
   7.1. **S25 `admin_suggestions_screen.dart`**: durum filtresi (Bekleyen / Onaylanan / Reddedilen / Tümü; varsayılan Bekleyen), liste (marka-model, gönderen görünen adı veya "Silinmiş hesap", tarih, durum rozeti), "Daha fazla yükle". Öğeye dokununca detay; bekleyen öneride "Onayla" (onay ekranı, Bölüm 3.2) ve "Reddet" (zorunlu notlu diyalog). `SUGGESTION_ALREADY_REVIEWED` snackbar ve listeyi yenileme. Boş durum "Bekleyen öneri yok".
   7.2. **S26 `admin_catalog_screen.dart`**: Bölüm 3.2'deki iç içe gezinme; her seviyede arama kutusu (yerel filtre), ekle (FAB), öğe menüsünde düzenle ve sil. `CATALOG_DUPLICATE` form alanının altında, `CATALOG_IN_USE` diyalog. Boş durum "Kayıt yok".
   7.3. Ekranlar açılışta yetkiyi denetler; yetki yoksa (ör. rol değişti) `FORBIDDEN` metniyle `ErrorView` gösterir.

8. **[AJAN] Yönetim bölümü**: `admin_shortcuts.dart` (Bölüm 3.2) ve `profile_screen.dart`'ta bölümün eklenmesi.

9. **[AJAN] Harita ekranı uyumu**: `map_screen.dart` ve bağlı yerler yeni `selectedVehicleProvider`'ı kullanır; "Araç seç" satırı S07'yi açar; hesaplama isteği eskisi gibi (donanım, aktif yakıt, özel fiyat) oluşturulur. Bu dosyalarda başka değişiklik yapılmaz.

10. **[AJAN] Hata metinleri ve yerelleştirme**: `api_error_text.dart`'a `SUGGESTION_LIMIT_REACHED`, `SUGGESTION_ALREADY_REVIEWED`, `CATALOG_DUPLICATE`, `CATALOG_IN_USE` (Türkçe metinler `vehicle.md` Bölüm 8'den birebir). Araç ekranlarının tüm metinleri `app_tr.arb` ve `app_en.arb` anahtarı olur (önceki sürümdeki sabit Türkçe metinler dahil).

11. **[AJAN] Testler** (`test/`, sahte HTTP adaptörü ve sahte depo):
    - `fuel_type_rules_test.dart` (tüm eşleşmeler), `consumption_preview_test.dart` (üç mod, tek doğrudan değer, yuvarlama).
    - `vehicle_selection_screen_test.dart`: marka → model → donanım adım geçişleri; arama 1 karakterde istek atmaz, 2 karakterde sonuç gösterir; tek izinli yakıtta yakıt adımı atlanır; misafirde "Aracım listede yok" giriş istemini açar.
    - `my_vehicles_screen_test.dart`: 5 araçta "Araç ekle" devre dışı ve açıklama görünür; boş durum metni.
    - `vehicle_edit_screen_test.dart`: tüketim modu değişince alanlar değişir, önizleme doğru; "Fabrika değeri" kaydında üç tüketim alanı `null` gönderilir (sahte adaptörde gövde kontrolü).
    - `vehicle_suggestion_screen_test.dart`: zorunlu alan doğrulaması; `SUGGESTION_LIMIT_REACHED` metni.
    - `admin_shortcuts_test.dart`: `USER` yetkileriyle Yönetim bölümü yok; yalnızca `SUGGESTION_REVIEW` varken tek kısayol; ikisi varken iki kısayol.
    - `admin_suggestions_screen_test.dart`: notsuz ret gönderilemez; `SUGGESTION_ALREADY_REVIEWED` snackbar.
    - Mevcut testler geçmeye devam eder (`l10n_keys_test` dahil).

12. **[AJAN] Doğrulama**: Bölüm 5'teki komutları sırayla çalıştır, gerçek çıktıyı rapora işle.

13. **[İNSAN] Emülatör denemesi** (backend IntelliJ'de çalışırken, `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080`):
    1. Misafir: Hesapla → "Araç seç" → arama ile bir araç bul, yakıt türü seç; haritada seçili araç görünür. "Aracım listede yok" giriş istemi açar.
    2. Kullanıcı (deneme hesabı): araç ekle; S09'da yüzde +10 gir, kaydet; kartta etkin tüketim artmış görünür. "Kendi değerim"e geç, sonra "Fabrika değeri"ne dön.
    3. İkinci araç ekle, ana araç yap; ilk aracı sil; seçili araç doğru kalır.
    4. S10'dan bir öneri gönder; Önerilerim'de "bekliyor" görünür.
    5. Kendi `SUPER_ADMIN` hesabınla gir: Hesabım'da "Yönetim" bölümü ve iki kısayol. Öneriyi onayla; S07'de yeni donanım aranınca çıkar. Başka bir öneriyi notla reddet; deneme hesabında "reddedildi" ve not görünür.
    6. Katalog yönetiminde bir marka ekle, düzenle, sil; kullanımdaki bir donanımı silmeyi dene → kullanımda uyarısı.
    7. Açık ve koyu temada, dil English iken araç ekranları okunur ve İngilizce.

## 5. Kabul kriterleri

| K | Bağlı adım | Komut (`mobile_app/` içinde) | Beklenen |
|---|---|---|---|
| K1 | 1–10 | `flutter pub get` ve `flutter gen-l10n` | Hatasız |
| K2 | 1–11 | `flutter analyze` | `No issues found!` |
| K3 | 11 | `flutter test` | Başarısız 0; toplam ve yeni test sayısı raporda |
| K4 | 1–10 | `flutter build apk --debug --dart-define=API_BASE_URL=http://10.0.2.2:8080` | `Built build\app\outputs\flutter-apk\app-debug.apk` |
| K5 | 1 | `grep -nE "class (Brand\|CarModel\|Trim\|UserVehicle)\b" lib/core/models/models.dart` | Eşleşme yok |
| K6 | 3 | `grep -rn "/api/admin/" lib --include=*.dart` | Yalnızca `suggestion_api.dart` ve `catalog_admin_api.dart` |
| K7 | 5–7 | `grep -rnE "Colors\.\|Color\(0x" lib/features lib/core/widgets lib/core/navigation` | Yalnızca `Colors.transparent` (varsa) |
| K8 | 7, 8 | `grep -rnE "role ?== ?'\|'ADMIN'\|'SUPER_ADMIN'" lib/features/vehicle lib/core/navigation` | Eşleşme yok |
| K9 | 10 | `flutter test test/l10n_keys_test.dart` ve `grep -rnE "Text\('[A-ZÇĞİÖŞÜa-zçğıöşü]" lib/features/vehicle` | Test geçer; grep eşleşmesi yok (sabit metin yok) |
| K10 | 13 | Emülatör denemesi (İNSAN) | Adım 13'teki yedi madde beklenen gibi; raporda "bekliyor" olarak bırakılır |

## 6. Bitiş raporu

`docs/prompts/README.md` Bölüm 4 şablonuyla `docs/prompts/raporlar/P08_rapor.md`. Ek: yeni, değişen ve silinen dosya sayısı; `flutter test` toplam ve yeni test sayısı; uygulamadaki toplam ekran sayısı ve listesi (S kodlarıyla); taşınan modeller ve eski konumları.

## Sürüm notları

- v1 (2026-12-22): ilk yazım.
