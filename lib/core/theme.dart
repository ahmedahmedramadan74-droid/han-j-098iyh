import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// ألوان المنصة الأصلية (مأخوذة من style.css في النسخة الويب).
class MQ {
  static const bg = Color(0xFFF4F6FB);
  static const surface = Color(0xFFFFFFFF);
  static const border = Color(0xFFE6E9F2);
  static const text = Color(0xFF1A2238);
  static const muted = Color(0xFF6B7388);
  static const primary = Color(0xFF4F46E5);
  static const primary2 = Color(0xFF6366F1);
  static const primarySoft = Color(0xFFEEF0FF);
  static const accent = Color(0xFF06B6D4);
  static const success = Color(0xFF16A34A);
  static const warning = Color(0xFFF59E0B);
  static const danger = Color(0xFFEF4444);

  // الوضع الداكن
  static const dBg = Color(0xFF0F1226);
  static const dSurface = Color(0xFF171A35);
  static const dBorder = Color(0xFF2A2F56);
  static const dText = Color(0xFFE7E9F5);
  static const dPrimary = Color(0xFF818CF8);

  static const gradient = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [primary, accent],
  );

  static const courseGradients = <List<Color>>[
    [Color(0xFF4F46E5), Color(0xFF06B6D4)],
    [Color(0xFFEC4899), Color(0xFF8B5CF6)],
    [Color(0xFF16A34A), Color(0xFF06B6D4)],
    [Color(0xFFF59E0B), Color(0xFFEF4444)],
  ];
}

ThemeData buildTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: MQ.primary,
    brightness: b,
    primary: dark ? MQ.dPrimary : MQ.primary,
    secondary: MQ.accent,
    surface: dark ? MQ.dSurface : MQ.surface,
    error: MQ.danger,
  );
  final base = ThemeData(brightness: b, colorScheme: scheme, useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: dark ? MQ.dBg : MQ.bg,
    textTheme: GoogleFonts.cairoTextTheme(base.textTheme),
    appBarTheme: AppBarTheme(
      backgroundColor: dark ? MQ.dSurface : MQ.surface,
      foregroundColor: dark ? MQ.dText : MQ.text,
      elevation: 0,
      centerTitle: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      filled: true,
      fillColor: dark ? MQ.dSurface : MQ.surface,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      ),
    ),
  );
}
