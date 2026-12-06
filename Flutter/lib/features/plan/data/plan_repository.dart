import '../../../core/network/api_client.dart';
import '../../../core/platform/platform_service.dart';
import '../../../core/rules/focus_level.dart';
import '../../../core/storage/local_store.dart';
import '../../../core/utils/format.dart';
import '../../challenges/data/challenges_repository.dart';

/// Today's plan — `GET /plan/today` (file 03 §5). The phone enforces it,
/// and keeps the last one cached for offline days.
class DayPlan {
  const DayPlan({
    required this.date,
    required this.isBaseline,
    this.baselineDay,
    this.limitMin,
    this.taperPct,
    this.taperReason,
    this.gamingMode = false,
    this.gamesCapMin,
    this.othersReservedMin,
    this.lockedPackages = const [],
    this.focusMode = false,
    this.bypassMax = 3,
    this.morningLockEnabled = false,
    this.tasksRequired = 3,
    this.morningLockMaxHours = 3,
    this.yesterdayFocus,
    this.todayFocus = 100,
    this.estimatedBy = 'rules',
    this.challenge,
  });

  final String date;
  final bool isBaseline;
  final int? baselineDay;
  final int? limitMin;
  final double? taperPct;
  final String? taperReason;
  final bool gamingMode;
  final int? gamesCapMin;
  final int? othersReservedMin;
  final List<String> lockedPackages;
  final bool focusMode;
  final int bypassMax;
  final bool morningLockEnabled;
  final int tasksRequired;
  final int morningLockMaxHours;
  final int? yesterdayFocus;
  final int todayFocus;
  final String estimatedBy;
  final Challenge? challenge;

  FocusLevel get todayLevel => FocusLevel.fromScore(todayFocus);

  /// "Rules" or "ML model".
  String get estimatedByLabel => estimatedBy.startsWith('ml:') ? 'ML model' : 'Rules';

  factory DayPlan.fromJson(Map<String, dynamic> j) {
    final ml = j['morning_lock'] as Map<String, dynamic>? ?? const {};
    final today = j['today'] as Map<String, dynamic>? ?? const {};
    final yesterday = j['yesterday'] as Map<String, dynamic>?;
    final ch = j['challenge'] as Map<String, dynamic>?;
    return DayPlan(
      date: j['date'] as String,
      isBaseline: j['is_baseline'] as bool? ?? false,
      baselineDay: j['baseline_day'] as int?,
      limitMin: j['limit_min'] as int?,
      taperPct: (j['taper_pct'] as num?)?.toDouble(),
      taperReason: j['taper_reason'] as String?,
      gamingMode: j['gaming_mode'] as bool? ?? false,
      gamesCapMin: j['games_cap_min'] as int?,
      othersReservedMin: j['others_reserved_min'] as int?,
      lockedPackages: List<String>.from(j['locked_packages'] as List? ?? const []),
      focusMode: j['focus_mode'] as bool? ?? false,
      bypassMax: j['bypass_max'] as int? ?? 3,
      morningLockEnabled: ml['enabled'] as bool? ?? false,
      tasksRequired: ml['tasks_required'] as int? ?? 3,
      morningLockMaxHours: ml['max_hours'] as int? ?? 3,
      yesterdayFocus: (yesterday?['focus_score'] as num?)?.round(),
      todayFocus: (today['focus_score'] as num?)?.round() ?? 100,
      estimatedBy: today['estimated_by'] as String? ?? 'rules',
      challenge: ch == null ? null : Challenge.fromJson(ch),
    );
  }

  Map<String, dynamic> toJson() => {
        'date': date,
        'is_baseline': isBaseline,
        'baseline_day': baselineDay,
        'limit_min': limitMin,
        'taper_pct': taperPct,
        'taper_reason': taperReason,
        'gaming_mode': gamingMode,
        'games_cap_min': gamesCapMin,
        'others_reserved_min': othersReservedMin,
        'locked_packages': lockedPackages,
        'focus_mode': focusMode,
        'bypass_max': bypassMax,
        'morning_lock': {'enabled': morningLockEnabled, 'tasks_required': tasksRequired, 'max_hours': morningLockMaxHours},
        'yesterday': yesterdayFocus == null ? null : {'focus_score': yesterdayFocus},
        'today': {'focus_score': todayFocus, 'focus_level': todayLevel.apiValue, 'estimated_by': estimatedBy},
        'challenge': challenge?.toJson(),
      };
}

const _kCachedPlan = 'cached_plan';

/// `GET /plan/today`. The plan is cached for offline days and handed to the native locks.
class PlanRepository {
  PlanRepository(this._api, this._store, this._platform);

  final ApiClient _api;
  final LocalStore _store;
  final PlatformService _platform;

  Future<DayPlan> today({DateTime? wakeTs}) async {
    DayPlan plan;
    try {
      final j = await _api.planToday(date: apiDate(DateTime.now()), wakeTs: wakeTs?.toIso8601String());
      await _store.setJson(_kCachedPlan, j);
      plan = DayPlan.fromJson(j);
    } catch (_) {
      final cached = _store.getJson(_kCachedPlan);
      // First day with no plan at all → baseline mode, no locks (file 03).
      plan = cached is Map<String, dynamic> ? DayPlan.fromJson(cached) : DayPlan(date: apiDate(DateTime.now()), isBaseline: true, baselineDay: 1);
    }
    await _platform.setPlan(plan.toJson());
    return plan;
  }
}
