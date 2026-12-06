import 'package:uuid/uuid.dart';

import '../../../core/config/rules_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/local_store.dart';
import '../../../core/utils/format.dart';

enum AppRating {
  useful('😊 Useful'),
  mixed('😐 Mixed'),
  wasted('😞 Wasted');

  const AppRating(this.label);

  final String label;
}

enum HelpfulAnswer {
  yes('Yes', 'yes'),
  aBit('A little', 'a_bit'),
  no('Not yet', 'no');

  const HelpfulAnswer(this.label, this.apiValue);

  final String label;
  final String apiValue;
}

class SurveyApp {
  const SurveyApp({required this.package, required this.name, required this.minutes});

  final String package;
  final String name;
  final int minutes;
}

/// What to ask today (file 01 §5).
class SurveyPrompt {
  const SurveyPrompt({required this.apps, required this.askHelpful, required this.trigger});

  final List<SurveyApp> apps;
  final bool askHelpful;

  /// `limit_reached` or `evening`.
  final String trigger;
}

class SurveyAnswer {
  const SurveyAnswer({required this.prompt, required this.ratings, this.helpful, this.skipped = false});

  final SurveyPrompt prompt;
  final Map<String, AppRating> ratings;
  final HelpfulAnswer? helpful;
  final bool skipped;

  Map<String, dynamic> toSyncJson(DateTime shownTs) {
    final a1 = prompt.apps.isNotEmpty ? prompt.apps[0] : null;
    final a2 = prompt.apps.length > 1 ? prompt.apps[1] : null;
    return {
      'survey_id': const Uuid().v4(),
      'date': apiDate(DateTime.now()),
      'trigger': prompt.trigger,
      'shown_ts': shownTs.toIso8601String(),
      'answered_ts': skipped ? null : DateTime.now().toIso8601String(),
      'app1_pkg': a1?.package,
      'app1_minutes': a1?.minutes,
      'app1_rating': a1 == null ? null : ratings[a1.package]?.name,
      'app2_pkg': a2?.package,
      'app2_minutes': a2?.minutes,
      'app2_rating': a2 == null ? null : ratings[a2.package]?.name,
      'q_app_helpful': helpful?.apiValue,
    };
  }
}

const _kLastSurvey = 'survey_last_date';
const _kSurveyCount = 'survey_count';
const _kPending = 'pending_surveys';

/// The daily survey (file 01 §5). Answers go up with `/sync`; kept on the phone until they do.
class SurveyRepository {
  SurveyRepository(this._store, this._api);

  final LocalStore _store;
  final ApiClient _api;

  /// Null when there is nothing to ask (already done today, or no app ≥ 10 min).
  SurveyPrompt? buildPrompt({required Map<String, int> usage, required List<String> limited, required String Function(String) nameOf, required String trigger, bool force = false}) {
    if (!force && _store.getString(_kLastSurvey) == apiDate(DateTime.now())) return null;
    final apps = usage.entries
        .where((e) => limited.contains(e.key) && e.value >= RulesConfig.surveyMinAppMin)
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    if (apps.isEmpty) return null;
    final count = int.tryParse(_store.getString(_kSurveyCount) ?? '') ?? 0;
    return SurveyPrompt(
      apps: [for (final e in apps.take(RulesConfig.surveyApps)) SurveyApp(package: e.key, name: nameOf(e.key), minutes: e.value)],
      askHelpful: force || count % RulesConfig.surveyQ3EveryDays == RulesConfig.surveyQ3EveryDays - 1,
      trigger: trigger,
    );
  }

  Future<void> submit(SurveyAnswer answer, DateTime shownTs) async {
    await _store.setString(_kLastSurvey, apiDate(DateTime.now()));
    final count = int.tryParse(_store.getString(_kSurveyCount) ?? '') ?? 0;
    await _store.setString(_kSurveyCount, '${count + 1}');
    final row = answer.toSyncJson(shownTs);
    final pending = [...?(_store.getJson(_kPending) as List?), row];
    try {
      await _api.sync({'surveys': pending});
      await _store.remove(_kPending);
      return;
    } catch (_) {}
    await _store.setJson(_kPending, pending); // goes up with the next /sync
  }
}
