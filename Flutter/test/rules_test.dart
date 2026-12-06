import 'package:dopaguard/core/rules/focus_level.dart';
import 'package:dopaguard/core/rules/rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// The rules the app shows itself (the server owns the scoring + tapering, tested in Backend/tests).
void main() {
  test('Focus level boundaries (file 04 §2)', () {
    expect(FocusLevel.fromScore(61), FocusLevel.healthy);
    expect(FocusLevel.fromScore(60), FocusLevel.moderate);
    expect(FocusLevel.fromScore(31), FocusLevel.moderate);
    expect(FocusLevel.fromScore(30), FocusLevel.atRisk);
    expect(pointsToHealthy(42), 19);
    expect(pointsToHealthy(70), 0);
  });

  group('Gaming split (§5b, limit 4 h)', () {
    test('start of the day', () {
      final g = GamingSplit.compute(limitMin: 240, gamesUsedMin: 0, totalUsedMin: 0);
      expect((g.gamesCapMin, g.othersReservedMin, g.gamesLeftMin, g.othersLeftMin), (180, 60, 180, 240));
    });
    test('played 3 h → games locked, reserved hour left', () {
      final g = GamingSplit.compute(limitMin: 240, gamesUsedMin: 180, totalUsedMin: 180);
      expect((g.gamesLeftMin, g.othersLeftMin), (0, 60));
    });
    test('2 h games + 1 h TikTok', () {
      final g = GamingSplit.compute(limitMin: 240, gamesUsedMin: 120, totalUsedMin: 180);
      expect((g.gamesLeftMin, g.othersLeftMin), (60, 60));
    });
  });
}
