import '../../../core/network/api_client.dart';
import '../../../core/utils/format.dart';

class DayScore {
  const DayScore({required this.date, required this.focusScore, this.fastContentMin = 0, this.gamingMin = 0, this.limitMin, this.tasksDone = 0, this.tasksPlanned = 0});

  final DateTime date;
  final int? focusScore;
  final int fastContentMin;
  final int gamingMin;
  final int? limitMin;
  final int tasksDone;
  final int tasksPlanned;

  factory DayScore.fromJson(Map<String, dynamic> j) => DayScore(
        date: DateTime.parse(j['date'] as String),
        focusScore: (j['focus_score'] as num?)?.round(),
        fastContentMin: j['fast_content_min'] as int? ?? 0,
        gamingMin: j['gaming_min'] as int? ?? 0,
        limitMin: j['limit_min'] as int?,
        tasksDone: j['tasks_done'] as int? ?? 0,
        tasksPlanned: j['tasks_planned'] as int? ?? 0,
      );
}

/// `GET /dashboard?days=7`. Live minutes for today come from the phone, not here.
class DashboardData {
  const DashboardData({required this.days, this.threeDayAvg, this.pointsToHealthy});

  /// Oldest → newest, the last one is today.
  final List<DayScore> days;
  final int? threeDayAvg;
  final int? pointsToHealthy;

  int? get yesterday => days.length >= 2 ? days[days.length - 2].focusScore : null;

  factory DashboardData.fromJson(Map<String, dynamic> j) => DashboardData(
        days: (j['days'] as List? ?? const []).map((e) => DayScore.fromJson(e as Map<String, dynamic>)).toList(),
        threeDayAvg: (j['three_day_avg'] as num?)?.round(),
        pointsToHealthy: j['points_to_healthy'] as int?,
      );
}

/// `GET /dashboard?days=7`.
class DashboardRepository {
  DashboardRepository(this._api);

  final ApiClient _api;

  Future<DashboardData> load({int days = 7}) async => DashboardData.fromJson(await _api.dashboard(days: days));
}

/// Formats the 7 chart labels: Wed … Mon, Today.
List<String> chartDayLabels(List<DayScore> days) =>
    [for (var i = 0; i < days.length; i++) i == days.length - 1 ? 'Today' : weekdayShort(days[i].date)];
