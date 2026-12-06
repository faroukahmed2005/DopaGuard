import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:dopaguard/core/theme/dg_icons.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/dg_widgets.dart';
import '../cubit/onboarding_cubit.dart';
import 'onboarding_flow.dart';

/// Screen 3: consent text (file 06 §3), checkbox + Agree / Decline.
class ConsentScreen extends StatelessWidget {
  const ConsentScreen({super.key});

  static const _sections = [
    ('What we collect', 'Which apps you use and when, how long you use them, how often you scroll (a count, not what you see), screen on/off times, and your answers to one short survey per day.'),
    ('What we never collect', 'The content of your screen, messages, videos, contacts, location, or any personal account information.'),
    ('Where it goes', 'Data stays on your phone and is shared only with the project team as an anonymous file. It is deleted after the project is graded.'),
    ('Your control', 'You can pause tracking, export your data, or delete everything from Settings at any time, and you can stop participating whenever you want.'),
    ('Not medical', 'The Focus Score shown is an estimate of usage patterns, not a medical or psychological diagnosis.'),
  ];

  Future<void> _decline(BuildContext context) async {
    final review = await showDgConfirm(
      context,
      icon: PhosphorIconsRegular.info,
      title: "DopaGuard can't work without this",
      body: [
        Text('We need usage data to measure scrolling and lock apps. Nothing is collected until you agree.',
            textAlign: TextAlign.center, style: DgText.bodyLg(color: context.dg.muted)),
      ],
      confirm: 'Review again',
      cancel: 'Close app',
    );
    if (!review) SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    final cubit = context.watch<OnboardingCubit>();
    final agreed = cubit.state.agreed;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          const OnboardingTopBar(),
          Expanded(
            child: ListView(padding: const EdgeInsets.symmetric(horizontal: 20), children: [
              Text('Before you start', style: DgText.display(size: 28, height: 34, color: c.text)),
              const SizedBox(height: 8),
              Text('This app is part of a university course project that studies phone-usage patterns to help reduce mindless scrolling.',
                  style: DgText.bodyLg(color: c.muted)),
              const SizedBox(height: 20),
              DgCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Column(children: [
                  for (var i = 0; i < _sections.length; i++)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(border: i == 0 ? null : Border(top: BorderSide(color: c.line))),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(_sections[i].$1, style: DgText.label(color: c.text)),
                        const SizedBox(height: 4),
                        Text(_sections[i].$2, style: DgText.body(color: c.muted)),
                      ]),
                    ),
                ]),
              ),
              const SizedBox(height: 20),
            ]),
          ),
          BottomActions(children: [
            InkWell(
              onTap: cubit.toggleAgreed,
              borderRadius: BorderRadius.circular(8),
              child: Semantics(
                checked: agreed,
                label: 'I have read this and agree',
                child: SizedBox(
                  height: 48,
                  child: Row(children: [
                    DgCheckbox(checked: agreed),
                    const SizedBox(width: 12),
                    Expanded(child: Text('I have read this and agree to take part.', style: DgText.body(color: c.text))),
                  ]),
                ),
              ),
            ),
            const SizedBox(height: 8),
            DgButton(
              label: 'Agree',
              onPressed: agreed
                  ? () async {
                      await cubit.acceptConsent();
                      if (context.mounted) context.push(Routes.permissions);
                    }
                  : null,
            ),
            const SizedBox(height: 8),
            DgButton(label: 'Decline', kind: DgButtonKind.text, onPressed: () => _decline(context)),
          ]),
        ]),
      ),
    );
  }
}
