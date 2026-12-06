import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:dopaguard/core/theme/dg_icons.dart';

import '../../../core/di/app_services.dart';
import '../../../core/platform/platform_service.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/dg_widgets.dart';
import '../cubit/onboarding_cubit.dart';
import 'onboarding_flow.dart';

/// Screen 4: 5 permission cards, re-checked on resume.
class PermissionsScreen extends StatefulWidget {
  const PermissionsScreen({super.key});

  @override
  State<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends State<PermissionsScreen> with WidgetsBindingObserver {
  static const _icons = {
    AppPermission.usageAccess: PhosphorIconsRegular.chartBar,
    AppPermission.accessibility: PhosphorIconsRegular.handPointing,
    AppPermission.overlay: PhosphorIconsRegular.stack,
    AppPermission.notifications: PhosphorIconsRegular.bell,
    AppPermission.battery: PhosphorIconsRegular.batteryCharging,
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    context.read<OnboardingCubit>().refreshPermissions();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) context.read<OnboardingCubit>().refreshPermissions();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    final cubit = context.watch<OnboardingCubit>();
    final st = cubit.state;
    // Coming back from Splash (already onboarded) goes straight to Home.
    final onboarded = context.read<AppServices>().store.onboarded;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          OnboardingTopBar(onBack: onboarded ? null : () => context.pop()),
          Expanded(
            child: ListView(padding: const EdgeInsets.symmetric(horizontal: 20), children: [
              Text('Turn on 5 permissions', style: DgText.display(size: 28, height: 34, color: c.text)),
              const SizedBox(height: 8),
              Text("Each one opens Android settings. Come back here when it's on.", style: DgText.body(color: c.muted)),
              if (st.permissions[AppPermission.accessibility] != true) ...[
                const SizedBox(height: 12),
                StatusBanner(
                  icon: PhosphorIconsRegular.info,
                  title: 'Accessibility greyed out?',
                  subtitle: 'Open app info → ⋮ (top right) → "Allow restricted settings", then try again.',
                  trailing: TextButton(
                    onPressed: () => context.read<AppServices>().platform.openAppInfo(),
                    child: Text('App info', style: DgText.labelSm(color: c.primary)),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(children: [
                Expanded(child: Text('${st.grantedCount} of 5 granted', style: DgText.labelSm(color: c.text))),
                if (st.allGranted) Text('All set', style: DgText.labelSm(color: c.healthyInk)),
              ]),
              const SizedBox(height: 8),
              DgProgressBar(value: st.grantedCount / 5, trackColor: c.track),
              const SizedBox(height: 20),
              for (final p in AppPermission.values) ...[
                _PermissionCard(
                  icon: _icons[p]!,
                  permission: p,
                  granted: st.permissions[p] ?? false,
                  onGrant: () => cubit.grant(p),
                ),
                const SizedBox(height: 8),
              ],
              const SizedBox(height: 12),
            ]),
          ),
          BottomActions(children: [
            DgButton(
              label: 'Continue',
              onPressed: st.allGranted
                  ? () async {
                      if (!onboarded) {
                        context.push(Routes.setup);
                        return;
                      }
                      await context.read<AppServices>().startNative();
                      if (context.mounted) context.go(Routes.home);
                    }
                  : null,
            ),
          ]),
        ]),
      ),
    );
  }
}

class _PermissionCard extends StatelessWidget {
  const _PermissionCard({required this.icon, required this.permission, required this.granted, required this.onGrant});

  final IconData icon;
  final AppPermission permission;
  final bool granted;
  final VoidCallback onGrant;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    return DgCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        IconTile(icon: icon),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              height: 40,
              child: Row(children: [
                Expanded(child: Text(permission.title, style: DgText.label(color: c.text))),
                if (granted)
                  Row(children: [
                    Icon(PhosphorIconsFill.checkCircle, size: 20, color: c.healthyInk),
                    const SizedBox(width: 4),
                    Text('Granted', style: DgText.labelSm(color: c.healthyInk)),
                  ])
                else
                  DgButton(label: 'Grant', kind: DgButtonKind.outline, expand: false, onPressed: onGrant),
              ]),
            ),
            Text(permission.description, style: DgText.body(color: c.muted)),
          ]),
        ),
      ]),
    );
  }
}
