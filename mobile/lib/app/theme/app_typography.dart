import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTypography {
  AppTypography._();

  // ---------------------------------------------------------------------------
  // FONT FAMILY — iOS uses SF Pro (system default), Android uses Inter (SF Pro clone)
  // ---------------------------------------------------------------------------
  static TextStyle get _base {
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.macOS)) {
      return const TextStyle(); // SF Pro is the system default on Apple platforms
    }
    return GoogleFonts.inter(); // Closest SF Pro alternative for Android & Web
  }

  // Font weights (Apple HIG alignment)
  static const FontWeight _regular = FontWeight.w400;
  static const FontWeight _medium = FontWeight.w500;
  static const FontWeight _semiBold = FontWeight.w600;
  static const FontWeight _bold = FontWeight.w700;

  // ---------------------------------------------------------------------------
  // TEXT STYLES (Apple Human Interface Guidelines inspired)
  // Tighter letter spacing, tighter line heights than Material defaults
  // ---------------------------------------------------------------------------

  static TextStyle get display => _base.copyWith(
        fontSize: 48,
        fontWeight: _bold,
        letterSpacing: -1.2,
        height: 1.12,
      );

  static TextStyle get headline => _base.copyWith(
        fontSize: 32,
        fontWeight: _bold,
        letterSpacing: -0.8,
        height: 1.15,
      );

  static TextStyle get title => _base.copyWith(
        fontSize: 20,
        fontWeight: _semiBold,
        letterSpacing: -0.2,
        height: 1.25,
      );

  static TextStyle get body => _base.copyWith(
        fontSize: 16,
        fontWeight: _regular,
        letterSpacing: -0.1,
        height: 1.35,
      );

  static TextStyle get bodyMedium => _base.copyWith(
        fontSize: 16,
        fontWeight: _medium,
        letterSpacing: -0.1,
        height: 1.35,
      );

  static TextStyle get label => _base.copyWith(
        fontSize: 14,
        fontWeight: _medium,
        letterSpacing: 0.0,
        height: 1.28,
      );

  static TextStyle get caption => _base.copyWith(
        fontSize: 12,
        fontWeight: _regular,
        letterSpacing: 0.1,
        height: 1.20,
      );

  static TextStyle get button => _base.copyWith(
        fontSize: 15,
        fontWeight: _semiBold,
        letterSpacing: -0.1,
        height: 1.28,
      );

  static TextStyle get navigation => _base.copyWith(
        fontSize: 10,
        fontWeight: _medium,
        letterSpacing: 0.2,
        height: 1.15,
      );

  // ---------------------------------------------------------------------------
  // SPECIALIZED TEXT STYLES
  // ---------------------------------------------------------------------------

  static TextStyle get error => _base.copyWith(
        fontSize: 14,
        fontWeight: _medium,
        letterSpacing: -0.1,
        height: 1.28,
      );

  static TextStyle get emergency => _base.copyWith(
        fontSize: 24,
        fontWeight: _bold,
        letterSpacing: -0.3,
        height: 1.20,
      );

  // Large title (Apple Large Title style)
  static TextStyle get largeTitle => _base.copyWith(
        fontSize: 34,
        fontWeight: _bold,
        letterSpacing: -0.6,
        height: 1.11,
      );

  // Title 1 (Apple Title 1 style)
  static TextStyle get title1 => _base.copyWith(
        fontSize: 28,
        fontWeight: _bold,
        letterSpacing: -0.4,
        height: 1.14,
      );

  // Title 2 (Apple Title 2 style)
  static TextStyle get title2 => _base.copyWith(
        fontSize: 22,
        fontWeight: _bold,
        letterSpacing: -0.3,
        height: 1.18,
      );

  // Title 3 (Apple Title 3 style)
  static TextStyle get title3 => _base.copyWith(
        fontSize: 20,
        fontWeight: _semiBold,
        letterSpacing: -0.2,
        height: 1.21,
      );

  // Subheadline (Apple Subheadline style)
  static TextStyle get subheadline => _base.copyWith(
        fontSize: 15,
        fontWeight: _regular,
        letterSpacing: -0.1,
        height: 1.30,
      );

  // Footnote (Apple Footnote style)
  static TextStyle get footnote => _base.copyWith(
        fontSize: 13,
        fontWeight: _regular,
        letterSpacing: 0.0,
        height: 1.23,
      );

  // ---------------------------------------------------------------------------
  // TEXT THEME GENERATORS
  // ---------------------------------------------------------------------------

  static TextTheme getTextTheme(
      {required Color textColor, required Color bodyColor}) {
    return TextTheme(
      // Apple Large Title
      displayLarge: largeTitle.copyWith(color: textColor),
      displayMedium: title1.copyWith(color: textColor),
      displaySmall: title2.copyWith(color: textColor),
      // Apple Title
      headlineLarge: title2.copyWith(color: textColor),
      headlineMedium: title3.copyWith(color: textColor),
      headlineSmall: title.copyWith(color: textColor),
      // Body
      titleLarge: title.copyWith(color: textColor),
      titleMedium: bodyMedium.copyWith(color: textColor),
      titleSmall: label.copyWith(color: textColor),
      bodyLarge: body.copyWith(color: bodyColor),
      bodyMedium: subheadline.copyWith(color: bodyColor),
      bodySmall: footnote.copyWith(color: bodyColor),
      // Labels
      labelLarge: button.copyWith(color: textColor),
      labelMedium: label.copyWith(fontSize: 12, color: textColor),
      labelSmall: navigation.copyWith(color: textColor),
    );
  }
}
