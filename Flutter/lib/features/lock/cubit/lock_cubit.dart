import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/config/rules_config.dart';
import '../../../core/di/app_services.dart';
import '../../plan/data/plan_repository.dart';
import '../../survey/data/survey_repository.dart';
import '../data/lock_repository.dart';

enum LockKind {
  morning,
  limit;

  static LockKind parse(String? v) => v == 'limit' ? LockKind.limit : LockKind.morning;
}

class LockOverlayState {
  const LockOverlayState({
    this.loading = true,
    this.plan,
    this.tasksAdded = 0,
    this.bypassUsed = 0,
    this.countdown,
    this.unlocked = false,
    this.survey,
  });

  final bool loading;
  final DayPlan? plan;
  final int tasksAdded;
  final int bypassUsed;

  /// Seconds left in the 30 s bypass wait, null when not counting.
  final int? countdown;
  final bool unlocked;
  final SurveyPrompt? survey;

  int get bypassMax => plan?.bypassMax ?? RulesConfig.bypassMaxPerDay;
  int get bypassLeft => (bypassMax - bypassUsed).clamp(0, bypassMax);
  bool get focusMode => plan?.focusMode ?? false;

  LockOverlayState copyWith({bool? loading, DayPlan? plan, int? tasksAdded, int? bypassUsed, int? Function()? countdown, bool? unlocked, SurveyPrompt? Function()? survey}) => LockOverlayState(
        loading: loading ?? this.loading,
        plan: plan ?? this.plan,
        tasksAdded: tasksAdded ?? this.tasksAdded,
        bypassUsed: bypassUsed ?? this.bypassUsed,
        countdown: countdown != null ? countdown() : this.countdown,
        unlocked: unlocked ?? this.unlocked,
        survey: survey != null ? survey() : this.survey,
      );
}

/// Lock overlay logic: Morning Lock / Limit lock + emergency bypass (file 04 §7–9).
/// The native layer opens this screen (`/lock`) on top of the limited app.
class LockCubit extends Cubit<LockOverlayState> {
  LockCubit(this._s, {required this.kind, required this.package}) : super(const LockOverlayState());

  final AppServices _s;
  final LockKind kind;
  final String package;
  Timer? _timer;

  LockReason get _reason => kind == LockKind.limit ? LockReason.limitReached : LockReason.morningLock;
  String get _apiReason => kind == LockKind.limit ? 'limit_reached' : 'morning_lock';

  Future<void> load() async {
    final results = await Future.wait([_s.plan.today(), _s.tasks.today(), _s.platform.usageToday()]);
    final usage = results[2] as Map<String, int>;
    final settings = _s.device.current;
    emit(state.copyWith(
      loading: false,
      plan: results[0] as DayPlan,
      tasksAdded: (results[1] as List).length,
      bypassUsed: _s.lock.bypassUsedToday(),
      survey: () => kind == LockKind.limit
          ? _s.survey.buildPrompt(usage: usage, limited: settings.limitedPackages, nameOf: _s.appName, trigger: 'limit_reached')
          : null,
    ));
    await _s.lock.logEvent(package: package, reason: _reason, action: 'blocked');
  }

  void startBypass() {
    if (state.bypassLeft == 0) return;
    _timer?.cancel();
    emit(state.copyWith(countdown: () => RulesConfig.bypassWaitSec));
    _s.lock.logEvent(package: package, reason: _reason, action: 'bypass_started');
    _s.platform.logLock(package, _apiReason, 'bypass_started');
    _timer = Timer.periodic(const Duration(seconds: 1), (t) async {
      final left = (state.countdown ?? 0) - 1;
      if (left > 0) {
        emit(state.copyWith(countdown: () => left));
        return;
      }
      t.cancel();
      await _s.lock.logEvent(package: package, reason: _reason, action: 'bypass_used');
      // Native side unlocks [package] for 10 minutes and opens it.
      await _s.platform.bypass(package, _apiReason);
      emit(state.copyWith(countdown: () => null, unlocked: true, bypassUsed: _s.lock.bypassUsedToday()));
    });
  }

  void cancelBypass() {
    _timer?.cancel();
    emit(state.copyWith(countdown: () => null));
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
