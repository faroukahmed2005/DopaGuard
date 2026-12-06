"""Pure rule functions from file 04 — no database. Unit-tested against the worked examples."""
import math
from dataclasses import dataclass
from datetime import time

from ..config import Rules as R


@dataclass
class Features:
    duration_sec: int
    scroll_per_min: float
    app_switches_15min: int
    fast_ratio_60min: float
    unlocks_60min: int
    minutes_since_wake: int | None
    is_night: bool


def rule_score(f: Features) -> float:
    """Session risk 0–100 (file 04 §1)."""
    duration_min = f.duration_sec / 60
    morning = 1.0 if f.minutes_since_wake is not None and f.minutes_since_wake < 30 else 0.0
    s = (
        0.25 * min(duration_min / 30, 1)
        + 0.25 * min(f.scroll_per_min / R.S_REF_SCROLL_PER_MIN, 1)
        + 0.10 * min(f.app_switches_15min / 10, 1)
        + 0.15 * max(0.0, min(f.fast_ratio_60min, 1))
        + 0.05 * min(f.unlocks_60min / 10, 1)
        + 0.10 * morning
        + 0.10 * (1.0 if f.is_night else 0.0)
    )
    return round(100 * s, 2)


def daily_score(sessions: list[tuple[float, int]], fast_content_min: int) -> float:
    """Daily risk (§3) from (risk, duration_sec) of limited-app sessions."""
    scored = [(r, d) for r, d in sessions if r is not None]
    if not scored:
        return 0.0
    total = sum(d for _, d in scored)
    weighted = sum(r * d for r, d in scored) / total if total else 0.0
    volume = 100 * min(fast_content_min / R.VOLUME_CAP_MIN, 1)
    return round(0.6 * weighted + 0.4 * volume, 2)


def focus_score(daily: float) -> int:
    return round_half_up(100 - daily)


def focus_level(focus: int) -> str:
    if focus >= R.HEALTHY_FOCUS:
        return "healthy"
    if focus >= R.MODERATE_FOCUS:
        return "moderate"
    return "at_risk"


def points_to_healthy(focus: int) -> int:
    return max(0, R.HEALTHY_FOCUS - focus)


def round_half_up(v: float) -> int:
    return int(math.floor(v + 0.5))


def taper_cut(yesterday_focus: int, struggling: bool = False, improving: bool = False) -> float:
    """Fraction to cut today (§5): 0 if healthy, 5% at 60 → 15% at 0, halved per softener."""
    if yesterday_focus >= R.HEALTHY_FOCUS:
        cut = 0.0
    else:
        cut = R.TAPER_MIN_CUT + R.TAPER_MAX_EXTRA * (60 - max(0, yesterday_focus)) / 60
    if struggling:
        cut *= R.TAPER_SOFTEN
    if improving:
        cut *= R.TAPER_SOFTEN
    return cut


def apply_cut(limit_min: int, cut: float) -> int:
    return max(R.LIMIT_FLOOR_MIN, round_half_up(limit_min * (1 - cut)))


def reward_limit(limit_min: int, baseline_min: int) -> int:
    return min(baseline_min, round_half_up(limit_min * (1 + R.REWARD_PCT)))


def is_struggling(bypass_count: int, limit_reached_at_hour: float | None) -> bool:
    return bypass_count >= R.TAPER_STRUGGLE_BYPASS or (
        limit_reached_at_hour is not None and limit_reached_at_hour < R.TAPER_STRUGGLE_BEFORE_HOUR
    )


def is_improving(focus_history: list[int]) -> bool:
    """Oldest → newest. Needs 6 days."""
    if len(focus_history) < 6:
        return False
    last3, prev3 = focus_history[-3:], focus_history[-6:-3]
    return sum(last3) / 3 - sum(prev3) / 3 >= R.TAPER_IMPROVE_POINTS


def gaming_split(limit_min: int) -> tuple[int, int]:
    cap = round_half_up(R.GAMING_CAP_SHARE * limit_min)
    return cap, limit_min - cap


# --- Smart order v1 (file 03 §9) -------------------------------------------

def _m(t: time) -> int:
    return t.hour * 60 + t.minute


def _t(m: int) -> str:
    return f"{(m // 60) % 24:02d}:{m % 60:02d}"


def smart_order(tasks: list[tuple[str, int, int]], wake: time, sleep: time) -> tuple[list[dict], list[str]]:
    """tasks = (id, priority 1–3, duration_min). Returns (schedule, unscheduled ids)."""
    ordered = sorted(tasks, key=lambda t: (t[1], -t[2]))
    lunch_start, lunch_end = (int(x[:2]) * 60 + int(x[3:]) for x in R.SMART_LUNCH)
    stop = _m(sleep) - R.SMART_STOP_BEFORE_SLEEP_MIN
    if stop <= _m(wake):
        stop += 24 * 60  # sleep after midnight
    cursor = _m(wake) + R.SMART_START_AFTER_WAKE_MIN
    schedule, unscheduled = [], []
    for tid, _prio, dur in ordered:
        start = cursor
        if start < lunch_end and start + dur > lunch_start:
            start = max(start, lunch_end)
        end = start + dur
        if end > stop:
            unscheduled.append(tid)
            continue
        schedule.append({"task_id": tid, "start_time": _t(start), "end_time": _t(end), "order": len(schedule) + 1})
        cursor = end + R.SMART_GAP_MIN
    return schedule, unscheduled
