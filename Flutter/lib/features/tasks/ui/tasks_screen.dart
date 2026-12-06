import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dopaguard/core/theme/dg_icons.dart';

import '../../../core/di/app_services.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/dg_widgets.dart';
import '../cubit/tasks_cubit.dart';
import '../data/tasks_repository.dart';
import 'task_sheets.dart';

/// Screen 7: Tasks / Day Plan.
class TasksScreen extends StatelessWidget {
  const TasksScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (ctx) => TasksCubit(ctx.read<AppServices>())..load(),
        child: const TasksView(),
      );
}

Color priorityColor(BuildContext context, TaskPriority p) {
  final c = context.dg;
  return switch (p) {
    TaskPriority.high => c.riskInk,
    TaskPriority.medium => c.moderateInk,
    TaskPriority.low => c.healthyInk,
  };
}

class TasksView extends StatelessWidget {
  const TasksView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    final cubit = context.read<TasksCubit>();
    return BlocConsumer<TasksCubit, TasksState>(
      listenWhen: (a, b) => a.smart != b.smart && (b.smart == SmartOrderStatus.preview || b.smart == SmartOrderStatus.failed),
      listener: (ctx, st) async {
        if (st.smart == SmartOrderStatus.preview) {
          await showSmartOrderPreview(ctx, cubit);
          if (ctx.mounted && cubit.state.smart == SmartOrderStatus.preview) cubit.dismissPreview();
        } else {
          ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text("Smart order needs a connection. Try again when you're online.")));
          cubit.dismissPreview();
        }
      },
      builder: (context, st) {
        final pending = st.tasks.where((t) => !t.done).length;
        final smartEnabled = st.online && pending > 0 && st.smart != SmartOrderStatus.loading;
        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
              TabHeader(
                title: 'Tasks',
                subtitle: longDate(DateTime.now()),
                trailing: _ViewToggle(timeline: st.timeline, onChanged: cubit.setTimeline),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Wrap(spacing: 8, runSpacing: 8, children: [
                  DgButton(label: 'Add task', icon: PhosphorIconsRegular.plus, expand: false, onPressed: () => showAddTaskSheet(context, cubit)),
                  DgButton(
                    label: 'Smart order',
                    icon: PhosphorIconsRegular.sparkle,
                    kind: DgButtonKind.outline,
                    expand: false,
                    loading: st.smart == SmartOrderStatus.loading,
                    onPressed: smartEnabled ? cubit.smartOrder : null,
                  ),
                ]),
              ),
              if (!st.online)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
                  child: Text('Smart order needs connection.', style: DgText.caption(color: c.muted)),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (st.morningLocked) ...[
                    StatusBanner(
                      icon: PhosphorIconsRegular.lock,
                      title: 'Add ${st.missingForUnlock} more task${st.missingForUnlock == 1 ? '' : 's'} to unlock your apps',
                      subtitle: 'Morning Lock is on. It lifts by itself at ${st.autoUnlockAt}.',
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (st.smart == SmartOrderStatus.loading) ...[
                    const StatusBanner(
                      icon: PhosphorIconsRegular.sparkle,
                      title: 'Finding the best order for your day…',
                      subtitle: 'This takes a few seconds.',
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (st.loading)
                    const Padding(padding: EdgeInsets.only(top: 48), child: Center(child: CircularProgressIndicator()))
                  else if (st.tasks.isEmpty)
                    _EmptyTasks(onAdd: () => showAddTaskSheet(context, cubit))
                  else if (st.timeline)
                    _Timeline(tasks: st.tasks, onTap: (t) => showAddTaskSheet(context, cubit, task: t))
                  else
                    Opacity(
                      opacity: st.smart == SmartOrderStatus.loading ? 0.6 : 1,
                      child: _TaskList(tasks: st.tasks, cubit: cubit),
                    ),
                ]),
              ),
            ]),
          ),
        );
      },
    );
  }
}

class _ViewToggle extends StatelessWidget {
  const _ViewToggle({required this.timeline, required this.onChanged});

  final bool timeline;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    Widget btn(IconData icon, bool active, String label, VoidCallback onTap) => Semantics(
          selected: active,
          button: true,
          label: label,
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: onTap,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: active ? c.soft : Colors.transparent, borderRadius: BorderRadius.circular(999)),
              child: Icon(icon, size: 20, color: active ? c.primary : c.muted),
            ),
          ),
        );
    return Container(
      margin: const EdgeInsets.only(top: 2),
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(999), border: Border.all(color: c.line)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        btn(PhosphorIconsRegular.listBullets, !timeline, 'List view', () => onChanged(false)),
        const SizedBox(width: 2),
        btn(PhosphorIconsRegular.clock, timeline, 'Timeline view', () => onChanged(true)),
      ]),
    );
  }
}

class _EmptyTasks extends StatelessWidget {
  const _EmptyTasks({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    return Padding(
      padding: const EdgeInsets.only(top: 48),
      child: Column(children: [
        const IconTile(icon: PhosphorIconsRegular.listChecks, size: 96, radius: 999, iconSize: 48),
        const SizedBox(height: 20),
        Text('No tasks yet', style: DgText.display(size: 22, height: 28, color: c.text)),
        const SizedBox(height: 12),
        Text('Add one small thing to do instead of opening an app.', textAlign: TextAlign.center, style: DgText.body(color: c.muted)),
        const SizedBox(height: 20),
        DgButton(label: 'Add a task', expand: false, onPressed: onAdd),
      ]),
    );
  }
}

class _TaskList extends StatelessWidget {
  const _TaskList({required this.tasks, required this.cubit});

  final List<Task> tasks;
  final TasksCubit cubit;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    final done = tasks.where((t) => t.done).length;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionLabel('Today', trailing: '$done of ${tasks.length} done'),
      const SizedBox(height: 12),
      for (final t in tasks) ...[
        Dismissible(
          key: ValueKey(t.id),
          direction: DismissDirection.endToStart,
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20),
            decoration: BoxDecoration(color: c.riskInk, borderRadius: BorderRadius.circular(12)),
            child: const Icon(PhosphorIconsRegular.trash, color: Colors.white),
          ),
          onDismissed: (_) => cubit.delete(t),
          child: TaskRow(task: t, onToggle: () => cubit.toggleDone(t), onTap: () => showAddTaskSheet(context, cubit, task: t)),
        ),
        const SizedBox(height: 8),
      ],
    ]);
  }
}

class TaskRow extends StatelessWidget {
  const TaskRow({super.key, required this.task, required this.onToggle, required this.onTap});

  final Task task;
  final VoidCallback onToggle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    final time = task.startTime == null ? 'Any time' : formatHhMm(task.startTime);
    return DgCard(
      radius: 12,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      onTap: onTap,
      child: Row(children: [
        Semantics(
          checked: task.done,
          label: task.title,
          child: InkWell(onTap: onToggle, borderRadius: BorderRadius.circular(6), child: Padding(padding: const EdgeInsets.all(4), child: DgCheckbox(checked: task.done))),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(task.title,
                style: DgText.label(color: task.done ? c.muted : c.text).copyWith(decoration: task.done ? TextDecoration.lineThrough : null)),
            const SizedBox(height: 2),
            Text('$time · ${formatDuration(task.durationMin)}', style: DgText.caption(color: c.muted)),
          ]),
        ),
        PriorityChip(priority: task.priority),
      ]),
    );
  }
}

class PriorityChip extends StatelessWidget {
  const PriorityChip({super.key, required this.priority});

  final TaskPriority priority;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(color: c.sunken, borderRadius: BorderRadius.circular(999), border: Border.all(color: c.line)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        PriorityDot(color: priorityColor(context, priority)),
        const SizedBox(width: 6),
        Text(priority.label, style: DgText.labelSm(color: c.text)),
      ]),
    );
  }
}

/// Timeline: tasks with a start time in order, "Free" gaps between them.
class _Timeline extends StatelessWidget {
  const _Timeline({required this.tasks, required this.onTap});

  final List<Task> tasks;
  final ValueChanged<Task> onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    final timed = tasks.where((t) => t.startTime != null).toList()
      ..sort((a, b) => toMinutes(parseHhMm(a.startTime)!).compareTo(toMinutes(parseHhMm(b.startTime)!)));
    final untimed = tasks.where((t) => t.startTime == null).toList();
    final rows = <Widget>[];
    for (var i = 0; i < timed.length; i++) {
      final t = timed[i];
      final start = toMinutes(parseHhMm(t.startTime)!);
      rows.add(_TimelineRow(time: formatHhMm(t.startTime), dotFill: t.done ? c.primary : c.surface, dotBorder: c.primary, child: _TimelineTask(task: t, onTap: () => onTap(t))));
      if (i + 1 < timed.length) {
        final end = start + t.durationMin;
        final next = toMinutes(parseHhMm(timed[i + 1].startTime)!);
        if (next - end >= 15) {
          rows.add(_TimelineRow(
            time: formatTimeOfDay(fromMinutes(end)),
            dotFill: c.bg,
            dotBorder: c.lineStrong,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: c.line, width: 1.5)),
              child: Text('Free · ${formatMinutes(next - end)}', style: DgText.labelSm(color: c.muted).copyWith(fontWeight: FontWeight.w500)),
            ),
          ));
        }
      }
    }
    for (final t in untimed) {
      rows.add(_TimelineRow(time: 'Any time', dotFill: t.done ? c.primary : c.surface, dotBorder: c.primary, child: _TimelineTask(task: t, onTap: () => onTap(t))));
    }
    return Column(children: rows);
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.time, required this.child, required this.dotFill, required this.dotBorder});

  final String time;
  final Widget child;
  final Color dotFill;
  final Color dotBorder;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(width: 64, child: Padding(padding: const EdgeInsets.only(top: 12), child: Text(time, style: DgText.caption(color: c.muted)))),
        SizedBox(
          width: 20,
          child: Stack(alignment: Alignment.topCenter, children: [
            Positioned.fill(child: Center(child: Container(width: 2, color: c.line))),
            Container(
              margin: const EdgeInsets.only(top: 15),
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: dotFill, shape: BoxShape.circle, border: Border.all(color: dotBorder, width: 2)),
            ),
          ]),
        ),
        Expanded(child: Padding(padding: const EdgeInsets.fromLTRB(4, 4, 0, 8), child: child)),
      ]),
    );
  }
}

class _TimelineTask extends StatelessWidget {
  const _TimelineTask({required this.task, required this.onTap});

  final Task task;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    return DgCard(
      radius: 12,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(task.title, style: DgText.label(color: task.done ? c.muted : c.text).copyWith(decoration: task.done ? TextDecoration.lineThrough : null)),
        const SizedBox(height: 2),
        Row(children: [
          PriorityDot(color: priorityColor(context, task.priority)),
          const SizedBox(width: 6),
          Text('${task.priority.label} · ${formatDuration(task.durationMin)}', style: DgText.caption(color: c.muted)),
        ]),
      ]),
    );
  }
}
