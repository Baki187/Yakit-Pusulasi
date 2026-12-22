# P13 — Mobil Kayıtlı Rotalar ve Yakıt Defteri (S12–S15)

| Alan | Değer |
|---|---|
| ID | P13 |
| Modül | Kayıtlı rotalar ve yakıt defteri (mobil) |
| Bağımlılık | P10, P11, P12 |
| Girdi dokümanları | docs/modules/route.md, docs/modules/fuel-log.md, docs/modules/calculation.md (Bölüm 4), docs/modules/vehicle.md (Bölüm 5 kural 2 ve 4), docs/05-ui-ux-guidelines.md (Bölüm 2.3, 3, 4, 6, 7), docs/07-coding-standards.md |
| Hedef | Kayıtlı rotalar ve yakıt defterinin mobil tarafı `route.md` ve `fuel-log.md` ile birebir kurulur: S06'da rota kaydetme, S12 Kayıtlı rotalar, S13 Rota detayı ve aylık maliyet, S14 Yakıt defteri (gerçek tüketim, aylık harcama), S15 Yakıt kaydı; alt gezinmede Rotalar ve Defter sekmeleri |

## 1. Amaç ve kapsam

Bu prompt iki kullanıcı modülünün mobil tarafını kurar:

1. **Kayıtlı rotalar** (`docs/modules/route.md`): S06 sonucundan rota kaydetme, S12 liste ve arama, S13 detay,
   güncel fiyatla yeniden hesaplama, aylık maliyet, rotayı S04 formuna yükleme, düzenleme ve silme.
2. **Yakıt defteri** (`docs/modules/fuel-log.md`): S14 kayıt listesi, gerçek tüketim kartı ve öneriyi araca
   uygulama, aylık harcama grafiği; S15 kayıt ekleme, düzenleme ve silme.
3. **Gezinme:** kullanıcının alt gezinmesi `05` Bölüm 3.1'deki beş sekmeye ulaşır.

**Bu prompt'ta yoktur:** backend değişikliği, geçiş ücretlerinin gösterimi (geçiş modülü), bildirimler
(bildirim modülü).

Bu prompt hedef durumu tarif eder. Hedefin bir parçası zaten varsa yeniden yazma; kabul kriterini çalıştır,
uyuyorsa "zaten sağlanıyordu" yaz, uymuyorsa yalnızca farkı düzelt.

## 2. Girdi dokümanları

1. `docs/modules/route.md` ve `docs/modules/fuel-log.md` (Bölüm 2 mobil dosyalar, 4 ekranlar, 5 kurallar, 6 API, 8 hata kodları, 10 mobil testler)
2. `docs/modules/calculation.md` Bölüm 4 (S04, S06)
3. `docs/modules/vehicle.md` Bölüm 5 kural 2 (yakıt eşleşmesi) ve kural 4 (etkin tüketim)
4. `docs/05-ui-ux-guidelines.md` Bölüm 2.3, 3, 4, 6, 7
5. `docs/07-coding-standards.md` ve `docs/prompts/README.md`
6. Kod: `core/navigation/` (`home_shell.dart`, `home_tab.dart`), `permission_provider.dart`, `login_required_sheet.dart` (`requireSignIn`), `features/calculation/` (`ResultScreen`, `TripForm`, `trip_form_provider.dart`), `features/vehicle/` (`userVehiclesProvider`, `selectedVehicleProvider`, `fuel_type_rules.dart`, `fuel_type_chip.dart`), `core/widgets/*`

## 3. Kısıtlar

### 3.1 Sabit sürümler ve ayarlar

| Öğe | Değer |
|---|---|
| Yeni paket | Yok (grafik widget'larla çizilir) |
| Sekme sırası (kullanıcı) | Hesapla · Rotalar (`ROUTE_OWN_MANAGE`) · Defter (`FUEL_LOG_OWN_MANAGE`) · Araçlarım · Hesabım |
| Rota araması | 400 ms gecikme; eski istek sonucu yeni sonucu ezmez |
| Yakıt kaydı listesi | Sayfa boyutu 20, listenin sonunda "Daha fazla yükle" |
| Aylık grafik | Son 6 ay, `totalCostTl` |
| Tarih | API'ye `YYYY-MM-DD`; ekranda uygulama diline göre `intl` biçimi |
| Sayı girişi | Ondalık ayırıcı olarak hem virgül hem nokta kabul edilir |

### 3.2 Kararlar

| Konu | Karar |
|---|---|
| Kaydedilen rota | S06'ya verilen `TripForm` ve hesaplamada kullanılan araçtan oluşturulur (S04'teki formun o anki hâlinden değil). Etiketi olmayan nokta için koordinat metni (`GeoPoint.displayName`) etiket olur |
| Kaydedilmemiş araçla kaydetme | Hesaplama misafirin kaydedilmemiş aracıyla yapıldıysa rota araçsız kaydedilir; alt sayfada "Bu araç hesabına kayıtlı değil; rota araçsız kaydedilecek" notu görünür |
| S06 "Kaydet" | S04'ten açılan S06'da görünür; S13'ten açılan S06'da görünmez. Başarıda düğme "Kaydedildi" hâline gelir (tekrar kaydedilemez) ve snackbar'daki "Görüntüle" S13'ü açar |
| Aylık maliyet kartı (S13) | Gün seçilmemişse "Haftada kaç gün kullandığını seç". Gün var ama bu oturumda hesaplama yoksa "Aylık tutarı görmek için güncel fiyatla hesapla". S06'dan kaydedilen rotada kaydedilen sonucun toplamı bu oturumdaki hesaplama sayılır, aylık tutar S13 ilk açıldığında görünür. Hesaplama sonrası yanıttaki `monthlyCostTl`; araç değişirse tutar silinir ve yeniden hesaplama istenir; gün sonradan değişirse son toplamdan `route.md` kural 5 formülüyle güncellenir (`utils/monthly_cost.dart`, yalnızca gösterim) |
| S13'te değişiklikler | Ad, haftalık gün ve araç değişikliği `PUT` ile kaydedilir (tam gövde: diğer alanlar rotadaki değerleriyle gönderilir). Hata olursa önceki değere döner ve snackbar |
| Araçsız rota | S13'te uyarı ve "Araç seç" (kullanıcının araçları); seçim `PUT` ile rotaya kalıcı yazılır ve "Güncel fiyatla hesapla" düğmesi etkinleşir (hesaplama kendiliğinden başlamaz) |
| "Hesapla ekranında aç" | Noktalar, gidiş-dönüş ve kişi sayısı S04 formuna yüklenir (`trip_form_provider`'a tek adımda yükleme metodu); rotanın aracı kullanıcının araçlarındaysa seçili araç olur; Hesapla sekmesine geçilir |
| Saklama süresi bilgisi (S12) | Profildeki `routeRetention`; `unlimited` ise gösterilmez. Kartta `expiresAt` 7 günden yakınsa "X gün sonra silinecek" uyarısı |
| Verinin yenilenmesi | Rota kaydı, düzenleme, silme veya yeniden hesaplama sonrası S12 listesi; yakıt kaydı ekleme, düzenleme, silme sonrası S14 listesi ve istatistik; öneri uygulanınca ayrıca `userVehiclesProvider` yenilenir. Oturum değişince iki modülün tüm verisi temizlenir |
| Sekmelerin yüklenmesi | Rotalar ve Defter sekmeleri ilk açıldıklarında veri çeker; uygulama açılışında istek atılmaz |
| Gerçek tüketim kartı (S14) | Dört hâl: veri yetersiz (açıklama), değer var ama öneri yok, öneri var ("Bu değeri kullan", onay diyaloğu eski ve yeni değeri gösterir), PHEV elektrik modu ("Elektrik modunda gerçek tüketim hesaplanmaz") |
| Km ipucu (S15) | Seçili aracın listedeki en yeni kaydının km değeri; `odometerKm` hatası alan altında "Kilometre, önceki ve sonraki kayıtlarla uyumlu değil" |

### 3.3 YAPMA listesi

1. Backend'e dokunma.
2. Rol adına göre karar verme; sekme ve düğmeler yetki koduyla.
3. Backend `message` metnini gösterme; hata kodları `apiErrorText`, alan hataları `fields` ile eşlenen yerelleştirilmiş metinler.
4. Sabit metin veya sabit renk (`Colors.*`, `Color(0x...)`; `Colors.transparent` hariç).
5. Yeni paket ekleme.
6. Gerçek tüketimi istemcide hesaplama; değerler sunucudan gelir.
7. Konum, adres veya rota adını loglama.
8. Testlerde gerçek ağ kullanma; P06–P11 kabul davranışını bozma.

## 4. Adımlar

1. **[AJAN] Yetkiler ve gezinme**: `AppPermission`'a `ROUTE_OWN_MANAGE` ve `FUEL_LOG_OWN_MANAGE`; `HomeTab`'a `routes` ve `fuelLog`; `home_shell.dart`'ta iki sekme (Bölüm 3.1 sırası, Bölüm 3.2 yükleme kuralı). Beş sekmede etiketler 360 dp genişlikte kesilmeden görünür.

2. **[AJAN] Kayıtlı rotalar altyapısı** (`lib/features/route/`, `route.md` Bölüm 2): modeller, `route_api.dart` (altı uç, `route.md` Bölüm 6), `saved_routes_provider.dart` (liste, arama, detay), `utils/monthly_cost.dart`.

3. **[AJAN] S06 kaydetme**: `save_route_sheet.dart` (ad: varsayılan "Başlangıç → Varış", 100 karakteri aşarsa kısaltılır; haftada kaç gün isteğe bağlı) ve `result_screen.dart`'ta "Kaydet" düğmesi. Misafirde düğme `requireSignIn` açar; giriş başarılıysa aynı S06'da kaydetme alt sayfası açılır. `ROUTE_NAME_EXISTS` ad alanının altında, `ROUTE_LIMIT_REACHED` snackbar.

4. **[AJAN] S12 `saved_routes_screen.dart`**: arama, `route_card.dart` kartları, saklama süresi bilgisi (dokununca S19), boş durum "Kayıtlı rota yok; bir rota hesaplayıp kaydet" (aramada sonuç yoksa "Aramanla eşleşen rota yok"), aşağı çekerek yenileme.

5. **[AJAN] S13 `route_detail_screen.dart`**: `route.md` Bölüm 4 ve Bölüm 3.2 kararları: noktalar, araç, gidiş-dönüş, kişi sayısı, haftalık gün seçici, `monthly_cost_card.dart`, "Güncel fiyatla hesapla" (sonuç S06'da), "Hesapla ekranında aç", yeniden adlandır, sil (onay). Hesaplama hataları S04'teki metinlerle.

6. **[AJAN] Yakıt defteri altyapısı** (`lib/features/fuel_log/`, `fuel-log.md` Bölüm 2): modeller, `fuel_log_api.dart` (altı uç, `fuel-log.md` Bölüm 6), `fuel_log_providers.dart` (seçili araç, sayfalı liste, istatistik).

7. **[AJAN] S14 `fuel_log_screen.dart`**: araç seçici (varsayılan ana araç), `real_consumption_card.dart` (Bölüm 3.2), `monthly_spend_chart.dart` (çubuk + tutar ve ay etiketi; ekran okuyucu için her çubukta anlamlı etiket), kayıt listesi, "Kayıt ekle". Aracı olmayan kullanıcıya "Önce bir araç ekle" ve Araçlarım sekmesine geçiş.

8. **[AJAN] S15 `fuel_log_form_screen.dart`**: `fuel-log.md` Bölüm 4 alanları ve Bölüm 5 kural 1 sınırları (istemci doğrulaması aynı sınırlar); tarih seçici 2000-01-01 ile bugün arası; birim fiyat önizlemesi; düzenlemede sil (onay); kaydedilmemiş değişiklikte çıkış onayı.

9. **[AJAN] Hata metinleri ve yerelleştirme**: `api_error_text.dart`'a `ROUTE_NAME_EXISTS`, `ROUTE_LIMIT_REACHED`, `ROUTE_VEHICLE_MISSING`, `REAL_CONSUMPTION_UNAVAILABLE` (metinler `05` Bölüm 6). Tüm yeni metinler `app_tr.arb` ve `app_en.arb`'da.

10. **[AJAN] Testler** (`test/`, sahte HTTP adaptörü):
    - `home_shell_test.dart`: kullanıcıda beş sekme ve sırası, misafirde değişmeyen üç sekme; açılışta rota ve yakıt defteri isteği atılmaz.
    - `save_route_sheet_test.dart`: istek gövdesi (duraklar sırayla, etiketsiz noktada koordinat metni, kayıtlı araçta `userVehicleId`, kaydedilmemiş araçta araçsız ve not); misafirde giriş istemi; `ROUTE_NAME_EXISTS` alan altında; S13'ten açılan S06'da düğme yok.
    - `saved_routes_screen_test.dart`: boş durum, arama gecikmesi, saklama süresi bilgisi (`unlimited`'ta yok), yaklaşan silinme uyarısı.
    - `route_detail_screen_test.dart`: aylık kartın üç hâli, gün değişince güncellenen tutar, araçsız rotada araç seçimi ve `PUT`, "Hesapla ekranında aç" sonrası form içeriği.
    - `fuel_log_screen_test.dart`: gerçek tüketim kartının dört hâli, öneri uygulanınca araç listesinin yenilenmesi, araçsız kullanıcı, "Daha fazla yükle".
    - `fuel_log_form_screen_test.dart`: sınırlar, virgüllü sayı girişi, izinli yakıt türleri, birim fiyat önizlemesi, `odometerKm` hatası alan altında.
    - `monthly_cost_test.dart`: formül ve yuvarlama.
    - Yeni ekranların 360 dp genişlikte ve 1,3 metin ölçeğinde taşma vermediği yerleşim testi (P06–P08'deki yerleşim testlerinin kalıbıyla).
    - Mevcut testler geçmeye devam eder.

11. **[AJAN] Gezinme renkleri ve doğrulama**: `app_theme.dart`'ta `secondaryContainer` = Vurgu yüzeyi, `onSecondaryContainer` = Vurgu; alt gezinme ve yan rayda seçili simge `onPrimaryContainer`, diğerleri soluk metin rengi; `theme_test.dart`'a iki temada seçili simge / gösterge kontrastı ≥ 4,5 testi. Ardından doğrulama: Bölüm 5'teki komutları sırayla çalıştır, gerçek çıktıyı rapora işle.

12. **[İNSAN] Emülatör denemesi** (backend IntelliJ'de çalışırken, `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080`):
    1. Misafir: bir rota hesapla, S06'da Kaydet → giriş istemi; giriş yap → aynı sonuçta kaydetme sayfası açılır, kaydet.
    2. Rotalar sekmesi: rota listede; arama çalışır; aynı adla ikinci kayıt "Bu adla kayıtlı bir rotan var." verir.
    3. Rota detayı: araç yoksa seç; haftada 5 gün seç; "Güncel fiyatla hesapla" → S06; geri dönünce aylık tutar görünür.
    4. "Hesapla ekranında aç": noktalar ve duraklar formda.
    5. Defter: araca 3 kayıt ekle (ör. 10 000 km 40 L depo doldu; 10 300 km 20 L; 10 600 km 22 L depo doldu) → gerçek tüketim 7,00; aylık grafikte tutar.
    6. Öneri çıkarsa "Bu değeri kullan" → Araçlarım'da etkin tüketim değişir. Önceki kayıttan küçük km girince hata alan altında.
    7. Dil English ve koyu tema: S12–S15 İngilizce ve okunur.

## 5. Kabul kriterleri

| K | Bağlı adım | Komut (`mobile_app/` içinde) | Beklenen |
|---|---|---|---|
| K1 | 9 | `flutter pub get` ve `flutter gen-l10n` | Hatasız |
| K2 | 1–10 | `flutter analyze` | `No issues found!` |
| K3 | 10 | `flutter test` | Başarısız 0; toplam ve yeni test sayısı raporda |
| K4 | 1–9 | `flutter build apk --debug --dart-define=API_BASE_URL=http://10.0.2.2:8080` | `Built build\app\outputs\flutter-apk\app-debug.apk` |
| K5 | 2–8 | `grep -rnE "Colors\.\|Color\(0x" lib/features/route lib/features/fuel_log` ve `grep -rnE "Text\('[A-ZÇĞİÖŞÜa-zçğıöşü]" lib/features/route lib/features/fuel_log` | Yalnızca `Colors.transparent` (varsa); sabit metin yok |
| K6 | 1–8 | `grep -rnE "'ADMIN'\|'SUPER_ADMIN'\|print\(\|debugPrint\(" lib/features/route lib/features/fuel_log lib/core/navigation` | Eşleşme yok |
| K7 | 3.3 | `git diff --stat -- pubspec.yaml ../backend` | Çıktı boş (paket ve backend değişikliği yok) |
| K8 | 9 | `flutter test test/l10n_keys_test.dart` | Geçer |
| K9 | 12 | Emülatör denemesi (İNSAN) | Adım 12'deki yedi madde beklenen gibi; raporda "bekliyor" olarak bırakılır |

Bir komut çalıştırılamazsa "çalıştırılmadı" yaz ve nedenini belirt.

## 6. Bitiş raporu

`docs/prompts/README.md` Bölüm 4 şablonuyla `docs/prompts/raporlar/P13_rapor.md`. Ek: yeni ve değişen dosya sayısı; `flutter test` toplam ve yeni test sayısı; uygulamadaki toplam ekran sayısı ve listesi (S kodlarıyla).

## Sürüm notları

- v1 (2026-12-22): ilk yazım.
- v2 (2026-12-22): S06'dan kaydedilen rotanın aylık tutarı S13'te hemen görünür; araçsız rotada araç seçimi yalnızca hesapla düğmesini etkinleştirir; araç değişince aylık tutar silinir. Gezinme simgesi renkleri ve kontrast testi eklendi.
