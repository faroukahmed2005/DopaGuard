import 'package:flutter/material.dart';
import 'package:dopaguard/core/theme/dg_icons.dart';

import '../rules/focus_level.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Shared components from the DopaGuard design system.

enum DgButtonKind { primary, outline, text }

class DgButton extends StatelessWidget {
  const DgButton({
    super.key,
    required this.label,
    this.onPressed,
    this.kind = DgButtonKind.primary,
    this.icon,
    this.trailingIcon,
    this.expand = true,
    this.height,
    this.loading = false,
    this.danger = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final DgButtonKind kind;
  final IconData? icon;
  final IconData? trailingIcon;
  final bool expand;
  final double? height;
  final bool loading;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    final enabled = onPressed != null && !loading;
    final h = height ?? (kind == DgButtonKind.text ? 48.0 : (expand ? 52.0 : 40.0));
    final fg = switch (kind) {
      DgButtonKind.primary => c.onPrimary,
      DgButtonKind.outline => danger ? c.riskInk : c.text,
      DgButtonKind.text => danger ? c.riskInk : c.primary,
    };
    final bg = kind == DgButtonKind.primary ? (danger ? c.riskInk : c.primary) : Colors.transparent;
    final border = kind == DgButtonKind.outline
        ? Border.all(color: danger ? c.riskInk : c.lineStrong, width: 1.5)
        : null;

    final content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading) ...[
          SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.5, color: fg)),
          const SizedBox(width: 8),
        ] else if (icon != null) ...[
          Icon(icon, size: 20, color: kind == DgButtonKind.outline && !danger ? c.secondary : fg),
          const SizedBox(width: 8),
        ],
        Flexible(child: Text(label, style: DgText.label(color: fg), overflow: TextOverflow.ellipsis)),
        if (trailingIcon != null) ...[const SizedBox(width: 8), Icon(trailingIcon, size: 20, color: fg)],
      ],
    );

    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: enabled ? onPressed : null,
          child: Container(
            height: h,
            width: expand ? double.infinity : null,
            padding: EdgeInsets.symmetric(horizontal: expand ? 16 : 14),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: border),
            // Align with widthFactor keeps compact buttons as wide as their label.
            child: Align(widthFactor: expand ? null : 1, child: content),
          ),
        ),
      ),
    );
  }
}

class DgCard extends StatelessWidget {
  const DgCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.radius = 16, this.onTap});

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: c.shadow1,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(radius),
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.trailing});

  final String text;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    return Row(
      children: [
        Expanded(child: Text(text.toUpperCase(), style: DgText.overline(color: c.muted))),
        if (trailing != null) Text(trailing!, style: DgText.caption(color: c.muted)),
      ],
    );
  }
}

class DgProgressBar extends StatelessWidget {
  const DgProgressBar({super.key, required this.value, this.height = 8, this.color, this.trackColor});

  final double value;
  final double height;
  final Color? color;
  final Color? trackColor;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        height: height,
        child: Stack(children: [
          Positioned.fill(child: ColoredBox(color: trackColor ?? c.sunken)),
          FractionallySizedBox(
            widthFactor: value.clamp(0, 1).toDouble(),
            child: DecoratedBox(
              decoration: BoxDecoration(color: color ?? c.primary, borderRadius: BorderRadius.circular(999)),
              child: SizedBox(height: height),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Badge: Healthy / Moderate / At risk.
class ScoreBadge extends StatelessWidget {
  const ScoreBadge({super.key, required this.level});

  final FocusLevel level;

  @override
  Widget build(BuildContext context) {
    final (fill, on, icon) = switch (level) {
      FocusLevel.healthy => (DgColors.slateGray, Colors.white, PhosphorIconsRegular.leaf),
      FocusLevel.moderate => (DgColors.tan, DgColors.ink, PhosphorIconsRegular.waveSine),
      FocusLevel.atRisk => (DgColors.caputMortuum, Colors.white, PhosphorIconsRegular.warning),
    };
    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(999)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 16, color: on),
        const SizedBox(width: 6),
        Text(level.label, style: DgText.labelSm(color: on)),
      ]),
    );
  }
}

Color levelInk(BuildContext context, FocusLevel level) {
  final c = context.dg;
  return switch (level) {
    FocusLevel.healthy => c.healthyInk,
    FocusLevel.moderate => c.moderateInk,
    FocusLevel.atRisk => c.riskInk,
  };
}

/// Focus Score ring with the big number inside.
class ScoreRing extends StatelessWidget {
  const ScoreRing({super.key, required this.score, this.size = 132});

  final int score;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    final level = FocusLevel.fromScore(score);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(alignment: Alignment.center, children: [
        SizedBox(
          width: size,
          height: size,
          child: CircularProgressIndicator(
            value: score / 100,
            strokeWidth: 12,
            strokeCap: StrokeCap.round,
            color: levelInk(context, level),
            backgroundColor: c.sunken,
          ),
        ),
        Column(mainAxisSize: MainAxisSize.min, children: [
          Text('$score', style: DgText.scoreXl(color: c.text)),
          Text('/ 100', style: DgText.caption(color: c.muted)),
        ]),
      ]),
    );
  }
}

/// Square app avatar with the app's first letter (real icons come from the platform later).
class AppAvatar extends StatelessWidget {
  const AppAvatar({super.key, required this.name, this.size = 36});

  final String name;
  final double size;

  static const _palette = [
    (DgColors.spaceCadet, Color(0xFFF1E9DC)),
    (DgColors.coffee, Color(0xFFF1E9DC)),
    (DgColors.slateGray, Colors.white),
    (DgColors.caputMortuum, Colors.white),
    (DgColors.tan, DgColors.ink),
  ];

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = _palette[name.codeUnits.fold<int>(0, (a, b) => a + b) % _palette.length];
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: context.dg.line),
      ),
      child: Text(name.isEmpty ? '?' : name[0].toUpperCase(), style: DgText.label(color: fg)),
    );
  }
}

class DgCheckbox extends StatelessWidget {
  const DgCheckbox({super.key, required this.checked});

  final bool checked;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: checked ? c.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: checked ? c.primary : c.lineStrong, width: 2),
      ),
      child: checked ? Icon(PhosphorIconsBold.check, size: 16, color: c.onPrimary) : null,
    );
  }
}

class DgSwitch extends StatelessWidget {
  const DgSwitch({super.key, required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    return Switch(
      value: value,
      onChanged: onChanged,
      activeThumbColor: c.onPrimary,
      activeTrackColor: c.primary,
      inactiveThumbColor: c.lineStrong,
      inactiveTrackColor: c.sunken,
      trackOutlineColor: WidgetStatePropertyAll(value ? c.primary : c.lineStrong),
    );
  }
}

class PriorityDot extends StatelessWidget {
  const PriorityDot({super.key, required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) =>
      Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle));
}

/// Soft info banner (baseline banner, lock banner, etc.).
class StatusBanner extends StatelessWidget {
  const StatusBanner({super.key, required this.icon, required this.title, this.subtitle, this.trailing});

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: c.soft, borderRadius: BorderRadius.circular(12)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.only(top: 2), child: Icon(icon, size: 20, color: c.text)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: DgText.body(color: c.text).copyWith(fontWeight: FontWeight.w600)),
            if (subtitle != null) ...[
              const SizedBox(height: 2),
              Text(subtitle!, style: DgText.caption(color: c.muted)),
            ],
          ]),
        ),
        ?trailing,
      ]),
    );
  }
}

class IconTile extends StatelessWidget {
  const IconTile({super.key, required this.icon, this.size = 40, this.radius = 12, this.iconSize = 24});

  final IconData icon;
  final double size;
  final double radius;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: c.soft, borderRadius: BorderRadius.circular(radius)),
      child: Icon(icon, size: iconSize, color: c.text),
    );
  }
}

class Skeleton extends StatelessWidget {
  const Skeleton({super.key, this.width, required this.height, this.radius = 8});

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(color: context.dg.sunken, borderRadius: BorderRadius.circular(radius)),
      );
}

/// Screen title + date header used by the tab screens.
class TabHeader extends StatelessWidget {
  const TabHeader({super.key, required this.title, this.subtitle, this.trailing});

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 32, 20, 0),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: DgText.display(size: 28, height: 34, color: c.text)),
            if (subtitle != null) ...[
              const SizedBox(height: 2),
              Text(subtitle!, style: DgText.caption(color: c.muted)),
            ],
          ]),
        ),
        ?trailing,
      ]),
    );
  }
}

class FocusModeTag extends StatelessWidget {
  const FocusModeTag({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    return Container(
      height: 28,
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(color: c.primary, borderRadius: BorderRadius.circular(999)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(PhosphorIconsFill.lock, size: 16, color: c.onPrimary),
        const SizedBox(width: 6),
        Text('Focus Mode', style: DgText.labelSm(color: c.onPrimary)),
      ]),
    );
  }
}

/// Dialog shell: icon circle, title, body, primary + text action.
Future<bool> showDgConfirm(
  BuildContext context, {
  required IconData icon,
  required String title,
  required List<Widget> body,
  required String confirm,
  String cancel = 'Cancel',
}) async {
  final res = await showDialog<bool>(
    context: context,
    builder: (ctx) {
      final c = ctx.dg;
      return Dialog(
        insetPadding: const EdgeInsets.all(24),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(color: c.soft, shape: BoxShape.circle),
              child: Icon(icon, size: 32, color: c.text),
            ),
            const SizedBox(height: 12),
            Text(title, textAlign: TextAlign.center, style: DgText.display(size: 22, height: 28, color: c.text)),
            const SizedBox(height: 12),
            ...body,
            const SizedBox(height: 12),
            DgButton(label: confirm, onPressed: () => Navigator.pop(ctx, true)),
            const SizedBox(height: 4),
            DgButton(label: cancel, kind: DgButtonKind.text, onPressed: () => Navigator.pop(ctx, false)),
          ]),
        ),
      );
    },
  );
  return res ?? false;
}
