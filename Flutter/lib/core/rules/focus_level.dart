import '../config/rules_config.dart';

enum FocusLevel {
  healthy('Healthy', 'healthy'),
  moderate('Moderate', 'moderate'),
  atRisk('At risk', 'at_risk');

  const FocusLevel(this.label, this.apiValue);

  final String label;
  final String apiValue;

  static FocusLevel fromScore(num score) {
    final s = score.round();
    if (s >= RulesConfig.healthyFocus) return FocusLevel.healthy;
    if (s >= 31) return FocusLevel.moderate;
    return FocusLevel.atRisk;
  }

  static FocusLevel fromApi(String? v) =>
      FocusLevel.values.firstWhere((l) => l.apiValue == v, orElse: () => FocusLevel.moderate);
}

int pointsToHealthy(int focusScore) {
  final p = RulesConfig.healthyFocus - focusScore;
  return p < 0 ? 0 : p;
}
