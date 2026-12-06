import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/config/rules_config.dart';
import '../../../core/di/app_services.dart';
import '../../../core/utils/format.dart';
import '../../plan/data/plan_repository.dart';
import '../data/tasks_repository.dart';

enum SmartOrderStatus { idle, loading, preview, failed }

class TasksState {
  const TasksState({
    this.loading = true,
    this.tasks = const [],
    this.plan,
    this.timeline = false,
    this.online = true,
    this.smart = SmartOrderStatus.idle,
    this.preview,
    this.wakeTime = '07:30',
    this.sleepTime = '23:30',
  });

  final bool loading;
  final List<Task> tasks;
  final DayPlan? plan;
  final bool timeline;
  final bool online;
  final SmartOrderStatus smart;
  final SmartOrderResult? preview;
  final String wakeTime;
  final String sleepTime;

  int get missingForUnlock => (RulesConfig.morningTasksRequired - tasks.length).clamp(0, RulesConfig.morningTasksRequired);

  bool get morningLocked => (plan?.morningLockEnabled ?? false) && missingForUnlock > 0;

  /// Morning Lock lifts by itself 3 h after wake.
  String get autoUnlockAt {
    final wake = toMinutes(parseHhMm(wakeTime)!);
    return formatTimeOfDay(fromMinutes(wake + RulesConfig.morningLockMaxHours * 60));
  }

  TasksState copyWith({
    bool? loading,
    List<Task>? tasks,
    DayPlan? plan,
    bool? timeline,
    bool? online,
    SmartOrderStatus? smart,
    SmartOrderResult? Function()? preview,
    String? wakeTime,
    String? sleepTime,
  }) =>
      TasksState(
        loading: loading ?? this.loading,
        tasks: tasks ?? this.tasks,
        plan: plan ?? this.plan,
        timeline: timeline ?? this.timeline,
        online: online ?? this.online,
        smart: smart ?? this.smart,
        preview: preview != null ? preview() : this.preview,
        wakeTime: wakeTime ?? this.wakeTime,
        sleepTime: sleepTime ?? this.sleepTime,
      );
}

class TasksCubit extends Cubit<TasksState> {
  TasksCubit(this._s) : super(const TasksState());

  final AppServices _s;

  Future<void> load() async {
    final settings = _s.device.current;
    final results = await Future.wait([_s.tasks.today(), _s.plan.today(), _s.connection.isServerOnline()]);
    emit(state.copyWith(
      loading: false,
      tasks: results[0] as List<Task>,
      plan: results[1] as DayPlan,
      online: results[2] as bool,
      wakeTime: settings.wakeFixed ?? '07:30',
      sleepTime: settings.sleepFixed ?? '23:30',
    ));
  }

  Future<void> _reloadTasks() async => emit(state.copyWith(tasks: await _s.tasks.today()));

  void setTimeline(bool v) => emit(state.copyWith(timeline: v));

  Future<void> save(Task task) async {
    await _s.tasks.upsert(task.sortOrder == 0 && !state.tasks.any((t) => t.id == task.id) ? task.copyWith(sortOrder: state.tasks.length + 1) : task);
    await _reloadTasks();
  }

  Future<void> toggleDone(Task t) async {
    await _s.tasks.upsert(t.copyWith(done: !t.done));
    await _reloadTasks();
  }

  Future<void> delete(Task t) async {
    await _s.tasks.delete(t.id);
    await _reloadTasks();
  }

  Future<void> smartOrder() async {
    emit(state.copyWith(smart: SmartOrderStatus.loading));
    try {
      final res = await _s.tasks.smartOrder(
        tasks: state.tasks.where((t) => !t.done).toList(),
        wakeTime: state.wakeTime,
        sleepTime: state.sleepTime,
      );
      emit(state.copyWith(smart: SmartOrderStatus.preview, preview: () => res));
    } catch (_) {
      emit(state.copyWith(smart: SmartOrderStatus.failed, preview: () => null, online: false));
    }
  }

  void dismissPreview() => emit(state.copyWith(smart: SmartOrderStatus.idle, preview: () => null));

  /// Saved only after Apply.
  Future<void> applyPreview() async {
    final res = state.preview;
    if (res == null) return;
    for (final s in res.schedule) {
      final t = state.tasks.firstWhere((t) => t.id == s.taskId);
      await _s.tasks.upsert(t.copyWith(startTime: () => s.startTime, sortOrder: s.order, source: 'smart'));
    }
    await _reloadTasks();
    dismissPreview();
  }
}
