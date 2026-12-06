import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:dopaguard/core/theme/dg_icons.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Bottom navigation (4 tabs): Home · Tasks · Challenges · Settings.
class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  static const _tabs = [
    ('Home', PhosphorIconsRegular.house, PhosphorIconsFill.house),
    ('Tasks', PhosphorIconsRegular.listChecks, PhosphorIconsFill.listChecks),
    ('Challenges', PhosphorIconsRegular.trophy, PhosphorIconsFill.trophy),
    ('Settings', PhosphorIconsRegular.gear, PhosphorIconsFill.gear),
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    return Scaffold(
      body: shell,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(color: c.surface, boxShadow: c.navShadow),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 72,
            child: Row(children: [
              for (var i = 0; i < _tabs.length; i++)
                Expanded(child: _Tab(
                  label: _tabs[i].$1,
                  icon: shell.currentIndex == i ? _tabs[i].$3 : _tabs[i].$2,
                  active: shell.currentIndex == i,
                  onTap: () => shell.goBranch(i, initialLocation: i == shell.currentIndex),
                )),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({required this.label, required this.icon, required this.active, required this.onTap});

  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    return Semantics(
      selected: active,
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 56,
            height: 32,
            decoration: BoxDecoration(color: active ? c.soft : Colors.transparent, borderRadius: BorderRadius.circular(999)),
            child: Icon(icon, size: 24, color: active ? c.primary : c.muted),
          ),
          const SizedBox(height: 4),
          Text(label, style: DgText.labelSm(color: active ? c.text : c.muted)),
        ]),
      ),
    );
  }
}
