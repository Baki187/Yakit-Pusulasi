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
