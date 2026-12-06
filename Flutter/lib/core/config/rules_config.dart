/// Constants from file 04 §12.
/// The phone only enforces the live ones (bypass, morning lock, warnings, wake,
/// gaming). The scoring/tapering ones are here so the Dart unit tests can check
/// the worked examples; the server is the source of truth for those.
class RulesConfig {
  RulesConfig._();

  // Sessions
  static const sessionMergeGapSec = 30;
  static const minSessionSec = 10;
  static const scoredSessionMinSec = 60;

  // Scores
  static const sRefScrollPerMin = 30.0;
  static const levelMedium = 40;
  static const levelHigh = 70;
  static const healthyFocus = 61;

  // Baseline + tapering
  static const baselineDays = 3;
  static const limitFloorMin = 30;
  static const warnAt = 0.8;
  static const taperMinCut = 0.05;
  static const taperMaxCut = 0.15;
  static const taperStruggleBypass = 2;
  static const taperStruggleBeforeHour = 18;
  static const taperSoften = 0.5;
  static const taperImprovePoints = 10;
  static const rewardFocus = 80;
  static const rewardDays = 3;
  static const rewardPct = 0.05;

  // Locks
  static const morningTasksRequired = 3;
  static const morningLockMaxHours = 3;
  static const bypassWaitSec = 30;
  static const bypassUnlockMin = 10;
  static const bypassMaxPerDay = 3;
  static const bypassMaxFocus = 1;

  // Wake detection
  static const wakeGapHours = 4;
  static const shortCheckMaxMin = 2;
  static const shortCheckQuietMin = 30;
  static const activeUnlocks = 3;
  static const activeScreenMin = 5;
  static const activeWindowMin = 30;
  static const wakeUncertainDiffMin = 90;
  static const wakeUserToleranceMin = 30;

  // Survey
  static const surveyEveningHour = 21;
  static const surveyEveningMinute = 30;
  static const surveyQ3EveryDays = 3;
  static const surveyMinAppMin = 10;
  static const surveyApps = 2;

  // Gaming
  static const gamingCapShare = 0.75;
  static const gamingWarnBeforeMin = 10;

  // Focus Mode
  static const focusOffDelayHours = 24;
}
