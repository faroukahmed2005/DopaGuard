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
import '../cubit/challenges_cubit.dart';

/// Screen 9: today's challenge + the last 7 days.
class ChallengesScreen extends StatelessWidget {
  const ChallengesScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (ctx) => ChallengesCubit(ctx.read<AppServices>().challenges)..load(),
        child: const _ChallengesView(),
      );
}

class _ChallengesView extends StatelessWidget {
  const _ChallengesView();

  Future<void> _markDone(BuildContext context) async {
    final cubit = context.read<ChallengesCubit>();
    await cubit.setDone(true);
    if (!context.mounted) return;
    final home = await showDgConfirm(
      context,
      icon: PhosphorIconsFill.trophy,
      title: 'Challenge done!',
      body: [
        Text("That's ${cubit.state.doneCount} of the last 7 days. A new challenge comes tomorrow.",
            textAlign: TextAlign.center, style: DgText.bodyLg(color: context.dg.muted)),
      ],
      confirm: 'Back to Home',
      cancel: 'Close',
    );
    if (home && context.mounted) context.go(Routes.home);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    final st = context.watch<ChallengesCubit>().state;
    final today = st.today;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
          const TabHeader(title: 'Challenges', subtitle: 'One small challenge a day'),
          if (st.loading)
            const Padding(padding: EdgeInsets.only(top: 64), child: Center(child: CircularProgressIndicator()))
          else if (st.offline || today == null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 48, 20, 0),
              child: Column(children: [
                Text("Can't reach the server right now.", textAlign: TextAlign.center, style: DgText.body(color: c.muted)),
                const SizedBox(height: 12),
                DgButton(label: 'Try again', expand: false, onPressed: context.read<ChallengesCubit>().load),
              ]),
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                DgCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text("TODAY'S CHALLENGE", style: DgText.overline(color: c.muted))),
                      Text(shortDate(DateTime.now()), style: DgText.caption(color: c.muted)),
                    ]),
                    const SizedBox(height: 16),
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const IconTile(icon: PhosphorIconsRegular.sneakerMove, size: 56, radius: 16, iconSize: 28),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(today.title, style: DgText.display(size: 22, height: 28, color: c.text)),
                          const SizedBox(height: 8),
                          Text(today.description, style: DgText.body(color: c.muted)),
                        ]),
                      ),
                    ]),
                    const SizedBox(height: 20),
                    if (!today.done)
                      DgButton(label: 'Mark as done', icon: PhosphorIconsRegular.check, onPressed: () => _markDone(context))
                    else
                      Container(
                        height: 52,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(color: c.soft, borderRadius: BorderRadius.circular(12)),
                        child: Row(children: [
                          Icon(PhosphorIconsFill.checkCircle, color: c.healthyInk),
                          const SizedBox(width: 8),
                          Expanded(child: Text('Done today', style: DgText.label(color: c.text))),
                          TextButton(
                            onPressed: () => context.read<ChallengesCubit>().setDone(false),
                            child: Text('Undo', style: DgText.label(color: c.primary)),
                          ),
                        ]),
                      ),
                  ]),
                ),
                const SizedBox(height: 12),
                DgCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text('Last 7 days', style: DgText.title(color: c.text))),
                      Text('${st.doneCount} of 7 done', style: DgText.caption(color: c.muted)),
                    ]),
                    const SizedBox(height: 8),
                    for (var i = 0; i < st.history.length; i++)
                      () {
                        final d = st.history[i];
                        final done = d.challenge.done;
                        return Container(
                          constraints: const BoxConstraints(minHeight: 52),
                          decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line))),
                          child: Row(children: [
                            SizedBox(width: 48, child: Text(i == 0 ? 'Today' : weekdayShort(d.date), style: DgText.caption(color: c.muted))),
                            Expanded(child: Text(d.challenge.title, style: DgText.body(color: c.text))),
                            const SizedBox(width: 8),
                            Icon(done ? PhosphorIconsFill.checkCircle : PhosphorIconsRegular.circle, size: 20, color: done ? c.healthyInk : c.muted),
                          ]),
                        );
                      }(),
                  ]),
                ),
              ]),
            ),
        ]),
      ),
    );
  }
}
