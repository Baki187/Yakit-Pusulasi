# Öneriler

## Flutter Tema / Tasarım Önerileri (13.11.2026)

Görsel karşılaştırma (telefon maketleriyle): https://claude.ai/artifact/LX72cHqYp7jHSAvJPf63Z9
İlgili eksikler: `düzeltilmesiGerekenler.md` → "Flutter Kısmı"

---

## Palet A — Otoyol ⭐ (Önerilen)

Renkler Türkiye'deki trafik levhalarından geliyor: otoyol levhaları **yeşil**, şehir içi / devlet yolu levhaları **mavi**. Uygulamanın şehir içi / otoyol ayrımı kullanıcının zaten tanıdığı renklerle anlatılıyor. Maliyet rakamı akaryakıt pompası sarısıyla vurgulanıyor. Açık + koyu tema birlikte.

| Token | Açık tema | Koyu tema | Görevi |
|---|---|---|---|
| `primary` | `#0F7A4F` | `#2FB57A` | Ana aksiyon, varış, otoyol |
| `onPrimary` | `#FFFFFF` | `#06140E` | Primary üstündeki metin |
| `secondary` | `#1F5FBF` | `#5B9BF0` | Kalkış, şehir içi |
| `cost` | `#C98A00` | `#FFC233` | Para tutarları |
| `background` | `#F4F6F5` | `#0F1513` | Ekran zemini |
| `surface` | `#FFFFFF` | `#18201D` | Kart, panel |
| `surfaceVariant` | `#E9EEEC` | `#222C28` | Chip, input dolgusu |
| `onSurface` | `#15201B` | `#E8EEEB` | Ana metin |
| `muted` | `#5C6B64` | `#93A39B` | İkincil metin |

- ✅ Açık tema OSM haritasıyla uyumlu (koyu panel / açık harita çatışması biter)
- ✅ Renklerin anlamı sabit
- ⚠️ En çok değişiklik gerektiren seçenek

## Palet B — Gece Asfaltı

Mevcut koyu havayı koruyor; morun yerine yol çizgisi sarısı. Tek tema (koyu).

| Token | Değer | Görevi |
|---|---|---|
| `primary` | `#FFC93C` | Ana aksiyon, otoyol (şerit sarısı) |
| `onPrimary` | `#1A1405` | Primary üstündeki metin |
| `secondary` | `#3CC8E0` | Şehir içi, elektrik |
| `background` | `#121418` | Grafit zemin |
| `surface` | `#1C2026` | Kart, panel |
| `surfaceVariant` | `#262B33` | Chip, input |
| `onSurface` | `#ECEEF1` | Ana metin |
| `muted` | `#9097A3` | İkincil metin |

- ✅ Mevcut tasarıma en yakın modern seçenek
- ⚠️ Koyu harita karosu gerekir (ör. CARTO Dark Matter — atıf ve kullanım şartları kontrol edilmeli)
- ⚠️ Açık tema yok

## Palet C — Mevcut Renkler, Düzenli

Mor ve turkuaz kalıyor; sadece token sistemine bağlanıyor.

| Token | Değer |
|---|---|
| `primary` | `#6C63FF` |
| `secondary` | `#03DAC6` |
| `background` | `#0F0F1A` |
| `surface` | `#1A1A2E` |
| `surfaceVariant` | `#252542` |

- ✅ En az kod değişikliği
- ⚠️ Açık harita / koyu panel çatışması çözülmüyor; konu (yol, yakıt) ile bağı zayıf

---

## Her Palet İçin Ortak Tasarım Kuralları

### Yazı tipleri
- **Başlık ve rakamlar:** Barlow (yol levhası yazısından esinlenmiş, Türkçe karakter desteği tam)
- **Metin:** Manrope
- `google_fonts` paketiyle eklenebilir. Rakamlarda tabular figür (`FontFeature.tabularFigures()`) kullanılmalı.

| Rol | Boyut / Ağırlık |
|---|---|
| Maliyet rakamı | 40 / Bold |
| Ekran başlığı | 22 / SemiBold |
| Kart başlığı | 17 / SemiBold |
| Metin | 15 / Regular |
| İkincil metin | 13 / Medium |
| Etiket | 12 / Bold, büyük harf, hafif harf aralığı |

### Boşluk ve köşeler
| Öğe | Değer |
|---|---|
| Boşluk ölçeği | 4 · 8 · 12 · 16 · 24 · 32 |
| Köşe: chip, input | 10 |
| Köşe: kart, buton | 14 |
| Köşe: alt panel | 24 (yalnızca üst köşeler) |
| Ekran kenar boşluğu | 16 |
| Minimum dokunma alanı | 48 × 48 |

### Renk anlamları (sabit)
| Anlam | Token |
|---|---|
| Ana aksiyon, varış, otoyol | `primary` |
| Kalkış, şehir içi | `secondary` |
| Para tutarları | `cost` |
| Hata | `error` |
| Uyarı (ör. 5 araç limiti) | `warning` |

### Ekran bazlı öneriler
- **Harita:** Üstte arama çubuğu + menü butonu; altta sürüklenebilir panel (kalkış/varış adresleri, seçili araç chip'i, gidiş-dönüş chip'i, "Maliyeti hesapla" butonu). Varış seçilince rota önizlemesi çizilsin. A/B işaretçileri. OSM atfı.
- **Sonuç:** En üstte büyük maliyet kartı (`995,40 ₺` + "23,7 L benzin × 42,00 ₺/L" açıklaması); altında Mesafe / Süre / Tüketim üçlüsü; şehir içi / otoyol oran çubuğu; mini rota haritası.
- **Araç ekleme:** Adım göstergesi (1/4), marka arama kutusu, `PopScope` ile adım adım geri.
- **Sayı biçimi:** `intl` paketi ile `tr_TR` (`1.234,56 ₺`).

### Uygulama sırası önerisi
1. `core/theme/` altında token dosyaları (`app_colors.dart`, `app_spacing.dart`, `app_text.dart`) ve `ThemeData` (açık + koyu).
2. Ortak widget'lar (kart, chip, birincil buton, bilgi satırı).
3. Ekranları tek tek token'lara geçirmek: Harita → Sonuç → Yakıt fiyatı → Araçlarım → Araç ekleme.
