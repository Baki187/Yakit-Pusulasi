# Raporlar

Bu klasör, `docs/prompts/` altındaki prompt'ların **uygulama ve test sonuçlarını** içerir. Prompt ne yapılacağını
anlatır; rapor ne yapıldığını, hangi testin hangi sonucu verdiğini ve prompt'tan nerede ayrılındığını gösterir.
Her prompt'un aynı numarayı taşıyan bir raporu vardır: `P04` prompt'unun raporu `P04_rapor.md` dosyasıdır.

## Rapor nasıl oluşur?

1. Yapay zekâ ajanı prompt'taki adımları uygular.
2. Prompt'un kabul kriterlerindeki komutları çalıştırır ve gerçek çıktıyı rapora yazar.
3. Telefon veya emülatör denemesi gibi adımları kullanıcı yapar; sonuç rapora eklenir.
4. Eksik çıkarsa prompt düzeltilir (`v2`, `v3`), yeniden uygulanır ve rapor güncellenir.

## Raporda neler var?

| Bölüm | Ne anlatır |
|---|---|
| Adım sonuçları | Prompt'taki her adımın sonucu |
| Kabul kriterleri | Çalıştırılan komut, beklenen ve gerçekleşen sonuç (`K1`, `K2`, …) |
| Değişen ve oluşan dosyalar | Prompt'un projede dokunduğu dosyalar |
| Prompt'tan sapmalar ve sebepleri | Prompt'tan farklı yapılan işler ve nedenleri |
| Açık sorular ve sorunlar | O çalıştırmada görülen eksikler ve bilinen sınırlar |

Raporlar yazıldıkları günün durumunu gösterir. Test sayıları bu yüzden prompt'tan prompt'a artar; dosya yolları ve
açık konular da sonraki prompt'larla değişmiş olabilir. Güncel durum `docs/` altındaki dokümanlardadır.

## Hızlı inceleme için

- Kimlik doğrulama ve yetkilendirme: [P04](P04_rapor.md), [P05](P05_rapor.md), [P06](P06_rapor.md)
- Maliyet hesabı: [P09](P09_rapor.md), [P10](P10_rapor.md)
- Canlı yayın: [P19](P19_rapor.md)
- Son sürümün test sonuçları: [P22](P22_rapor.md); en güncel backend birim testi: [P02B](P02B_rapor.md)

## Rapor listesi

| Rapor | Prompt | Tarih | Sonuç |
|---|---|---|---|
| [P00](P00_rapor.md) | [Temizlik ve Android derleme (bakım)](../prompts/setup/P00_temizlik_ve_android_derleme.md) | 2026-12-19 | K1–K7 geçti; K8 kısmen, paylaşım denemesi [P10](P10_rapor.md)'da tamamlandı |
| [P01](P01_rapor.md) | [Ortam kurulumu ve doğrulama](../prompts/setup/P01_environment-setup.md) | 2026-12-19 | K1–K12 geçti |
| [P02](P02_rapor.md) | [Backend iskeleti](../prompts/setup/P02_backend-skeleton.md) | 2026-12-21 | K1–K10 geçti |
| [P02B](P02B_rapor.md) | [Backend katalog temeli (V1–V6, başlangıç verisi, okuma uçları)](../prompts/setup/P02B_backend-catalog-base.md) | 2026-12-31 | K1–K6 geçti (mevcut proje üzerinde doğrulandı) |
| [P03](P03_rapor.md) | [Mobil iskelet (Flutter)](../prompts/setup/P03_mobile-skeleton.md) | 2026-12-21 | K1–K9 geçti |
| [P04](P04_rapor.md) | [Backend kimlik altyapısı ve giriş (V7, V8, güvenlik)](../prompts/security/P04_backend-auth-core.md) | 2026-12-21 | K1–K16 geçti |
| [P05](P05_rapor.md) | [Backend kullanıcı yönetimi, ilk yönetici ve entegrasyon testleri](../prompts/security/P05_backend-user-management.md) | 2026-12-21 | K1–K11 geçti |
| [P06](P06_rapor.md) | [Mobil kimlik (giriş, kayıt, profil, yetkiye göre menü)](../prompts/security/P06_mobile-auth.md) | 2026-12-22 | K1–K11 geçti |
| [P07](P07_rapor.md) | [Backend araç modülü (V9, kişisel tüketim, öneri inceleme, katalog yönetimi)](../prompts/vehicle/P07_backend-vehicle.md) | 2026-12-22 | K1–K8 geçti |
| [P08](P08_rapor.md) | [Mobil araç modülü (S07–S10, S25, S26)](../prompts/vehicle/P08_mobile-vehicle.md) | 2026-12-22 | K1–K10 geçti |
| [P09](P09_rapor.md) | [Backend hesaplama ve adres (V10, duraklar, CO₂, istatistik, sınırlar)](../prompts/calculation/P09_backend-calculation.md) | 2026-12-22 | K1–K9 geçti |
| [P10](P10_rapor.md) | [Mobil hesaplama ve adres (S04, S05, S06)](../prompts/calculation/P10_mobile-calculation.md) | 2026-12-22 | K1–K10 geçti |
| [P11](P11_rapor.md) | [Yakıt fiyatı modülü (V11, S11, S27, misafir özel fiyat, zaman aşımı, harita kaynak gösterimi)](../prompts/fuel/P11_fuel-price.md) | 2026-12-22 | K1–K11 geçti |
| [P12](P12_rapor.md) | [Backend kayıtlı rotalar, yakıt defteri ve bakım görevi (V12)](../prompts/route-fuel-log/P12_backend-routes-fuellog.md) | 2026-12-22 | K1–K8 geçti |
| [P13](P13_rapor.md) | [Mobil kayıtlı rotalar ve yakıt defteri (S12–S15)](../prompts/route-fuel-log/P13_mobile-routes-fuellog.md) | 2026-12-22 | K1–K9 geçti |
| [P14](P14_rapor.md) | [Backend geçiş ücretleri (V13)](../prompts/toll/P14_backend-tolls.md) | 2026-12-22 | K1–K8 geçti |
| [P15](P15_rapor.md) | [Mobil geçiş ücretleri (S06 dökümü, S28)](../prompts/toll/P15_mobile-tolls.md) | 2026-12-22 | K1–K9 geçti |
| [P16](P16_rapor.md) | [Bildirimler (V14, zil, S16, bildirim tercihi)](../prompts/notification/P16_notifications.md) | 2026-12-22 | K1–K10 geçti |
| [P17](P17_rapor.md) | [Backend yönetim: istatistik, denetim kaydı, ayarlar (V15)](../prompts/admin/P17_backend-admin.md) | 2026-12-22 | K1–K8 geçti |
| [P18](P18_rapor.md) | [Mobil yönetim paneli (S22, S23, S24, S29, S30)](../prompts/admin/P18_mobile-admin.md) | 2026-12-22 | K1–K8 geçti |
| [P19](P19_rapor.md) | [Yayın: Render, Neon ve imzalı APK](../prompts/release/P19_deployment.md) | 2026-12-23 | K1–K11 geçti |
| [P20](P20_rapor.md) | [Uygulama kimliği, gizlilik politikası ve son rötuşlar (S20, simge)](../prompts/release/P20_final-polish.md) | 2026-12-23 | K1–K8 geçti |
| [P21](P21_rapor.md) | [Dış servis dayanıklılığı: adres arama ve rota yedekleri](../prompts/calculation/P21_external-services.md) | 2026-12-28 | K1–K8 geçti |
| [P22](P22_rapor.md) | [Anahtarlı adres servisi (Geoapify)](../prompts/calculation/P22_geocoding-provider.md) | 2026-12-28 | K1–K7 geçti |
