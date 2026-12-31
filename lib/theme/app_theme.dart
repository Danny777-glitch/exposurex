import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

enum AppPalette { monochrome, colorful }

class AppColors {
  // Light monochrome palette
  static const lightCanvas = Color(0xFFF5F5F5);
  static const lightCard = Color(0xFFFFFFFF);
  static const lightTile = Color(0xFFF8F8F8);
  static const lightLine = Color(0xFFE4E4E4);
  static const lightBorder = Color(0xFFD1D1D1);
  static const lightInk = Color(0xFF161616);
  static const lightMuted = Color(0xFF5C5C5C);

  // Darkroom monochrome palette
  static const darkCanvas = Color(0xFF101010);
  static const darkCard = Color(0xFF171717);
  static const darkTile = Color(0xFF1F1F1F);
  static const darkLine = Color(0xFF282828);
  static const darkBorder = Color(0xFF333333);
  static const darkInk = Color(0xFFF5F5F5);
  static const darkMuted = Color(0xFF9E9E9E);

  // Original v1 Material 3 seed color
  static const originalSeed = Color(0xFF6750A4);
}

class AppTheme {
  static TextStyle mono({
    double size = 11,
    FontWeight weight = FontWeight.w500,
    Color? color,
    double letterSpacing = 0.6,
  }) {
    return GoogleFonts.jetBrainsMono(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
    );
  }

  static ThemeData light({AppPalette palette = AppPalette.monochrome}) =>
      _build(Brightness.light, palette);

  static ThemeData dark({AppPalette palette = AppPalette.monochrome}) =>
      _build(Brightness.dark, palette);

  static ThemeData _build(Brightness brightness, AppPalette palette) {
    final isDark = brightness == Brightness.dark;
    final isColorful = palette == AppPalette.colorful;

    final ColorScheme colorScheme;
    if (isColorful) {
      final seeded = ColorScheme.fromSeed(
        seedColor: AppColors.originalSeed,
        brightness: brightness,
      );
      // Tint every surface level so the whole UI carries the soft v1 lavender/plum shade
      colorScheme = seeded.copyWith(
        surface: isDark ? const Color(0xFF141218) : const Color(0xFFF4EFFA),
        surfaceContainerLowest:
            isDark ? const Color(0xFF1C1923) : const Color(0xFFFAF7FD),
        surfaceContainerLow:
            isDark ? const Color(0xFF1E1B26) : const Color(0xFFF7F2FC),
        surfaceContainer:
            isDark ? const Color(0xFF252130) : const Color(0xFFEDE6F7),
        surfaceContainerHigh:
            isDark ? const Color(0xFF2E293B) : const Color(0xFFE5DCF3),
        outline: isDark ? const Color(0xFF423C52) : const Color(0xFFD5CBE6),
        outlineVariant:
            isDark ? const Color(0xFF312C3D) : const Color(0xFFE5DDF2),
      );
    } else {
      final canvas = isDark ? AppColors.darkCanvas : AppColors.lightCanvas;
      final card = isDark ? AppColors.darkCard : AppColors.lightCard;
      final tile = isDark ? AppColors.darkTile : AppColors.lightTile;
      final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
      final line = isDark ? AppColors.darkLine : AppColors.lightLine;
      final ink = isDark ? AppColors.darkInk : AppColors.lightInk;
      final muted = isDark ? AppColors.darkMuted : AppColors.lightMuted;

      colorScheme = ColorScheme(
        brightness: brightness,
        primary: ink,
        onPrimary: card,
        secondary: muted,
        onSecondary: card,
        error: isDark ? const Color(0xFFEF9A9A) : const Color(0xFFB71C1C),
        onError: card,
        surface: canvas,
        onSurface: ink,
        surfaceContainerLowest: card,
        surfaceContainerLow: card,
        surfaceContainer: tile,
        surfaceContainerHigh: line,
        outline: border,
        outlineVariant: line,
        onSurfaceVariant: muted,
      );
    }

    final canvas = colorScheme.surface;
    final card = colorScheme.surfaceContainerLowest;
    final border = colorScheme.outline;
    final line = colorScheme.outlineVariant;
    final ink = colorScheme.onSurface;
    final muted = colorScheme.onSurfaceVariant;
    final primary = colorScheme.primary;
    final onPrimary = colorScheme.onPrimary;

    final baseText = GoogleFonts.spaceGroteskTextTheme().apply(
      bodyColor: ink,
      displayColor: ink,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: canvas,
      textTheme: baseText,
      dividerColor: line,
      appBarTheme: AppBarTheme(
        backgroundColor: canvas.withValues(alpha: 0.94),
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.spaceGrotesk(
          color: ink,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.6,
        ),
      ),
      cardTheme: CardThemeData(
        color: card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: border, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: card,
        hintStyle: GoogleFonts.spaceGrotesk(color: muted, fontSize: 14),
        labelStyle: GoogleFonts.jetBrainsMono(color: muted, fontSize: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: border, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: border, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: colorScheme.error, width: 1),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          elevation: 0,
          minimumSize: const Size(double.infinity, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(100)),
          textStyle: GoogleFonts.spaceGrotesk(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.2,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          side: BorderSide(color: border, width: 1),
          minimumSize: const Size(0, 44),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(100)),
          textStyle: GoogleFonts.spaceGrotesk(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isColorful ? colorScheme.inverseSurface : ink,
        contentTextStyle: GoogleFonts.spaceGrotesk(
          color: isColorful ? colorScheme.onInverseSurface : card,
          fontSize: 13,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}
