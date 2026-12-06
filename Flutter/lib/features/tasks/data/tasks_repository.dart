import 'package:uuid/uuid.dart';

import '../../../core/network/api_client.dart';
import '../../../core/platform/platform_service.dart';
import '../../../core/storage/local_store.dart';
import '../../../core/utils/format.dart';

enum TaskPriority {
  high('High'),
  medium('Medium'),
  low('Low');

  const TaskPriority(this.label);

  final String label;

  static TaskPriority parse(String? v) => TaskPriority.values.firstWhere((p) => p.name == v, orElse: () => TaskPriority.medium);
}

class Task {
  const Task({
    required this.id,
    required this.date,
    required this.title,
    required this.durationMin,
    this.priority = TaskPriority.medium,
    this.startTime,
    this.sortOrder = 0,
    this.done = false,
    this.source = 'manual',
  });

  final String id;
  final String date;
  final String title;
  final int durationMin;
  final TaskPriority priority;

  /// "HH:MM" or null.
  final String? startTime;
  final int sortOrder;
  final bool done;
  final String source;

  factory Task.create({required String title, required int durationMin, required TaskPriority priority, String? startTime, int sortOrder = 0}) => Task(
        id: const Uuid().v4(),
        date: apiDate(DateTime.now()),
        title: title,
        durationMin: durationMin,
        priority: priority,
        startTime: startTime,
        sortOrder: sortOrder,
      );

  Task copyWith({String? title, int? durationMin, TaskPriority? priority, String? Function()? startTime, int? sortOrder, bool? done, String? source}) => Task(
        id: id,
        date: date,
        title: title ?? this.title,
        durationMin: durationMin ?? this.durationMin,
        priority: priority ?? this.priority,
        startTime: startTime != null ? startTime() : this.startTime,
        sortOrder: sortOrder ?? this.sortOrder,
        done: done ?? this.done,
        source: source ?? this.source,
      );

  factory Task.fromJson(Map<String, dynamic> j) => Task(
        id: j['id'] as String,
        date: j['date'] as String,
        title: j['title'] as String,
        durationMin: j['duration_min'] as int? ?? 30,
        priority: TaskPriority.parse(j['priority'] as String?),
        startTime: j['start_time'] as String?,
        sortOrder: j['sort_order'] as int? ?? 0,
        done: j['status'] == 'done',
        source: j['source'] as String? ?? 'manual',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'title': title,
        'duration_min': durationMin,
        'priority': priority.name,
        'start_time': startTime,
        'sort_order': sortOrder,
        'status': done ? 'done' : 'pending',
        'source': source,
      };
}

class ScheduledTask {
  const ScheduledTask({required this.taskId, required this.startTime, required this.endTime, required this.order});

  final String taskId;
  final String startTime;
  final String endTime;
  final int order;

  factory ScheduledTask.fromJson(Map<String, dynamic> j) => ScheduledTask(
        taskId: j['task_id'] as String,
        startTime: j['start_time'] as String,
        endTime: j['end_time'] as String,
        order: j['order'] as int,
      );
}

/// `POST /tasks/smart-order` response.
class SmartOrderResult {
  const SmartOrderResult({required this.source, required this.schedule, this.unscheduled = const []});

  final String source;
  final List<ScheduledTask> schedule;
  final List<String> unscheduled;

  factory SmartOrderResult.fromJson(Map<String, dynamic> j) => SmartOrderResult(
        source: j['source'] as String? ?? 'smart',
        schedule: (j['schedule'] as List? ?? const []).map((e) => ScheduledTask.fromJson(e as Map<String, dynamic>)).toList(),
        unscheduled: List<String>.from(j['unscheduled'] as List? ?? const []),
      );
}

String _key(String date) => 'tasks_$date';

/// Tasks are saved on the phone first (Morning Lock must count them offline), then sent to the server.
class TasksRepository {
  TasksRepository(this._api, this._store, this._platform);

  final ApiClient _api;
  final LocalStore _store;
  final PlatformService _platform;

  List<Task> _read(String date) {
    final j = _store.getJson(_key(date));
    if (j is List) return j.map((e) => Task.fromJson(e as Map<String, dynamic>)).toList();
    return <Task>[];
  }

  Future<void> _write(String date, List<Task> tasks) async {
    await _store.setJson(_key(date), tasks.map((e) => e.toJson()).toList());
    if (date == apiDate(DateTime.now())) await _platform.setTasks(tasks.length);
  }

  Future<List<Task>> today() async => _read(apiDate(DateTime.now()))..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

  Future<void> upsert(Task task) async {
    final list = _read(task.date);
    final i = list.indexWhere((t) => t.id == task.id);
    i < 0 ? list.add(task) : list[i] = task;
    await _write(task.date, list);
    try {
      await _api.createTask(task.toJson()); // the server upserts by id (also for edits made offline)
    } catch (_) {
      // Offline: the server gets it with the next change (POST is idempotent by id).
    }
  }

  Future<void> delete(String id) async {
    final date = apiDate(DateTime.now());
    await _write(date, _read(date)..removeWhere((t) => t.id == id));
    try {
      await _api.deleteTask(id);
    } catch (_) {}
  }

  /// `POST /tasks/smart-order`. Throws when the server can't be reached (the button is disabled offline).
  Future<SmartOrderResult> smartOrder({required List<Task> tasks, required String wakeTime, required String sleepTime}) async =>
      SmartOrderResult.fromJson(await _api.smartOrder({
        'date': apiDate(DateTime.now()),
        'wake_time': wakeTime,
        'sleep_time': sleepTime,
        'task_ids': tasks.map((t) => t.id).toList(),
      }));
}
