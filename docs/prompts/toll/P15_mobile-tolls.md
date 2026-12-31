# P15 — Mobil Geçiş Ücretleri (S06 dökümü, S28)

| Alan | Değer |
|---|---|
| ID | P15 |
| Modül | Geçiş ücretleri (mobil) |
| Bağımlılık | P13, P14 |
| Girdi dokümanları | docs/modules/toll.md, docs/modules/calculation.md (Bölüm 4, 6), docs/05-ui-ux-guidelines.md (Bölüm 2, 4, 6, 7), docs/07-coding-standards.md |
| Hedef | Sonuç ekranı köprü, tünel ve otoyol ücretlerini tahmini etiketi, kullanılan mesafe ve tarife tarihiyle gösterir; yönetici S28 Geçiş tarifeleri ekranından tarifeleri günceller, ekler ve pasif yapar |

## 1. Amaç ve kapsam

Bu prompt geçiş ücretleri modülünün mobil tarafını `docs/modules/toll.md` ile birebir kurar:

1. **S06 dökümü:** geçiş kalemleri, gidiş-dönüşte birleşen satırlar, tarife tarihi, geçiş yok ve eksik veri durumları; paylaşım metni.
2. **S28 Geçiş tarifeleri:** köprü/tünel ve otoyol listesi, aktif/pasif anahtarı, ekleme ve düzenleme formları.
3. **Yönetim bölümü:** S28 kısayolu (`TOLL_EDIT`).

**Bu prompt'ta yoktur:** backend değişikliği, ücretsiz rota karşılaştırması (FR-CALC-11), S22 Yönetim paneli.

Bu prompt hedef durumu tarif eder. Hedefin bir parçası zaten varsa yeniden yazma; kabul kriterini çalıştır,
uyuyorsa "zaten sağlanıyordu" yaz, uymuyorsa yalnızca farkı düzelt.

## 2. Girdi dokümanları

1. `docs/modules/toll.md` (Bölüm 2 mobil dosyalar, 4 ekranlar, 5 kurallar, 6 API, 8 hata kodları)
2. `docs/modules/calculation.md` Bölüm 4 (S06) ve 6
3. `docs/05-ui-ux-guidelines.md` Bölüm 2, 4, 6, 7
4. `docs/07-coding-standards.md` ve `docs/prompts/README.md`
5. Kod: `features/calculation/` (`toll_item.dart`, `route_cost_result.dart`, `cost_breakdown_card.dart`, `estimated_badge.dart`, `share_service.dart`), `core/navigation/admin_shortcuts.dart`, `permission_provider.dart`, `core/widgets/*`; kalıp olarak `features/fuel/screens/admin_fuel_prices_screen.dart`

## 3. Kısıtlar

### 3.1 Sabit sürümler ve ayarlar

| Öğe | Değer |
|---|---|
| Yeni paket | Yok |
| Tür değerleri | Hesaplama kaleminde `BRIDGE` / `TUNNEL` / `HIGHWAY`; tarife uçlarında `bridge` / `tunnel` |
| Form sınırları | `toll.md` Bölüm 6 ile aynı |
| Sayı girişi | Virgül ve nokta kabul edilir; ücret 2, uzunluk 1, konum ve sınırlar 6 ondalık |

### 3.2 Kararlar

| Konu | Karar |
|---|---|
| Satır birleştirme | Aynı ad ve türdeki gidiş ve dönüş kalemleri tek satırdır. Tutarlar eşitse "× 2" yazılır; farklıysa (otoyolda farklı mesafe) yalnızca toplam yazılır. Tutarlar ve km toplanır |
| Satır içeriği | Simge (köprü, tünel, otoyol), ad, tutar; otoyolda altında "85,0 km" |
| Tahmini rozeti | Yalnızca "Geçiş ücretleri" toplam satırında; kalemlerde tekrarlanmaz |
| Tarife tarihi | Kalemlerin en eski `tariffDate` değeri: "Tarife tarihi: 1 Ocak 2026", altında "Gişe ücreti farklı olabilir" |
| Boş ve eksik | Liste boş ve `tollsPartial = false` ise "Bu rotada ücretli geçiş yok". `tollsPartial = true` ise "Geçiş ücretleri eksik olabilir" uyarısı; liste boşsa yalnızca bu uyarı görünür |
| Gidiş ve dönüş satırları (S06) | Tutar yalnızca yakıttır; etiketler "Gidiş (yakıt)" ve "Dönüş (yakıt)" / "Outbound (fuel)" ve "Return (fuel)" |
| Toplam açıklaması | Toplam satırı yakıt ve geçişi içerir; aylık maliyet kartında (S13) "Yakıt ve geçiş ücretleri dahil" notu |
| Aktif anahtarı (S28) | Kaydın tüm alanlarıyla `PUT`; hata olursa önceki değere döner. Pasif kayıtlar listede soluk ve "Pasif" etiketiyle kalır |
| Silme | Formda "Pasif yap" (`DELETE`); onay metni kaydın listede kalacağını ve yeniden açılabileceğini söyler |
| Eşleme ayarları | Formda kapalı bölüm; açıklama: "Bu alanlar rotanın hangi yoldan geçtiğini bulmak için kullanılır. Yalnızca ücret güncelliyorsan değiştirme." Yeni kayıtta bölüm açık gelir. Kapalı bölümde hata varsa bölüm kendiliğinden açılır |
| Güncelleme kolaylığı | Ücret değişince tarife tarihi bugüne ayarlanır; kullanıcı değiştirebilir |

### 3.3 YAPMA listesi

1. Backend'e dokunma.
2. Geçiş ücretini istemcide hesaplama; yalnızca sunucudan gelen kalemleri birleştir ve topla.
3. Rol adına göre karar verme; yetki koduyla (`TOLL_EDIT`).
4. Backend `message` metnini gösterme; hata kodları `apiErrorText` ile.
5. Sabit metin veya sabit renk (`Colors.*`, `Color(0x...)`; `Colors.transparent` hariç).
6. Yeni paket ekleme; testlerde gerçek ağ kullanma.
7. P06–P13 kabul davranışını bozma.

## 4. Adımlar

1. **[AJAN] Hesaplama modeli**: `TollItem`'a `direction`, `distanceKm?`, `tariffDate`; `RouteCostResult`'a `tollsPartial`. Birleştirme `lib/features/calculation/utils/toll_lines.dart` içinde (Bölüm 3.2).

2. **[AJAN] S06 dökümü**: `cost_breakdown_card.dart` Bölüm 3.2 kararlarıyla. `tollsIncluded = false` hâli korunur.

3. **[AJAN] Paylaşım ve S13**: paylaşım metninde "Geçiş ücretleri: 1.454,58 ₺ (tahmini)", geçiş yoksa "Geçiş ücretleri: yok", eksikse "Geçiş ücretleri: 59,00 ₺ (tahmini, eksik olabilir)", eksik ve liste boşsa "Geçiş ücretleri: hesaplanamadı"; S13 aylık maliyet kartına not.

4. **[AJAN] Tarife altyapısı** (`lib/features/toll/`, `toll.md` Bölüm 2): modeller, `toll_api.dart` (yönetici uçları), `toll_providers.dart`; `AppPermission`'a `TOLL_EDIT`.

5. **[AJAN] S28 `admin_tolls_screen.dart`**: iki bölüm, ada göre arama kutusu, satırda ücret, tarife tarihi ve aktif anahtarı, "Ekle" (köprü/tünel veya otoyol seçimi), aşağı çekerek yenileme, boş durum "Tarife yok". Yetki yoksa diğer yönetim ekranlarındaki koruma.

6. **[AJAN] Formlar**: `toll_point_form_screen.dart` ve `toll_road_form_screen.dart` (`toll.md` Bölüm 4 ve 6; Bölüm 3.2 kararları); son güncelleyen ve tarih; kaydedilmemiş değişiklikte çıkış onayı; `TOLL_NAME_EXISTS` ad alanının altında.

7. **[AJAN] Kısayol, hata metni, yerelleştirme**: `admin_shortcuts.dart`'a S28; `api_error_text.dart`'a `TOLL_NAME_EXISTS`; tüm metinler `app_tr.arb` ve `app_en.arb`.

8. **[AJAN] Testler** (`test/`, sahte HTTP adaptörü):
   - `toll_lines_test.dart`: eşit tutarda "× 2", farklı mesafede toplam, km toplamı, en eski tarih.
   - `result_screen_test.dart`: kalemler, tek rozet, geçiş yok, eksik uyarısı (dolu ve boş listeyle), gidiş ve dönüş satırlarının yakıt etiketi, `tollsIncluded = false`.
   - `share_service_test.dart`: dört geçiş metni (TR ve EN).
   - `admin_tolls_screen_test.dart`: iki bölüm, anahtar `PUT` gövdesi ve hatada geri dönüş, pasif etiketi, arama.
   - `toll_forms_test.dart`: sınırlar, virgüllü giriş, ücret değişince tarih, kapalı bölümdeki hatada bölümün açılması, `TOLL_NAME_EXISTS`.
   - `admin_shortcuts_test.dart`: `TOLL_EDIT` ile kısayol; yetkisizde yok.
   - Yeni ekranların 360 dp genişlik ve 1,3 metin ölçeğinde yerleşim testi. Mevcut testler geçmeye devam eder.

9. **[AJAN] Doğrulama**: Bölüm 5'teki komutları sırayla çalıştır, gerçek çıktıyı rapora işle.

10. **[İNSAN] Emülatör denemesi** (backend IntelliJ'de çalışırken, `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080`):
    1. Kadıköy → Beşiktaş, gidiş-dönüş: 15 Temmuz Şehitler Köprüsü (veya rotanın kullandığı geçiş) "× 2"; toplam yakıt + geçiş.
    2. Gebze → Bursa: Osmangazi Köprüsü ve otoyol satırı km ile; tarife tarihi görünür.
    3. Aynı ilçe içinde kısa bir rota: "Bu rotada ücretli geçiş yok".
    4. Yönetici hesabı: Yönetim → Geçiş tarifeleri; bir köprünün ücretini değiştir, aynı rotayı yeniden hesapla → yeni ücret; ücreti eski değerine döndür.
    5. Bir geçişi pasif yap → hesaplamada çıkmaz; yeniden aktif yap.
    6. Dil English ve koyu tema: S06 dökümü ve S28 İngilizce ve okunur.

## 5. Kabul kriterleri

| K | Bağlı adım | Komut (`mobile_app/` içinde) | Beklenen |
|---|---|---|---|
| K1 | 7 | `flutter pub get` ve `flutter gen-l10n` | Hatasız |
| K2 | 1–8 | `flutter analyze` | `No issues found!` |
| K3 | 8 | `flutter test` | Başarısız 0; toplam ve yeni test sayısı raporda |
| K4 | 1–7 | `flutter build apk --debug --dart-define=API_BASE_URL=http://10.0.2.2:8080` | `Built build\app\outputs\flutter-apk\app-debug.apk` |
| K5 | 2–6 | `grep -rnE "Colors\.\|Color\(0x" lib/features/toll lib/features/calculation` ve `grep -rnE "Text\('[A-ZÇĞİÖŞÜa-zçğıöşü]" lib/features/toll lib/features/calculation` | Yalnızca `Colors.transparent` (varsa); sabit metin yok |
| K6 | 5–7 | `grep -rnE "'ADMIN'\|'SUPER_ADMIN'\|print\(\|debugPrint\(" lib/features/toll lib/core/navigation` | Eşleşme yok |
| K7 | 3.3 | `git diff --stat -- pubspec.yaml ../backend` | Çıktı boş |
| K8 | 7 | `flutter test test/l10n_keys_test.dart` | Geçer |
| K9 | 10 | Emülatör denemesi (İNSAN) | Adım 10'daki altı madde beklenen gibi; raporda "bekliyor" olarak bırakılır |

Bir komut çalıştırılamazsa "çalıştırılmadı" yaz ve nedenini belirt.

## 6. Bitiş raporu

`docs/prompts/README.md` Bölüm 4 şablonuyla `docs/prompts/raporlar/P15_rapor.md`. Ek: yeni ve değişen dosya sayısı; `flutter test` toplam ve yeni test sayısı; uygulamadaki toplam ekran sayısı ve listesi (S kodlarıyla).

## Sürüm notları

- v1 (2026-12-22): ilk yazım.
- v2 (2026-12-22): S06'da gidiş ve dönüş satırlarına yakıt etiketi eklendi; veri eksikken "ücretli geçiş yok" yazılmaz; paylaşım metninin eksik veri hâlleri netleşti.
