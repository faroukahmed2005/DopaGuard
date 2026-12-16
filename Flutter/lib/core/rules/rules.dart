import 'dart:math' as math;

import '../config/rules_config.dart';

class GamingSplit {
  const GamingSplit({required this.gamesCapMin, required this.othersReservedMin, required this.gamesLeftMin, required this.othersLeftMin});

  final int gamesCapMin;
  final int othersReservedMin;
  final int gamesLeftMin;
  final int othersLeftMin;

  static GamingSplit compute({required int limitMin, required int gamesUsedMin, required int totalUsedMin}) {
    final cap = (RulesConfig.gamingCapShare * limitMin).round();
    final reserved = limitMin - cap;
    final total = limitMin - totalUsedMin;
    final gamesLeft = math.max(0, math.min(cap - gamesUsedMin, total));
    return GamingSplit(
      gamesCapMin: cap,
      othersReservedMin: reserved,
      gamesLeftMin: gamesLeft,
      othersLeftMin: math.max(0, total),
    );
  }
}
