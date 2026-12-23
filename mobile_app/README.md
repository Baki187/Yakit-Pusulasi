# Yakıt Pusulası — Mobil Uygulama

Yol maliyeti hesaplayan Flutter uygulaması.

## Gereksinimler

- Flutter 3.50.3 (stable)
- Android SDK ve bir emülatör ya da gerçek cihaz
- Çalışan backend (`../backend/README.md`)

## Çalıştırma

```
flutter pub get
```

Emülatör:

```
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080
```

Gerçek cihaz (telefon ve bilgisayar aynı ağda olmalı):

```
flutter run --dart-define=API_BASE_URL=http://<bilgisayarın-yerel-IP-adresi>:8080
```

`API_BASE_URL` verilmezse emülatör adresi (`http://10.0.2.2:8080`) kullanılır.
Adres kodda sabit yazılmaz (`lib/core/config/app_config.dart`).

## Test ve analiz

```
flutter analyze
flutter test
flutter build apk --debug --dart-define=API_BASE_URL=http://10.0.2.2:8080
```

## Yayın

Sürüm derlemesi, imza anahtarı ve dağıtım: [`docs/08-deployment.md`](../docs/08-deployment.md) Bölüm 6.

```
flutter build apk --release --dart-define=API_BASE_URL=https://<servis>.onrender.com --dart-define=CONTACT_EMAIL=<e-posta>
```

- `CONTACT_EMAIL`, gizlilik politikasındaki iletişim adresidir ve uygulamayı kullanan herkese görünür. Verilmezse
  iletişim bölümü gösterilmez. Adres koda yazılmaz.
- Her dağıtımda `pubspec.yaml` sürümü artırılır; `lib/features/app_info/utils/app_info.dart` içindeki `appVersion`
  aynı sürümü taşır (testle korunur).

- Sürüm derlemesine her zaman HTTPS adresi verilir; şifresiz trafik izni yalnızca hata ayıklama ve profil
  manifestlerindedir.
- `android/key.properties` varsa APK o anahtarla, yoksa hata ayıklama anahtarıyla imzalanır (dağıtılmaz). Dosya git'e
  girmez. `storeFile` tam yol olarak ve `/` ile yazılır (ör. `C:/anahtarlar/yakit.jks`).
- Açılış ekranı uyuyan sunucuyu en çok 4 dakika bekler (`lib/core/network/server_waker.dart`).

## Uygulama simgesi

`assets/` altındaki simge dosyaları `docs/prompts/ekler/app_icon/` kopyasıdır. Android simgeleri bunlardan üretilir
(ayarlar `pubspec.yaml` içindeki `flutter_launcher_icons` bölümünde); dosyalar değişince yeniden çalıştırılır:

```
dart run flutter_launcher_icons
```

Uygulama paketine yalnızca `assets/app_icon.png` girer. Açılış zemini `android/app/src/main/res/values/colors.xml` ve
`values-night/colors.xml` içindedir ve temadaki zemin rengiyle aynıdır.

## Kod notu

Flutter 3.50.3 `package:flutter/material.dart` importunu kullanımdan kaldırılmış
sayar ve ayrı bir pakete (`material_ui`) yönlendirir. O pakete geçilene kadar
yalnızca bu import satırında `// ignore: deprecated_member_use` kullanılır.

## Klasör düzeni

```
lib/
├── main.dart, app.dart
├── l10n/              (.arb çevirileri ve üretilen AppLocalizations)
├── core/
│   ├── config/        (AppConfig)
│   ├── models/        (veri modelleri)
│   ├── network/       (ApiClient, ApiException, hata metinleri)
│   ├── providers/     (Riverpod provider'ları)
│   ├── repositories/  (backend çağrıları)
│   ├── services/      (cihaz/yardımcı servisler)
│   ├── theme/         (AppTheme, AppColors)
│   └── widgets/       (ortak durum widget'ları)
└── features/<ozellik>/
    ├── screens/       (tam sayfa ekranlar)
    └── widgets/       (o özelliğe ait parçalar)
```

## Tema

- Açık ve koyu tema `AppTheme.light` / `AppTheme.dark`; seçim (Sistem / Açık / Koyu)
  `themeModeProvider` ile cihazda saklanır, varsayılan Sistem'dir.
- Ekranlarda sabit renk yazılmaz: `Theme.of(context).colorScheme` veya `context.appColors`.

## Dil

- Türkçe (varsayılan) ve İngilizce. Sistem dili ikisi de değilse Türkçe açılır.
- Metinler `lib/l10n/app_tr.arb` (şablon) ve `app_en.arb` içindedir; iki dosyada aynı
  anahtarlar bulunur. Değişiklikten sonra `flutter gen-l10n` çalıştırılır.
