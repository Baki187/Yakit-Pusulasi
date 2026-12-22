// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Açık ve koyu tema (renkler: docs/05 Bölüm 7.1).
class AppTheme {
  AppTheme._();

  static final ThemeData light = _build(
    brightness: Brightness.light,
    colors: AppColors.light,
    background: const Color(0xFFF1F4F9),
    surface: const Color(0xFFFFFFFF),
    text: const Color(0xFF0E1B2E),
    accent: const Color(0xFFC2410C),
    onAccent: const Color(0xFFFFFFFF),
    onSecondary: const Color(0xFFFFFFFF),
    error: const Color(0xFFB91C1C),
    onError: const Color(0xFFFFFFFF),
  );

  static final ThemeData dark = _build(
    brightness: Brightness.dark,
    colors: AppColors.dark,
    background: const Color(0xFF0A1220),
    surface: const Color(0xFF131E32),
    text: const Color(0xFFEAF0FA),
    accent: const Color(0xFFFFB020),
    onAccent: const Color(0xFF1A1200),
    onSecondary: const Color(0xFF0A1220),
    error: const Color(0xFFF87171),
    onError: const Color(0xFF1A0000),
  );

  static ThemeData _build({
    required Brightness brightness,
    required AppColors colors,
    required Color background,
    required Color surface,
    required Color text,
    required Color accent,
    required Color onAccent,
    required Color onSecondary,
    required Color error,
    required Color onError,
  }) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme(
      brightness: brightness,
      primary: accent,
      onPrimary: onAccent,
      primaryContainer: colors.accentSurface,
      onPrimaryContainer: colors.onAccentSurface,
      secondary: colors.chart2,
      onSecondary: onSecondary,
      secondaryContainer: colors.accentSurface,
      onSecondaryContainer: colors.onAccentSurface,
      error: error,
      onError: onError,
      surface: surface,
      onSurface: text,
      onSurfaceVariant: colors.mutedText,
      surfaceContainerHighest: colors.surfaceAlt,
      outline: colors.border,
      outlineVariant: colors.border,
    );
    const buttonSize = Size(64, 52);
    final buttonShape =
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
    final inputRadius = BorderRadius.circular(12);
    final selectedNavIcon =
        IconThemeData(size: 24, color: scheme.onPrimaryContainer);
    final navIcon = IconThemeData(size: 24, color: colors.mutedText);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      cardColor: surface,
      dividerColor: colors.border,
      extensions: [colors],
      textTheme: const TextTheme(
        displayMedium: TextStyle(fontWeight: FontWeight.w800),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: isDark ? 0 : 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: isDark ? BorderSide(color: colors.border) : BorderSide.none,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: onAccent,
          minimumSize: buttonSize,
          shape: buttonShape,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: onAccent,
          minimumSize: buttonSize,
          shape: buttonShape,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: buttonSize,
          shape: buttonShape,
          side: BorderSide(color: colors.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHighest,
        border: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: accent, width: 2),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        indicatorColor: scheme.primaryContainer,
        indicatorShape: const StadiumBorder(),
        iconTheme: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? selectedNavIcon : navIcon),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            color: selected ? text : colors.mutedText,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: surface,
        indicatorColor: scheme.primaryContainer,
        indicatorShape: const StadiumBorder(),
        selectedIconTheme: selectedNavIcon,
        unselectedIconTheme: navIcon,
        selectedLabelTextStyle: TextStyle(
          fontSize: 12,
          color: text,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelTextStyle: TextStyle(
          fontSize: 12,
          color: colors.mutedText,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
