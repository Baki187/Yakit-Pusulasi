# Modül: Bildirimler (`notification`)

Taslak v1 — 22 Aralık 2026. Kapsadığı gereksinimler: FR-NOTIF-01, 04, 05. Tablolar: `04-database-design.md`
Bölüm 4.7. Push bildirim (FR-NOTIF-02, 03) bu sürümün kapsamı dışındadır.

## 1. Amaç ve kapsam

Kullanıcıyı ilgilendiren olaylar uygulama içi bildirim olarak kaydedilir ve zil simgesinden açılan listede gösterilir:

1. Kullanıcının araçlarından birinin kullandığı yakıt türünün ulusal fiyatı değiştiğinde zam veya indirim bildirimi.
2. Gönderdiği araç önerisi onaylandığında veya reddedildiğinde sonuç bildirimi.

Kullanıcı bildirimleri okundu işaretler, siler ve fiyat bildirimlerini kapatabilir. Bildirimde metin değil veri
saklanır; metin, uygulamanın seçili dilinde istemcide üretilir. Uygulama kapalıyken telefona bildirim düşmez;
yeni bildirimler uygulama açıldığında görünür.

## 2. Veri modelleri

**Backend** (`com.yolhesaplayici`):

| Katman | Sınıf |
|---|---|
| `entity` | `Notification`, `NotificationPreference` |
| `repository` | `NotificationRepository`, `NotificationPreferenceRepository` |
| `dto` | `NotificationResponseDto`, `NotificationPayload`, `UnreadCountResponseDto`, `NotificationPreferenceDto` |
| `mapper` | `NotificationMapper` |
| `service` | `NotificationService` (okuma, işaretleme, silme, tercih), `NotificationEventListener` (olaydan bildirim), `SuggestionReviewedEvent` (olay kaydı) |
| `controller` | `NotificationController` (`/api/me/notifications`), `NotificationPreferenceController` (`/api/me/notification-preferences`) |

**Mobil** (`lib/features/notification/`):

| Klasör | Dosya |
|---|---|
| `models/` | `app_notification.dart`, `notification_preferences.dart` |
| `services/` | `notification_api.dart` |
| `providers/` | `notification_providers.dart` |
| `screens/` | `notifications_screen.dart` (S16) |
| `widgets/` | `notification_bell.dart`, `notification_tile.dart` |
| `utils/` | `notification_text.dart` (tür ve veriden yerelleştirilmiş metin) |

## 3. Veritabanı tabloları

Migration **V14** (`V14__notifications.sql`): `notifications`, `notification_preferences` (`04` Bölüm 4.7). Kısıt ve
indeks adları: `chk_notifications_type`, `idx_notifications_user_read` (`user_id`, `is_read`),
`idx_notifications_user_created` (`user_id`, `created_at DESC`). `payload` alanları:

| `type` | `payload` |
|---|---|
| `fuel_price_change` | `fuelType`, `oldPrice`, `newPrice` |
| `suggestion_approved` | `brandName`, `modelName`, `trimId` |
| `suggestion_rejected` | `brandName`, `modelName`, `adminNote` |

`notification_preferences` satırı yalnızca kullanıcı tercihini değiştirdiğinde oluşur; satır yoksa varsayılan
geçerlidir (`fuel_price_alerts = true`).

## 4. Ekranlar

| Ekran | Dosya | Rol | Davranış |
|---|---|---|---|
| Zil | `notification_bell.dart` | U | Beş ana sekmede (`NOTIFICATION_OWN_READ`): uygulama çubuğunda; S04'te harita üstünde, sağ üstte, yuvarlak zeminle. Okunmamış sayısı rozetle, 9'dan fazlaysa "9+". Ekran okuyucu etiketi "Bildirimler, 3 okunmamış" |
| S16 Bildirimler | `notifications_screen.dart` | U | Yeniden eskiye liste; tür simgesi, başlık, açıklama, göreli zaman, okunmamış işareti (nokta ve kalın başlık). Dokununca okundu olur ve hedefe gider: fiyat → S11, onaylanan öneri → S07 (araç adıyla arama), reddedilen öneri → S10. Kaydırınca siler ("Geri al" snackbar'ı; süre dolunca silme isteği gider). Üstte "Tümünü okundu işaretle". Sayfalı, aşağı çekerek yenileme. Boş: "Yeni bildirimin yok" |
| S19 eklemesi | `settings_screen.dart` | U | "Yakıt fiyatı bildirimleri" anahtarı ve açıklaması |

Metinler (`notification_text.dart`):

| Tür | Başlık | Açıklama |
|---|---|---|
| Zam | "Benzine zam geldi" | "Yeni fiyat 45,20 ₺/L (önceki 42,00 ₺/L, +%7,6)" |
| İndirim | "Benzinde indirim" | "Yeni fiyat 40,00 ₺/L (önceki 42,00 ₺/L, −%4,8)" |
| Onay | "Araç önerin onaylandı" | "Ford Focus artık araç listesinde." |
| Ret | "Araç önerin reddedildi" | "Ford Focus: <yönetici notu>" |

Yakıt adları: Benzin, Motorin, LPG, Elektrik (elektrikte birim ₺/kWh); Türkçe ekler her yakıt için ayrı metin
anahtarıdır.

## 5. Kullanıcı işlemleri ve iş kuralları

1. **Fiyat bildirimi:** `FuelPriceChangedEvent` işlem tamamlandıktan sonra dinlenir. Alıcılar: en az bir aracının
   `active_fuel_type` değeri değişen yakıt türü olan, `status = 'active'` ve fiyat bildirimi açık kullanıcılar.
   Kullanıcı başına, olay başına tek bildirim (aynı yakıtta birden fazla aracı olsa da). Kayıt tek toplu
   `INSERT … SELECT` ile yapılır.
2. **Öneri bildirimi:** öneri onaylanınca veya reddedilince `SuggestionReviewedEvent` yayınlanır; işlem tamamlandıktan
   sonra öneri sahibine bildirim yazılır. Onayda katalogdaki, rette öneride yazılan marka ve model adı kullanılır. Hesabı silinmiş kullanıcının önerisi bildirim üretmez. Bu bildirimler
   tercihe bağlı değildir.
3. **Hata yalıtımı:** bildirim kendi işleminde yazılır; hata fiyat güncellemesini veya öneri incelemesini geri almaz,
   yalnızca `WARN` olarak loglanır (kullanıcı bilgisi olmadan).
4. **Listeleme:** `created_at` azalan, eşitlikte `id` azalan; sayfa boyutu 20, en çok 100.
5. **Okundu:** `is_read = true`, `read_at = now`; tekrar çağrı değişiklik yapmaz. "Tümü" yalnızca okunmamışları günceller.
6. **Silme:** kalıcıdır.
7. **Tercih:** kapalıyken yeni fiyat bildirimi yazılmaz; eskiler kalır.
8. **Saklama:** 90 günden eski bildirimler günlük bakım görevinde silinir (`route.md` Bölüm 5 kural 8); sonuçta
   `deletedNotifications` sayısı döner.
9. **Okunmamış sayısının yenilenmesi (mobil):** girişte, uygulama öne gelince, S16'dan dönüşte ve sekme
   değişiminde (en sık 60 saniyede bir). Arka planda düzenli istek atılmaz.

## 6. API detayları

Tüm uçlar `NOTIFICATION_OWN_READ` ister.

| Metot ve yol | İstek | Yanıt |
|---|---|---|
| `GET /api/me/notifications` | `page`, `size` | 200 `PageResponseDto<NotificationResponseDto>` |
| `GET /api/me/notifications/unread-count` | — | 200 `UnreadCountResponseDto` (`count`) |
| `PATCH /api/me/notifications/{id}/read` | — | 200 `NotificationResponseDto` |
| `PATCH /api/me/notifications/read-all` | — | 204 |
| `DELETE /api/me/notifications/{id}` | — | 204 |
| `GET /api/me/notification-preferences` | — | 200 `NotificationPreferenceDto` |
| `PUT /api/me/notification-preferences` | `NotificationPreferenceDto` | 200 `NotificationPreferenceDto` |

DTO alanları:

- `NotificationResponseDto`: `id`, `type`, `payload` (`NotificationPayload`), `isRead`, `createdAt`, `readAt?`.
- `NotificationPayload`: `fuelType?`, `oldPrice?`, `newPrice?`, `brandName?`, `modelName?`, `trimId?`, `adminNote?`; boş alanlar yanıta yazılmaz.
- `NotificationPreferenceDto`: `fuelPriceAlerts` (zorunlu).

## 7. Authentication ve Authorization

Misafirin bildirimi yoktur; zil görünmez. Kaynak sahibi token'daki kullanıcıdır; başkasının bildirimi `404`.

## 8. Hata yönetimi ve doğrulama

| HTTP | `error` | Durum |
|---|---|---|
| 400 | `INVALID_REQUEST` | Sayfa sınırları, boş tercih |
| 404 | `RESOURCE_NOT_FOUND` | Bildirim yok veya başkasının |

Okunmamış sayısı alınamazsa zil rozetsiz görünür, hata gösterilmez. İstemci tanımadığı `type` için genel bir metin
("Yeni bir bildirimin var") gösterir.

## 9. Diğer modüllerle ilişkiler

| Modül | İlişki |
|---|---|
| Yakıt fiyatı | `FuelPriceChangedEvent` |
| Araç | Alıcıların belirlenmesi (`active_fuel_type`); `SuggestionReviewedEvent` |
| Kayıtlı rotalar | Bakım görevi eski bildirimleri siler |
| Kimlik | Hesap silinince bildirimler ve tercih silinir; oturum kapanınca istemcideki veriler temizlenir |

## 10. Beklenen test senaryoları

Backend birim: bakım görevinde 90 gün sınırı; dinleyicinin hatayı yutması ve loglaması.

Backend entegrasyon (`*IT`):

| # | Senaryo | Beklenen |
|---|---|---|
| N1 | Benzin fiyatı değişir; benzinli iki aracı olan, LPG'li ve araçsız kullanıcılar | Yalnızca ilkine tek bildirim; `payload` doğru |
| N2 | Aynı fiyatın teyidi | Bildirim yok |
| N3 | Tercihi kapalı ve engelli kullanıcı | Bildirim yok |
| N4 | Öneri onayı ve reddi | Sahibine bir bildirim; ret notu `payload`'da |
| N5 | Bildirim yazımı hata verir | Fiyat güncellemesi 200 ve kalıcı |
| N6 | Listele, sayı, okundu, tümünü okundu, sil | Doğru sayılar ve sıra |
| N7 | Başkasının bildirimi; tokensız | 404; 401 |
| N8 | Tercih satırı yokken okuma, değiştirme | `true`; kalıcı değer |
| N9 | Bakım: 91 günlük bildirim; hesap silme | Silinir; kalmaz |

Mobil: metin üretimi (zam, indirim, dört yakıt, TR ve EN, bilinmeyen tür), rozet (0, 3, 12 → "9+"), misafirde zil
yok, dokununca okundu ve yönlendirme, silmede geri alma, tercih anahtarı ve hatada geri dönüş.

## 11. Kodlama standartları ve mimari kurallar

`07-coding-standards.md` geçerlidir. Bu modüle özgü kararlar:

1. Bildirim üreten modüller bu modüle doğrudan bağlı değildir; yalnızca olay yayınlar.
2. Dinleyiciler `@TransactionalEventListener(phase = AFTER_COMMIT)` ile çalışır ve kaydı `TransactionTemplate` (`REQUIRES_NEW`) içinde
   yazar; böylece commit anındaki hata da yakalanır.
3. `payload` tipli sınıfla eşlenir; `Map` kullanılmaz.
4. Veritabanında ve API'de bildirim metni bulunmaz.
