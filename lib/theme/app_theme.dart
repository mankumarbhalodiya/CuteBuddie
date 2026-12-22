import 'package:flutter/material.dart';

class AppTheme {
  // Hybrid Palette: Classic Black & White Base + Matcha Green Accent
  static const Color almond = Color(0xFFE4E4E7);
  static const Color matchaBrew = Color(0xFF2D5A27);
  static const Color matchaDarkAccent = Color(0xFF5FB856);
  static const Color white = Color(0xFFFFFFFF);

  // Complementary Monochrome Tones for Classic Look
  static const Color eclipse = Color(0xFF0A0A0A);
  static const Color backgroundLight = Color(0xFFFAFAFA);
  static const Color cardLight = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF111111);
  static const Color textSecondary = Color(0xFF52525B);
  static const Color textMuted = Color(0xFF8A8A93);
  static const Color borderLight = Color(0xFFE4E4E7);
  static const Color inputFill = Color(0xFFF4F4F5);
  static const Color facebookBlue = Color(0xFF1877F2);

  // Dark palette tokens (Classic Pure Black & Crisp White)
  static const Color backgroundDark = Color(0xFF0A0A0A);
  static const Color cardDark = Color(0xFF141414);
  static const Color textPrimaryDark = Color(0xFFFAFAFA);
  static const Color textSecondaryDark = Color(0xFFD4D4D8);
  static const Color textMutedDark = Color(0xFFA1A1AA);
  static const Color borderDark = Color(0xFF27272A);
  static const Color inputFillDark = Color(0xFF18181B);

  static TextTheme _buildTextTheme(Color primary, Color secondary) {
    return TextTheme(
      headlineSmall: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: primary),
      titleLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: primary),
      titleMedium: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: primary),
      titleSmall: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: primary),
      bodyLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.normal, color: primary),
      bodyMedium: TextStyle(fontSize: 13, fontWeight: FontWeight.normal, color: primary),
      bodySmall: TextStyle(fontSize: 12, fontWeight: FontWeight.normal, color: secondary),
      labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: primary),
      labelMedium: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: secondary),
      labelSmall: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: secondary),
    );
  }

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: backgroundLight,
      cardColor: cardLight,
      dividerColor: borderLight,
      iconTheme: const IconThemeData(color: textPrimary),
      listTileTheme: const ListTileThemeData(
        iconColor: matchaBrew,
        textColor: textPrimary,
      ),
      textTheme: _buildTextTheme(textPrimary, textSecondary),
      colorScheme: const ColorScheme.light(
        primary: matchaBrew,
        secondary: almond,
        surface: cardLight,
        onPrimary: white,
        onSecondary: textPrimary,
        onSurface: textPrimary,
      ),
      fontFamily: 'Roboto',
      appBarTheme: const AppBarTheme(
        backgroundColor: backgroundLight,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: textPrimary),
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: matchaBrew,
          foregroundColor: white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputFill,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: borderLight, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: matchaBrew, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.redAccent, width: 1),
        ),
        hintStyle: const TextStyle(
          color: textMuted,
          fontSize: 14,
        ),
        prefixIconColor: textSecondary,
        suffixIconColor: textSecondary,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: FadeUpwardsPageTransitionsBuilder(),
        },
      ),
      splashFactory: InkRipple.splashFactory,
      splashColor: matchaBrew.withValues(alpha: 0.08),
      highlightColor: matchaBrew.withValues(alpha: 0.04),
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: backgroundDark,
      cardColor: cardDark,
      dividerColor: borderDark,
      iconTheme: const IconThemeData(color: textPrimaryDark),
      listTileTheme: const ListTileThemeData(
        iconColor: matchaDarkAccent,
        textColor: textPrimaryDark,
      ),
      colorScheme: const ColorScheme.dark(
        primary: matchaDarkAccent,
        secondary: almond,
        surface: cardDark,
        onPrimary: backgroundDark,
        onSecondary: textPrimaryDark,
        onSurface: textPrimaryDark,
      ),
      fontFamily: 'Roboto',
      textTheme: _buildTextTheme(textPrimaryDark, textSecondaryDark),
      appBarTheme: const AppBarTheme(
        backgroundColor: backgroundDark,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: textPrimaryDark),
        titleTextStyle: TextStyle(
          color: textPrimaryDark,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: matchaDarkAccent,
          foregroundColor: backgroundDark,
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputFillDark,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: borderDark, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: matchaDarkAccent, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.redAccent, width: 1),
        ),
        hintStyle: const TextStyle(
          color: textMutedDark,
          fontSize: 14,
        ),
        prefixIconColor: textSecondaryDark,
        suffixIconColor: textSecondaryDark,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: FadeUpwardsPageTransitionsBuilder(),
        },
      ),
      splashFactory: InkRipple.splashFactory,
      splashColor: Colors.white.withValues(alpha: 0.07),
      highlightColor: Colors.white.withValues(alpha: 0.04),
    );
  }
}
