# P14 Raporu
Tarih: 2026-12-22
Prompt sürümü: v1

Durum: **TAMAMLANDI** — K1–K8 geçti. K5'in üçüncü rotası O-4 üzerinde ara duraklarla denendi (sapma 1).

## Adım sonuçları

| Adım | Sonuç (geçti / kaldı / atlandı) | Not |
|---|---|---|
| 1 Eşleme ölçümü | geçti | 36 OSRM isteği (sınır 40), istekler arası en az 1,5 sn; betik ve ham yanıtlar silindi |
| 2 V13 migration, entity, repository | geçti | 6 geçiş, 15 otoyol; V1–V12 değişmedi |
| 3 Rota verisi | geçti | `Step`'e `name`, `ref`, `geometry`; şehir içi / otoyol ayrımı aynı |
| 4 Tespit | geçti | `GeoMath`, `TollTariffCache`, `TollCalculator`; haversine `GeoMath`'e taşındı |
| 5 Hesaplamaya bağlama | geçti | |
| 6 Uçlar | geçti | |
| 7 Birim testleri | geçti | 23 yeni test |
| 8 Entegrasyon testleri | geçti | 9 yeni test |
| 9 Doküman | geçti | `docs/05` Bölüm 6'ya bir satır |
| 10 Doğrulama | geçti | Aşağıdaki tablo |

## Kabul kriterleri

| K | Komut | Beklenen | Gerçekleşen | Sonuç |
|---|---|---|---|---|
| K1 | `mvn -q -DskipTests package` | Hatasız | Çıkış 0, çıktı yok | GEÇTİ |
| K2 | `mvn test` (ortam değişkensiz) | Başarısız 0 | `Tests run: 330, Failures: 0, Errors: 0, Skipped: 0` | GEÇTİ |
| K3 | `mvn verify -Pit` | `BUILD SUCCESS` | 330 birim + `Tests run: 178, Failures: 0, Errors: 0, Skipped: 0`, `BUILD SUCCESS` | GEÇTİ (ikinci denemede) |
| K4 | Gerçek veritabanıyla başlatma | 13 migration; 6 ve 15 satır; sayılar aynı | `Successfully validated 13 migrations`, V13 uygulandı, `Started BackendApplication`; `toll_points` 6, `toll_roads` 15; `users` 2 → 2, `saved_routes` 1 → 1 | GEÇTİ |
| K5 | Dört hesaplama | Aşağıda | Aşağıda | GEÇTİ (sapma 1) |
| K6 | `GET /api/tolls`; `GET /api/admin/tolls` (tokensız) | 200; 401 | 200; 401 | GEÇTİ |
| K7 | `git status --short`; `grep "Map<String"` | Geçici dosya yok; eşleşme yok | Geçici dosya yok; `mobile_app/` altında yalnızca oturum başında da izlenmeyen P13 dosyaları var; grep eşleşmesi yok | GEÇTİ |
| K8 | `git grep -c -F` (izlenmeyen dosyalar dahil) | Hiçbiri bulunmaz | İki JWT anahtarı bulunmadı. DB parolası için bir dosya eşleşti: bu prompt'tan önceki bir test dosyasında, ilgisiz bir değerin parçası | GEÇTİ (sızıntı yok) |

- **K3 ilk denemede kaldı (178 testten 1'i).** `AdminUserIT` T11, bütün yönetim uçlarını açık bir listeyle karşılaştırır; 7 yeni uç listede yoktu. Uçlar listeye eklendi, böylece hepsinde `USER` için 403 de denetleniyor; K3 baştan çalıştırıldı.
- K4–K6 18080 portunda denendi, uygulama sonra kapatıldı. V13 artık gerçek veritabanında uygulanmış durumda; dosyası değiştirilmemelidir.
- K5 gerçek veritabanına 4 istatistik satırı ekledi (`route_calculations` 5 → 9). Veri silinmedi.

### K5 dökümü

| Rota | Mesafe (km) | Geçişler | Geçiş (₺) | Yakıt (₺) | Toplam (₺) |
|---|---|---|---|---|---|
| Kadıköy → Beşiktaş | 13,15 | 15 Temmuz Şehitler Köprüsü 59 | 59,00 | 24,26 | 83,26 |
| Gebze → Bursa | 108,09 | Osmangazi Köprüsü 1170; Gebze–Orhangazi–İzmir 284,58 (85,00 km) | 1454,58 | 164,21 | 1618,79 |
| Çamlıca → Akıncı (O-4 üzerinde iki durakla) | 418,79 | Çamlıca–Akıncı 432 (390,65 km) | 432,00 | 626,08 | 1058,08 |
| Üsküdar → Beykoz (sahil, iki durakla) | 19,80 | yok | 0,00 | 36,54 | 36,54 |

Dördünde de `tollsPartial = false`.

### Entegrasyon senaryoları

| Senaryo | Test (`TollIT`) |
|---|---|
| G1 | `g1RoundTripOverBridge` (geometrinin loglanmadığını da denetler) |
| G2 | `g2HalfOfRoad` |
| G3 | `g3NoTolls` (adım geometrisi yokken `tollsPartial` dahil) |
| G4 | `g4TollsAreInDerivedCosts` |
| G5 | `g5PriceChangeIsImmediate`, `g5CreateAndReplace` |
| G6 | `g6DeleteDeactivates` |
| G7 | `g7Authorization` |
| G8 | `g8InvalidRequests` |

**Test sayıları:** 330 birim (önceki 307), 178 entegrasyon (önceki 169).

## Adım 1 ölçümleri

### Köprü ve tüneller

Altı noktanın hepsi rotaya 100 m'den yakın; konumlar `toll.md`'deki gibi kullanıldı.

| Ad | Rotaya uzaklık (m) | Ölçülen en yakın kıyı yolu (m) |
|---|---|---|
| 15 Temmuz Şehitler Köprüsü | 13 | 634 |
| Fatih Sultan Mehmet Köprüsü | 9 | 403 |
| Yavuz Sultan Selim Köprüsü | 5 | 1219 |
| Osmangazi Köprüsü | 36 | > 3000 (yalnızca güney kıyısı ölçüldü) |
| 1915 Çanakkale Köprüsü | 8 | 1862 |
| Avrasya Tüneli | 16 | 854 |

Hiçbir kıyı yolu 300 m yarıçapa girmiyor.

### Otoyollar (V13'e yazılan kesin değerler)

Kalın değerler `toll.md` Bölüm 3.2'den farklıdır. Ücretler ve tarife tarihleri birebir aynıdır. On beş hattın hepsi yol koduyla eşleşti; **pasif yüklenen hat yok**.

| Ad | Yol kodu | Sınır | `length_km` | Bilinen uzunluk, fark |
|---|---|---|---|---|
| Mahmutbey–Edirne | `O-3` | boylam ≤ 28,80 | 216,2 | 211,9; +%2,0 |
| Çamlıca–Akıncı | `O-4` | boylam 29,08 – 32,60 | 390,6 | 380,7; +%2,6 |
| Gebze–Orhangazi–İzmir | `O-5` | — | 404,7 | — |
| Malkara–Çanakkale | `O-6` | **boylam ≤ 27,10** | 80,1 | — |
| Kınalı–Odayeri | `O-7` | **boylam ≤ 28,84; enlem ≥ 41,10** | 58,3 | — |
| Odayeri–Kurnaköy | `O-7` | boylam **28,84** – 29,33 | 65,6 | — |
| Kurnaköy–Akyazı | `O-7` | boylam ≥ 29,33 | 124,2 | — |
| Ankara–Niğde | `O-21` | enlem ≥ **37,97** | 294,5 | — |
| Niğde–Adana | `O-21,O-51` | enlem ≤ **37,97** | 161,7 | 168,5; −%4,0 |
| Adana–Gaziantep | `O-52` | boylam **35,75** – 37,35 | 158,7 | 157; +%1,1 |
| Gaziantep–Şanlıurfa | `O-52` | boylam 37,35 – **38,62** | 111,3 | 120; −%7,3 |
| İzmir–Aydın | `O-31` | boylam ≤ **27,80** | 87,5 | 99,6; −%12,1 |
| Aydın–Denizli | `O-31` | boylam ≥ 27,85 | 140,8 | — |
| İzmir–Çeşme | `O-32` | boylam ≤ 26,90 | 56,9 | 56,3; +%1,1 |
| Menemen–Aliağa–Çandarlı | `O-33` | — | 56,1 | — |

Sınırların değişme nedenleri:

- **`O-6`:** Kınalı'daki 3,2 km'lik bağlantı yolu da `O-6` kodlu. Sınırsız kayıt, Kınalı'dan geçen rotaya Malkara–Çanakkale ücreti eklerdi.
- **`O-7`, enlem:** İstanbul'daki Basın Ekspres Yolu da `O-7` kodlu.
- **`O-7`, 28,84:** Odayeri kavşağı bu boylamda. 28,87 sınırı, Odayeri'den doğuya giden rotaya 2,7 km'lik batı kesimi ücreti eklerdi.
- **`O-21`, 37,97:** Niğde kavşağı 37,965–37,973 enleminde. 37,95 sınırında Niğde kavşağından güneye giden rotanın 1,95 km'si Ankara–Niğde'ye sayılıyordu; 2 km eşiğinin hemen altında.
- **`O-52`, 35,75:** İlk ölçüm 189,6 km çıktı (+%20,8). Fark, Adana ile Yılankale gişesi arasındaki ücretsiz kesimdir; sınır konunca 158,7 km oldu.
- **`O-52`, 38,62:** Şanlıurfa Batı gişesinin doğusu ücretsizdir.
- **`O-31`, 27,80:** Aradaki 5 km'lik Aydın Çevre Yolu artık iki tarifeye de girmiyor.

`O-52`'nin ücretli kesimi [Wikipedia, Otoyol 52](https://en.wikipedia.org/wiki/Otoyol_52) çıkış tablosundan doğrulandı; tablo gişe koordinatı vermez, 35,75 ve 38,62 ölçüm verisinden seçildi.

Kesin değerler, ölçümde alınan bütün rotalara uygulandı: kıyı yollarında ve kavşak geçişlerinde yanlış ücret çıkmadı.

## Değişen ve oluşan dosyalar

- **Yeni, ana (21):** `V13__tolls.sql`; `TollController`, `AdminTollController`; `TollPointDto`, `TollRoadDto`, `TollTariffsResponseDto`, `AdminTollPointDto`, `AdminTollRoadDto`, `AdminTollsResponseDto`, `TollPointRequestDto`, `TollRoadRequestDto`; `TollPoint`, `TollRoad`; `TollNameExistsException`; `TollMapper`; `TollPointRepository`, `TollRoadRepository`; `GeoMath`, `TollTariffCache`, `TollCalculator`, `TollAdminService`
- **Yeni, test (3):** `TollIT`, `TollCalculatorTest`, `GeoMathTest`
- **Değişen, ana (7):** `RouteCostResponseDto`, `TollItemDto`, `GlobalExceptionHandler`, `SecurityConfig`, `CalculationEngineService`, `RoutingResult`, `RoutingService`
- **Değişen, test (7):** `GlobalExceptionHandlerTest`, `AbstractIntegrationTest`, `AdminUserIT`, `CalculationIT`, `CalculationEngineServiceTest`, `RoadSplitterTest`, `RoutingServiceTest`
- **Doküman:** `docs/05-ui-ux-guidelines.md` (1 satır)

Yeni bağımlılık yok. Commit atılmadı.

## Prompt'tan sapmalar ve sebepleri

1. **K5'in üçüncü rotası duraklarla denendi.** Duraksız istekte OSRM, Gebze–Akyazı arasında `O-4` yerine Kuzey Marmara Otoyolu'nu seçiyor. Adım 1 verisiyle o rotanın ücreti yaklaşık 884 ₺'dir: `O-4` 284 ₺ (256,7 km) ve Kurnaköy–Akyazı 600 ₺. Tam parkuru ölçmek için `O-4` üzerinde iki durak verildi. Sahil rotası da sahilden gitsin diye iki durakla istendi.
2. **`toll.md`'de olmayan sınırlar eklendi** (`O-6`, `O-7` enlemi, `O-52`'nin iki ucu). Bölüm 3.2'deki "gerçek veriyle uyuşmuyorsa ölçülen değer kullanılır" kararına dayanır.
3. **`O-52` için OSRM dışında bir kaynağa bakıldı** (web araması ve Wikipedia); %15'i aşan fark OSRM verisiyle açıklanamıyordu.

## Açık sorular ve sorunlar

1. **`toll.md` Bölüm 3.2 güncel değil.** Sınırlar yukarıdaki tabloya göre güncellenmeli; girdi dokümanı olduğu için dokunulmadı.
2. **`docs/security/authorization.md` Bölüm 2.3'te `GET /api/admin/tolls` yok,** yalnızca `POST/PUT/DELETE` yazılı. Uç `toll.md`'ye göre `TOLL_EDIT` ile korunuyor.
3. **`backend/README.md` hâlâ "`V1`–`V12`" diyor;** prompt istemediği için değiştirilmedi.
4. **`type` iki biçimde dönüyor.** Hesaplama kalemlerinde `BRIDGE`/`TUNNEL`; `toll.md` `TollPointDto` için biçim belirtmediğinden tarife uçlarında istekle aynı `bridge`/`tunnel` kullanıldı. P15 bunu dikkate almalı.
5. **Pasif kaydın adı kullanımda kalır.** Silinen tarifenin adıyla yeni kayıt `409` verir; eski kayıt `PUT` ile yeniden etkinleştirilebilir.
6. **Ücretsiz kesimlerin tamamı ayıklanamadı.** OSRM yanıtı hangi kesimin ücretli olduğunu bildirmiyor. Bursa Çevre Yolu gibi aynı kodu taşıyan kesimler, 2 km'yi aşan yerel kullanımda kısmi ücret doğurabilir. Sınırlar S28'den düzeltilebilir.
7. **İzmir–Aydın ölçümü bilinenden %12,1 kısa** (sınır %15). Kısmi kullanımda ücret biraz yüksek çıkar, tam parkurda değişmez.
