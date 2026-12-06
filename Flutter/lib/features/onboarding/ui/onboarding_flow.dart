import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dopaguard/core/theme/dg_icons.dart';

import '../../../core/di/app_services.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../cubit/onboarding_cubit.dart';

/// One [OnboardingCubit] shared by all onboarding screens (provided above the router).
BlocProvider<OnboardingCubit> onboardingProvider(AppServices s) => BlocProvider(
      lazy: true,
      create: (_) => OnboardingCubit(platform: s.platform, device: s.device, store: s.store),
    );

/// Top bar of the onboarding screens: back button + optional step label.
class OnboardingTopBar extends StatelessWidget {
  const OnboardingTopBar({super.key, this.step, this.onBack});

  final String? step;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    return SizedBox(
      height: 64,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
        child: Row(children: [
          IconButton(
            tooltip: 'Back',
            onPressed: onBack ?? () => Navigator.of(context).maybePop(),
            icon: Icon(PhosphorIconsRegular.arrowLeft, color: c.text),
          ),
          const Spacer(),
          if (step != null) Text(step!, style: DgText.caption(color: c.muted)),
        ]),
      ),
    );
  }
}

/// Bottom action area with a top divider (Consent, Permissions, Setup).
class BottomActions extends StatelessWidget {
  const BottomActions({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    return Container(
      decoration: BoxDecoration(color: c.bg, border: Border(top: BorderSide(color: c.line))),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: SafeArea(top: false, child: Column(mainAxisSize: MainAxisSize.min, children: children)),
    );
  }
}
