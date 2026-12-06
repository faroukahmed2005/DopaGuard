import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:dopaguard/core/theme/dg_icons.dart';

import '../../../core/config/rules_config.dart';
import '../../../core/di/app_services.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/dg_widgets.dart';
import '../../survey/ui/survey_sheet.dart';
import '../cubit/lock_cubit.dart';

export '../cubit/lock_cubit.dart' show LockKind;

/// Screen 8: lock overlay (morning / limit + survey / countdown / exhausted / focus tag).
class LockScreen extends StatelessWidget {
  const LockScreen({super.key, required this.kind, required this.package});

  final LockKind kind;
  final String package;

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (ctx) => LockCubit(ctx.read<AppServices>(), kind: kind, package: package)..load(),
        child: _LockView(kind: kind, appName: context.read<AppServices>().appName(package)),
      );
}

class _LockView extends StatelessWidget {
  const _LockView({required this.kind, required this.appName});

  final LockKind kind;
  final String appName;

  void _leave(BuildContext context, [String route = Routes.home]) => context.go(route);

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    final cubit = context.read<LockCubit>();
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: BlocBuilder<LockCubit, LockOverlayState>(builder: (context, st) {
            if (st.loading) return const Center(child: CircularProgressIndicator());
            final Widget body;
            if (st.unlocked) {
              body = _Unlocked(appName: appName, onClose: () => _leave(context));
            } else if (st.countdown != null) {
              body = _Countdown(seconds: st.countdown!, used: st.bypassUsed + 1, max: st.bypassMax, onCancel: cubit.cancelBypass);
            } else if (kind == LockKind.limit) {
              body = _LimitBody(st: st, onChallenge: () => _leave(context, Routes.challenges), onBypass: cubit.startBypass);
            } else {
              body = _MorningBody(st: st, appName: appName, onAddTasks: () => _leave(context, Routes.tasks), onBypass: cubit.startBypass);
            }
            return Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Row(children: [
                  Container(
                    height: 32,
                    padding: const EdgeInsets.fromLTRB(4, 4, 12, 4),
                    decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(999), boxShadow: c.shadow1),
                    child: Row(children: [
                      AppAvatar(name: appName, size: 24),
                      const SizedBox(width: 8),
                      Text(appName, style: DgText.labelSm(color: c.text)),
                    ]),
                  ),
                  const Spacer(),
                  if (st.focusMode) const FocusModeTag(),
                ]),
              ),
              Expanded(child: body),
            ]);
          }),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.icon, required this.title, required this.text});

  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    return Column(children: [
      IconTile(icon: icon, size: 88, radius: 999, iconSize: 44),
      const SizedBox(height: 24),
      Text(title, textAlign: TextAlign.center, style: DgText.display(size: 28, height: 34, color: c.text)),
      const SizedBox(height: 12),
      Text(text, textAlign: TextAlign.center, style: DgText.bodyLg(color: c.muted)),
    ]);
  }
}

class _BypassButton extends StatelessWidget {
  const _BypassButton({required this.left, required this.onTap});

  final int left;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    if (left == 0) {
      return SizedBox(
        height: 48,
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(PhosphorIconsRegular.info, size: 18, color: c.muted),
          const SizedBox(width: 6),
          Text('No more unlocks today', style: DgText.body(color: c.muted)),
        ]),
      );
    }
    return DgButton(label: 'I need it now ($left left)', kind: DgButtonKind.text, onPressed: onTap);
  }
}

class _MorningBody extends StatelessWidget {
  const _MorningBody({required this.st, required this.appName, required this.onAddTasks, required this.onBypass});

  final LockOverlayState st;
  final String appName;
  final VoidCallback onAddTasks;
  final VoidCallback onBypass;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    final req = st.plan?.tasksRequired ?? RulesConfig.morningTasksRequired;
    final wake = parseHhMm(context.read<AppServices>().device.current.wakeFixed ?? '07:30')!;
    final auto = formatTimeOfDay(fromMinutes(toMinutes(wake) + (st.plan?.morningLockMaxHours ?? 3) * 60));
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(children: [
        const Spacer(),
        _Hero(icon: PhosphorIconsRegular.sun, title: 'Good morning ☀️', text: 'Plan your day first — add $req tasks to unlock $appName.'),
        const SizedBox(height: 24),
        DgCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${st.tasksAdded.clamp(0, req)} of $req tasks added', style: DgText.label(color: c.text)),
            const SizedBox(height: 10),
            Row(children: [
              for (var i = 0; i < req; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(child: DgProgressBar(value: i < st.tasksAdded ? 1 : 0, trackColor: c.track)),
              ],
            ]),
            const SizedBox(height: 10),
            Text('$appName unlocks by itself at $auto.', style: DgText.caption(color: c.muted)),
          ]),
        ),
        const Spacer(),
        DgButton(label: 'Add tasks', icon: PhosphorIconsRegular.plus, onPressed: onAddTasks),
        const SizedBox(height: 4),
        _BypassButton(left: st.bypassLeft, onTap: onBypass),
      ]),
    );
  }
}

class _LimitBody extends StatelessWidget {
  const _LimitBody({required this.st, required this.onChallenge, required this.onBypass});

  final LockOverlayState st;
  final VoidCallback onChallenge;
  final VoidCallback onBypass;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    return ListView(padding: const EdgeInsets.fromLTRB(20, 32, 20, 24), children: [
      _Hero(
        icon: PhosphorIconsRegular.hourglass,
        title: "You've reached today's limit (${st.plan?.limitMin ?? 0} min).",
        text: 'Your limited apps unlock tomorrow when you wake up.',
      ),
      if (st.survey != null) ...[
        const SizedBox(height: 24),
        DgCard(child: SurveyForm(prompt: st.survey!)),
      ],
      const SizedBox(height: 24),
      Text("Try today's challenge instead?", textAlign: TextAlign.center, style: DgText.body(color: c.muted)),
      const SizedBox(height: 12),
      DgButton(label: 'See challenge', icon: PhosphorIconsRegular.trophy, onPressed: onChallenge),
      const SizedBox(height: 4),
      _BypassButton(left: st.bypassLeft, onTap: onBypass),
    ]);
  }
}

class _Countdown extends StatelessWidget {
  const _Countdown({required this.seconds, required this.used, required this.max, required this.onCancel});

  final int seconds;
  final int used;
  final int max;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(children: [
        const Spacer(),
        Semantics(
          label: '$seconds seconds left',
          child: SizedBox(
            width: 168,
            height: 168,
            child: Stack(alignment: Alignment.center, children: [
              SizedBox.expand(
                child: CircularProgressIndicator(
                  value: seconds / RulesConfig.bypassWaitSec,
                  strokeWidth: 10,
                  strokeCap: StrokeCap.round,
                  color: c.primary,
                  backgroundColor: c.sunken,
                ),
              ),
              Column(mainAxisSize: MainAxisSize.min, children: [
                Text('$seconds', style: DgText.display(size: 56, height: 60, color: c.text)),
                Text('seconds', style: DgText.caption(color: c.muted)),
              ]),
            ]),
          ),
        ),
        const SizedBox(height: 32),
        Text('Unlocking for ${RulesConfig.bypassUnlockMin} minutes', style: DgText.display(size: 28, height: 34, color: c.text)),
        const SizedBox(height: 12),
        Text('Take a breath. You can still change your mind.', textAlign: TextAlign.center, style: DgText.bodyLg(color: c.muted)),
        const SizedBox(height: 8),
        Text('This uses $used of your $max unlock${max == 1 ? '' : 's'} today.', style: DgText.caption(color: c.muted)),
        const Spacer(),
        DgButton(label: 'Cancel', kind: DgButtonKind.outline, onPressed: onCancel),
      ]),
    );
  }
}

class _Unlocked extends StatelessWidget {
  const _Unlocked({required this.appName, required this.onClose});

  final String appName;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(children: [
        const Spacer(),
        _Hero(
          icon: PhosphorIconsRegular.lockSimpleOpen,
          title: '$appName is open for ${RulesConfig.bypassUnlockMin} minutes',
          text: 'It locks again after that.',
        ),
        const Spacer(),
        DgButton(label: 'OK', onPressed: onClose),
      ]),
    );
  }
}
