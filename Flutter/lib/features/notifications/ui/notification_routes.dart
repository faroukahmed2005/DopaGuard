import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/app_services.dart';
import '../../../core/router/app_router.dart';
import '../../../core/utils/format.dart';
import '../../survey/ui/survey_sheet.dart';
import 'wake_check_sheet.dart';

/// Opened from a notification: shows its sheet over Home, then lands on Home.
class _SheetRoute extends StatefulWidget {
  const _SheetRoute({required this.open});

  final Future<void> Function(BuildContext context) open;

  @override
  State<_SheetRoute> createState() => _SheetRouteState();
}

class _SheetRouteState extends State<_SheetRoute> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await widget.open(context);
      if (mounted) context.go(Routes.home);
    });
  }

  @override
  Widget build(BuildContext context) => const Scaffold();
}

/// `/wake?day=2026-11-06&guess=08:10` — "No, set time" on the wake-check notification.
class WakeCheckRoute extends StatelessWidget {
  const WakeCheckRoute({super.key, required this.day, required this.guess});

  final String day;
  final String guess;

  @override
  Widget build(BuildContext context) => _SheetRoute(open: (ctx) async {
        final g = parseHhMm(guess) ?? const TimeOfDay(hour: 8, minute: 0);
        final t = await showWakeCheck(ctx, guess: g);
        if (t == null || !ctx.mounted) return;
        // Within 30 min of the guess → keep it ("confirmed"), else the user's time.
        await ctx.read<AppServices>().platform.setWake(day, toHhMm(t), t == g ? 'confirmed' : 'user');
      });
}

/// `/survey` — the 21:30 notification.
class SurveyRoute extends StatelessWidget {
  const SurveyRoute({super.key});

  @override
  Widget build(BuildContext context) => _SheetRoute(open: (ctx) => showSurveySheet(ctx));
}
