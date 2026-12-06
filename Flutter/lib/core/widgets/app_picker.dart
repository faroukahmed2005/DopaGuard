import 'package:flutter/material.dart';
import 'package:dopaguard/core/theme/dg_icons.dart';

import '../platform/platform_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'dg_widgets.dart';

/// App picker used by Setup and Settings → Limited apps:
/// Suggested · Games · All apps, each a card of checkable rows.
class AppPickerList extends StatelessWidget {
  const AppPickerList({
    super.key,
    required this.apps,
    required this.selected,
    required this.onToggle,
    required this.isSuggested,
    this.query = '',
    this.suggestedNote,
    this.gamesNote,
    this.header,
    this.padding = const EdgeInsets.fromLTRB(20, 20, 20, 24),
  });

  final List<InstalledApp> apps;
  final Set<String> selected;
  final ValueChanged<String> onToggle;
  final bool Function(InstalledApp) isSuggested;
  final String query;
  final String? suggestedNote;
  final String? gamesNote;
  final Widget? header;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final q = query.trim().toLowerCase();
    final visible = apps.where((a) => q.isEmpty || a.name.toLowerCase().contains(q)).toList();
    final suggested = visible.where((a) => isSuggested(a) && !a.isGame).toList();
    final games = visible.where((a) => a.isGame).toList();
    final others = visible.where((a) => !a.isGame && !isSuggested(a)).toList()..sort((a, b) => a.name.compareTo(b.name));

    Widget group(String title, String? note, List<InstalledApp> list, {IconData? icon}) => Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              if (icon != null) ...[Icon(icon, size: 16, color: context.dg.muted), const SizedBox(width: 6)],
              Expanded(child: SectionLabel(title, trailing: note)),
            ]),
            const SizedBox(height: 8),
            DgCard(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(children: [
                for (var i = 0; i < list.length; i++)
                  AppCheckRow(app: list[i], checked: selected.contains(list[i].package), divider: i > 0, onTap: () => onToggle(list[i].package)),
              ]),
            ),
          ]),
        );

    return ListView(padding: padding, children: [
      ?header,
      if (suggested.isNotEmpty) group('Suggested', suggestedNote, suggested),
      if (games.isNotEmpty) group('Games', gamesNote, games, icon: PhosphorIconsRegular.gameController),
      if (others.isNotEmpty) group('All apps', null, others),
      if (visible.isEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 32),
          child: Center(child: Text('No apps match "$query"', style: DgText.body(color: context.dg.muted))),
        ),
    ]);
  }
}

class AppCheckRow extends StatelessWidget {
  const AppCheckRow({super.key, required this.app, required this.checked, required this.onTap, this.divider = false});

  final InstalledApp app;
  final bool checked;
  final VoidCallback onTap;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    return Semantics(
      checked: checked,
      label: 'Limit ${app.name}',
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 56,
          decoration: BoxDecoration(border: divider ? Border(top: BorderSide(color: c.line)) : null),
          child: Row(children: [
            AppAvatar(name: app.name),
            const SizedBox(width: 12),
            Expanded(
              child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(app.name, style: DgText.inter(16, 22, weight: FontWeight.w500, color: c.text)),
                Text(app.subtitle, style: DgText.caption(color: c.muted)),
              ]),
            ),
            DgCheckbox(checked: checked),
          ]),
        ),
      ),
    );
  }
}

class AppPickerSkeleton extends StatelessWidget {
  const AppPickerSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    const widths = [(120.0, 72.0), (96.0, 88.0), (140.0, 64.0), (104.0, 80.0), (128.0, 70.0), (90.0, 84.0), (116.0, 60.0)];
    return ListView(padding: const EdgeInsets.fromLTRB(20, 20, 20, 24), children: [
      Row(children: [
        SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 3, color: c.primary, backgroundColor: c.track)),
        const SizedBox(width: 8),
        Text('Finding your apps…', style: DgText.body(color: c.muted)),
      ]),
      const SizedBox(height: 12),
      DgCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Column(children: [
          for (final w in widths)
            SizedBox(
              height: 56,
              child: Row(children: [
                const Skeleton(width: 36, height: 36),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Skeleton(width: w.$1, height: 12),
                    const SizedBox(height: 6),
                    Skeleton(width: w.$2, height: 10),
                  ]),
                ),
                const Skeleton(width: 24, height: 24, radius: 6),
              ]),
            ),
        ]),
      ),
    ]);
  }
}

class AppSearchField extends StatelessWidget {
  const AppSearchField({super.key, required this.onChanged, this.enabled = true});

  final ValueChanged<String> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    OutlineInputBorder b(Color col) =>
        OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: col, width: 1.5));
    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: TextField(
        enabled: enabled,
        onChanged: onChanged,
        style: DgText.bodyLg(color: c.text),
        decoration: InputDecoration(
          hintText: 'Search apps',
          hintStyle: DgText.bodyLg(color: c.muted),
          prefixIcon: Icon(PhosphorIconsRegular.magnifyingGlass, size: 20, color: c.muted),
          filled: true,
          fillColor: c.sunken,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          border: b(c.lineStrong),
          enabledBorder: b(c.lineStrong),
          disabledBorder: b(c.lineStrong),
          focusedBorder: b(c.primary),
        ),
      ),
    );
  }
}
