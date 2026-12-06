import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/di/app_services.dart';
import '../../challenges/data/challenges_repository.dart';
import '../../plan/data/plan_repository.dart';
import '../../tasks/data/tasks_repository.dart';
import '../data/dashboard_repository.dart';

class DashboardState {
  const DashboardState({
    this.loading = true,
    this.error,
    this.plan,
    this.data,
    this.usedMin = 0,
    this.gamesMin = 0,
    this.tasks = const [],
    this.challenge,
  });

  final bool loading;
  final String? error;
  final DayPlan? plan;
  final DashboardData? data;

  /// Live counters from the phone.
  final int usedMin;
  final int gamesMin;
  final List<Task> tasks;
  final Challenge? challenge;

  int get tasksDone => tasks.where((t) => t.done).length;
}

class DashboardCubit extends Cubit<DashboardState> {
  DashboardCubit(this._s) : super(const DashboardState());

  final AppServices _s;

  Future<void> load() async {
    emit(DashboardState(loading: true, plan: state.plan, data: state.data));
    try {
      final limited = _s.device.current.limitedPackages;
      final results = await Future.wait([
        _s.plan.today(),
        _s.dashboard.load(),
        _s.platform.usageToday(),
        _s.tasks.today(),
        _s.platform.gamePackages(),
      ]);
      final usage = results[2] as Map<String, int>;
      final games = results[4] as Set<String>;
      var used = 0, gamesUsed = 0;
      usage.forEach((pkg, min) {
        if (!limited.contains(pkg)) return;
        used += min;
        if (games.contains(pkg)) gamesUsed += min;
      });
      emit(DashboardState(
        loading: false,
        plan: results[0] as DayPlan,
        data: results[1] as DashboardData,
        usedMin: used,
        gamesMin: gamesUsed,
        tasks: results[3] as List<Task>,
        challenge: (results[0] as DayPlan).challenge,
      ));
    } catch (e, st) {
      addError(e, st);
      emit(const DashboardState(loading: false, error: "Couldn't load today's data."));
    }
  }

  Future<void> toggleChallenge() async {
    final ch = state.challenge;
    if (ch == null) return;
    await _s.challenges.setDone(!ch.done);
    emit(DashboardState(
      loading: false,
      plan: state.plan,
      data: state.data,
      usedMin: state.usedMin,
      gamesMin: state.gamesMin,
      tasks: state.tasks,
      challenge: ch.copyWith(done: !ch.done),
    ));
  }
}
