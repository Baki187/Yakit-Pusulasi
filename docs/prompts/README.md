# Prompt Dokümanları — Yazım Standardı ve İndeks

Bu klasör, yapay zekâ ajanına (Claude Code vb.) verilen **tüm prompt'ları** içerir.
Amaç: hangi aşamada hangi komutun verildiğini kayıt altına almak ve aynı dokümanlarla
projeyi yeniden üretilebilir biçimde kurabilmek.

## 1. Dosya adı ve numaralandırma

1. Prompt dosyası: `P<nn>_<kebab-case-ingilizce-ad>.md` (ör. `P01_environment-setup.md`).
2. Numara çalıştırma sırasını gösterir. Boş bir klasörde `P01`'den başlayıp sırayla uygulamak projeyi üretmelidir.
3. Numara **asla yeniden kullanılmaz**. Bir prompt düzeltilirse aynı dosyanın sonundaki "Sürüm notları" bölümüne `v2`, `v3` yazılır (ne değişti, neden).
4. `P00` bir bakım prompt'udur: mevcut koda yapılan düzeltmeleri içerir, yeniden üretim zincirinin dışındadır. (Dosya adı istisna olarak Türkçe kalmıştır.)
5. Bitiş raporları: `docs/prompts/raporlar/P<nn>_rapor.md`.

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

## 4. Bitiş raporu şablonu

Ajan, bitişte bu başlıklarla `docs/prompts/raporlar/P<nn>_rapor.md` dosyasını yazar ve
aynı özeti ajan oturumuna da yazar:

```
# P<nn> Raporu
Tarih: ...        Kullanılan araç/model (bilgi için): ...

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

Durum değerleri: **Taslak** (yazıldı), **Çalıştırıldı** (ajan uyguladı), **Doğrulandı** (kabul kriterleri tek tek geçti).

| ID | Ad | Modül | Bağımlılık | Gereksinim kodları | Durum |
|---|---|---|---|---|---|
| P00 | Temizlik ve Android derleme (bakım) | Altyapı | yok | — | Çalıştırıldı |
| P01 | Ortam kurulumu ve doğrulama | Altyapı | yok | — | Taslak |
| P02 | Depo iskeleti ve ilk derleme | Altyapı | P01 | — | Planlandı |

Gereksinim kodları (FR-xx) `docs/02-functional-requirements.md` yazıldığında doldurulacak.
