import 'package:flutter/material.dart';

/// DopaGuard design tokens (design_system_summary.md).
/// Read them in widgets with `context.dg` (see [DgColorsX]).
@immutable
class DgColors extends ThemeExtension<DgColors> {
  const DgColors({
    required this.bg,
    required this.surface,
    required this.raised,
    required this.sunken,
    required this.primary,
    required this.onPrimary,
    required this.secondary,
    required this.text,
    required this.muted,
    required this.line,
    required this.lineStrong,
    required this.soft,
    required this.track,
    required this.healthyInk,
    required this.moderateInk,
    required this.riskInk,
    required this.scrim,
    required this.shadow1,
    required this.shadow3,
    required this.navShadow,
  });

  final Color bg;
  final Color surface;
  final Color raised;
  final Color sunken;
  final Color primary;
  final Color onPrimary;
  final Color secondary;
  final Color text;
  final Color muted;
  final Color line;
  final Color lineStrong;
  final Color soft;
  final Color track;
  final Color healthyInk;
  final Color moderateInk;
  final Color riskInk;
  final Color scrim;
  final List<BoxShadow> shadow1;
  final List<BoxShadow> shadow3;
  final List<BoxShadow> navShadow;

  // Fixed palette.
  static const spaceCadet = Color(0xFF25344F);
  static const slateGray = Color(0xFF617891);
  static const tan = Color(0xFFD5B893);
  static const coffee = Color(0xFF6F4D38);
  static const caputMortuum = Color(0xFF632024);
  static const ink = Color(0xFF1E2A3F);

  static const light = DgColors(
    bg: Color(0xFFF7F2EA),
    surface: Color(0xFFFFFFFF),
    raised: Color(0xFFFFFFFF),
    sunken: Color(0xFFEFE7DA),
    primary: spaceCadet,
    onPrimary: Color(0xFFF7F2EA),
    secondary: coffee,
    text: ink,
    muted: Color(0xFF4E6178),
    line: Color(0xFFE3D9CA),
    lineStrong: Color(0xFF74839A),
    soft: Color(0xFFE4E8EE),
    track: Color(0xFFE3D9CA),
    healthyInk: Color(0xFF617891),
    moderateInk: Color(0xFF8E6D43),
    riskInk: Color(0xFF632024),
    scrim: Color(0x7A141C2C),
    shadow1: [
      BoxShadow(color: Color(0x0F1E2A3F), blurRadius: 2, offset: Offset(0, 1)),
      BoxShadow(color: Color(0x141E2A3F), blurRadius: 3, offset: Offset(0, 1)),
    ],
    shadow3: [
      BoxShadow(color: Color(0x0F1E2A3F), blurRadius: 12, offset: Offset(0, -2)),
      BoxShadow(color: Color(0x291E2A3F), blurRadius: 40, offset: Offset(0, 16)),
    ],
    navShadow: [
      BoxShadow(color: Color(0x0F1E2A3F), blurRadius: 6, offset: Offset(0, -2)),
      BoxShadow(color: Color(0x0F1E2A3F), blurRadius: 20, offset: Offset(0, -8)),
    ],
  );

  static const dark = DgColors(
    bg: Color(0xFF1A2438),
    surface: Color(0xFF25344F),
    raised: Color(0xFF2F4161),
    sunken: Color(0xFF1A2438),
    primary: tan,
    onPrimary: Color(0xFF1A2438),
    secondary: tan,
    text: Color(0xFFF1E9DC),
    muted: Color(0xFFA9B6C6),
    line: Color(0xFF3A4D70),
    lineStrong: Color(0xFF7F8FA6),
    soft: Color(0xFF3A4D70),
    track: Color(0xFF3A4D70),
    healthyInk: Color(0xFF93A7BE),
    moderateInk: Color(0xFFD5B893),
    riskInk: Color(0xFFD99896),
    scrim: Color(0xA3080C16),
    shadow1: [BoxShadow(color: Color(0x3D000000), blurRadius: 2, offset: Offset(0, 1))],
    shadow3: [BoxShadow(color: Color(0x7A000000), blurRadius: 40, offset: Offset(0, 16))],
    navShadow: [BoxShadow(color: Color(0x52000000), blurRadius: 16, offset: Offset(0, -4))],
  );

  @override
  DgColors copyWith() => this;

  @override
  DgColors lerp(ThemeExtension<DgColors>? other, double t) =>
      (other is DgColors && t >= 0.5) ? other : this;
}

extension DgColorsX on BuildContext {
  DgColors get dg => Theme.of(this).extension<DgColors>()!;
}
