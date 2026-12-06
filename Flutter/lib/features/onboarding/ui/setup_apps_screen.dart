import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/platform/platform_service.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_picker.dart';
import '../../../core/widgets/dg_widgets.dart';
import '../cubit/onboarding_cubit.dart';
import 'onboarding_flow.dart';

/// Screen 5a: pick the apps to limit (known fast apps + games pre-checked).
class SetupAppsScreen extends StatefulWidget {
  const SetupAppsScreen({super.key});

  @override
  State<SetupAppsScreen> createState() => _SetupAppsScreenState();
}

class _SetupAppsScreenState extends State<SetupAppsScreen> {
  @override
  void initState() {
    super.initState();
    context.read<OnboardingCubit>().loadApps();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    final cubit = context.watch<OnboardingCubit>();
    final st = cubit.state;
    final count = st.selected.length;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          const OnboardingTopBar(step: 'Step 1 of 2'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Pick apps to limit', style: DgText.display(size: 28, height: 34, color: c.text)),
              const SizedBox(height: 8),
              Text('We checked the usual scrolling apps.', style: DgText.body(color: c.muted)),
              const SizedBox(height: 16),
              AppSearchField(enabled: !st.appsLoading, onChanged: cubit.search),
            ]),
          ),
          Expanded(
            child: st.appsLoading
                ? const AppPickerSkeleton()
                : AppPickerList(
                    apps: st.apps,
                    selected: st.selected,
                    query: st.query,
                    isSuggested: (a) => kDefaultFastPackages.contains(a.package),
                    suggestedNote: count == 0 ? 'Usual scrolling apps' : 'Checked for you',
                    gamesNote: count == 0 ? 'Found automatically' : 'Found and checked for you',
                    onToggle: cubit.toggleApp,
                  ),
          ),
          BottomActions(children: [
            Text(
              st.appsLoading ? 'Loading your apps' : (count == 0 ? 'Pick at least 1 app to continue' : '$count apps selected'),
              style: DgText.labelSm(color: c.muted),
            ),
            const SizedBox(height: 8),
            DgButton(label: 'Continue', onPressed: st.appsLoading || count == 0 ? null : () => context.push(Routes.setupWake)),
          ]),
        ]),
      ),
    );
  }
}
