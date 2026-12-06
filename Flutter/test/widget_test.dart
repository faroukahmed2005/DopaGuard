import 'package:dopaguard/core/rules/focus_level.dart';
import 'package:dopaguard/core/theme/app_theme.dart';
import 'package:dopaguard/core/widgets/dg_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('ScoreBadge shows the level label', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      home: const Scaffold(body: Center(child: ScoreBadge(level: FocusLevel.moderate))),
    ));
    expect(find.text('Moderate'), findsOneWidget);
  });
}
