import 'dart:math';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/core/theme/app_colors.dart';
import 'package:mobile_app/core/theme/app_theme.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
}

void main() {
  final themes = {
    'açık': (AppTheme.light, AppColors.light, const Color(0xFFC2410C)),
    'koyu': (AppTheme.dark, AppColors.dark, const Color(0xFFFFB020)),
  };

  themes.forEach((name, expected) {
    final (theme, colors, primary) = expected;

    test('$name tema renkleri tanımlıdır', () {
      expect(theme.extension<AppColors>(), same(colors));
      expect(theme.colorScheme.primary, primary);
    });

    final scheme = theme.colorScheme;
    final pairs = {
      'metin / zemin': (scheme.onSurface, theme.scaffoldBackgroundColor),
      'vurgu / vurgu yüzeyi': (scheme.primary, scheme.primaryContainer),
      'vurgu / yüzey': (scheme.primary, scheme.surface),
    };
    pairs.forEach((pair, value) {
      test('$name temada $pair kontrastı en az 4.5', () {
        expect(_contrast(value.$1, value.$2), greaterThanOrEqualTo(4.5));
      });
    });
  });

  test('AppColors copyWith ve lerp gerçek değer üretir', () {
    const red = Color(0xFFFF0000);
    final changed = AppColors.light.copyWith(border: red);
    expect(changed.border, red);
    expect(changed.success, AppColors.light.success);

    expect(
      AppColors.light.lerp(AppColors.dark, 1).surfaceAlt,
      AppColors.dark.surfaceAlt,
    );
  });
}
