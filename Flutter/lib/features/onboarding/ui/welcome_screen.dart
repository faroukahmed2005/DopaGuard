import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:dopaguard/core/theme/dg_icons.dart';

import '../../../core/router/app_router.dart';
import '../../../core/rules/focus_level.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/dg_widgets.dart';

/// Screen 2: 3 slides — Problem → How it works → Your data stays private.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final _pages = PageController();
  int _index = 0;

  void _next() {
    if (_index == 2) {
      context.push(Routes.consent);
    } else {
      _pages.nextPage(duration: const Duration(milliseconds: 280), curve: Curves.easeOutCubic);
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          SizedBox(
            height: 64,
            child: Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(right: 8, top: 8),
                child: AnimatedOpacity(
                  opacity: _index < 2 ? 1 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: TextButton(
                    onPressed: _index < 2 ? () => _pages.animateToPage(2, duration: const Duration(milliseconds: 280), curve: Curves.easeOutCubic) : null,
                    child: Text('Skip', style: DgText.label(color: c.primary)),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: PageView(
              controller: _pages,
              onPageChanged: (i) => setState(() => _index = i),
              children: const [_SlideProblem(), _SlideHow(), _SlidePrivate()],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
            child: Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                for (var i = 0; i < 3; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: i == _index ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(color: i == _index ? c.primary : c.lineStrong, borderRadius: BorderRadius.circular(999)),
                  ),
              ]),
              const SizedBox(height: 24),
              DgButton(label: _index == 2 ? 'Get started' : 'Next', trailingIcon: PhosphorIconsRegular.arrowRight, onPressed: _next),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Slide extends StatelessWidget {
  const _Slide({required this.art, required this.title, required this.body});

  final Widget art;
  final String title;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(height: 260, child: Center(child: art)),
        const SizedBox(height: 24),
        Text(title, style: DgText.display(color: c.text)),
        const SizedBox(height: 16),
        body,
      ]),
    );
  }
}

class _Point extends StatelessWidget {
  const _Point(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(children: [
        IconTile(icon: icon, size: 36, radius: 8, iconSize: 20),
        const SizedBox(width: 12),
        Expanded(child: Text(text, style: DgText.body(color: c.text))),
      ]),
    );
  }
}

class _SlideProblem extends StatelessWidget {
  const _SlideProblem();

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    return _Slide(
      art: SizedBox(
        width: 180,
        height: 240,
        child: Stack(children: [
          Center(
            child: Container(
              width: 140,
              height: 232,
              padding: const EdgeInsets.fromLTRB(12, 14, 12, 0),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: c.lineStrong, width: 3),
              ),
              child: ClipRect(
                child: OverflowBox(
                  alignment: Alignment.topCenter,
                  maxHeight: double.infinity,
                  child: Column(children: [
                  Container(width: 40, height: 6, decoration: BoxDecoration(color: c.line, borderRadius: BorderRadius.circular(999))),
                  for (var i = 0; i < 3; i++) ...[
                    const SizedBox(height: 10),
                    Container(height: 92, decoration: BoxDecoration(color: c.sunken, borderRadius: BorderRadius.circular(12))),
                  ],
                  ]),
                ),
              ),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 28,
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(color: c.primary, shape: BoxShape.circle, boxShadow: c.shadow1),
              child: Icon(PhosphorIconsFill.hourglass, size: 28, color: c.onPrimary),
            ),
          ),
        ]),
      ),
      title: 'Feeds are built to keep you scrolling',
      body: Text(
        "A quick check turns into an hour. That's not a lack of willpower — endless feeds are designed that way. DopaGuard helps you take that time back.",
        style: DgText.bodyLg(color: c.muted),
      ),
    );
  }
}

class _SlideHow extends StatelessWidget {
  const _SlideHow();

  @override
  Widget build(BuildContext context) {
    return _Slide(
      art: SizedBox(
        width: 220,
        child: DgCard(
          padding: const EdgeInsets.all(20),
          child: Column(children: const [
            ScoreRing(score: 42),
            SizedBox(height: 12),
            ScoreBadge(level: FocusLevel.moderate),
          ]),
        ),
      ),
      title: 'See it, then change it',
      body: const Column(children: [
        _Point(PhosphorIconsRegular.binoculars, 'Days 1–3: we only learn your habits. Nothing is locked.'),
        _Point(PhosphorIconsRegular.target, 'A Focus Score out of 100, every day.'),
        _Point(PhosphorIconsRegular.sun, 'From day 4: plan 3 tasks before your feeds open.'),
        _Point(PhosphorIconsRegular.hourglass, 'A daily limit that gets smaller, slowly.'),
      ]),
    );
  }
}

class _SlidePrivate extends StatelessWidget {
  const _SlidePrivate();

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    return _Slide(
      art: Container(
        width: 168,
        height: 168,
        decoration: BoxDecoration(color: c.soft, shape: BoxShape.circle),
        child: Icon(PhosphorIconsRegular.shieldCheck, size: 80, color: c.primary),
      ),
      title: 'Your data stays private',
      body: const Column(children: [
        _Point(PhosphorIconsRegular.eyeSlash, 'We measure time and scrolling, never what you read or type.'),
        _Point(PhosphorIconsRegular.userCircle, 'No account, no name — just a random device ID.'),
        _Point(PhosphorIconsRegular.trash, 'Export or delete everything from Settings, any time.'),
      ]),
    );
  }
}
