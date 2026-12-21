// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// `ColorScheme` dışında kalan renk rolleri (docs/05 Bölüm 7.1).
class AppColors extends ThemeExtension<AppColors> {
  final Color mutedText;
  final Color accentSurface;
  final Color onAccentSurface;
  final Color warningSurface;
  final Color onWarningSurface;
  final Color chart2;
  final Color chart3;
  final Color success;
  final Color border;
  final Color surfaceAlt;

  const AppColors({
    required this.mutedText,
    required this.accentSurface,
    required this.onAccentSurface,
    required this.warningSurface,
    required this.onWarningSurface,
    required this.chart2,
    required this.chart3,
    required this.success,
    required this.border,
    required this.surfaceAlt,
  });

  static const AppColors light = AppColors(
    mutedText: Color(0xFF55657D),
    accentSurface: Color(0xFFFFF1E8),
    onAccentSurface: Color(0xFFC2410C),
    warningSurface: Color(0xFFFEF3C7),
    onWarningSurface: Color(0xFF78350F),
    chart2: Color(0xFF2563EB),
    chart3: Color(0xFFB45309),
    success: Color(0xFF0F766E),
    border: Color(0xFFD5DCE8),
    surfaceAlt: Color(0xFFE7ECF4),
  );

  static const AppColors dark = AppColors(
    mutedText: Color(0xFF9AA9C2),
    accentSurface: Color(0xFF3A2A08),
    onAccentSurface: Color(0xFFFFB020),
    warningSurface: Color(0xFF3A2C0A),
    onWarningSurface: Color(0xFFFCD98A),
    chart2: Color(0xFF60A5FA),
    chart3: Color(0xFFFB923C),
    success: Color(0xFF34D399),
    border: Color(0xFF26344F),
    surfaceAlt: Color(0xFF1B2942),
  );

  @override
  AppColors copyWith({
    Color? mutedText,
    Color? accentSurface,
    Color? onAccentSurface,
    Color? warningSurface,
    Color? onWarningSurface,
    Color? chart2,
    Color? chart3,
    Color? success,
    Color? border,
    Color? surfaceAlt,
  }) {
    return AppColors(
      mutedText: mutedText ?? this.mutedText,
      accentSurface: accentSurface ?? this.accentSurface,
      onAccentSurface: onAccentSurface ?? this.onAccentSurface,
      warningSurface: warningSurface ?? this.warningSurface,
      onWarningSurface: onWarningSurface ?? this.onWarningSurface,
      chart2: chart2 ?? this.chart2,
      chart3: chart3 ?? this.chart3,
      success: success ?? this.success,
      border: border ?? this.border,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
    );
  }

  @override
  AppColors lerp(covariant AppColors? other, double t) {
    if (other == null) return this;
    return AppColors(
      mutedText: Color.lerp(mutedText, other.mutedText, t)!,
      accentSurface: Color.lerp(accentSurface, other.accentSurface, t)!,
      onAccentSurface: Color.lerp(onAccentSurface, other.onAccentSurface, t)!,
      warningSurface: Color.lerp(warningSurface, other.warningSurface, t)!,
      onWarningSurface: Color.lerp(onWarningSurface, other.onWarningSurface, t)!,
      chart2: Color.lerp(chart2, other.chart2, t)!,
      chart3: Color.lerp(chart3, other.chart3, t)!,
      success: Color.lerp(success, other.success, t)!,
      border: Color.lerp(border, other.border, t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
    );
  }
}

extension AppColorsContext on BuildContext {
  AppColors get appColors => Theme.of(this).extension<AppColors>()!;
}
