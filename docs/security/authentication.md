# Kimlik Doğrulama (Authentication)

Sürüm 1.1 — 31 Aralık 2026. Kullanıcının kim olduğunu belirleyen kurallar: kayıt, giriş, oturum, parola ve hesap
silme. Kimin neye erişebileceği `authorization.md` içindedir. İlgili gereksinimler: FR-AUTH-01..09, NFR-01..03.
Tablolar: `../04-database-design.md` Bölüm 4.4.

## 1. Token modeli

| | Erişim token'ı (access) | Yenileme token'ı (refresh) |
|---|---|---|
| Biçim | JWT (HS256) | Rastgele 256 bit değer (opak) |
| Ömür | 15 dakika | 30 gün |
| İçerik | `sub` (kullanıcı id), `iat`, `exp` | Yok; sunucuda yalnızca özeti saklanır |
| Saklama (sunucu) | Saklanmaz | `refresh_tokens.token_hash` (SHA-256 özeti) |
| Saklama (mobil) | `flutter_secure_storage` | `flutter_secure_storage` |
| Gönderim | `Authorization: Bearer <token>` | Yalnızca `/api/auth/refresh` ve `/api/auth/logout` gövdesinde |

1. JWT imza anahtarı `JWT_SECRET` ortam değişkeninden okunur (en az 32 bayt). Tanımsızsa uygulama başlamaz.
2. Token'a rol veya yetki **yazılmaz**. Yetkiler her istekte kullanıcı kimliğinden yüklenir (Caffeine önbelleği, 60 sn). Rol değişikliği, engelleme ve hesap silme bu önbelleği anında temizler; böylece rol değişikliği 15 dakika beklemeden etkili olur.
3. Yenileme token'ı **döner (rotation)**: her `refresh` çağrısında eskisi iptal edilir, yenisi verilir. İptal edilmiş bir token tekrar kullanılırsa kullanıcının tüm yenileme token'ları iptal edilir (çalıntı token varsayımı).

## 2. Akışlar

**Kayıt** — `POST /api/auth/register` `{email, password, displayName}`
1. Doğrulama (Bölüm 3). E-posta küçük harfe çevrilir.
2. E-posta mevcutsa `409 EMAIL_ALREADY_EXISTS`.
3. `users` kaydı ve `USER` rolü oluşturulur (tek işlemde).
4. Yanıt `201`: token çifti ve kullanıcı özeti.

**Giriş** — `POST /api/auth/login` `{email, password}`
1. Kullanıcı yok veya parola yanlışsa aynı hata: `401 INVALID_CREDENTIALS` (hangisi olduğu belli edilmez).
2. Kullanıcı `blocked` ise `403 ACCOUNT_BLOCKED`.
3. Başarılıysa `last_login_at` güncellenir, token çifti döner, denetim kaydı yazılır.
4. Aynı e-posta için (IP'den bağımsız) 5 başarısız denemeden sonra 15 dakika `429 TOO_MANY_REQUESTS` (bellek içi sayaç, Caffeine).

**Yenileme** — `POST /api/auth/refresh` `{refreshToken}`
Token özeti `refresh_tokens`'ta aranır; yoksa, iptalliyse veya süresi dolmuşsa `401 REFRESH_TOKEN_INVALID`. Geçerliyse rotation uygulanır ve yeni çift döner. Kullanıcı engelliyse `403 ACCOUNT_BLOCKED`.

**Çıkış** — `POST /api/auth/logout` `{refreshToken}`
İlgili token `revoked_at` ile iptal edilir. Token zaten geçersizse de `204` döner.

**Parola değiştirme** — `PUT /api/me/password` `{currentPassword, newPassword}`
Mevcut parola yanlışsa `400 INVALID_REQUEST` (alan: `currentPassword`) ve deneme sayacı artar; yeni parola Bölüm 3 kurallarına uyar ve mevcut paroladan farklıdır. Başarıda kullanıcının tüm yenileme token'ları iptal edilir ve yanıt `200` ile yeni token çifti döner; işlemi yapan cihaz oturumda kalır, diğer cihazlar çıkar.

**Hesap silme** — `DELETE /api/me` `{password}`
Parola yeniden doğrulanır (yanlışsa `400 INVALID_REQUEST`, alan: `password`). Doğruysa kullanıcı ve bağlı veriler silinir (`../04-database-design.md` Bölüm 6), tüm token'lar geçersiz olur. Son `SUPER_ADMIN` silinemez (`authorization.md` Bölüm 1.3). Denetim kaydı yazılır; kaydın `actor_user_id` alanı silme sonrası boşalır, e-posta gibi kişisel veri `details` içine yazılmaz.

## 3. Doğrulama kuralları

| Alan | Kural |
|---|---|
| `email` | Geçerli biçim, en çok 254 karakter, küçük harfe çevrilir, benzersiz |
| `password` | 8–72 karakter (BCrypt sınırı), en az bir harf ve bir rakam |
| `displayName` | 2–80 karakter, baştaki/sondaki boşluklar kırpılır |

Parola özeti BCrypt (maliyet 10) ile üretilir. Parola ve özeti hiçbir yanıtta, logda veya denetim kaydında yer almaz.

## 4. Backend uygulaması

1. **Spring Security** `SecurityFilterChain`: oturumsuz (`STATELESS`), CSRF kapalı (tarayıcı çerezi kullanılmaz).
2. `JwtAuthenticationFilter`: `Authorization` başlığındaki JWT'yi doğrular, kullanıcıyı ve yetkilerini önbellekli yükler, `SecurityContext`'e koyar. Engelli veya silinmiş kullanıcı kimlik doğrulanmış sayılmaz.
3. `AuthenticationEntryPoint` → `401 UNAUTHORIZED`; standart hata JSON'unu döner (Bölüm 5).
4. Parola için `BCryptPasswordEncoder(10)`.
5. Kimlik yalnızca JWT ile kanıtlanır; `X-Admin-Key` ve `X-User-ID` gibi başlıklar yok sayılır.

## 5. Hata kodları

Biçim `../07-coding-standards.md` ile aynıdır: `{error, message, timestamp}`. Mobil `error` koduna göre kendi çevirisini gösterir. Yetki hataları: `authorization.md` Bölüm 5.

| HTTP | `error` | Durum |
|---|---|---|
| 400 | `INVALID_REQUEST` | Doğrulama hatası (zayıf parola, geçersiz e-posta …) |
| 401 | `UNAUTHORIZED` | Token yok veya geçersiz |
| 401 | `TOKEN_EXPIRED` | Erişim token'ının süresi doldu; mobil `refresh` dener |
| 401 | `INVALID_CREDENTIALS` | E-posta veya parola hatalı |
| 401 | `REFRESH_TOKEN_INVALID` | Yenileme token'ı geçersiz, iptal veya süresi dolmuş; mobil çıkış yapar |
| 403 | `ACCOUNT_BLOCKED` | Hesap engelli |
| 409 | `EMAIL_ALREADY_EXISTS` | E-posta kayıtlı |
| 429 | `TOO_MANY_REQUESTS` | Deneme veya istek sınırı aşıldı |

## 6. Mobil uygulama

1. **Başlangıç:** `flutter_secure_storage`'da yenileme token'ı varsa sessizce `refresh` denenir; başarılıysa ana ekran, değilse giriş ekranı. Token yoksa giriş ekranı; "Misafir olarak devam et" seçeneği ana ekrana götürür ve bu seçim cihazda hatırlanır (sonraki açılışlarda token yoksa doğrudan ana ekran). Giriş, kayıt veya çıkışta bu seçim silinir.
2. **Dio interceptor:** her isteğe `Authorization: Bearer` ekler. `401 TOKEN_EXPIRED` alırsa **tek seferlik** `refresh` çağrılır, eşzamanlı istekler bu çağrıyı bekler, sonra istek yinelenir. `REFRESH_TOKEN_INVALID` veya `ACCOUNT_BLOCKED` → depolanan token'lar silinir, giriş ekranına dönülür.
3. **Uyku modu (NFR-05):** ilk istek için zaman aşımı uzun tutulur; yanıt gecikirse "Sunucu uyanıyor…" gösterilir.
4. **Çıkış:** önce `POST /api/auth/logout`; ağ hatası olsa da yerel token'lar silinir.
5. Ekranlar ve akışlar: kayıt, giriş, profil, parola değiştirme, hesap silme, gizlilik politikası (`../05-ui-ux-guidelines.md`).

## 7. Güvenlik gereklilikleri

1. Tüm iletişim canlıda HTTPS (NFR-03). Yerel geliştirmede `http` yalnızca emülatör/yerel ağ için izinlidir.
2. `JWT_SECRET`, `BOOTSTRAP_ADMIN_*`, `MAINTENANCE_TOKEN` ve veritabanı parolası yalnızca ortam değişkeninden okunur; repoda varsayılan değeri yoktur (NFR-02).
3. Loglara parola, token, `Authorization` başlığı yazılmaz.
4. Parola değiştirildiğinde kullanıcının diğer tüm yenileme token'ları iptal edilir.
5. Hesap silme ve parola değiştirme, mevcut parolanın yeniden girilmesini ister.
6. Kayıt yanıtı e-postanın kayıtlı olduğunu açıkça söyler (`EMAIL_ALREADY_EXISTS`); bu bilinçli bir kullanılabilirlik tercihidir, giriş yanıtı ise kullanıcı varlığını sızdırmaz.

## 8. Test senaryoları

Backend entegrasyon testleri (`MockMvc`, gerçek `SecurityFilterChain` ile). Numaralar `authorization.md` Bölüm 7 ile
ortak dizidedir; burada olmayan numaralar oradadır.

| # | Senaryo | Beklenen |
|---|---|---|
| T1 | Geçerli kayıt | 201, `USER` rolü, parola özeti düz parolayla aynı değil |
| T2 | Aynı e-posta farklı büyük/küçük harfle ikinci kayıt | 409 `EMAIL_ALREADY_EXISTS` |
| T3 | Zayıf parola (7 karakter / rakamsız / 73 bayt) | 400 `INVALID_REQUEST` |
| T4 | Doğru giriş / yanlış parola / olmayan e-posta | 200 / 401 `INVALID_CREDENTIALS` / aynı 401 |
| T5 | 5 yanlış girişten sonra doğru parola | 429 |
| T6 | Engelli kullanıcı girişi ve eski token ile istek | 403 `ACCOUNT_BLOCKED` |
| T7 | Süresi dolmuş erişim token'ı | 401 `TOKEN_EXPIRED` |
| T8 | `refresh`: geçerli, tekrar kullanılan eski token | Yeni çift; eskisi 401, kullanıcının tüm token'ları iptal |
| T9 | `logout` sonrası aynı refresh token | 401 `REFRESH_TOKEN_INVALID` |
| T17 | Hesap silme | İlgili tüm tablolarda kullanıcı verisi yok; token'lar geçersiz |
| T21 | Yanıtlarda ve loglarda parola/token izi | Bulunmaz |

Mobil testler: giriş formu doğrulaması ve hata durumu (widget), interceptor'ın tek seferlik yenileme davranışı (birim).
