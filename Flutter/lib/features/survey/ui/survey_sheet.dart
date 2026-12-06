import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dopaguard/core/theme/dg_icons.dart';

import '../../../core/di/app_services.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/dg_widgets.dart';
import '../data/survey_repository.dart';

/// Builds today's prompt from the live counters.
Future<SurveyPrompt?> buildSurveyPrompt(BuildContext context, {required String trigger, bool force = false}) async {
  final s = context.read<AppServices>();
  final usage = await s.platform.usageToday();
  return s.survey.buildPrompt(usage: usage, limited: s.device.current.limitedPackages, nameOf: s.appName, trigger: trigger, force: force);
}

/// Screen 11: daily survey as a bottom sheet (from the 21:30 notification).
Future<void> showSurveySheet(BuildContext context, {bool force = false}) async {
  final prompt = await buildSurveyPrompt(context, trigger: 'evening', force: force);
  if (!context.mounted) return;
  if (prompt == null) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Nothing to ask today.')));
    return;
  }
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    builder: (_) => Padding(padding: const EdgeInsets.fromLTRB(24, 0, 24, 24), child: SurveyForm(prompt: prompt, sheet: true)),
  );
  if (saved == true && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Thanks. Your answers are saved.')));
  }
}

/// Up to 3 one-tap rows; every row optional; Skip for all.
/// Used in the sheet and embedded in the limit lock screen.
class SurveyForm extends StatefulWidget {
  const SurveyForm({super.key, required this.prompt, this.sheet = false, this.onDone});

  final SurveyPrompt prompt;
  final bool sheet;
  final VoidCallback? onDone;

  @override
  State<SurveyForm> createState() => _SurveyFormState();
}

class _SurveyFormState extends State<SurveyForm> {
  final _ratings = <String, AppRating>{};
  HelpfulAnswer? _helpful;
  final _shownTs = DateTime.now();
  bool _saved = false;

  bool get _anyAnswer => _ratings.isNotEmpty || _helpful != null;

  Future<void> _submit({bool skipped = false}) async {
    final services = context.read<AppServices>();
    await services.survey.submit(
      SurveyAnswer(prompt: widget.prompt, ratings: skipped ? const {} : _ratings, helpful: skipped ? null : _helpful, skipped: skipped),
      _shownTs,
    );
    await services.platform.surveyAnswered(); // no 21:30 reminder after this
    if (!mounted) return;
    if (widget.sheet) {
      Navigator.pop(context, !skipped);
    } else {
      setState(() => _saved = true);
      widget.onDone?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    if (_saved) {
      return Row(children: [
        Icon(PhosphorIconsFill.checkCircle, color: c.healthyInk),
        const SizedBox(width: 8),
        Expanded(child: Text('Thanks. Your answers are saved.', style: DgText.body(color: c.text))),
      ]);
    }
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (widget.sheet) ...[
        Text('How was today?', style: DgText.display(size: 22, height: 28, color: c.text)),
        const SizedBox(height: 4),
        Text('Your top 2 apps. One tap each, and every question is optional.', style: DgText.body(color: c.muted)),
      ] else
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Quick check-in', style: DgText.title(color: c.text)),
              Text('How did your time feel today?', style: DgText.caption(color: c.muted)),
            ]),
          ),
          TextButton(onPressed: () => _submit(skipped: true), child: Text('Skip', style: DgText.label(color: c.primary))),
        ]),
      const SizedBox(height: 16),
      for (final app in widget.prompt.apps) ...[
        _ChoiceRow<AppRating>(
          title: app.name,
          trailing: '· ${formatMinutes(app.minutes)}',
          options: AppRating.values,
          label: (r) => r.label,
          selected: _ratings[app.package],
          onSelect: (r) => setState(() => _ratings[app.package] == r ? _ratings.remove(app.package) : _ratings[app.package] = r),
        ),
        const SizedBox(height: 16),
      ],
      if (widget.prompt.askHelpful) ...[
        _ChoiceRow<HelpfulAnswer>(
          title: 'Is DopaGuard helping?',
          options: HelpfulAnswer.values,
          label: (r) => r.label,
          selected: _helpful,
          onSelect: (r) => setState(() => _helpful = _helpful == r ? null : r),
        ),
        const SizedBox(height: 16),
      ],
      if (widget.sheet) ...[
        DgButton(label: 'Done', onPressed: _anyAnswer ? _submit : null),
        const SizedBox(height: 4),
        DgButton(label: 'Skip', kind: DgButtonKind.text, onPressed: () => _submit(skipped: true)),
      ] else
        DgButton(label: 'Save answers', kind: DgButtonKind.outline, onPressed: _anyAnswer ? _submit : null),
    ]);
  }
}

class _ChoiceRow<T> extends StatelessWidget {
  const _ChoiceRow({required this.title, this.trailing, required this.options, required this.label, required this.selected, required this.onSelect});

  final String title;
  final String? trailing;
  final List<T> options;
  final String Function(T) label;
  final T? selected;
  final ValueChanged<T> onSelect;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text.rich(TextSpan(children: [
        TextSpan(text: title, style: DgText.label(color: c.text)),
        if (trailing != null) TextSpan(text: ' $trailing', style: DgText.body(color: c.muted)),
      ])),
      const SizedBox(height: 8),
      Row(children: [
        for (var i = 0; i < options.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Semantics(
              selected: options[i] == selected,
              button: true,
              child: InkWell(
                onTap: () => onSelect(options[i]),
                borderRadius: BorderRadius.circular(12),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: options[i] == selected ? c.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: options[i] == selected ? c.primary : c.lineStrong, width: 1.5),
                  ),
                  child: Text(label(options[i]),
                      style: DgText.inter(13, 16, weight: FontWeight.w600, color: options[i] == selected ? c.onPrimary : c.text)),
                ),
              ),
            ),
          ),
        ],
      ]),
    ]);
  }
}
