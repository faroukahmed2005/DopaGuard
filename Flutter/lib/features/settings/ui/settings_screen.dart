import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:dopaguard/core/theme/dg_icons.dart';

import '../../../core/config/app_config.dart';
import '../../../core/di/app_services.dart';
import '../../../core/router/app_router.dart';
import '../../../core/rules/rules.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/dg_widgets.dart';
import '../../onboarding/ui/setup_wake_screen.dart';
import '../../plan/data/plan_repository.dart';
import '../cubit/settings_cubit.dart';
import '../data/device_repository.dart';

/// Screen 10: Settings.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  DayPlan? _plan;
  bool? _online;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final cubit = context.read<SettingsCubit>();
    final plan = await cubit.todayPlan();
    final online = await cubit.serverOnline();
    if (mounted) {
      setState(() {
        _plan = plan;
        _online = online;
      });
    }
  }

  SettingsCubit get _cubit => context.read<SettingsCubit>();

  Future<void> _toggleGaming(DeviceSettings s, bool on) async {
    final c = context.dg;
    final limit = _plan?.limitMin ?? s.baselineMin ?? 240;
    final split = GamingSplit.compute(limitMin: limit, gamesUsedMin: 0, totalUsedMin: 0);
    final ok = await showDgConfirm(
      context,
      icon: PhosphorIconsRegular.gameController,
      title: on ? '🎮 Gaming Mode' : 'Turn off Gaming Mode?',
      body: on
          ? [
              Text.rich(
                TextSpan(style: DgText.bodyLg(color: c.muted), children: [
                  const TextSpan(text: 'From tomorrow, games can use up to '),
                  TextSpan(text: '¾', style: TextStyle(fontWeight: FontWeight.w600, color: c.text)),
                  const TextSpan(text: ' of your daily time (today that would be '),
                  TextSpan(text: formatMinutes(split.gamesCapMin), style: TextStyle(fontWeight: FontWeight.w600, color: c.text)),
                  const TextSpan(text: '). The other '),
                  TextSpan(text: '¼ (${formatMinutes(split.othersReservedMin)})', style: TextStyle(fontWeight: FontWeight.w600, color: c.text)),
                  const TextSpan(text: ' is always kept for your other apps.'),
                ]),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text("Any time you don't spend on games is free for your other apps too. Games are still locked in the morning until you add your 3 tasks.",
                  textAlign: TextAlign.center, style: DgText.body(color: c.muted)),
            ]
          : [
              Text('From tomorrow, games share the same limit as your other apps, with no separate game time.',
                  textAlign: TextAlign.center, style: DgText.bodyLg(color: c.muted)),
            ],
      confirm: on ? 'Turn on' : 'Turn off',
    );
    if (ok) _cubit.setGamingNext(on);
  }

  Future<void> _toggleFocus(DeviceSettings s, bool on) async {
    final c = context.dg;
    if (on) {
      if (_plan?.isBaseline ?? false) {
        _snack('Focus Mode can be turned on from day 4. It needs your first 3 days of data.');
        return;
      }
      final ok = await showDgConfirm(
        context,
        icon: PhosphorIconsRegular.lock,
        title: 'Turn on Focus Mode?',
        body: [
          Text("DopaGuard will also lock apps you use 45+ minutes a day with a lot of scrolling. You get 1 unlock a day instead of 3, and you can't raise your limit.",
              textAlign: TextAlign.center, style: DgText.bodyLg(color: c.muted)),
          const SizedBox(height: 8),
          Text('Turning it off later takes 24 hours.', textAlign: TextAlign.center, style: DgText.body(color: c.muted)),
        ],
        confirm: 'Turn on',
      );
      if (ok) _cubit.turnFocusOn();
    } else {
      final ends = formatTimeOfDay(TimeOfDay.fromDateTime(DateTime.now()));
      final ok = await showDgConfirm(
        context,
        icon: PhosphorIconsRegular.lockSimpleOpen,
        title: 'Turn off Focus Mode?',
        body: [
          Text('It ends tomorrow at $ends. You can cancel until then.', textAlign: TextAlign.center, style: DgText.bodyLg(color: c.muted)),
        ],
        confirm: 'Turn off',
        cancel: 'Keep it on',
      );
      if (ok) _cubit.requestFocusOff();
    }
  }


  Future<void> _editWake(DeviceSettings s) => showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        builder: (ctx) => BlocProvider.value(value: _cubit, child: const _WakeSheet()),
      );

  Future<void> _editServer(DeviceSettings s) async {
    final ctrl = TextEditingController(text: s.apiUrl);
    final url = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Server URL', style: DgText.display(size: 22, height: 28, color: ctx.dg.text)),
        content: TextField(controller: ctrl, keyboardType: TextInputType.url, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text('Save')),
        ],
      ),
    );
    if (url != null && url.isNotEmpty) {
      _cubit.setApiUrl(url);
      _snack('Saved. Restart the app to connect to the new server.');
    }
  }

  Future<void> _deleteAll() async {
    final ok = await showDgConfirm(
      context,
      icon: PhosphorIconsRegular.trash,
      title: 'Delete all data?',
      body: [Text('This removes everything from this phone and the server. It can\'t be undone.', textAlign: TextAlign.center, style: DgText.bodyLg(color: context.dg.muted))],
      confirm: 'Delete everything',
    );
    if (!ok || !mounted) return;
    await context.read<AppServices>().platform.wipe();
    await _cubit.deleteAll();
    if (mounted) context.go(Routes.splash);
  }

  void _snack(String msg) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    return BlocBuilder<SettingsCubit, DeviceSettings>(builder: (context, s) {
      final gamingBanner = s.gamingModeNext != s.gamingMode ? (s.gamingModeNext ? 'Gaming Mode starts tomorrow' : 'Gaming Mode ends tomorrow') : null;
      final focusBanner = s.focusEnding ? 'Focus Mode ends ${_endsLabel(s.focusModeOffAt!)}' : null;
      final limit = _plan?.limitMin;
      return Scaffold(
        body: SafeArea(
          bottom: false,
          child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
            TabHeader(title: 'Settings', trailing: s.focusMode ? const FocusModeTag() : null),
            _Group('Modes', [
              _Row(
                icon: PhosphorIconsRegular.gameController,
                title: 'Gaming Mode',
                desc: 'Games get up to ¾ of your daily time. Other apps always keep ¼.',
                trailing: DgSwitch(value: s.gamingModeNext, onChanged: (v) => _toggleGaming(s, v)),
                banner: gamingBanner,
              ),
              _Row(
                icon: PhosphorIconsRegular.lock,
                title: 'Focus Mode',
                desc: 'DopaGuard also locks apps you overuse. Turning it off takes 24 h.',
                trailing: DgSwitch(value: s.focusMode && !s.focusEnding, onChanged: (v) => _toggleFocus(s, v)),
                banner: focusBanner,
                bannerAction: focusBanner == null ? null : ('Cancel', _cubit.cancelFocusOff),
              ),
            ]),
            _Group('Apps', [
              _Row(
                icon: PhosphorIconsRegular.deviceMobile,
                title: 'Limited apps',
                desc: s.autoAddedPackages.isEmpty ? null : '${s.autoAddedPackages.length} added by Focus Mode',
                value: '${s.limitedPackages.length} apps',
                onTap: () => context.push(Routes.limitedApps),
              ),
              _Row(
                icon: PhosphorIconsRegular.shieldCheck,
                title: 'Trusted apps',
                desc: 'Never locked or suggested',
                value: '${s.trustedPackages.length} apps',
                onTap: () => context.push(Routes.trustedApps),
              ),
              _Row(
                icon: PhosphorIconsRegular.hourglass,
                title: 'Daily limit',
                desc: limit == null ? 'Starts on day 4' : 'Set from your Focus Score every morning',
                value: limit == null ? '—' : formatMinutes(limit),
              ),
            ]),
            _Group('Your day', [
              _Row(
                icon: PhosphorIconsRegular.sun,
                title: 'Wake time',
                desc: s.wakeMode == 'auto' ? 'Detected from your phone use' : 'Same time every day',
                value: s.wakeMode == 'auto' ? 'Auto' : formatHhMm(s.wakeFixed),
                onTap: () => _editWake(s),
              ),
              _Row(
                icon: PhosphorIconsRegular.moon,
                title: 'Sleep time',
                value: s.sleepFixed == null ? 'Auto' : formatHhMm(s.sleepFixed),
                onTap: () async {
                  final t = await showTimePicker(context: context, initialTime: parseHhMm(s.sleepFixed) ?? const TimeOfDay(hour: 23, minute: 30));
                  if (t != null) _cubit.setSleep(t);
                },
              ),
            ]),
            _Group('Appearance', [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Icon(PhosphorIconsRegular.palette, size: 24, color: c.text),
                    const SizedBox(width: 12),
                    Text('Theme', style: DgText.inter(16, 22, weight: FontWeight.w500, color: c.text)),
                  ]),
                  const SizedBox(height: 12),
                  Row(children: [
                    for (final (mode, label) in [(ThemeMode.light, 'Light'), (ThemeMode.dark, 'Dark'), (ThemeMode.system, 'System')]) ...[
                      if (mode != ThemeMode.light) const SizedBox(width: 8),
                      Expanded(
                        child: Semantics(
                          selected: s.theme == mode,
                          button: true,
                          child: InkWell(
                            onTap: () => _cubit.setTheme(mode),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              height: 44,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: s.theme == mode ? c.soft : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: s.theme == mode ? c.primary : c.line, width: 1.5),
                              ),
                              child: Text(label, style: DgText.body(color: c.text).copyWith(fontWeight: FontWeight.w600)),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ]),
                ]),
              ),
            ]),
            _Group('Tracking & data', [
              _Row(
                icon: PhosphorIconsRegular.pause,
                title: 'Pause tracking',
                desc: 'Stops measuring until you turn it back on',
                trailing: DgSwitch(value: s.trackingPaused, onChanged: _cubit.setPaused),
              ),
              _Row(
                icon: PhosphorIconsRegular.downloadSimple,
                title: 'Export data',
                desc: 'Save everything as a CSV file',
                onTap: () => context.read<AppServices>().platform.exportCsv(),
              ),
              _Row(
                icon: PhosphorIconsRegular.trash,
                title: 'Delete all data',
                desc: 'From this phone and the server',
                danger: true,
                onTap: _deleteAll,
              ),
            ]),
            _Group('About', [
              _Row(
                icon: PhosphorIconsRegular.globe,
                title: 'Server URL',
                value: s.apiUrl.isEmpty ? 'Not set' : (Uri.tryParse(s.apiUrl)?.authority ?? s.apiUrl),
                onTap: () => _editServer(s),
              ),
              _Row(
                icon: PhosphorIconsRegular.lightning,
                title: 'Smart features',
                value: _online == null ? '…' : (_online! ? 'Online' : 'Offline'),
              ),
              _Row(icon: PhosphorIconsRegular.info, title: 'App version', desc: AppConfig.appVersion),
            ]),
          ]),
        ),
      );
    });
  }

  String _endsLabel(DateTime at) {
    final now = DateTime.now();
    final day = at.day == now.day ? 'today' : 'tomorrow';
    return '$day at ${formatTimeOfDay(TimeOfDay.fromDateTime(at))}';
  }
}

class _Group extends StatelessWidget {
  const _Group(this.title, this.rows);

  final String title;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SectionLabel(title),
        const SizedBox(height: 8),
        DgCard(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(children: [
            for (var i = 0; i < rows.length; i++)
              DecoratedBox(
                decoration: BoxDecoration(border: i == 0 ? null : Border(top: BorderSide(color: c.line))),
                child: rows[i],
              ),
          ]),
        ),
      ]),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.title, this.desc, this.value, this.trailing, this.onTap, this.banner, this.bannerAction, this.danger = false});

  final IconData icon;
  final String title;
  final String? desc;
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;
  final String? banner;
  final (String, VoidCallback)? bannerAction;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    final color = danger ? c.riskInk : c.text;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 32),
            child: Row(children: [
              Icon(icon, size: 24, color: color),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: DgText.inter(16, 22, weight: FontWeight.w500, color: color)),
                  if (desc != null) ...[const SizedBox(height: 2), Text(desc!, style: DgText.caption(color: c.muted))],
                ]),
              ),
              ?trailing,
              if (value != null) ...[const SizedBox(width: 8), Text(value!, style: DgText.label(color: c.secondary))],
              if (onTap != null && trailing == null) ...[const SizedBox(width: 8), Icon(PhosphorIconsRegular.caretRight, size: 16, color: c.muted)],
            ]),
          ),
          if (banner != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
              decoration: BoxDecoration(color: c.soft, borderRadius: BorderRadius.circular(12)),
              child: Row(children: [
                Icon(PhosphorIconsRegular.clock, size: 18, color: c.text),
                const SizedBox(width: 8),
                Expanded(child: Text(banner!, style: DgText.body(color: c.text).copyWith(fontWeight: FontWeight.w600))),
                if (bannerAction != null)
                  TextButton(onPressed: bannerAction!.$2, child: Text(bannerAction!.$1, style: DgText.label(color: c.primary))),
              ]),
            ),
          ],
        ]),
      ),
    );
  }
}

class _WakeSheet extends StatelessWidget {
  const _WakeSheet();

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    final cubit = context.read<SettingsCubit>();
    return BlocBuilder<SettingsCubit, DeviceSettings>(builder: (context, s) {
      final auto = s.wakeMode == 'auto';
      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Wake time', style: DgText.display(size: 22, height: 28, color: c.text)),
          const SizedBox(height: 16),
          RadioCard(selected: auto, title: 'Detect it for me', subtitle: "We'll ask if we're not sure.", onTap: cubit.setWakeAuto),
          const SizedBox(height: 8),
          RadioCard(
            selected: !auto,
            title: 'Use a fixed time',
            subtitle: auto ? 'Same wake time every day.' : 'Every day at ${formatHhMm(s.wakeFixed)}.',
            onTap: () async {
              final t = await showTimePicker(context: context, initialTime: parseHhMm(s.wakeFixed) ?? const TimeOfDay(hour: 7, minute: 30));
              if (t != null) cubit.setWakeFixed(t);
            },
          ),
          const SizedBox(height: 16),
          DgButton(label: 'Done', onPressed: () => Navigator.pop(context)),
        ]),
      );
    });
  }
}
