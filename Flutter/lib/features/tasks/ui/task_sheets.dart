import 'package:flutter/material.dart';
import 'package:dopaguard/core/theme/dg_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/dg_widgets.dart';
import '../cubit/tasks_cubit.dart';
import '../data/tasks_repository.dart';
import 'tasks_screen.dart';

const _durations = [10, 15, 20, 30, 45, 60, 90, 120];

/// Add / edit task bottom sheet.
Future<void> showAddTaskSheet(BuildContext context, TasksCubit cubit, {Task? task}) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      builder: (_) => _AddTaskSheet(cubit: cubit, task: task),
    );

class _AddTaskSheet extends StatefulWidget {
  const _AddTaskSheet({required this.cubit, this.task});

  final TasksCubit cubit;
  final Task? task;

  @override
  State<_AddTaskSheet> createState() => _AddTaskSheetState();
}

class _AddTaskSheetState extends State<_AddTaskSheet> {
  late final _title = TextEditingController(text: widget.task?.title ?? '');
  late TimeOfDay? _time = parseHhMm(widget.task?.startTime);
  late int _duration = widget.task?.durationMin ?? 30;
  late TaskPriority _priority = widget.task?.priority ?? TaskPriority.medium;

  bool get _valid => _title.text.trim().isNotEmpty;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final t = widget.task;
    final start = _time == null ? null : toHhMm(_time!);
    await widget.cubit.save(t == null
        ? Task.create(title: _title.text.trim(), durationMin: _duration, priority: _priority, startTime: start)
        : t.copyWith(title: _title.text.trim(), durationMin: _duration, priority: _priority, startTime: () => start));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    OutlineInputBorder b(Color col) => OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: col, width: 1.5));
    Widget field(String label, Widget child) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: DgText.labelSm(color: c.muted)),
          const SizedBox(height: 6),
          child,
        ]);
    Widget pickerBox(String text, IconData icon, VoidCallback onTap) => InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(color: c.sunken, borderRadius: BorderRadius.circular(12), border: Border.all(color: c.lineStrong, width: 1.5)),
            child: Row(children: [
              Expanded(child: Text(text, style: DgText.bodyLg(color: c.text))),
              Icon(icon, size: 18, color: c.muted),
            ]),
          ),
        );

    return Padding(
      padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(widget.task == null ? 'Add a task' : 'Edit task', style: DgText.display(size: 22, height: 28, color: c.text)),
          const SizedBox(height: 16),
          field(
            'Task',
            TextField(
              controller: _title,
              autofocus: widget.task == null,
              onChanged: (_) => setState(() {}),
              textCapitalization: TextCapitalization.sentences,
              style: DgText.bodyLg(color: c.text),
              decoration: InputDecoration(
                hintText: 'e.g. Read 20 pages',
                hintStyle: DgText.bodyLg(color: c.muted),
                filled: true,
                fillColor: c.sunken,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                enabledBorder: b(c.lineStrong),
                focusedBorder: b(c.primary),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: field(
                'Time',
                pickerBox(_time == null ? 'Any time' : formatTimeOfDay(_time!), PhosphorIconsRegular.clock, () async {
                  final t = await showTimePicker(context: context, initialTime: _time ?? TimeOfDay.now());
                  if (t != null) setState(() => _time = t);
                }),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: field(
                'Duration',
                PopupMenuButton<int>(
                  initialValue: _duration,
                  onSelected: (v) => setState(() => _duration = v),
                  itemBuilder: (_) => [for (final d in _durations) PopupMenuItem(value: d, child: Text(formatDuration(d)))],
                  child: IgnorePointer(child: pickerBox(formatDuration(_duration), PhosphorIconsRegular.caretDown, () {})),
                ),
              ),
            ),
          ]),
          const SizedBox(height: 16),
          field(
            'Priority',
            Row(children: [
              for (final p in TaskPriority.values) ...[
                if (p != TaskPriority.high) const SizedBox(width: 8),
                Expanded(
                  child: Semantics(
                    selected: p == _priority,
                    button: true,
                    child: InkWell(
                      onTap: () => setState(() => _priority = p),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        height: 44,
                        decoration: BoxDecoration(
                          color: p == _priority ? c.soft : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: p == _priority ? c.primary : c.line, width: 1.5),
                        ),
                        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          PriorityDot(color: priorityColor(context, p)),
                          const SizedBox(width: 6),
                          Text(p.label, style: DgText.body(color: c.text).copyWith(fontWeight: FontWeight.w600)),
                        ]),
                      ),
                    ),
                  ),
                ),
              ],
            ]),
          ),
          const SizedBox(height: 20),
          DgButton(label: widget.task == null ? 'Add task' : 'Save', onPressed: _valid ? _save : null),
          const SizedBox(height: 4),
          if (widget.task != null)
            DgButton(
              label: 'Delete task',
              kind: DgButtonKind.text,
              danger: true,
              onPressed: () {
                widget.cubit.delete(widget.task!);
                Navigator.pop(context);
              },
            )
          else
            DgButton(label: 'Cancel', kind: DgButtonKind.text, onPressed: () => Navigator.pop(context)),
        ]),
      ),
    );
  }
}

/// Smart order preview: nothing changes until Apply.
Future<void> showSmartOrderPreview(BuildContext context, TasksCubit cubit) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      builder: (ctx) {
        final c = ctx.dg;
        final st = cubit.state;
        final res = st.preview!;
        final byId = {for (final t in st.tasks) t.id: t};
        final oldOrder = st.tasks.where((t) => !t.done).map((t) => t.id).toList();
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('Suggested plan', style: DgText.display(size: 22, height: 28, color: c.text)),
              const SizedBox(height: 4),
              Row(children: [
                Icon(PhosphorIconsFill.sparkle, size: 16, color: c.secondary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text('By Smart order · around your wake (${formatHhMm(st.wakeTime)}) and sleep (${formatHhMm(st.sleepTime)})',
                      style: DgText.caption(color: c.muted)),
                ),
              ]),
              const SizedBox(height: 12),
              for (var i = 0; i < res.schedule.length; i++)
                () {
                  final s = res.schedule[i];
                  final t = byId[s.taskId];
                  final moved = oldOrder.indexOf(s.taskId) != i || t?.startTime != s.startTime;
                  return Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    decoration: BoxDecoration(border: i == 0 ? null : Border(top: BorderSide(color: c.line))),
                    child: Row(children: [
                      SizedBox(width: 72, child: Text(formatHhMm(s.startTime), style: DgText.caption(color: c.muted).copyWith(fontWeight: FontWeight.w600))),
                      Expanded(child: Text(t?.title ?? '', style: DgText.inter(15, 20, weight: FontWeight.w500, color: c.text))),
                      if (moved)
                        Container(
                          height: 22,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: c.soft, borderRadius: BorderRadius.circular(999)),
                          child: Text('Moved', style: DgText.caption(color: c.text).copyWith(fontWeight: FontWeight.w600)),
                        ),
                      SizedBox(width: 48, child: Text(formatMinutes(t?.durationMin ?? 0), textAlign: TextAlign.right, style: DgText.caption(color: c.muted))),
                    ]),
                  );
                }(),
              if (res.unscheduled.isNotEmpty) ...[
                const SizedBox(height: 8),
                StatusBanner(
                  icon: PhosphorIconsRegular.info,
                  title: "${res.unscheduled.length} task${res.unscheduled.length == 1 ? '' : 's'} didn't fit today",
                  subtitle: res.unscheduled.map((id) => byId[id]?.title ?? '').join(', '),
                ),
              ],
              const SizedBox(height: 8),
              Text('Nothing changes until you apply it.', style: DgText.caption(color: c.muted)),
              const SizedBox(height: 12),
              DgButton(
                label: 'Apply plan',
                onPressed: () async {
                  await cubit.applyPreview();
                  if (ctx.mounted) Navigator.pop(ctx);
                },
              ),
              const SizedBox(height: 4),
              DgButton(label: 'Keep my order', kind: DgButtonKind.text, onPressed: () => Navigator.pop(ctx)),
            ]),
          ),
        );
      },
    );
