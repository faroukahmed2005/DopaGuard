import 'package:flutter/widgets.dart';

// Phosphor icons used by DopaGuard (subset of phosphor_flutter 2.1.0, MIT).
// phosphor_flutter subclasses IconData, which Flutter 3.47 made final, so the
// glyphs are bundled from assets/fonts and declared here as plain IconData.

abstract final class PhosphorIconsRegular {
  static const arrowLeft = IconData(0xe058, fontFamily: 'PhosphorRegular');
  static const arrowRight = IconData(0xe06c, fontFamily: 'PhosphorRegular');
  static const batteryCharging = IconData(0xe0ba, fontFamily: 'PhosphorRegular');
  static const bell = IconData(0xe0ce, fontFamily: 'PhosphorRegular');
  static const binoculars = IconData(0xea64, fontFamily: 'PhosphorRegular');
  static const bug = IconData(0xe5f4, fontFamily: 'PhosphorRegular');
  static const caretDown = IconData(0xe136, fontFamily: 'PhosphorRegular');
  static const caretRight = IconData(0xe13a, fontFamily: 'PhosphorRegular');
  static const chartBar = IconData(0xe150, fontFamily: 'PhosphorRegular');
  static const chartLine = IconData(0xe154, fontFamily: 'PhosphorRegular');
  static const check = IconData(0xe182, fontFamily: 'PhosphorRegular');
  static const circle = IconData(0xe18a, fontFamily: 'PhosphorRegular');
  static const clock = IconData(0xe19a, fontFamily: 'PhosphorRegular');
  static const deviceMobile = IconData(0xe1e0, fontFamily: 'PhosphorRegular');
  static const downloadSimple = IconData(0xe20c, fontFamily: 'PhosphorRegular');
  static const eyeSlash = IconData(0xe224, fontFamily: 'PhosphorRegular');
  static const gameController = IconData(0xe26e, fontFamily: 'PhosphorRegular');
  static const gear = IconData(0xe270, fontFamily: 'PhosphorRegular');
  static const globe = IconData(0xe288, fontFamily: 'PhosphorRegular');
  static const handPointing = IconData(0xe29a, fontFamily: 'PhosphorRegular');
  static const hourglass = IconData(0xe2b2, fontFamily: 'PhosphorRegular');
  static const house = IconData(0xe2c2, fontFamily: 'PhosphorRegular');
  static const info = IconData(0xe2ce, fontFamily: 'PhosphorRegular');
  static const leaf = IconData(0xe2da, fontFamily: 'PhosphorRegular');
  static const lightning = IconData(0xe2de, fontFamily: 'PhosphorRegular');
  static const listBullets = IconData(0xe2f2, fontFamily: 'PhosphorRegular');
  static const listChecks = IconData(0xeadc, fontFamily: 'PhosphorRegular');
  static const lock = IconData(0xe2fa, fontFamily: 'PhosphorRegular');
  static const lockSimpleOpen = IconData(0xe30a, fontFamily: 'PhosphorRegular');
  static const magnifyingGlass = IconData(0xe30c, fontFamily: 'PhosphorRegular');
  static const moon = IconData(0xe330, fontFamily: 'PhosphorRegular');
  static const palette = IconData(0xe6c8, fontFamily: 'PhosphorRegular');
  static const pause = IconData(0xe39e, fontFamily: 'PhosphorRegular');
  static const plus = IconData(0xe3d4, fontFamily: 'PhosphorRegular');
  static const shieldCheck = IconData(0xe40c, fontFamily: 'PhosphorRegular');
  static const sneakerMove = IconData(0xed60, fontFamily: 'PhosphorRegular');
  static const sparkle = IconData(0xe6a2, fontFamily: 'PhosphorRegular');
  static const stack = IconData(0xe466, fontFamily: 'PhosphorRegular');
  static const sun = IconData(0xe472, fontFamily: 'PhosphorRegular');
  static const target = IconData(0xe47c, fontFamily: 'PhosphorRegular');
  static const trash = IconData(0xe4a6, fontFamily: 'PhosphorRegular');
  static const trophy = IconData(0xe67e, fontFamily: 'PhosphorRegular');
  static const userCircle = IconData(0xe4c4, fontFamily: 'PhosphorRegular');
  static const warning = IconData(0xe4e0, fontFamily: 'PhosphorRegular');
  static const waveSine = IconData(0xea9a, fontFamily: 'PhosphorRegular');
}

abstract final class PhosphorIconsFill {
  static const checkCircle = IconData(0xe184, fontFamily: 'PhosphorFill');
  static const gear = IconData(0xe270, fontFamily: 'PhosphorFill');
  static const hourglass = IconData(0xe2b2, fontFamily: 'PhosphorFill');
  static const house = IconData(0xe2c2, fontFamily: 'PhosphorFill');
  static const listChecks = IconData(0xeadc, fontFamily: 'PhosphorFill');
  static const lock = IconData(0xe2fa, fontFamily: 'PhosphorFill');
  static const shieldCheck = IconData(0xe40c, fontFamily: 'PhosphorFill');
  static const sparkle = IconData(0xe6a2, fontFamily: 'PhosphorFill');
  static const trophy = IconData(0xe67e, fontFamily: 'PhosphorFill');
}

abstract final class PhosphorIconsBold {
  static const check = IconData(0xe182, fontFamily: 'PhosphorBold');
}
