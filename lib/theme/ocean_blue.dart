import 'package:flutter/material.dart';

abstract final class OceanBlue {
  static const primary = Color(0xFF2563EB);
  static const navy = Color(0xFF1E3A8A);
  static const background = Color(0xFFEFF6FF);
  static const amber = Color(0xFFF59E0B);
  static const surface = Color(0xFFFFFFFF);
  static const ink = Color(0xFF172033);
  static const muted = Color(0xFF475569);
  static const border = Color(0xFFD8E4F5);
  static const selection = Color(0xFFDBEAFE);

  static const cardRadius = BorderRadius.all(Radius.circular(16));
  static const controlRadius = BorderRadius.all(Radius.circular(12));
  static const cardShape = RoundedRectangleBorder(
    borderRadius: cardRadius,
    side: BorderSide(color: border),
  );

  static const fieldOutline = OutlineInputBorder(
    borderRadius: controlRadius,
    borderSide: BorderSide(color: muted),
  );
  static const focusedFieldOutline = OutlineInputBorder(
    borderRadius: controlRadius,
    borderSide: BorderSide(color: primary, width: 1.5),
  );

  static Widget appBarTitle(String label) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: AlignmentDirectional.centerStart,
    child: Text(
      label,
      style: const TextStyle(color: navy, fontWeight: FontWeight.w800),
    ),
  );

  static ThemeData lightTheme() {
    final scheme = ColorScheme.fromSeed(seedColor: primary).copyWith(
      primary: primary,
      onPrimary: surface,
      primaryContainer: selection,
      onPrimaryContainer: navy,
      tertiary: amber,
      onTertiary: ink,
      surface: surface,
      onSurface: ink,
      onSurfaceVariant: muted,
      outlineVariant: border,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      cardTheme: const CardThemeData(shape: cardShape),
      filledButtonTheme: const FilledButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: controlRadius),
          ),
        ),
      ),
      outlinedButtonTheme: const OutlinedButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: controlRadius),
          ),
        ),
      ),
      inputDecorationTheme: const InputDecorationThemeData(
        border: OutlineInputBorder(borderRadius: controlRadius),
      ),
    );
  }
}
