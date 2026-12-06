"""The ML team's model, scored through /sync exactly like their notebook."""
import uuid
from datetime import date

import numpy as np
import pandas as pd

from app.services import ml_model
from tests.test_api import register


def phone_session(day: date, hour=22, minutes=25, social=0.8, scroll=40.0, limited_sec=None):
    return {
        "id": str(uuid.uuid4()),
        "start_ts": f"{day}T{hour:02d}:00:00+02:00", "end_ts": f"{day}T{hour:02d}:{minutes:02d}:00+02:00",
        "limited_sec": minutes * 60 if limited_sec is None else limited_sec,
        "duration_sec": minutes * 60, "click_per_min": 3.0, "scroll_per_min": scroll,
        "social_media_ratio": social, "visual_entertainment_ratio": 0.1, "communication_ratio": 0.05,
        "gaming_ratio": 0.0, "internet_ratio": 0.0, "app_switches_session": 4,
        "time_since_last_session_sec": 900, "glances_since_last_session": 2,
        "hour_of_day": hour, "is_night": int(hour >= 22 or hour <= 5), "weekday": day.weekday(),
        "sessions_last_1h": 3, "notif_posted": 5, "app_opened_after_notif": 1,
    }


def test_model_loads_with_the_notebook_features():
    m = ml_model.model
    assert m.loaded and m.version == "final_model"
    assert list(ml_model.add_features(pd.DataFrame([phone_session(date.today())]))[m.bundle["feature_names"]].columns) == m.bundle["feature_names"]
    p = m.predict([phone_session(date.today()), phone_session(date.today(), hour=10, minutes=1, social=0, scroll=0)])
    assert len(p) == 2 and all(0 <= x <= 1 for x in p)
    # Missing "time since last session" is allowed (the pipeline imputes it).
    assert 0 <= m.predict([phone_session(date.today()) | {"time_since_last_session_sec": None}])[0] <= 1
    assert not np.isnan(m.threshold)


def test_sync_scores_phone_sessions_and_drives_the_focus_score(client):
    _, h = register(client)
    day = date.today()
    rows = [phone_session(day), phone_session(day, hour=23)]
    r = client.post("/api/v1/sync", headers=h, json={"phone_sessions": rows, "daily_usage": [{"date": day.isoformat(), "fast_content_min": 50}]}).json()
    assert r["accepted"]["phone_sessions"] == 2 and r["today"]["estimated_by"] == "ml:final_model"
    from app.db import SessionLocal
    from app.models import PhoneSession
    with SessionLocal() as db:
        row = db.get(PhoneSession, rows[0]["id"])
        assert row.p_rabbit_hole is not None and row.is_rabbit_hole == (row.p_rabbit_hole >= ml_model.model.threshold)
        expected = 0.6 * row.p_rabbit_hole * 100 + 0.4 * 100 * 50 / 180  # both rows identical except the hour
    assert abs((100 - r["today"]["focus_score"]) - expected) < 15
    # Re-sending is idempotent; a bad row is rejected on its own.
    bad = phone_session(day) | {"end_ts": f"{day}T20:00:00+02:00"}
    r2 = client.post("/api/v1/sync", headers=h, json={"phone_sessions": rows + [bad]}).json()
    assert r2["accepted"]["phone_sessions"] == 2 and r2["rejected"][0]["reason"] == "end_ts before start_ts"


def test_challenge_history(client):
    _, h = register(client)
    client.get("/api/v1/plan/today", headers=h, params={"date": date.today().isoformat()})
    items = client.get("/api/v1/challenges/history", headers=h).json()["items"]
    assert items[0]["date"] == date.today().isoformat() and items[0]["done"] is False
