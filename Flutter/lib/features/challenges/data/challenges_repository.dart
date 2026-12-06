import '../../../core/network/api_client.dart';
import '../../../core/utils/format.dart';

class Challenge {
  const Challenge({required this.code, required this.title, this.description = '', this.durationMin, this.done = false});

  final String code;
  final String title;
  final String description;
  final int? durationMin;
  final bool done;

  Challenge copyWith({bool? done}) =>
      Challenge(code: code, title: title, description: description, durationMin: durationMin, done: done ?? this.done);

  factory Challenge.fromJson(Map<String, dynamic> j) => Challenge(
        code: j['code'] as String,
        title: j['title'] as String,
        description: j['description'] as String? ?? '',
        durationMin: j['duration_min'] as int?,
        done: j['done'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() =>
      {'code': code, 'title': title, 'description': description, 'duration_min': durationMin, 'done': done};
}

class ChallengeDay {
  const ChallengeDay({required this.date, required this.challenge});

  final DateTime date;
  final Challenge challenge;
}

/// The challenge of the day comes from the server (one per day, file 02 seeder).
class ChallengesRepository {
  ChallengesRepository(this._api);

  final ApiClient _api;

  /// Last 7 days, newest first (today included).
  Future<List<ChallengeDay>> history() async {
    final items = (await _api.challengeHistory())['items'] as List? ?? const [];
    return [
      for (final e in items.cast<Map<String, dynamic>>())
        ChallengeDay(date: DateTime.parse(e['date'] as String), challenge: Challenge.fromJson(e)),
    ];
  }

  Future<Challenge?> today() async {
    final ch = (await _api.planToday(date: apiDate(DateTime.now())))['challenge'];
    return ch is Map<String, dynamic> ? Challenge.fromJson(ch) : null;
  }

  /// Sent with `/sync` (`challenge_done`).
  Future<void> setDone(bool done) => _api.sync({
        'challenge_done': [
          {'date': apiDate(DateTime.now()), 'done_at': DateTime.now().toIso8601String(), 'done': done},
        ],
      });
}
