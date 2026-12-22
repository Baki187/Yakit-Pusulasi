# 07 — Kodlama Standartları ve Mimari Kurallar

Bu doküman projedeki **tüm** prompt'ların ortak kuralıdır. Her prompt bu dosyayı
"girdi doküman" olarak okur. Kural ile kod çelişirse kod düzeltilir veya bu doküman
güncellenir; sessizce sapılmaz.

Kaynak işaretleri: **[Kod]** = mevcut koddan doğrulanmış gerçek, **[Karar]** = yeni
kod için bu dokümanda verilen karar.

## 1. Dil politikası

1. Tanımlayıcılar (sınıf, metot, değişken, tablo, sütun, endpoint, JSON alanı) **İngilizce**. [Kod]
2. Yorumlar, kullanıcıya gösterilen metinler, doğrulama mesajları, hata mesajları ve dokümanlar **Türkçe**. [Kod]
3. Hata kodu (`error` alanı) İngilizce `UPPER_SNAKE_CASE`, `message` Türkçe. [Kod]
4. Doküman dosya adları İngilizce `kebab-case` (ör. `04-database-design.md`). [Karar]

## 2. Yığın ve sabit sürümler

| Bileşen | Sürüm | Kaynak |
|---|---|---|
| Java | 17 | `backend/pom.xml` (`java.version`) [Kod] |
| Spring Boot | 3.3.1 | `pom.xml` parent [Kod] |
| MapStruct | 1.5.5.Final | `pom.xml` [Kod] |
| Lombok | `pom.xml`'deki `lombok.version` | [Kod] |
| Veritabanı | PostgreSQL 14.x (geliştirme makinesinde 14.19 doğrulandı) | [Karar] |
| Şema yönetimi | Flyway, `ddl-auto=validate` | `application.properties` [Kod] |
| Flutter | 3.50.3 (stable) | P00 derleme, analiz ve testleri bu sürümle doğrulandı [Kod] |
| Dart SDK kısıtı | `>=3.4.0 <4.0.0` | `pubspec.yaml` [Kod] |
| Durum yönetimi | `flutter_riverpod` ^2.5.1 | `pubspec.yaml` [Kod] |
| HTTP istemcisi (mobil) | `dio` ^5.7.0 | `pubspec.yaml` [Kod] |
| Lint | `flutter_lints` ^4.0.0 | `pubspec.yaml` [Kod] |

Yeni bağımlılık ekleme kararı prompt'ta açıkça yazılı olmak zorundadır; prompt'ta
olmayan paket eklenmez. [Karar]

## 3. Backend (Java / Spring Boot)

### 3.1 Paket düzeni [Kod]

Kök paket `com.yolhesaplayici`. Alt paketler:
`config`, `controller`, `dto`, `entity`, `exception`, `filter`, `mapper`, `repository`, `service`.
Yeni alt paket gerekirse (ör. `security`) prompt'ta adıyla belirtilir.

### 3.2 İsimlendirme

| Öğe | Kural | Örnek |
|---|---|---|
| Sınıf, record, enum | `PascalCase` | `UserVehicle`, `RouteCostRequestDto` |
| Metot, alan, değişken, parametre | `camelCase` | `getVehicles`, `activeFuelType` |
| Sabit (`static final`) | `UPPER_SNAKE_CASE` | `ADMIN_KEY_HEADER` |
| Paket | tamamı küçük harf, tek kelime | `controller` |
| Controller | `<Konu>Controller` | `UserVehicleController` |
| Servis | `<Konu>Service` | `RoutingService` |
| Repository | `<Entity>Repository` | `TrimRepository` |
| Mapper | `<Konu>Mapper` | `VehicleMapper` |
| Exception | `<Durum>Exception` | `RouteNotFoundException` |
| Entity | Düz isim, sonek yok | `Brand`, `Trim` |
| DTO (yeni) | `<Konu>RequestDto` / `<Konu>ResponseDto` | `UserVehicleRequestDto` [Karar] |
| Test sınıfı | `<Sınıf>Test`, test edilen sınıfla aynı paket | `CalculationEngineServiceTest` |

Not: tüm DTO'larda `Dto` soneki zorunludur.

### 3.3 Kod kalıpları [Kod]

1. DTO'lar Java `record`. Doğrulama anotasyonları (`@NotNull`, `@NotBlank` …) DTO üzerinde, `message` Türkçe.
2. Entity'ler Lombok `@Getter @Setter @NoArgsConstructor` ile, `@Table(name = "...")` açıkça yazılır.
3. Bağımlılık enjeksiyonu yalnızca yapıcı üzerinden: `@RequiredArgsConstructor` + `private final` alanlar. Alan enjeksiyonu (`@Autowired` alan üstünde) yok. [Karar]
4. Entity ile DTO arasındaki dönüşüm MapStruct mapper'ında yapılır; controller içinde elle alan kopyalama yok.
5. İş kuralı servis katmanında. Controller yalnızca istek/yanıt eşler; repository çağırmaz. [Karar]
6. Para ve fiyat alanlarında `BigDecimal` / `NUMERIC`, `double` yok. [Karar]
7. Controller metodunun üstüne tek satırlık Javadoc: `/** GET /api/users/{userId}/vehicles */`.
8. Kod, sunucunun dil ayarından bağımsız çalışır: harf dönüşümünde `Locale.ROOT` kullanılır, JPQL'de `min` fonksiyonu küçük harfle yazılır (Türkçe dil ayarında `MIN` adı `mın`'a dönüşür ve sorgu hata verir).

### 3.4 REST kuralları

| Kural | Değer |
|---|---|
| Taban yol | `/api` [Kod] |
| Kaynak adları | çoğul, küçük harf; çok kelimeli parçalar `kebab-case` (`route-cost`, `resolve-shared-link`) [Kod] |
| Yol parametresi | `camelCase` (`{userId}`, `{vehicleId}`) [Kod] |
| JSON alan adları | `camelCase` (`startYear`, `activeFuelType`) [Kod] |
| Başarılı yanıtlar | GET/PUT/PATCH → `200`, POST (oluşturma) → `201`, DELETE → `204` gövdesiz [Kod] |
| Tarih/saat | ISO-8601 metin [Kod] |

### 3.5 Hata yanıtı biçimi [Kod]

Tüm hatalar şu JSON'u döner (filtrelerde de aynı):

```json
{ "error": "RESOURCE_NOT_FOUND", "message": "Türkçe açıklama", "timestamp": "2026-12-18T21:00:00" }
```

Doğrulama hatasında (`INVALID_REQUEST`) ek olarak `fields` (hatalı alan adları listesi) döner; diğer yanıtlarda bu anahtar bulunmaz. [Karar]

Mevcut hata kodları: `RESOURCE_NOT_FOUND` (404), `INVALID_REQUEST` (400), `METHOD_NOT_ALLOWED` (405),
`UNAUTHORIZED` (401), `FORBIDDEN` (403), `MAX_VEHICLE_LIMIT_REACHED` (409),
`INTERNAL_ERROR` (500). Yeni bir hata kodu eklendiğinde ilgili modül dokümanındaki
hata tablosuna yazılır. [Karar]

## 4. Veritabanı (PostgreSQL / Flyway)

| Kural | Değer |
|---|---|
| Tablo adı | çoğul, `snake_case` (`user_vehicles`) [Kod] |
| Sütun adı | `snake_case` (`brand_id`, `created_at`) [Kod] |
| Birincil anahtar | `id BIGSERIAL PRIMARY KEY` [Kod] |
| Yabancı anahtar | `<tekil_tablo>_id`, `REFERENCES` ile, silme davranışı açıkça yazılır [Kod] |
| Oluşturma zamanı | `created_at TIMESTAMP DEFAULT NOW()` [Kod] |
| İndeks | `idx_<tablo>_<sütun>` [Kod] |
| Sabit değerli alan | `VARCHAR`, değerler küçük harf (`'petrol'`). Yeni tablolarda izin verilen değerler ayrıca `CHECK` kısıtıyla zorlanır [Karar]; mevcut tablolarda yalnızca yorumda yazılıdır [Kod] |
| Benzersizlik kısıtı / indeksi | `uq_<tablo>_<açıklama>` [Karar] |
| Bileşik birincil anahtar | İlişki (köprü) tablolarında kullanılır (`role_permissions`) [Karar] |
| Migration dosyası | `V<n>__<kucuk_harf_aciklama>.sql`, her dosyanın ilk satırı `-- V<n>: Türkçe başlık` [Kod] |

Kesin kurallar:
1. Uygulanmış bir migration dosyası **asla** değiştirilmez. Değişiklik yeni bir `V` dosyasıyla yapılır. [Kod]
2. `spring.flyway.clean-disabled=true` kalır. [Kod]
3. Entity ile şema uyumsuzluğunda uygulama başlamaz (`ddl-auto=validate`). [Kod]

## 5. Mobil (Flutter / Dart)

### 5.1 Klasör düzeni [Kod]

```
mobile_app/lib/
├── main.dart, app.dart
├── l10n/              (app_tr.arb, app_en.arb ve üretilen dosyalar)
├── core/
│   ├── config/        (AppConfig: --dart-define ile gelen ayarlar)
│   ├── models/        (veri modelleri; her model kendi dosyasında)
│   ├── network/       (ApiClient)
│   ├── providers/     (Riverpod provider'ları)
│   ├── repositories/  (backend çağrıları)
│   ├── services/      (cihaz/yardımcı servisler)
│   ├── theme/         (AppTheme, AppColors)
│   └── widgets/       (ortak durum widget'ları: AsyncStateView, ErrorView, ...)
└── features/<ozellik>/
    ├── screens/       (tam sayfa ekranlar)
    └── widgets/       (o özelliğe ait parçalar)
```

### 5.2 İsimlendirme [Kod]

| Öğe | Kural | Örnek |
|---|---|---|
| Dosya | `snake_case.dart` | `my_vehicles_screen.dart` |
| Sınıf, enum | `UpperCamelCase` | `MapScreen`, `AddressSearchBar` |
| Ekran sınıfı | `<Konu>Screen` | `FuelPriceScreen` |
| Değişken, metot, parametre | `lowerCamelCase` | `getBrands` |
| Özel üye | `_` ile başlar | `_baseUrl` |
| Sabit | `lowerCamelCase` (Dart stili, `UPPER_SNAKE` değil) | `static const String _baseUrl` |
| Provider | `<ad>Provider` | `brandsProvider`, `selectedBrandIdProvider` |
| Repository / servis | `<Konu>Repository`, `<Konu>Service` | `VehicleRepository` |
| Test dosyası | `<ad>_test.dart`, `test/` altında | `widget_test.dart` |

### 5.3 Kod kalıpları

1. Metin sabitleri tek tırnak. [Kod]
2. Modeller `fromJson` factory'si taşır; JSON anahtarları backend'le aynı `camelCase`. [Kod]
3. Durum yönetimi Riverpod: veri çekme `FutureProvider`, basit seçim durumu `StateProvider`. [Kod]
4. Ekranlar backend'e doğrudan Dio ile değil, repository üzerinden gider. [Karar]
5. Her veri çeken ekran üç durumu ele alır: **yükleniyor**, **hata**, **boş**. [Karar]
6. Sabit taban URL kodda yazılmaz; `--dart-define` ile verilir. (P03'te uygulanır.) [Karar]
7. `flutter analyze` hata ve uyarı vermemeli. [Karar]

## 6. Test kuralları [Karar]

1. Backend: JUnit 5 + Mockito (`spring-boot-starter-test`). Saf iş kuralı testleri veritabanı gerektirmez.
2. Mobil: `flutter_test`. Yeni ekran için en az bir widget testi (yükleniyor / hata / boş / dolu durumlarından ilgili olanlar).
3. Her kabul kriteri çalıştırılabilir bir komuta bağlanır; "elle baktım" tek başına kabul sayılmaz.

## 7. Güvenlik kuralları [Karar]

1. Parola, anahtar, token koda ve repoya yazılmaz; ortam değişkeninden okunur.
2. Yetki kontrolü **backend'de** yapılır; mobilde buton gizlemek tek başına yetkilendirme sayılmaz.
3. Loglara parola, token veya tam kişisel veri yazılmaz.
