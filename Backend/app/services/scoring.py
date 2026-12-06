"""Scoring.

- Per-app sessions get the rule score of file 04 §1 (Focus Mode, suggestions and labels use it).
- Phone sessions (screen on → off) get the ML team's rabbit-hole probability (ml_model.py).
"""
from ..config import Rules as R
from ..models import AppSession, PhoneSession
from .ml_model import model
from .rules import Features, rule_score


def estimated_by() -> str:
    return f"ml:{model.version}" if model.loaded else "rules"


def score_sessions(sessions: list[AppSession]) -> None:
    """Rule score for per-app sessions ≥ 60 s (file 01 §3 col 18)."""
    for s in sessions:
        if s.duration_sec < R.SCORED_SESSION_MIN_SEC:
            s.rule_score = None
            continue
        s.rule_score = rule_score(Features(
            duration_sec=s.duration_sec,
            scroll_per_min=s.scroll_per_min,
            app_switches_15min=s.app_switches_15min,
            fast_ratio_60min=s.fast_ratio_60min,
            unlocks_60min=s.unlocks_60min,
            minutes_since_wake=s.minutes_since_wake,
            is_night=s.is_night,
        ))


def score_phone_sessions(rows: list[PhoneSession]) -> None:
    """The model's probability + its decision (threshold from the bundle)."""
    probs = model.predict([r.features() for r in rows])
    for r, p in zip(rows, probs):
        r.p_rabbit_hole = round(p, 4)
        r.is_rabbit_hole = p >= model.threshold
        r.model_version = model.version
