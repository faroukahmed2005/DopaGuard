import 'package:flutter/material.dart';

import '../../../core/config/rules_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/dg_widgets.dart';

/// Screen 11b: "Did you wake up around 8:10?" → No, set time.
/// Returns the time to use: the user's time if it's > 30 min off, else the guess.
Future<TimeOfDay?> showWakeCheck(BuildContext context, {required TimeOfDay guess}) async {
  final picked = await showModalBottomSheet<TimeOfDay>(
    context: context,
    useRootNavigator: true,
    builder: (ctx) => _WakePickerSheet(guess: guess),
  );
  if (picked == null) return null;
  final diff = (toMinutes(picked) - toMinutes(guess)).abs();
  return diff <= RulesConfig.wakeUserToleranceMin ? guess : picked;
}

class _WakePickerSheet extends StatefulWidget {
  const _WakePickerSheet({required this.guess});

  final TimeOfDay guess;

  @override
  State<_WakePickerSheet> createState() => _WakePickerSheetState();
}

class _WakePickerSheetState extends State<_WakePickerSheet> {
  late TimeOfDay _t = widget.guess;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('When did you wake up?', style: DgText.display(size: 22, height: 28, color: c.text)),
        const SizedBox(height: 4),
        Text('We guessed ${formatTimeOfDay(widget.guess)}. Set the time you really woke up.', style: DgText.body(color: c.muted)),
        const SizedBox(height: 16),
        InkWell(
          onTap: () async {
            final t = await showTimePicker(context: context, initialTime: _t);
            if (t != null) setState(() => _t = t);
          },
          borderRadius: BorderRadius.circular(16),
          child: Container(
            height: 96,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: c.sunken, borderRadius: BorderRadius.circular(16)),
            child: Text(formatTimeOfDay(_t), style: DgText.display(size: 34, height: 40, color: c.text)),
          ),
        ),
        const SizedBox(height: 12),
        Text('If your time is within 30 minutes of our guess, we keep our guess.', style: DgText.caption(color: c.muted)),
        const SizedBox(height: 16),
        DgButton(label: 'Save', onPressed: () => Navigator.pop(context, _t)),
        const SizedBox(height: 4),
        DgButton(label: 'Cancel', kind: DgButtonKind.text, onPressed: () => Navigator.pop(context)),
      ]),
    );
  }
}
