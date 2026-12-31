# Prompt Dokümanları — Yazım Standardı ve İndeks

Bu klasör, yapay zekâ ajanına (Claude Code vb.) verilen **tüm prompt'ları** içerir.
Amaç: hangi aşamada hangi komutun verildiğini kayıt altına almak ve aynı dokümanlarla
projeyi yeniden üretilebilir biçimde kurabilmek.

## 1. Dosya adı ve numaralandırma

1. Prompt dosyası, ilgili modülün klasöründedir: `<modül>/P<nn>_<kebab-case-ingilizce-ad>.md` (ör. `setup/P01_environment-setup.md`).
2. Numara çalıştırma sırasını gösterir. Klasörler yalnızca gruplar, sırayı belirlemez. Boş bir klasörde `P01`'den başlayıp sırayla uygulamak projeyi üretmelidir.
3. Numara **asla yeniden kullanılmaz**. Bir prompt düzeltilirse aynı dosyanın sonundaki "Sürüm notları" bölümüne `v2`, `v3` yazılır (ne değişti, neden).
4. `P00` bir bakım prompt'udur: mevcut koda yapılan düzeltmeleri içerir, yeniden üretim zincirinin dışındadır. (Dosya adı istisna olarak Türkçe kalmıştır.)
5. Bitiş raporları: `docs/raporlar/P<nn>_rapor.md`.
6. İki numara arasına giren prompt harfli numara alır (ör. `P02B`: `P02`'den sonra, `P03`'ten önce). Geçerli çalıştırma sırası Bölüm 5'teki indeks sırasıdır.
7. Prompt'ların birebir kopyaladığı veri dosyaları `docs/prompts/ekler/` altındadır.

### Klasörler

| Klasör | Konu | Prompt'lar | Doküman |
|---|---|---|---|
| `setup/` | Ortam, backend ve mobil iskelet | P00, P01, P02, P02B, P03 | `docs/03-technical-architecture.md`, `docs/07-coding-standards.md` |
| `security/` | Kimlik doğrulama ve yetkilendirme | P04, P05, P06 | `docs/security/`, `docs/modules/auth.md` |
| `vehicle/` | Araç | P07, P08 | `docs/modules/vehicle.md` |
| `calculation/` | Hesaplama, adres ve dış servisler | P09, P10, P21, P22 | `docs/modules/calculation.md` |
| `fuel/` | Yakıt fiyatı | P11 | `docs/modules/fuel.md` |
| `route-fuel-log/` | Kayıtlı rotalar ve yakıt defteri | P12, P13 | `docs/modules/route.md`, `docs/modules/fuel-log.md` |
| `toll/` | Geçiş ücretleri | P14, P15 | `docs/modules/toll.md` |
| `notification/` | Bildirimler | P16 | `docs/modules/notification.md` |
| `admin/` | Yönetim | P17, P18 | `docs/modules/admin.md` |
| `release/` | Yayın, uygulama kimliği | P19, P20 | `docs/08-deployment.md`, `docs/modules/app-info.md` |
| `ekler/` | Prompt'ların kullandığı veri ve görseller | — | — |

Bitiş raporları ayrı klasördedir: [`docs/raporlar/`](../raporlar/README.md).

## 2. Prompt içi numaralandırma

1. Adımlar tek bir sayı dizisidir: `1`, `2`, `3`. Alt adımlar `3.1`, `3.2`.
2. Kabul kriterleri `K1`, `K2`, … Her kriter hangi adıma bağlı olduğunu yazar (`K3 ← adım 2.4`).
3. Bitiş raporu aynı numaraları kullanır.
4. Her adım tek bir iş yapar. Bir adım "ve" ile iki iş içeriyorsa bölünür.
5. Adımın yapanı başında belirtilir: **[İNSAN]** kullanıcı yapar (GUI kurulumu gibi), **[AJAN]** yapay zekâ yapar.

## 3. Prompt şablonu

```
# P<nn> — Başlık

| Alan | Değer |
|---|---|
| ID | P<nn> |
| Modül | ... |
| Bağımlılık | P<mm> (veya yok) |
| Girdi dokümanları | docs/07-coding-standards.md, docs/modules/<modül>.md, ... |
| Hedef | tek cümle |

## 1. Amaç ve kapsam
## 2. Girdi dokümanları        (ajan önce bunları okur)
## 3. Kısıtlar                 (sabit sürümler, "YAPMA" listesi)
## 4. Adımlar                  (1, 1.1, 1.2, 2, ...)
## 5. Kabul kriterleri         (K1, K2, ... komut + beklenen çıktı)
## 6. Bitiş raporu             (aşağıdaki şablon)
## Sürüm notları
```

### Özellik (modül) prompt'larında ek zorunlu içerik

Aşağıdakiler ilgili `docs/modules/<modül>.md` dosyasında tanımlıdır; prompt bunlara
referans verir ve adımlara somut dosya, sınıf, tablo, endpoint adlarıyla yansıtır:

1. Modülün amacı ve kapsamı
2. Veri modelleri
3. Veritabanı tabloları
4. Ekranların tasarımı ve davranışı (yükleniyor / hata / boş durumları dahil)
5. Kullanıcı işlemleri ve iş kuralları
6. API / backend iletişim detayları
7. Authentication ve Authorization gereksinimleri
8. Hata yönetimi ve doğrulama kuralları
9. Diğer modüllerle ilişkiler
10. Beklenen test senaryoları
11. Kodlama standartları ve mimari kurallar (`docs/07-coding-standards.md`)

### Ajan için sabit kurallar (her prompt'ta geçerli)

1. Prompt'ta yazmayan dosya, bağımlılık veya özellik ekleme.
2. Sürümleri prompt'taki gibi kullan; kendi seçtiğin sürüme geçme.
3. Belirsiz bir nokta varsa tahmin etme; raporda "açık soru" olarak yaz ve en dar yorumu uygula.
4. Gerçek parola, anahtar, token'ı koda, loga veya rapora yazma.
5. Commit atma; değişiklikleri çalışma dizininde bırak.
6. Kabul kriterlerindeki komutları gerçekten çalıştır; çalıştırmadığını "çalıştırılmadı" olarak raporla.
7. Prompt hedef durumu tarif eder. Hedefin bir parçası projede zaten varsa yeniden yazma; kabul kriterini çalıştırıp doğrula, yalnızca farkı düzelt. Klasör boşsa her şeyi üret.
8. Ajan prompt dosyalarını (`docs/prompts/<modül>/P*.md`) ve girdi dokümanlarını değiştirmez; yalnızca prompt'un adımlarında açıkça istenen doküman güncellemelerini yapar. Prompt'ta gördüğü hata veya çelişkiyi raporun "Açık sorular ve sorunlar" bölümüne yazar.
9. Prompt'un "mevcut" dediği bir sınıf veya ekran projede yoksa (sıralı ilk kurulum), prompt'un ve kabul kriterlerinin gerektirdiği en küçük çalışan hâlini hedef yapıya uygun olarak oluştur ve raporda belirt; tamamını ilgili modül prompt'u kurar. Olmayan kodun kaldırılmasını veya taşınmasını isteyen adım "gerekmiyor" olarak raporlanır.

## 3.1 Standart yapı (tüm prompt'larda aynı)

Prompt'ların içeriği farklıdır, **iskeleti aynıdır**. Yeni prompt yazılırken ve eskisi düzeltilirken şunlar korunur:

1. Başlık: `# P<nn> — Ad`; hemen altında beş satırlı özet tablosu (ID, Modül, Bağımlılık, Girdi dokümanları, Hedef).
2. Altı numaralı bölüm, bu sırayla ve bu adlarla: `## 1. Amaç ve kapsam`, `## 2. Girdi dokümanları`, `## 3. Kısıtlar`, `## 4. Adımlar`, `## 5. Kabul kriterleri`, `## 6. Bitiş raporu`; en sonda `## Sürüm notları`.
3. Bölüm 1'in sonunda (hedef durum cümlesi) sabit kural 7'nin hatırlatması bulunur.
4. Bölüm 3'ün alt başlıkları: sürüm veya bağımlılık içeren prompt'ta `Sabit sürümler`, her prompt'ta **en son alt başlık** `YAPMA listesi`. Alt başlıklar `### 3.1`, `### 3.2` biçiminde numaralanır.
5. Bölüm 4: tek sayı dizisi, her adımın başında **[İNSAN]** veya **[AJAN]**; son adım her zaman doğrulamadır ("Bölüm 5'teki komutları çalıştır, gerçek çıktıyı rapora işle").
6. Bölüm 5: sütunları `K | Bağlı adım | Komut | Beklenen` olan tek tablo; tablonun altında "çalıştırılamazsa 'çalıştırılmadı' yaz" notu.
7. Bölüm 6: raporun yolunu (`docs/raporlar/P<nn>_rapor.md`) ve prompt'a özgü ek bilgileri yazar; şablonun kendisi bu README'dedir.
8. Sürüm notları: `- vN (tarih): ne değişti, neden`.
9. Dil Türkçedir; dosya, sınıf, komut adları olduğu gibi yazılır. Dokümanda açık soru bırakılmaz.

Hızlı denetim (her prompt dosyasında 7 başlığın hepsi bulunmalı):
`grep -c "^## [1-6]\. \|^## Sürüm notları" docs/prompts/*/P*_*.md` çıktısı her prompt için `7` olmalıdır.

## 4. Bitiş raporu şablonu

Ajan, bitişte bu başlıklarla `docs/raporlar/P<nn>_rapor.md` dosyasını yazar ve
aynı özeti ajan oturumuna da yazar:

```
# P<nn> Raporu
Tarih: ...

## Adım sonuçları
| Adım | Sonuç (geçti / kaldı / atlandı) | Not |

## Kabul kriterleri
| K | Komut | Beklenen | Gerçekleşen | Sonuç |

## Değişen ve oluşan dosyalar
## Prompt'tan sapmalar ve sebepleri
## Açık sorular ve sorunlar
```

Rapor ajanın beyanıdır; asıl kanıt kabul kriterlerindeki komutlardır. Komutlar
başkası tarafından da çalıştırılıp doğrulanabilir.

## 5. İndeks

Durum değerleri: **Planlandı** (henüz yazılmadı), **Taslak** (yazıldı), **Çalıştırıldı** (ajan uyguladı), **Doğrulandı** (kabul kriterleri tek tek geçti).

| ID | Ad | Modül | Bağımlılık | Gereksinim kodları | Durum |
|---|---|---|---|---|---|
| [P00](setup/P00_temizlik_ve_android_derleme.md) | Temizlik ve Android derleme (bakım) | Altyapı | yok | — | Doğrulandı (K1–K7 geçti; K8 paylaşım denemesi P10'da tamamlandı) |
| [P01](setup/P01_environment-setup.md) | Ortam kurulumu ve doğrulama | Altyapı | yok | — | Doğrulandı |
| [P02](setup/P02_backend-skeleton.md) | Backend iskeleti | Altyapı (backend) | P01 | — | Doğrulandı (v2, K1–K10 geçti; 29 test) |
| [P02B](setup/P02B_backend-catalog-base.md) | Backend katalog temeli (V1–V6, başlangıç verisi, okuma uçları) | Altyapı (backend) | P02 | FR-VEH-01, FR-FUEL-01 | Doğrulandı (v1, K1–K6 mevcut proje üzerinde geçti; 425 birim testi) |
| [P03](setup/P03_mobile-skeleton.md) | Mobil iskelet (Flutter) | Altyapı (mobil) | P01 | — | Doğrulandı (v3, K1–K9 geçti; v3 renk eklemesi P13 ile uygulandı) |
| [P04](security/P04_backend-auth-core.md) | Backend kimlik altyapısı ve giriş (V7, V8, güvenlik) | Kimlik ve yetki (backend 1/3) | P02, P02B | FR-AUTH-01..06, FR-ROLE-01..03 | Doğrulandı (v2, K1–K16 geçti; 76 test) |
| [P05](security/P05_backend-user-management.md) | Backend kullanıcı yönetimi, ilk yönetici ve entegrasyon testleri | Kimlik ve yetki (backend 2/3) | P04 | FR-AUTH-07, FR-AUTH-08, FR-ROLE-05..07 | Doğrulandı (v2, K1–K11 geçti; 96 birim + 64 entegrasyon testi) |
| [P06](security/P06_mobile-auth.md) | Mobil kimlik (giriş, kayıt, profil, yetkiye göre menü) | Kimlik ve yetki (mobil 3/3) | P03, P05 | FR-AUTH-01..04, FR-AUTH-06..08, FR-ROLE-04 | Doğrulandı (v1, K1–K11 geçti; 95 test) |
| [P07](vehicle/P07_backend-vehicle.md) | Backend araç modülü (V9, kişisel tüketim, öneri inceleme, katalog yönetimi) | Araç (backend) | P05 | FR-VEH-01..07 | Doğrulandı (v2, K1–K8 geçti; 160 birim + 103 entegrasyon testi) |
| [P08](vehicle/P08_mobile-vehicle.md) | Mobil araç modülü (S07–S10, S25, S26) | Araç (mobil) | P06, P07 | FR-VEH-01..07 | Doğrulandı (v1, K1–K10 geçti; 149 test) |
| [P09](calculation/P09_backend-calculation.md) | Backend hesaplama ve adres (V10, duraklar, CO₂, istatistik, sınırlar) | Hesaplama (backend) | P07 | FR-CALC-01..10, FR-SHARE-03, NFR-05, NFR-06 | Doğrulandı (v2, K1–K9 geçti; 236 birim + 124 entegrasyon testi) |
| [P10](calculation/P10_mobile-calculation.md) | Mobil hesaplama ve adres (S04, S05, S06) | Hesaplama (mobil) | P08, P09 | FR-CALC-01..10, FR-SHARE-01..03 | Doğrulandı (v1, K1–K10 geçti; 190 test) |
| [P11](fuel/P11_fuel-price.md) | Yakıt fiyatı modülü (V11, S11, S27, misafir özel fiyat, zaman aşımı, harita kaynak gösterimi) | Yakıt fiyatı (backend ve mobil) | P09, P10 | FR-FUEL-01..04, FR-FUEL-06 | Doğrulandı (v1, K1–K11 geçti; 267 birim + 141 entegrasyon + 212 mobil test) |
| [P12](route-fuel-log/P12_backend-routes-fuellog.md) | Backend kayıtlı rotalar, yakıt defteri ve bakım görevi (V12) | Rotalar ve yakıt defteri (backend) | P11 | FR-ROUTE-01..05, FR-LOG-01..05 | Doğrulandı (v2, K1–K8 geçti; 307 birim + 169 entegrasyon testi) |
| [P13](route-fuel-log/P13_mobile-routes-fuellog.md) | Mobil kayıtlı rotalar ve yakıt defteri (S12–S15) | Rotalar ve yakıt defteri (mobil) | P12 | FR-ROUTE-01..05, FR-LOG-01..05 | Doğrulandı (v2, K1–K9 geçti; 282 test) |
| [P14](toll/P14_backend-tolls.md) | Backend geçiş ücretleri (V13) | Geçiş ücretleri (backend) | P12 | FR-TOLL-01..04, FR-CALC-05 | Doğrulandı (v2, K1–K8 geçti; 330 birim + 178 entegrasyon testi) |
| [P15](toll/P15_mobile-tolls.md) | Mobil geçiş ücretleri (S06 dökümü, S28) | Geçiş ücretleri (mobil) | P13, P14 | FR-TOLL-01..04, FR-CALC-05 | Doğrulandı (v2, K1–K9 geçti; 323 test) |
| [P16](notification/P16_notifications.md) | Bildirimler (V14, zil, S16, bildirim tercihi) | Bildirimler (backend ve mobil) | P11, P12, P15 | FR-NOTIF-01, FR-NOTIF-04, FR-NOTIF-05 | Doğrulandı (v2, K1–K10 geçti; 336 birim + 189 entegrasyon, 366 mobil test) |
| [P17](admin/P17_backend-admin.md) | Backend yönetim: istatistik, denetim kaydı, ayarlar (V15) | Yönetim (backend) | P05, P14, P16 | FR-ADMIN-01, FR-ADMIN-03..05 | Doğrulandı (K1–K8 geçti; 372 birim + 216 entegrasyon testi) |
| [P18](admin/P18_mobile-admin.md) | Mobil yönetim paneli (S22, S23, S24, S29, S30) | Yönetim (mobil) | P16, P17 | FR-ADMIN-01..05, FR-ROLE-05, FR-ROLE-07 | Doğrulandı (K1–K8 geçti; 442 test) |
| [P19](release/P19_deployment.md) | Yayın: Render, Neon ve imzalı APK | Yayın ve işletim | P12, P17, P18 | NFR-03, NFR-05 | Doğrulandı (v2, K1–K11 geçti; canlı ortam ve telefon) |
| [P20](release/P20_final-polish.md) | Uygulama kimliği, gizlilik politikası ve son rötuşlar (S20, simge) | Uygulama kimliği ve bilgi (mobil) | P18, P19 | FR-UX-03, FR-UX-04 | Doğrulandı (v2, K1–K8 geçti; 466 test) |
| [P21](calculation/P21_external-services.md) | Dış servis dayanıklılığı: adres arama ve rota yedekleri | Hesaplama (backend ve mobil) | P19, P20 | FR-CALC-01, FR-CALC-08, NFR-06 | Doğrulandı (v2, K1–K8 geçti; 396 + 217 + 470 test) |
| [P22](calculation/P22_geocoding-provider.md) | Anahtarlı adres servisi (Geoapify) | Hesaplama (backend ve mobil) | P21 | FR-CALC-08, NFR-06 | Doğrulandı (v3, K1–K7 geçti; 418 + 217 + 471 test) |

