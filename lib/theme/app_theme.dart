// lib/theme/app_theme.dart
import 'package:flutter/material.dart';

class AppTheme {
  // ─── Brand Colors (same in both themes) ─────────────────────────
  static const Color primary = Color(0xFF6C63FF);
  static const Color primaryDark = Color(0xFF4B44CC);
  static const Color secondary = Color(0xFF00D9A6);
  static const Color accent = Color(0xFFFF6B6B);
  static const Color warning = Color(0xFFFFB547);
  static const Color success = Color(0xFF2ECC71);
  static const Color danger = Color(0xFFE74C3C);

  // ─── Dark Theme Colors ───────────────────────────────────────────
  static const Color bgDark = Color(0xFF0F0E17);
  static const Color bgCard = Color(0xFF1A1928);
  static const Color bgCardLight = Color(0xFF22203A);
  static const Color bgSurface = Color(0xFF2A2844);
  static const Color textPrimary = Color(0xFFF5F5FF);
  static const Color textSecondary = Color(0xFF9B9EC7);
  static const Color textMuted = Color(0xFF5C5F8A);
  static const Color divider = Color(0xFF2D2B4A);

  // ─── Light Theme Colors ──────────────────────────────────────────
  static const Color bgLight = Color(0xFFF4F5FF);
  static const Color bgCardWhite = Color(0xFFFFFFFF);
  static const Color bgCardLightMode = Color(0xFFF0F1FF);
  static const Color bgSurfaceLight = Color(0xFFE8EAFF);
  static const Color textPrimaryLight = Color(0xFF1A1928);
  static const Color textSecondaryLight = Color(0xFF5C5F8A);
  static const Color textMutedLight = Color(0xFF9B9EC7);
  static const Color dividerLight = Color(0xFFE0E2F5);

  // ─── Gradients ───────────────────────────────────────────────────
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF6C63FF), Color(0xFF9B59B6)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cardGradient = LinearGradient(
    colors: [Color(0xFF1A1928), Color(0xFF22203A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient greenGradient = LinearGradient(
    colors: [Color(0xFF00D9A6), Color(0xFF00B4D8)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient redGradient = LinearGradient(
    colors: [Color(0xFFFF6B6B), Color(0xFFEE4540)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient orangeGradient = LinearGradient(
    colors: [Color(0xFFFFB547), Color(0xFFFF8C00)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Group card gradients
  static const List<LinearGradient> groupGradients = [
    LinearGradient(colors: [Color(0xFFFF6B9D), Color(0xFFFF8E53)]),
    LinearGradient(colors: [Color(0xFF6C63FF), Color(0xFF9B59B6)]),
    LinearGradient(colors: [Color(0xFF00D9A6), Color(0xFF0096C7)]),
    LinearGradient(colors: [Color(0xFFFFB547), Color(0xFFFF6B6B)]),
    LinearGradient(colors: [Color(0xFF5C6BC0), Color(0xFF26C6DA)]),
    LinearGradient(colors: [Color(0xFF66BB6A), Color(0xFF00897B)]),
  ];

  // ─── Dark ThemeData ───────────────────────────────────────────────
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bgDark,
      colorScheme: const ColorScheme.dark(
        primary: primary,
        secondary: secondary,
        surface: bgCard,
        error: danger,
      ),
      fontFamily: 'Sora',
      appBarTheme: const AppBarTheme(
        backgroundColor: bgDark,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          fontFamily: 'Sora',
        ),
        iconTheme: IconThemeData(color: textPrimary),
      ),
      cardTheme: CardThemeData(
        color: bgCard,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(
              fontFamily: 'Sora', fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: bgCardLight,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: danger, width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        labelStyle:
            const TextStyle(color: textSecondary, fontFamily: 'Sora'),
        hintStyle: const TextStyle(color: textMuted, fontFamily: 'Sora'),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: bgCard,
        selectedItemColor: primary,
        unselectedItemColor: textMuted,
        showSelectedLabels: true,
        showUnselectedLabels: true,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      dividerTheme: const DividerThemeData(color: divider, thickness: 1),
    );
  }

  // ─── Light ThemeData ──────────────────────────────────────────────
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: bgLight,
      colorScheme: const ColorScheme.light(
        primary: primary,
        secondary: secondary,
        surface: bgCardWhite,
        error: danger,
      ),
      fontFamily: 'Sora',
      appBarTheme: const AppBarTheme(
        backgroundColor: bgLight,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: textPrimaryLight,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          fontFamily: 'Sora',
        ),
        iconTheme: IconThemeData(color: textPrimaryLight),
      ),
      cardTheme: CardThemeData(
        color: bgCardWhite,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(
              fontFamily: 'Sora', fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: bgCardLightMode,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: danger, width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        labelStyle: const TextStyle(
            color: textSecondaryLight, fontFamily: 'Sora'),
        hintStyle:
            const TextStyle(color: textMutedLight, fontFamily: 'Sora'),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: bgCardWhite,
        selectedItemColor: primary,
        unselectedItemColor: textMutedLight,
        showSelectedLabels: true,
        showUnselectedLabels: true,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      dividerTheme:
          const DividerThemeData(color: dividerLight, thickness: 1),
    );
  }
}

extension HexColor on Color {
  static Color fromHex(String hexString) {
    final buffer = StringBuffer();
    if (hexString.length == 6 || hexString.length == 7) buffer.write('ff');
    buffer.write(hexString.replaceFirst('#', ''));
    return Color(int.parse(buffer.toString(), radix: 16));
  }
}

/// Theme-aware color helper
extension ThemeColors on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get bg => isDark ? AppTheme.bgDark : AppTheme.bgLight;
  Color get cardBg => isDark ? AppTheme.bgCard : AppTheme.bgCardWhite;
  Color get cardBgLight => isDark ? AppTheme.bgCardLight : AppTheme.bgCardLightMode;
  Color get surface => isDark ? AppTheme.bgSurface : AppTheme.bgSurfaceLight;
  Color get textPrimary => isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight;
  Color get textSecondary => isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight;
  Color get textMuted => AppTheme.textMuted;
  Color get dividerColor => isDark ? AppTheme.divider : AppTheme.dividerLight;
}