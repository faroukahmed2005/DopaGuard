"""Worked examples of file 04 — the same numbers as the Dart and Python (ML) tests."""
from datetime import time

import pytest

from app.services import rules
from app.services.rules import Features


@pytest.mark.parametrize("f, risk, focus", [
    (Features(14 * 60, 22.1, 5, 0.72, 4, 12, False), 57.9, 42),   # A — morning scroll
    (Features(5 * 60, 6, 1, 0.2, 1, 300, False), 13.7, 86),        # B — quick check
    (Features(30 * 60, 28, 7, 0.85, 6, 600, True), 81.1, 19),      # C — late-night binge
])
def test_rule_score_examples(f, risk, focus):
    r = rules.rule_score(f)
    assert r == pytest.approx(risk, abs=0.05)
    assert rules.focus_score(r) == focus


def test_levels():
    assert rules.focus_level(61) == "healthy"
    assert rules.focus_level(60) == "moderate"
    assert rules.focus_level(31) == "moderate"
    assert rules.focus_level(30) == "at_risk"
    assert rules.points_to_healthy(42) == 19


@pytest.mark.parametrize("focus, struggling, improving, limit", [
    (70, False, False, 150),
    (60, False, False, 143),
    (45, False, False, 139),
    (30, False, False, 135),
    (20, False, False, 133),
    (20, True, False, 141),
    (20, False, True, 141),
    (20, True, True, 146),
    (0, False, False, 128),
])
def test_tapering_examples(focus, struggling, improving, limit):
    assert rules.apply_cut(150, rules.taper_cut(focus, struggling, improving)) == limit


def test_reward_and_floor():
    assert rules.reward_limit(130, 150) == 137
    assert rules.apply_cut(31, rules.taper_cut(0)) == 30


def test_struggling_and_improving():
    assert rules.is_struggling(2, None)
    assert rules.is_struggling(0, 17.5)
    assert not rules.is_struggling(1, 19)
    assert rules.is_improving([30, 30, 30, 40, 40, 40])
    assert not rules.is_improving([30, 30, 30, 39, 39, 39])
    assert not rules.is_improving([10, 50, 60])


def test_daily_score():
    assert rules.daily_score([], 0) == 0
    # one 30-min session with risk 50, 180 min of fast content → 0.6·50 + 0.4·100
    assert rules.daily_score([(50, 1800)], 180) == 70


def test_gaming_split():
    assert rules.gaming_split(240) == (180, 60)


def test_smart_order():
    tasks = [("low", 3, 30), ("high", 1, 60), ("med", 2, 120), ("med2", 2, 45)]
    schedule, unscheduled = rules.smart_order(tasks, time(9, 30), time(23, 30))
    assert [f"{s['task_id']}@{s['start_time']}" for s in schedule] == ["high@10:00", "med@14:00", "med2@16:10", "low@17:05"]
    assert unscheduled == []
    schedule, unscheduled = rules.smart_order([("a", 1, 120), ("b", 3, 60)], time(19, 0), time(23, 0))
    assert [s["task_id"] for s in schedule] == ["a"] and unscheduled == ["b"]
