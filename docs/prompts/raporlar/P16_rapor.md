# P16 Raporu
Tarih: 2026-12-22

Durum: **TAMAMLANDI.** K1–K10 geçti.

## Adım sonuçları

| Adım | Sonuç (geçti / kaldı / atlandı) | Not |
|---|---|---|
| 1 V14, entity, repository | geçti | `notifications`, `notification_preferences` |
| 2 Olaylar | geçti | Yakıt ve araç servisleri yalnızca olay yayınlar |
| 3 Uçlar | geçti | Liste, okunmamış sayısı, okundu, tümü okundu, silme, tercih |
| 4 Bakım | geçti | 90 günden eski bildirimler silinir; sonuçta `deletedNotifications` |
| 5 Backend testleri | geçti | +6 birim, +11 entegrasyon |
| 6 Mobil altyapı | geçti | `lib/features/notification/` |
| 7 Zil | geçti | Beş sekmede; S04'te haritanın sağ üstünde |
| 8 S16 ve S19 tercihi | geçti | TR ve EN |
| 9 Mobil testler | geçti | +43 test; HTTP sahte, gerçek ağ yok |
| 10 Doğrulama | geçti | Aşağıdaki tablo |
| 11 Emülatör denemesi | geçti | [İNSAN] |

## Kabul kriterleri

| K | Komut | Beklenen | Gerçekleşen | Sonuç |
|---|---|---|---|---|
| K1 | `mvn -q -DskipTests package` | Hatasız | Çıkış 0, çıktı boş | GEÇTİ |
| K2 | `mvn test` (ortam değişkensiz) | Başarısız 0 | `Tests run: 336, Failures: 0, Errors: 0, Skipped: 0` (P14: 330; yeni 6) | GEÇTİ |
| K3 | `mvn verify -Pit` (`TEST_*` ile) | `BUILD SUCCESS` | `Tests run: 189, Failures: 0, Errors: 0, Skipped: 0`, `BUILD SUCCESS` (önceki 178; yeni 11) | GEÇTİ |
| K4 | Uygulamayı gerçek veritabanıyla başlatma | `Successfully validated 14 migrations`; sayılar aynı | `Successfully validated 14 migrations`, `now at version v14`. Önce ve sonra: `users` 2, `saved_routes` 1 | GEÇTİ |
| K5 | `grep` (servis bağı) ve `grep` (`Map<String`) | Eşleşme yok | İkisinde de eşleşme yok | GEÇTİ |
| K6 | `flutter analyze`, `flutter test` | `No issues found!`, başarısız 0 | `No issues found!`, `+366: All tests passed!` (P15: 323; yeni 43) | GEÇTİ |
| K7 | `flutter build apk --debug --dart-define=...` | APK oluşur | `Built build\app\outputs\flutter-apk\app-debug.apk` | GEÇTİ |
| K8 | `grep` (sabit renk) ve `grep` (sabit metin, `Timer.periodic`) | Eşleşme yok | İkisinde de eşleşme yok | GEÇTİ |
| K9 | `git grep -c -F` (izlenmeyen dosyalar dahil) | Sır depoda yok | Parola sızmamış; not aşağıda | GEÇTİ |
| K10 | Emülatör denemesi (İNSAN) | Adım 11'deki maddeler | Yedi maddenin tümü beklenen gibi | GEÇTİ |

- **K4:** V14 gerçek veritabanına uygulandı; bundan sonra `V14__notifications.sql` değiştirilmemeli. `user_vehicles` (2) ve `vehicle_suggestions` (1) sayıları da değişmedi. Yeni uçlar tokensız istekte 401 döndü. Uçların girişli davranışı gerçek veritabanında değil, entegrasyon testlerinde denendi. Denemede başlatılan uygulama kapatıldı.
- **K9:** Aranan değer `save_route_sheet_test.dart` (2 satır) ve `toll_forms_test.dart` (5 satır) içinde, koordinat ve ondalık sayıların parçası olarak geçiyor. Bu satırlar son commit'te de var. Denemenin JWT anahtarı komut içinde rastgele üretildi ve hiçbir yere yazılmadı; değeri saklanmadığı için ayrıca aranmadı.

### N1–N9 eşlemesi

Hepsi `it/NotificationIT` içinde ve geçti.

| N | Test | Doğrulanan |
|---|---|---|
| N1 | `n1FuelPriceChangeNotifiesUsersOfThatFuelOnce` | Yalnızca o yakıtı kullanana, araç sayısından bağımsız tek bildirim |
| N2 | `n2ConfirmationCreatesNoNotification` | Aynı fiyatın teyidi bildirim üretmez |
| N3 | `n3OptedOutAndBlockedUsersAreSkipped` | Tercihi kapalı ve engelli kullanıcı atlanır |
| N4 | `n4SuggestionReviewNotifiesOwner`, `n4DeletedAccountGetsNothing` | Onay ve ret sahibine yazılır; silinmiş hesapta bildirim yok |
| N5 | `n5NotificationFailureDoesNotAffectSource` | Bildirim yazılamasa da fiyat ve inceleme kalıcı; kullanıcı bilgisi loglanmaz |
| N6 | `n6ListReadAndDelete` | Sıra, sayfalama, okundu, silme, sayılar |
| N7 | `n7OwnershipAndAuthentication` | Başkasının bildirimi 404; tokensız 401 |
| N8 | `n8Preferences` | Varsayılan `true`, kalıcı değişiklik, boş tercih 400 |
| N9 | `n9CleanupDeletesOldNotifications`, `n9AccountDeletionRemovesNotifications` | 90 gün temizliği; hesapla birlikte silinme |

## Değişen ve oluşan dosyalar

| | Yeni | Değişen |
|---|---|---|
| Backend | 17 (15 ana, 2 test) | 7 (4 ana, 3 test) |
| Mobil | 13 (8 `lib`, 5 `test`) | 17 (14 `lib`, 3 `test`) |

**Backend, yeni:** `V14__notifications.sql`; `Notification`, `NotificationPreference`; `NotificationPayload`, `NotificationResponseDto`, `NotificationPreferenceDto`, `UnreadCountResponseDto`; `NotificationMapper`; `NotificationRepository`, `NotificationPreferenceRepository`; `NotificationService`, `NotificationEventListener`, `SuggestionReviewedEvent`; `NotificationController`, `NotificationPreferenceController`; testler `NotificationEventListenerTest`, `NotificationIT`.

**Backend, değişen:** `MaintenanceResultDto`, `TrimRepository`, `MaintenanceService`, `VehicleSuggestionService`; testler `MaintenanceServiceTest`, `VehicleSuggestionServiceTest`, `FuelPriceEventRecorder` (yalnızca yorum).

**Mobil, yeni** (`lib/features/notification/`): `app_notification.dart`, `notification_preferences.dart`, `notification_api.dart`, `notification_providers.dart`, `notification_text.dart`, `notification_bell.dart`, `notification_tile.dart`, `notifications_screen.dart`; testler `notification_text_test.dart`, `notification_bell_test.dart`, `notifications_screen_test.dart`, `settings_screen_test.dart`, `helpers/notification_test_kit.dart`.

**Mobil, değişen:** `home_shell.dart`, `permission_provider.dart`, `profile_screen.dart`, `calculate_screen.dart`, `fuel_log_screen.dart`, `saved_routes_screen.dart`, `settings_screen.dart`, `my_vehicles_screen.dart`, `vehicle_selection_screen.dart`, `app_tr.arb`, `app_en.arb` ve üretilen üç `app_localizations*.dart`; testler `home_shell_test.dart`, `auth_flow_test.dart`, `helpers/auth_test_kit.dart`.

**Veritabanı:** toplam 21 tablo (`flyway_schema_history` dahil; o hariç 20).

**Ekranlar:** toplam 25 (P15'te 24; yeni S16). S01–S19, S21, S25, S26, S27, S28 ve S kodu olmayan misafir "Hesap" sekmesi.

## Prompt'tan sapmalar ve sebepleri

1. **Katalog araması genişletildi (`TrimRepository`).** Arama marka, model ve donanımı ayrı ayrı karşılaştırıyordu; onay bildiriminin açtığı "Ford Focus" araması sonuç vermezdi. "Marka model" birleşimi koşula eklendi; eski aramaların sonuçları korunur.
2. **Dinleyici `TransactionTemplate` (`REQUIRES_NEW`) kullanıyor**, `@Transactional` değil. Böylece commit anındaki hata da yakalanıp WARN yazılıyor.
3. **Onay bildirimi katalogdaki marka ve model adını taşıyor**, öneride yazılanı değil; yönetici yazımı düzeltmiş olabilir.
4. **60 saniye sınırı yalnızca sekme değişimi ve uygulamanın öne gelmesinde geçerli.** Girişte ve S16'dan dönüşte sayı her zaman yenilenir. Sayı alınamazsa sonraki tetikleyici beklemeden dener.
5. **`auth_flow_test.dart` içinde bir test uyarlandı.** Test bütün isteklere ağ hatası veriyordu; S19'daki yeni tercih isteği de hata alınca aynı metin iki kez görünüyordu. Hata artık yalnızca testin konusu olan `/api/me/settings` isteğine veriliyor.

## Açık sorular ve sorunlar

1. **Göreli zaman ve saat dilimi:** Sunucu `createdAt` değerini saat dilimi olmadan gönderiyor. Sunucu ile telefon farklı dilimdeyse (ör. UTC'de çalışan sunucu) "5 dk önce" gibi metinler kayar. Canlıya çıkmadan karar verilmeli.
2. **S27:** `05` dokümanı "değişen türler için bildirim üretildiği bilgisi"ni istiyor; P16 adımlarında olmadığı için eklenmedi.
3. **S04:** Prompt "mevcut harita düğmeleri"nden söz ediyor, ancak haritada düğme yok. Zil yuvarlak zeminle çizildi; harita kaynak gösterimini örtmediği test edildi.
4. **`backend/README.md`** hâlâ `V1`–`V13` diyor ve bakım bölümünde bildirimler yok; prompt istemediği için değiştirilmedi.
5. **S07 geri düğmesi:** Bildirimden açılan ekranda ilk geri dokunuşu dolu aramayı temizler, ikincisi ekrandan çıkar (ekranın mevcut davranışı).
