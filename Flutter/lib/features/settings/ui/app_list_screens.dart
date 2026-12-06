import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dopaguard/core/theme/dg_icons.dart';

import '../../../core/di/app_services.dart';
import '../../../core/platform/platform_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_picker.dart';
import '../../../core/widgets/dg_widgets.dart';
import '../../onboarding/ui/onboarding_flow.dart';
import '../cubit/settings_cubit.dart';
import '../data/device_repository.dart';

/// Settings → Limited apps: same picker as Setup; Focus-Mode apps locked.
class LimitedAppsScreen extends StatefulWidget {
  const LimitedAppsScreen({super.key});

  @override
  State<LimitedAppsScreen> createState() => _LimitedAppsScreenState();
}

class _LimitedAppsScreenState extends State<LimitedAppsScreen> {
  List<InstalledApp>? _apps;
  late final Set<String> _selected = context.read<SettingsCubit>().state.trackedPackages.toSet();
  String _query = '';

  @override
  void initState() {
    super.initState();
    context.read<AppServices>().platform.installedApps().then((a) {
      if (mounted) setState(() => _apps = a);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    final cubit = context.read<SettingsCubit>();
    return BlocBuilder<SettingsCubit, DeviceSettings>(builder: (context, s) {
      final trusted = s.trustedPackages.toSet();
      final auto = s.autoAddedPackages;
      final changed = !(_selected.length == s.trackedPackages.length && _selected.containsAll(s.trackedPackages));
      final apps = _apps?.where((a) => !trusted.contains(a.package) && !auto.contains(a.package)).toList();
      return Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(children: [
            const OnboardingTopBar(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Limited apps', style: DgText.display(size: 28, height: 34, color: c.text)),
                const SizedBox(height: 8),
                Text('These apps follow Morning Lock and your daily limit.', style: DgText.body(color: c.muted)),
                const SizedBox(height: 16),
                AppSearchField(enabled: apps != null, onChanged: (q) => setState(() => _query = q)),
              ]),
            ),
            Expanded(
              child: apps == null
                  ? const AppPickerSkeleton()
                  : AppPickerList(
                      apps: apps,
                      selected: _selected,
                      query: _query,
                      isSuggested: (a) => kDefaultFastPackages.contains(a.package),
                      suggestedNote: 'Usual scrolling apps',
                      onToggle: (p) => setState(() => _selected.contains(p) ? _selected.remove(p) : _selected.add(p)),
                      header: auto.isEmpty
                          ? null
                          : Padding(
                              padding: const EdgeInsets.only(bottom: 20),
                              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                                const SectionLabel('Added by Focus Mode'),
                                const SizedBox(height: 8),
                                for (final p in auto)
                                  DgCard(
                                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                      Row(children: [
                                        AppAvatar(name: _name(context, p)),
                                        const SizedBox(width: 12),
                                        Expanded(child: Text(_name(context, p), style: DgText.inter(16, 22, weight: FontWeight.w500, color: c.text))),
                                        Icon(PhosphorIconsFill.lock, size: 20, color: c.muted),
                                      ]),
                                      const SizedBox(height: 8),
                                      Row(children: [
                                        Expanded(child: Text("Can't be removed while Focus Mode is on", style: DgText.caption(color: c.muted))),
                                        TextButton(onPressed: () => cubit.trust(p), child: Text("It's useful", style: DgText.label(color: c.primary))),
                                      ]),
                                    ]),
                                  ),
                              ]),
                            ),
                    ),
            ),
            BottomActions(children: [
              Text(_selected.isEmpty ? 'Pick at least 1 app' : '${_selected.length + auto.length} apps limited', style: DgText.labelSm(color: c.muted)),
              const SizedBox(height: 8),
              DgButton(
                label: 'Save changes',
                onPressed: changed && _selected.isNotEmpty
                    ? () {
                        cubit.setTracked(_selected.toList());
                        Navigator.pop(context);
                      }
                    : null,
              ),
            ]),
          ]),
        ),
      );
    });
  }

  String _name(BuildContext context, String p) => context.read<AppServices>().appName(p);
}

/// Settings → Trusted apps ("It's useful" list).
class TrustedAppsScreen extends StatelessWidget {
  const TrustedAppsScreen({super.key});

  Future<void> _add(BuildContext context, DeviceSettings s) async {
    final services = context.read<AppServices>();
    final cubit = context.read<SettingsCubit>();
    final apps = await services.platform.installedApps();
    if (!context.mounted) return;
    final candidates = apps.where((a) => !s.trustedPackages.contains(a.package)).toList();
    final picked = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      builder: (ctx) => SizedBox(
        height: MediaQuery.sizeOf(ctx).height * 0.7,
        child: ListView(padding: const EdgeInsets.fromLTRB(24, 0, 24, 24), children: [
          Text('Add a trusted app', style: DgText.display(size: 22, height: 28, color: ctx.dg.text)),
          const SizedBox(height: 12),
          for (final a in candidates)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: AppAvatar(name: a.name),
              title: Text(a.name, style: DgText.inter(16, 22, weight: FontWeight.w500, color: ctx.dg.text)),
              subtitle: Text(a.subtitle, style: DgText.caption(color: ctx.dg.muted)),
              onTap: () => Navigator.pop(ctx, a.package),
            ),
        ]),
      ),
    );
    if (picked != null) cubit.trust(picked);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    final services = context.read<AppServices>();
    return BlocBuilder<SettingsCubit, DeviceSettings>(builder: (context, s) {
      return Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(children: [
            const OnboardingTopBar(),
            Expanded(
              child: ListView(padding: const EdgeInsets.symmetric(horizontal: 20), children: [
                Text('Trusted apps', style: DgText.display(size: 28, height: 34, color: c.text)),
                const SizedBox(height: 8),
                Text('Apps you marked as useful. DopaGuard never locks them or suggests limiting them.', style: DgText.body(color: c.muted)),
                const SizedBox(height: 20),
                SectionLabel('${s.trustedPackages.length} apps'),
                const SizedBox(height: 8),
                if (s.trustedPackages.isEmpty)
                  Padding(padding: const EdgeInsets.all(24), child: Center(child: Text('No trusted apps yet.', style: DgText.body(color: c.muted))))
                else
                  DgCard(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(children: [
                      for (var i = 0; i < s.trustedPackages.length; i++)
                        Container(
                          height: 64,
                          decoration: BoxDecoration(border: i == 0 ? null : Border(top: BorderSide(color: c.line))),
                          child: Row(children: [
                            AppAvatar(name: services.appName(s.trustedPackages[i])),
                            const SizedBox(width: 12),
                            Expanded(child: Text(services.appName(s.trustedPackages[i]), style: DgText.inter(16, 22, weight: FontWeight.w500, color: c.text))),
                            DgButton(
                              label: 'Remove',
                              kind: DgButtonKind.outline,
                              expand: false,
                              onPressed: () => context.read<SettingsCubit>().untrust(s.trustedPackages[i]),
                            ),
                          ]),
                        ),
                    ]),
                  ),
              ]),
            ),
            BottomActions(children: [
              DgButton(label: 'Add a trusted app', icon: PhosphorIconsRegular.plus, onPressed: () => _add(context, s)),
            ]),
          ]),
        ),
      );
    });
  }
}
