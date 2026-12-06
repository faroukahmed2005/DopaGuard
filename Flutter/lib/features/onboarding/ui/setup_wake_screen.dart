import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:dopaguard/core/theme/dg_icons.dart';

import '../../../core/di/app_services.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/dg_widgets.dart';
import '../../settings/cubit/settings_cubit.dart';
import '../cubit/onboarding_cubit.dart';
import 'onboarding_flow.dart';

/// Screen 5b: wake mode (auto / fixed) + optional usual wake & sleep times.
class SetupWakeScreen extends StatelessWidget {
  const SetupWakeScreen({super.key});

  Future<void> _finish(BuildContext context, {bool skipped = false}) async {
    final cubit = context.read<OnboardingCubit>();
    final settings = context.read<SettingsCubit>();
    final services = context.read<AppServices>();
    await cubit.finish(skippedTimes: skipped);
    await settings.reload();
    await services.startNative();
    if (context.mounted) context.go(Routes.home);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    final cubit = context.watch<OnboardingCubit>();
    final st = cubit.state;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          const OnboardingTopBar(step: 'Step 2 of 2'),
          Expanded(
            child: ListView(padding: const EdgeInsets.symmetric(horizontal: 20), children: [
              Text('Your mornings', style: DgText.display(size: 28, height: 34, color: c.text)),
              const SizedBox(height: 8),
              Text('From day 4, Morning Lock starts when you wake up. How should we know when that is?', style: DgText.body(color: c.muted)),
              const SizedBox(height: 20),
              RadioCard(
                selected: st.wakeAuto,
                title: 'Detect it for me',
                subtitle: "Recommended. We'll ask if we're not sure.",
                onTap: () => cubit.setWakeAuto(true),
              ),
              const SizedBox(height: 8),
              RadioCard(
                selected: !st.wakeAuto,
                title: 'Use a fixed time',
                subtitle: 'Same wake time every day.',
                onTap: () => cubit.setWakeAuto(false),
              ),
              const SizedBox(height: 24),
              const SectionLabel('Usual times (optional)'),
              const SizedBox(height: 8),
              DgCard(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(children: [
                  TimeRow(
                    icon: PhosphorIconsRegular.sun,
                    label: 'Wake up',
                    value: st.wakeTime,
                    onPicked: cubit.setWakeTime,
                  ),
                  TimeRow(
                    icon: PhosphorIconsRegular.moon,
                    label: 'Go to sleep',
                    value: st.sleepTime,
                    onPicked: cubit.setSleepTime,
                    divider: true,
                  ),
                ]),
              ),
              const SizedBox(height: 8),
              Text("Helps plan your day. Skip it if you're not sure.", style: DgText.caption(color: c.muted)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(children: [
              DgButton(label: 'Finish setup', loading: st.submitting, onPressed: () => _finish(context)),
              const SizedBox(height: 4),
              DgButton(label: 'Skip for now', kind: DgButtonKind.text, onPressed: st.submitting ? null : () => _finish(context, skipped: true)),
            ]),
          ),
        ]),
      ),
    );
  }
}

class RadioCard extends StatelessWidget {
  const RadioCard({super.key, required this.selected, required this.title, required this.subtitle, required this.onTap});

  final bool selected;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      label: title,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: selected ? c.soft : c.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: selected ? c.primary : c.line, width: 1.5),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 22,
              height: 22,
              margin: const EdgeInsets.only(top: 1),
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: selected ? c.primary : c.lineStrong, width: 2)),
              alignment: Alignment.center,
              child: selected ? Container(width: 10, height: 10, decoration: BoxDecoration(color: c.primary, shape: BoxShape.circle)) : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: DgText.label(color: c.text)),
                const SizedBox(height: 2),
                Text(subtitle, style: DgText.body(color: c.muted)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Row with an icon, a label and a time value that opens the time picker.
class TimeRow extends StatelessWidget {
  const TimeRow({super.key, required this.icon, required this.label, required this.value, required this.onPicked, this.divider = false, this.valueText});

  final IconData icon;
  final String label;
  final TimeOfDay value;
  final ValueChanged<TimeOfDay> onPicked;
  final bool divider;
  final String? valueText;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    return InkWell(
      onTap: () async {
        final t = await showTimePicker(context: context, initialTime: value);
        if (t != null) onPicked(t);
      },
      child: Container(
        height: 56,
        decoration: BoxDecoration(border: divider ? Border(top: BorderSide(color: c.line)) : null),
        child: Row(children: [
          Icon(icon, size: 24, color: c.text),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: DgText.inter(16, 22, weight: FontWeight.w500, color: c.text))),
          Text(valueText ?? formatTimeOfDay(value), style: DgText.label(color: c.secondary)),
          const SizedBox(width: 8),
          Icon(PhosphorIconsRegular.caretRight, size: 16, color: c.muted),
        ]),
      ),
    );
  }
}
