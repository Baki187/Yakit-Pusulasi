# Modül: Geçiş Ücretleri (`toll`)

Taslak v1 — 22 Aralık 2026. Kapsadığı gereksinimler: FR-TOLL-01..04, FR-CALC-05. Tablolar:
`04-database-design.md` Bölüm 4.6. Tespit yöntemi: `03-technical-architecture.md` Bölüm 2.4.

## 1. Amaç ve kapsam

Hesaplanan rotanın geçtiği ücretli köprü, tünel ve otoyollar bulunur, otomobil sınıfı ücretleri maliyete eklenir.
Köprü ve tünel ücreti sabittir. Otoyol ücreti, rotanın o otoyolda gittiği mesafeyle orantılı hesaplanır. Tüm
geçiş ücretleri "tahmini" olarak ve tarife tarihiyle gösterilir. Yönetici tarifeleri bir ekrandan günceller.

Kapsam dışı: otomobil dışındaki araç sınıfları, saate bağlı tarife (gündüz tarifesi kullanılır), giriş-çıkış
gişesine göre kesin ücret, cezalı geçiş, HGS bakiyesi.

## 2. Veri modelleri

**Backend** (`com.yolhesaplayici`):

| Katman | Sınıf |
|---|---|
| `entity` | `TollPoint`, `TollRoad` |
| `repository` | `TollPointRepository`, `TollRoadRepository` |
| `dto` | `TollItemDto`, `TollTariffsResponseDto`, `TollPointDto`, `TollRoadDto`, `AdminTollPointDto`, `AdminTollRoadDto`, `AdminTollsResponseDto`, `TollPointRequestDto`, `TollRoadRequestDto` |
| `mapper` | `TollMapper` |
| `service` | `TollCalculator` (tespit ve tutar), `TollTariffCache`, `TollAdminService`, `GeoMath` |
| `controller` | `TollController` (`/api/tolls`), `AdminTollController` (`/api/admin/tolls`) |
| `exception` | `TollNameExistsException` |

**Mobil** (`lib/features/toll/`):

| Klasör | Dosya |
|---|---|
| `models/` | `admin_tolls.dart`, `toll_point.dart`, `toll_road.dart` |
| `services/` | `toll_api.dart` |
| `providers/` | `toll_providers.dart` |
| `screens/` | `admin_tolls_screen.dart` (S28), `toll_point_form_screen.dart`, `toll_road_form_screen.dart` |

S06'daki geçiş ücreti dökümü hesaplama modülünün `cost_breakdown_card.dart` dosyasındadır.

## 3. Veritabanı tabloları

Migration **V13** (`V13__tolls.sql`): `toll_points`, `toll_roads` (`04` Bölüm 4.6) ve başlangıç tarifeleri.
Kısıt adları: `chk_toll_points_type`, `chk_toll_points_radius`, `chk_toll_points_price`, `chk_toll_points_position`,
`chk_toll_roads_match`, `chk_toll_roads_price`, `chk_toll_roads_length`, `chk_toll_roads_area`.

### 3.1 Başlangıç verisi: köprü ve tüneller

Nokta, geçişin su üstündeki orta noktasıdır; böylece kıyıdaki yollar tespit yarıçapına girmez.

| Ad | Tür | Konum (yaklaşık) | Yarıçap (m) | Ücret (₺) | Tarife tarihi |
|---|---|---|---|---|---|
| 15 Temmuz Şehitler Köprüsü | bridge | 41.0455, 29.0343 | 300 | 59 | 2026-01-01 |
| Fatih Sultan Mehmet Köprüsü | bridge | 41.0913, 29.0613 | 300 | 59 | 2026-01-01 |
| Yavuz Sultan Selim Köprüsü | bridge | 41.2030, 29.1117 | 300 | 110 | 2026-07-01 |
| Osmangazi Köprüsü | bridge | 40.7547, 29.5153 | 300 | 1170 | 2026-07-01 |
| 1915 Çanakkale Köprüsü | bridge | 40.3400, 26.6361 | 300 | 1170 | 2026-07-01 |
| Avrasya Tüneli | tunnel | 41.0055, 28.9960 | 300 | 330 | 2026-07-01 |

Köprülerin tamamı iki yönde ücretlidir; her geçiş ayrı sayılır.

### 3.2 Başlangıç verisi: otoyollar

Aynı yol kodu birden fazla tarifede kullanıldığı için (ör. `O-7`, `O-21`, `O-31`, `O-52`) kayıtlar enlem ve boylam
sınırlarıyla ayrılır. Ücret, köprü hariç tam parkur ücretidir.

| Ad | Yol kodu | Sınır | Tam parkur ücreti (₺) | `length_km` | Tarife tarihi |
|---|---|---|---|---|---|
| Avrupa Otoyolu (Mahmutbey–Edirne) | `O-3` | boylam ≤ 28.80 | 215 | 216.2 | 2026-01-01 |
| Anadolu Otoyolu (Çamlıca–Akıncı) | `O-4` | boylam 29.08 – 32.60 | 432 | 390.6 | 2026-01-01 |
| Gebze–Orhangazi–İzmir Otoyolu | `O-5` | — | 1355 | 404.7 | 2026-07-01 |
| Malkara–Çanakkale Otoyolu | `O-6` | boylam ≤ 27.10 | 310 | 80.1 | 2026-07-01 |
| Kuzey Marmara Otoyolu (Kınalı–Odayeri) | `O-7` | boylam ≤ 28.84, enlem ≥ 41.10 | 260 | 58.3 | 2026-07-01 |
| Kuzey Marmara Otoyolu (Odayeri–Kurnaköy) | `O-7` | boylam 28.84 – 29.33 | 410 | 65.6 | 2026-07-01 |
| Kuzey Marmara Otoyolu (Kurnaköy–Akyazı) | `O-7` | boylam ≥ 29.33 | 600 | 124.2 | 2026-07-01 |
| Ankara–Niğde Otoyolu | `O-21` | enlem ≥ 37.97 | 925 | 294.5 | 2026-07-01 |
| Niğde–Adana Otoyolu | `O-21,O-51` | enlem ≤ 37.97 | 226 | 161.7 | 2026-01-01 |
| Adana–Gaziantep Otoyolu | `O-52` | boylam 35.75 – 37.35 | 130 | 158.7 | 2026-01-01 |
| Gaziantep–Şanlıurfa Otoyolu | `O-52` | boylam 37.35 – 38.62 | 130 | 111.3 | 2026-01-01 |
| İzmir–Aydın Otoyolu | `O-31` | boylam ≤ 27.80 | 93 | 87.5 | 2026-01-01 |
| Aydın–Denizli Otoyolu | `O-31` | boylam ≥ 27.85 | 590 | 140.8 | 2026-07-01 |
| İzmir–Çeşme Otoyolu | `O-32` | boylam ≤ 26.90 | 68 | 56.9 | 2026-01-01 |
| Menemen–Aliağa–Çandarlı Otoyolu | `O-33` | — | 240 | 56.1 | 2026-07-01 |

Tarife ayırmak dışında amacı olan sınırlar: `O-6` 27.10 (Kınalı'daki bağlantı yolu da `O-6` kodludur), `O-7` enlem
41.10 (ücretsiz Basın Ekspres Yolu da `O-7` kodludur), `O-31` 27.80 – 27.85 (Aydın Çevre Yolu), `O-52` 35.75 ve
38.62 (gişelerin dışındaki ücretsiz kesimler).

`length_km`, otoyolun iki ucu arasındaki rotada Bölüm 5 kural 3 yöntemiyle ölçülen mesafedir. Ücret ve uzunluk aynı
yöntemle ölçüldüğü için otoyolu baştan sona kullanan rota tam parkur ücretini verir.

## 4. Ekranlar

| Ekran | Dosya | Rol | Davranış |
|---|---|---|---|
| S06 geçiş dökümü | `cost_breakdown_card.dart` | G | Geçiş satırları: ad, tutar, otoyolda kullanılan km; gidiş ve dönüşte aynı geçiş "× 2" olarak birleşir; "tahmini" rozeti ve en eski tarife tarihi. Geçiş yoksa "Bu rotada ücretli geçiş yok". `tollsPartial` ise "Geçiş ücretleri eksik olabilir" uyarısı |
| S28 Geçiş tarifeleri | `admin_tolls_screen.dart` | A (`TOLL_EDIT`) | İki bölüm (köprü ve tünel / otoyol); her satırda ad, ücret, tarife tarihi, aktif anahtarı; dokununca form; "Ekle". Boş: "Tarife yok" |
| S28 formları | `toll_point_form_screen.dart`, `toll_road_form_screen.dart` | A (`TOLL_EDIT`) | Üstte ad, ücret, tarife tarihi, aktif; altta kapalı gelen "Eşleme ayarları" bölümü (konum ve yarıçap / yol kodu, uzunluk, sınırlar) |

Hesabım'daki "Yönetim" bölümüne S28 kısayolu eklenir (`TOLL_EDIT`).

## 5. Kullanıcı işlemleri ve iş kuralları

1. **Uygulama:** tespit her bacak (gidiş, dönüş) için ayrı yapılır ve yalnızca aktif kayıtlar kullanılır.
2. **Köprü ve tünel:** rota çizgisinin (noktalar arası doğru parçaları dahil, sadeleştirilmemiş geometri) geçiş
   noktasına en kısa uzaklığı `detection_radius_m` veya daha azsa ücret eklenir; bacak başına en çok bir kez.
3. **Otoyolda gidilen mesafe:** OSRM adımının `ref` alanı `;` ve `,` ile parçalanır, boşluklar kırpılır; parçalardan
   biri kaydın yol kodlarından birine eşitse (büyük/küçük harf duyarsız, tam eşitlik) adım eşleşir. Yol kodu
   boş kayıtta adım adının `name_pattern`'i içermesine bakılır. Eşleşen adımların geometrisinde, orta noktası
   kaydın enlem ve boylam sınırları içinde kalan doğru parçalarının uzunlukları toplanır.
4. **Otoyol ücreti:** `ücret = tam_parkur_ücreti × min(1, gidilen_km / uzunluk_km)` (2 ondalık, `HALF_UP`). Gidilen
   mesafe 2 km'den azsa ücret eklenmez (kavşak geçişleri).
5. **Toplam:** `geçiş = Σ kalemler`, `toplam = yakıt + geçiş`. Kişi başı tutar, aylık maliyet ve istatistik bu
   toplamı kullanır.
6. **Etiket:** tüm kalemler `estimated = true`. Tarife tarihi her kalemde döner.
7. **Eksik veri:** OSRM yanıtında adım geometrisi yoksa otoyol ücreti eklenmez ve `tollsPartial = true` döner; köprü
   ve tünel tespiti sürer.
8. **Önbellek:** aktif tarifeler bellekte tutulur (10 dakika); yönetici değişikliği işlem tamamlanınca temizler.
9. **Yönetim:** ad kayıt türü içinde benzersiz (büyük/küçük harf duyarsız; pasif kayıtlar dahil). Güncelleme (`PUT`) tam değiştirmedir;
   `updated_at` ve `updated_by` yazılır. Silme kaydı pasif yapar. Her işlem `TOLL_UPDATED` denetim olayı bildirir.
10. Geçmiş hesaplamalar ve istatistikler tarife değişince değişmez.
11. **Bilinen sınırlama:** rota servisi bir kesimin ücretli olup olmadığını bildirmez. Otoyolla aynı kodu taşıyan
    ücretsiz çevre yolu kesimlerinde (ör. Bursa Çevre Yolu) 2 km'yi aşan kullanım kısmi ücret doğurabilir; sınırlar
    S28'den ayarlanabilir.

## 6. API detayları

| Metot ve yol | Yetki | İstek | Yanıt |
|---|---|---|---|
| `GET /api/tolls` | `CATALOG_READ` | — | 200 `TollTariffsResponseDto` (aktif kayıtlar) |
| `GET /api/admin/tolls` | `TOLL_EDIT` | — | 200 `AdminTollsResponseDto` (pasifler dahil) |
| `POST /api/admin/tolls/points` | `TOLL_EDIT` | `TollPointRequestDto` | 201 `AdminTollPointDto` |
| `PUT /api/admin/tolls/points/{id}` | `TOLL_EDIT` | `TollPointRequestDto` | 200 `AdminTollPointDto` |
| `DELETE /api/admin/tolls/points/{id}` | `TOLL_EDIT` | — | 204 (pasif yapar) |
| `POST /api/admin/tolls/roads` | `TOLL_EDIT` | `TollRoadRequestDto` | 201 `AdminTollRoadDto` |
| `PUT /api/admin/tolls/roads/{id}` | `TOLL_EDIT` | `TollRoadRequestDto` | 200 `AdminTollRoadDto` |
| `DELETE /api/admin/tolls/roads/{id}` | `TOLL_EDIT` | — | 204 (pasif yapar) |

DTO alanları:

- `TollItemDto` (hesaplama yanıtındaki `tolls`): `name`, `type` (`BRIDGE`/`TUNNEL`/`HIGHWAY`), `amountTl`, `estimated`, `direction` (`OUTBOUND`/`RETURN`), `distanceKm?` (otoyol), `tariffDate`.
- `RouteCostResponseDto`: `tollsIncluded = true`; yeni alan `tollsPartial`.
- `TollPointDto`: `name`, `type` (`bridge`/`tunnel`, istekle aynı biçim), `priceTl`, `tariffDate`. `TollRoadDto`: `name`, `fullPriceTl`, `lengthKm`, `tariffDate`. `TollTariffsResponseDto`: `points`, `roads` (ada göre sıralı).
- `TollPointRequestDto`: `name` (1–100), `type` (`bridge`/`tunnel`), `latitude`, `longitude`, `detectionRadiusM` (50–2000), `priceTl` (0–100 000), `tariffDate`, `active`.
- `TollRoadRequestDto`: `name` (1–100), `roadRef?` (≤ 30, virgülle ayrılmış kodlar), `namePattern?` (3–100), `fullPriceTl` (0–100 000), `lengthKm` (2–2000), `minLat?`, `maxLat?`, `minLng?`, `maxLng?`, `tariffDate`, `active`; `roadRef` veya `namePattern` zorunlu, alt sınır üst sınırdan küçük.
- `AdminTollPointDto`, `AdminTollRoadDto`: istek alanları + `id`, `updatedAt`, `updatedBy` (`{id, displayName}` veya `null`). `AdminTollsResponseDto`: `points`, `roads`.

## 7. Authentication ve Authorization

Tarife okuma misafire açıktır (`CATALOG_READ`). Yönetim uçları `TOLL_EDIT` ister; her controller metodu
`@PreAuthorize` taşır.

## 8. Hata yönetimi ve doğrulama

| HTTP | `error` | Durum |
|---|---|---|
| 400 | `INVALID_REQUEST` | Alan doğrulaması, eşleme alanlarının ikisi de boş, ters sınır |
| 404 | `RESOURCE_NOT_FOUND` | Kayıt yok |
| 409 | `TOLL_NAME_EXISTS` | Aynı adla kayıt var |

Tarife verisi boş veya eksikse hesaplama hata vermez; geçiş ücreti `0` döner. Mobil metin (`05` Bölüm 6'ya
eklenir): `TOLL_NAME_EXISTS` "Bu adla bir tarife zaten var."

## 9. Diğer modüllerle ilişkiler

| Modül | İlişki |
|---|---|
| Hesaplama | `TollCalculator` her bacak için çağrılır; `tolls`, `tollCostTl`, `tollsIncluded`, `tollsPartial` alanları |
| Kayıtlı rotalar | Yeniden hesaplama ve aylık maliyet geçiş ücretini içerir |
| Yönetim | Denetim kaydı, S22 kısayolu |

## 10. Beklenen test senaryoları

Backend birim (`TollCalculator`, `GeoMath`): noktaya doğru parçası uzaklığı (uçları uzak, ortası yakın parça);
yarıçap sınırı; yol kodu ayrıştırma (`O-4;E80`, `O-4` ile `O-41` karışmaz); sınırla ayrılan iki kayıt; kısmi
kullanım oranı; tam parkuru aşan mesafede üst sınır; 2 km altı; adım geometrisi yok → `tollsPartial`.

Backend entegrasyon (`*IT`, rota servisi sahte):

| # | Senaryo | Beklenen |
|---|---|---|
| G1 | Köprüden geçen gidiş-dönüş rota | İki kalem (`OUTBOUND`, `RETURN`); toplam = yakıt + geçiş |
| G2 | Otoyolun yarısını kullanan rota | Tam parkur ücretinin yarısı, `distanceKm` dolu |
| G3 | Ücretli geçişi olmayan rota | `tolls` boş, `tollsIncluded = true` |
| G4 | Kişi başı tutar, istatistik ve kayıtlı rotanın aylık maliyeti | Geçiş ücreti dahil |
| G5 | Yönetici fiyatı değiştirir, hemen ardından hesaplama | Yeni fiyat |
| G6 | Kayıt silinir | Pasif; `GET /api/tolls`'ta yok, yönetici listesinde var; hesaplamada kullanılmaz |
| G7 | `USER` ile yönetim uçları; misafir `GET /api/tolls` | 403; 200 |
| G8 | Aynı ad (farklı harf); eşleme alanları boş; ters sınır | 409; 400; 400 |

Mobil: S06 dökümü ("× 2" birleşmesi, km, tarih, geçiş yok, eksik uyarısı), S28 listesi ve formları, yetkisiz
kullanıcıda kısayolun görünmemesi.

## 11. Kodlama standartları ve mimari kurallar

`07-coding-standards.md` geçerlidir. Bu modüle özgü kararlar:

1. Tespit yalnızca `TollCalculator`'da; hesaplama modülü sonucu kullanır.
2. Rota geometrisi loglanmaz ve saklanmaz.
3. Para `BigDecimal`; uzaklık hesabı `double` (metre), sonuç km olarak 2 ondalık.
4. Yayınlanmış migration değiştirilmez; tarife güncellemesi S28 üzerinden yapılır.
