import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Type scale from the design system. Fraunces for display, Inter for the rest.
class DgText {
  DgText._();

  static TextStyle display({double size = 34, double height = 40, Color? color}) =>
      GoogleFonts.fraunces(
        fontSize: size,
        height: height / size,
        fontWeight: FontWeight.w600,
        letterSpacing: size >= 34 ? -0.5 : -0.3,
        color: color,
      );

  static TextStyle scoreXl({Color? color}) => GoogleFonts.fraunces(
        fontSize: 48,
        height: 52 / 48,
        fontWeight: FontWeight.w600,
        letterSpacing: -1,
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static TextStyle inter(double size, double height,
          {FontWeight weight = FontWeight.w400, Color? color, double? letterSpacing}) =>
      GoogleFonts.inter(
        fontSize: size,
        height: height / size,
        fontWeight: weight,
        color: color,
        letterSpacing: letterSpacing,
      );

  static TextStyle title({Color? color}) => inter(17, 24, weight: FontWeight.w600, color: color);
  static TextStyle bodyLg({Color? color}) => inter(16, 24, color: color);
  static TextStyle body({Color? color}) => inter(14, 20, color: color);
  static TextStyle label({Color? color}) => inter(15, 20, weight: FontWeight.w600, color: color);
  static TextStyle labelSm({Color? color}) => inter(13, 16, weight: FontWeight.w600, color: color);
  static TextStyle caption({Color? color}) => inter(12, 16, weight: FontWeight.w500, color: color);
  static TextStyle overline({Color? color}) =>
      inter(11, 16, weight: FontWeight.w600, color: color, letterSpacing: 0.8);
}

class AppTheme {
  AppTheme._();

  static ThemeData light() => _build(DgColors.light, Brightness.light);
  static ThemeData dark() => _build(DgColors.dark, Brightness.dark);

  static ThemeData _build(DgColors c, Brightness b) {
    final scheme = ColorScheme(
      brightness: b,
      primary: c.primary,
      onPrimary: c.onPrimary,
      secondary: c.secondary,
      onSecondary: c.onPrimary,
      error: c.riskInk,
      onError: Colors.white,
      surface: c.surface,
      onSurface: c.text,
    );
    final base = ThemeData(
      useMaterial3: true,
      brightness: b,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.bg,
      extensions: [c],
    );
    return base.copyWith(
      textTheme: GoogleFonts.interTextTheme(base.textTheme).apply(
        bodyColor: c.text,
        displayColor: c.text,
      ),
      dividerColor: c.line,
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.raised,
        modalBackgroundColor: c.raised,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        showDragHandle: true,
        dragHandleColor: c.lineStrong,
        dragHandleSize: const Size(32, 4),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.raised,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.primary,
        contentTextStyle: DgText.body(color: c.onPrimary),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      timePickerTheme: TimePickerThemeData(backgroundColor: c.raised),
    );
  }
}
