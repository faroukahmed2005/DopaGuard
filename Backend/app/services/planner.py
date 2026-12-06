"""`GET /plan/today`: closes yesterday, then builds today's plan (file 03 §5, file 04 §4–§11).

No cron: everything is calculated on the first request of the day.
"""
from collections import defaultdict
from datetime import date, datetime, timedelta

from sqlalchemy import select
from sqlalchemy.orm import Session

from ..config import KNOWN_FAST_APPS, NEVER_LOCK_PREFIXES, Rules as R
from ..models import AppSession, PhoneSession, AppSuggestion, Challenge, DailyChallenge, DailyPlan, DailySurvey, DailyUsage, Device
from . import rules
from .scoring import estimated_by


# --- day statistics ----------------------------------------------------------

def day_of(db: Session, device_id: str, ts: datetime) -> date:
    """The wake-to-wake day a timestamp belongs to (file 01 §4)."""
    row = db.scalars(
        select(DailyUsage)
        .where(DailyUsage.device_id == device_id, DailyUsage.wake_ts.is_not(None), DailyUsage.wake_ts <= ts)
        .order_by(DailyUsage.wake_ts.desc())
        .limit(1)
    ).first()
    if row and ts - row.wake_ts < timedelta(hours=30):
        return row.date
    return ts.date()


def sessions_of(db: Session, device_id: str, day: date) -> list[AppSession]:
    return list(db.scalars(select(AppSession).where(AppSession.device_id == device_id, AppSession.day == day)))


def usage_of(db: Session, device_id: str, day: date) -> DailyUsage | None:
    return db.scalars(select(DailyUsage).where(DailyUsage.device_id == device_id, DailyUsage.date == day)).first()


def per_app(sessions: list[AppSession]) -> dict[str, tuple[int, float | None]]:
    """package → (minutes, duration-weighted average risk)."""
    dur: dict[str, int] = defaultdict(int)
    risk_sum: dict[str, float] = defaultdict(float)
    risk_dur: dict[str, int] = defaultdict(int)
    for s in sessions:
        dur[s.package] += s.duration_sec
        if s.risk is not None:
            risk_sum[s.package] += s.risk * s.duration_sec
            risk_dur[s.package] += s.duration_sec
    return {p: (round(d / 60), (risk_sum[p] / risk_dur[p]) if risk_dur[p] else None) for p, d in dur.items()}


def day_scores(db: Session, device_id: str, day: date) -> tuple[float, int]:
    """(daily risk, focus score) for one day (file 04 §3).

    Session risk = the ML model's rabbit-hole probability × 100 for the screen sessions that
    touched limited apps (weighted by the time spent in them). Without model scores, the rule score
    of the per-app sessions is used.
    """
    limited = [s for s in sessions_of(db, device_id, day) if s.is_fast_app]
    usage = usage_of(db, device_id, day)
    fast_min = usage.fast_content_min if usage else round(sum(s.duration_sec for s in limited) / 60)
    phone = [p for p in db.scalars(select(PhoneSession).where(PhoneSession.device_id == device_id, PhoneSession.day == day))
             if p.p_rabbit_hole is not None and p.limited_sec > 0]
    if phone:
        risk = rules.daily_score([(p.p_rabbit_hole * 100, p.limited_sec) for p in phone], fast_min)
    else:
        risk = rules.daily_score([(s.risk, s.duration_sec) for s in limited], fast_min)
    return risk, rules.focus_score(risk)


def close_day(db: Session, plan: DailyPlan) -> None:
    risk, focus = day_scores(db, plan.device_id, plan.date)
    plan.daily_score = risk
    plan.focus_score = focus
    plan.focus_level = rules.focus_level(focus)
    plan.closed = True


# --- helpers -------------------------------------------------------------------

def never_lock(pkg: str) -> bool:
    return pkg == "android" or any(pkg.startswith(p) for p in NEVER_LOCK_PREFIXES)


def locked_packages(d: Device) -> list[str]:
    trusted = set(d.trusted_packages or [])
    return [p for p in dict.fromkeys([*(d.tracked_packages or []), *(d.auto_added_packages or [])]) if p not in trusted]


def _snoozed(db: Session, device_id: str, kind: str, package: str | None, now: datetime) -> bool:
    """True if this suggestion is pending, snoozed, or was answered for good."""
    q = select(AppSuggestion).where(AppSuggestion.device_id == device_id, AppSuggestion.kind == kind)
    if package is not None:
        q = q.where(AppSuggestion.package == package)
    for s in db.scalars(q):
        if s.response is None:
            return True  # still pending
        if s.response in ("trusted", "added", "accepted"):
            return True
        if s.snooze_until and s.snooze_until > now:
            return True
    return False


# --- the plan --------------------------------------------------------------------

def get_today_plan(db: Session, device: Device, day: date, now: datetime | None = None) -> DailyPlan:
    now = now or datetime.now()
    plan = db.scalars(select(DailyPlan).where(DailyPlan.device_id == device.id, DailyPlan.date == day)).first()
    if plan:
        return plan

    previous = list(db.scalars(
        select(DailyPlan).where(DailyPlan.device_id == device.id, DailyPlan.date < day).order_by(DailyPlan.date)
    ))
    for p in previous:
        if not p.closed:
            close_day(db, p)
    first_day = previous[0].date if previous else day
    day_index = (day - first_day).days + 1
    yesterday = previous[-1] if previous else None
    is_baseline = day_index <= R.BASELINE_DAYS

    # Modes that change at the next wake.
    device.gaming_mode = device.gaming_mode_next
    if device.focus_mode and device.focus_mode_off_at and now >= device.focus_mode_off_at:
        device.focus_mode = False
        device.focus_mode_off_at = None
        device.auto_added_packages = []

    plan = DailyPlan(device_id=device.id, date=day, day_index=day_index, is_baseline=is_baseline,
                     gaming_mode=device.gaming_mode, focus_mode=device.focus_mode)

    if not is_baseline:
        _set_limit(db, device, plan, previous)
        if device.gaming_mode and plan.limit_min:
            plan.games_cap_min, plan.others_reserved_min = rules.gaming_split(plan.limit_min)
        if device.focus_mode:
            _focus_auto_add(db, device, previous, now)
        _gamer_suggestion(db, device, previous, now)
    _app_suggestion(db, device, day, now)

    plan.locked_packages = locked_packages(device)
    plan.challenge_code = _pick_challenge(db, device.id, day, day_index, yesterday)
    db.add(plan)
    db.flush()
    return plan


def _set_limit(db: Session, device: Device, plan: DailyPlan, previous: list[DailyPlan]) -> None:
    if device.baseline_min is None:
        base_days = [p.date for p in previous if p.is_baseline]
        mins = []
        for d in base_days:
            u = usage_of(db, device.id, d)
            mins.append(u.fast_content_min if u else round(sum(s.duration_sec for s in sessions_of(db, device.id, d) if s.is_fast_app) / 60))
        device.baseline_min = round(sum(mins) / len(mins)) if mins else 120
        plan.limit_min = max(R.LIMIT_FLOOR_MIN, device.baseline_min)
        plan.taper_pct = 0.0
        plan.taper_reason = f"Starting from your own average ({device.baseline_min} min a day)"
        return

    if device.baseline_min < R.LIMIT_FLOOR_MIN:
        plan.limit_min, plan.taper_pct, plan.taper_reason = R.LIMIT_FLOOR_MIN, 0.0, "You're already in a healthy range"
        return

    last = next((p for p in reversed(previous) if p.limit_min is not None), None)
    current = last.limit_min if last else device.baseline_min
    closed = [p for p in previous if p.closed and p.focus_score is not None]
    if not closed:
        plan.limit_min, plan.taper_pct, plan.taper_reason = current, 0.0, "No data from yesterday"
        return
    y = closed[-1]
    focus = int(y.focus_score)

    # Reward: 3 days in a row ≥ 80 since the last reward.
    streak = closed[-R.REWARD_DAYS:]
    if len(streak) == R.REWARD_DAYS and all(p.focus_score >= R.REWARD_FOCUS for p in streak) and not any(p.rewarded for p in streak):
        new = rules.reward_limit(current, device.baseline_min)
        plan.limit_min, plan.rewarded = new, True
        plan.taper_pct = round(-(new - current) / current * 100, 2) if current else 0.0
        plan.taper_reason = f"Reward: {R.REWARD_DAYS} days with a Focus Score of {R.REWARD_FOCUS}+"
        return

    usage = usage_of(db, device.id, y.date)
    reached_hour = None
    if usage and usage.limit_reached_at:
        reached_hour = usage.limit_reached_at.hour + usage.limit_reached_at.minute / 60
    struggling = rules.is_struggling(usage.bypass_count if usage else 0, reached_hour)
    improving = rules.is_improving([int(p.focus_score) for p in closed])
    cut = rules.taper_cut(focus, struggling, improving)
    plan.limit_min = rules.apply_cut(current, cut)
    plan.taper_pct = round(cut * 100, 2)
    reason = f"Based on yesterday's Focus Score {focus}"
    if struggling:
        reason += " · softer because yesterday was hard"
    if improving:
        reason += " · softer because you're improving"
    plan.taper_reason = reason


def _window_stats(db: Session, device_id: str, days: list[date]) -> dict[str, tuple[float, float | None]]:
    """package → (average minutes per day, weighted risk) over the given days."""
    sessions = [s for d in days for s in sessions_of(db, device_id, d)]
    stats = per_app(sessions)
    return {p: (m / len(days), r) for p, (m, r) in stats.items()} if days else {}


def _focus_auto_add(db: Session, device: Device, previous: list[DailyPlan], now: datetime) -> None:
    days = [p.date for p in previous[-R.FOCUS_WINDOW_DAYS:]]
    if len(days) < R.FOCUS_WINDOW_DAYS:
        return
    limited = set(device.tracked_packages or []) | set(device.auto_added_packages or [])
    trusted = set(device.trusted_packages or [])
    added = []
    for pkg, (avg_min, risk) in _window_stats(db, device.id, days).items():
        if pkg in limited or pkg in trusted or never_lock(pkg):
            continue
        if avg_min >= R.FOCUS_MIN_DAILY_MIN and risk is not None and risk >= R.FOCUS_RISK:
            added.append(pkg)
            db.add(AppSuggestion(device_id=device.id, package=pkg, kind="focus_auto_add", minutes_today=round(avg_min), suggested_at=now))
    if added:
        device.auto_added_packages = [*(device.auto_added_packages or []), *added]


def _app_suggestion(db: Session, device: Device, day: date, now: datetime) -> None:
    """Max 1 per day: an unselected app ≥ 60 min on 2 days in a row (§10)."""
    if db.scalars(select(AppSuggestion).where(
        AppSuggestion.device_id == device.id, AppSuggestion.kind == "add_app",
        AppSuggestion.suggested_at >= datetime.combine(day, datetime.min.time()),
    )).first():
        return
    d1, d2 = day - timedelta(days=1), day - timedelta(days=2)
    a1 = per_app(sessions_of(db, device.id, d1))
    a2 = per_app(sessions_of(db, device.id, d2))
    limited = set(locked_packages(device))
    trusted = set(device.trusted_packages or [])
    best = None
    for pkg, (m1, r1) in a1.items():
        m2, r2 = a2.get(pkg, (0, None))
        if pkg in limited or pkg in trusted or never_lock(pkg):
            continue
        if m1 < R.SUGGEST_MIN_DAILY_MIN or m2 < R.SUGGEST_MIN_DAILY_MIN:
            continue
        risks = [r for r in (r1, r2) if r is not None]
        risky = bool(risks) and sum(risks) / len(risks) >= R.SUGGEST_RISK
        if not (risky or pkg in KNOWN_FAST_APPS):
            continue
        if _snoozed(db, device.id, "add_app", pkg, now):
            continue
        if best is None or m1 > best[1]:
            best = (pkg, m1)
    if best:
        db.add(AppSuggestion(device_id=device.id, package=best[0], kind="add_app", minutes_today=best[1], suggested_at=now))


def _gamer_suggestion(db: Session, device: Device, previous: list[DailyPlan], now: datetime) -> None:
    """From the end of the baseline: games ≥ 40% of limited time or ≥ 60 min/day (§5b)."""
    if device.gaming_mode or device.gaming_mode_next:
        return
    days = [p.date for p in previous[-R.BASELINE_DAYS:]]
    if len(days) < R.BASELINE_DAYS or _snoozed(db, device.id, "gaming_mode", None, now):
        return
    limited = [s for d in days for s in sessions_of(db, device.id, d) if s.is_fast_app]
    total = sum(s.duration_sec for s in limited)
    games = sum(s.duration_sec for s in limited if s.is_game)
    if total and (games / total >= R.GAMER_SUGGEST_SHARE or games / 60 / len(days) >= R.GAMER_SUGGEST_MIN):
        db.add(AppSuggestion(device_id=device.id, package=None, kind="gaming_mode", minutes_today=round(games / 60 / len(days)), suggested_at=now))


def _pick_challenge(db: Session, device_id: str, day: date, day_index: int, yesterday: DailyPlan | None) -> str | None:
    catalog = list(db.scalars(select(Challenge).order_by(Challenge.position)))
    if not catalog:
        return None
    pick = catalog[(day_index - 1) % len(catalog)]
    if yesterday and yesterday.challenge_code == pick.code:
        pick = catalog[day_index % len(catalog)]
    if not db.scalars(select(DailyChallenge).where(DailyChallenge.device_id == device_id, DailyChallenge.date == day)).first():
        db.add(DailyChallenge(device_id=device_id, date=day, challenge_code=pick.code))
    return pick.code


# --- JSON for the phone -------------------------------------------------------------

def plan_json(db: Session, device: Device, plan: DailyPlan) -> dict:
    previous = db.scalars(select(DailyPlan).where(
        DailyPlan.device_id == device.id, DailyPlan.date < plan.date, DailyPlan.closed.is_(True)
    ).order_by(DailyPlan.date.desc()).limit(1)).first()
    _, today_focus = day_scores(db, device.id, plan.date)
    ch = db.get(Challenge, plan.challenge_code) if plan.challenge_code else None
    dc = db.scalars(select(DailyChallenge).where(DailyChallenge.device_id == device.id, DailyChallenge.date == plan.date)).first()
    return {
        "date": plan.date.isoformat(),
        "is_baseline": plan.is_baseline,
        "baseline_day": plan.day_index if plan.is_baseline else None,
        "limit_min": plan.limit_min,
        "taper_pct": plan.taper_pct,
        "taper_reason": plan.taper_reason,
        "gaming_mode": plan.gaming_mode,
        "games_cap_min": plan.games_cap_min,
        "others_reserved_min": plan.others_reserved_min,
        "locked_packages": plan.locked_packages,
        "focus_mode": plan.focus_mode,
        "bypass_max": R.BYPASS_MAX_FOCUS if plan.focus_mode else R.BYPASS_MAX_PER_DAY,
        "morning_lock": {
            "enabled": not plan.is_baseline,
            "tasks_required": R.MORNING_TASKS_REQUIRED,
            "max_hours": R.MORNING_LOCK_MAX_HOURS,
        },
        "yesterday": None if previous is None else {
            "focus_score": int(previous.focus_score), "focus_level": previous.focus_level,
        },
        "today": {"focus_score": today_focus, "focus_level": rules.focus_level(today_focus), "estimated_by": estimated_by()},
        "challenge": None if ch is None else {
            "code": ch.code, "title": ch.title, "description": ch.description,
            "duration_min": ch.duration_min, "done": bool(dc and dc.done),
        },
    }


# --- weak labels (file 01 §5) ---------------------------------------------------------

def apply_labels(db: Session, survey: DailySurvey) -> int:
    """Labels that day's sessions of each rated app. Returns how many were labelled."""
    n = 0
    for pkg, rating in ((survey.app1_pkg, survey.app1_rating), (survey.app2_pkg, survey.app2_rating)):
        if not pkg or not rating:
            continue
        for s in sessions_of(db, survey.device_id, survey.date):
            if s.package != pkg or s.duration_sec < R.SCORED_SESSION_MIN_SEC:
                continue
            if rating == "useful":
                s.label, s.label_source = "purposeful", "survey_useful"
            elif rating == "wasted":
                s.label, s.label_source = "mindless", "survey_wasted"
            elif rating == "mixed":
                if s.duration_sec >= 600:
                    s.label, s.label_source = "mindless", "survey_mixed"
                else:
                    s.label, s.label_source = None, None
                    continue
            n += 1
    return n
