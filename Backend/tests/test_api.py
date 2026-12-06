"""Feature tests for the 10 endpoints (file 07 Part B: happy path + 422 + 401, idempotent sync, plan rules)."""
import uuid
from datetime import date, timedelta

TIKTOK = "com.zhiliaoapp.musically"
REDDIT = "com.reddit.frontpage"
GAME = "com.tencent.ig"


def register(client, tracked=(TIKTOK,)):
    dev = str(uuid.uuid4())
    r = client.post("/api/v1/devices/register", json={"device_id": dev, "app_version": "0.1.0", "tracked_packages": list(tracked)})
    assert r.status_code == 201
    return dev, {"X-Device-Id": dev}


def session(day: date, pkg=TIKTOK, minutes=30, hour=21, fast=True, game=False, scroll=25.0, sid=None):
    return {
        "session_id": sid or str(uuid.uuid4()), "package": pkg, "is_fast_app": fast, "is_game": game,
        "start_ts": f"{day}T{hour:02d}:00:00+02:00", "end_ts": f"{day}T{hour:02d}:{minutes:02d}:00+02:00" if minutes < 60 else f"{day}T{hour + 1:02d}:00:00+02:00",
        "duration_sec": minutes * 60, "scroll_count": int(scroll * minutes), "scroll_per_min": scroll,
        "app_switches_15min": 6, "fast_ratio_60min": 0.8, "unlocks_60min": 5, "minutes_since_wake": 600,
        "hour_of_day": hour, "day_of_week": day.weekday(), "is_night": False, "opened_from_notification": False,
    }


def plan(client, h, day):
    r = client.get("/api/v1/plan/today", params={"date": day.isoformat()}, headers=h)
    assert r.status_code == 200, r.text
    return r.json()


def test_health(client):
    body = client.get("/api/v1/health").json()
    assert body["status"] == "ok" and body["model_version"] == "final_model"


def test_register_twice_and_auth(client):
    dev, h = register(client)
    again = client.post("/api/v1/devices/register", json={"device_id": dev})
    assert again.status_code == 200
    assert client.get("/api/v1/devices/me").status_code == 401
    r = client.get("/api/v1/devices/me", headers={"X-Device-Id": "nope-nope-nope"})
    assert r.status_code == 401 and r.json()["error"]["code"] == "unknown_device"
    assert client.get("/api/v1/devices/me", headers=h).json()["tracked_packages"] == [TIKTOK]


def test_validation_error_shape(client):
    r = client.post("/api/v1/devices/register", json={"device_id": "x"})
    assert r.status_code == 422
    body = r.json()["error"]
    assert body["code"] == "validation_error" and "device_id" in body["fields"]


def test_baseline_then_tapering(client):
    _, h = register(client)
    d1 = date(2026, 11, 1)
    p = plan(client, h, d1)
    assert p["is_baseline"] and p["baseline_day"] == 1 and p["limit_min"] is None
    assert p["morning_lock"]["enabled"] is False and p["challenge"]["code"] == "walk_20"

    # 3 baseline days with 150 min of TikTok each.
    for i in range(3):
        day = d1 + timedelta(days=i)
        plan(client, h, day)
        r = client.post("/api/v1/sync", headers=h, json={
            "daily_usage": [{"date": day.isoformat(), "fast_content_min": 150, "bypass_count": 0}],
            "sessions": [session(day, minutes=50, hour=h_) for h_ in (10, 15, 20)],
        })
        assert r.status_code == 200 and r.json()["accepted"]["sessions"] == 3

    d4 = d1 + timedelta(days=3)
    p4 = plan(client, h, d4)
    assert p4["is_baseline"] is False and p4["limit_min"] == 150
    assert p4["morning_lock"]["enabled"] and p4["yesterday"]["focus_score"] < 61

    # Day 4: heavy use → day 5 limit is cut by the rule of file 04 §5.
    client.post("/api/v1/sync", headers=h, json={
        "daily_usage": [{"date": d4.isoformat(), "fast_content_min": 150}],
        "sessions": [session(d4, minutes=50, hour=h_) for h_ in (10, 15, 20)],
    })
    p5 = plan(client, h, d4 + timedelta(days=1))
    y = p5["yesterday"]["focus_score"]
    cut = 0.05 + 0.10 * (60 - y) / 60
    assert p5["limit_min"] == max(30, int(150 * (1 - cut) + 0.5))
    assert p5["taper_reason"].startswith("Based on yesterday's Focus Score")


def test_sync_is_idempotent_and_rejects_bad_rows(client):
    _, h = register(client)
    day = date.today()
    s = session(day)
    bad = session(day) | {"end_ts": f"{day}T20:00:00+02:00"}
    body = {"sessions": [s, bad]}
    r1 = client.post("/api/v1/sync", headers=h, json=body).json()
    r2 = client.post("/api/v1/sync", headers=h, json=body).json()
    assert r1["accepted"]["sessions"] == 1 and r2["accepted"]["sessions"] == 1
    assert r1["rejected"][0]["reason"] == "end_ts before start_ts"
    dash = client.get("/api/v1/dashboard", headers=h).json()
    assert dash["days"][-1]["date"] == day.isoformat()


def test_survey_weak_labels(client):
    _, h = register(client, tracked=(TIKTOK, "com.instagram.android"))
    day = date(2026, 11, 2)
    long_ig = session(day, pkg="com.instagram.android", minutes=15, hour=12)
    short_ig = session(day, pkg="com.instagram.android", minutes=5, hour=14)
    tik = session(day, minutes=40, hour=20)
    client.post("/api/v1/sync", headers=h, json={"sessions": [long_ig, short_ig, tik], "surveys": [{
        "survey_id": str(uuid.uuid4()), "date": day.isoformat(), "trigger": "evening",
        "app1_pkg": TIKTOK, "app1_minutes": 40, "app1_rating": "wasted",
        "app2_pkg": "com.instagram.android", "app2_minutes": 20, "app2_rating": "mixed",
    }]})
    from app.db import SessionLocal
    from app.models import AppSession
    with SessionLocal() as db:
        assert db.get(AppSession, tik["session_id"]).label == "mindless"
        assert db.get(AppSession, long_ig["session_id"]).label == "mindless"  # mixed + ≥ 10 min
        assert db.get(AppSession, short_ig["session_id"]).label is None       # mixed + short


def test_focus_mode_rules(client):
    _, h = register(client)
    r = client.patch("/api/v1/devices/me", headers=h, json={"focus_mode": True})
    assert r.status_code == 422  # not during the baseline
    d1 = date(2026, 10, 1)
    for i in range(4):
        day = d1 + timedelta(days=i)
        plan(client, h, day)
        # Reddit: 60 min a day, high risk, not limited → Focus Mode should pick it up.
        client.post("/api/v1/sync", headers=h, json={"sessions": [session(day, pkg=REDDIT, minutes=59, hour=22, fast=False, scroll=40)]})
    assert client.patch("/api/v1/devices/me", headers=h, json={"focus_mode": True}).json()["focus_mode"] is True
    p = plan(client, h, d1 + timedelta(days=4))
    assert REDDIT in p["locked_packages"] and p["bypass_max"] == 1
    # Can't remove it while Focus Mode is on, except by trusting it.
    assert client.patch("/api/v1/devices/me", headers=h, json={"auto_added_packages": []}).status_code == 422
    me = client.patch("/api/v1/devices/me", headers=h, json={"trusted_packages": [REDDIT]}).json()
    assert REDDIT not in me["auto_added_packages"]
    # Turning it off takes 24 h.
    off = client.patch("/api/v1/devices/me", headers=h, json={"focus_mode": False}).json()
    assert off["focus_mode"] is True and off["focus_mode_off_at"] is not None


def test_add_app_suggestion_and_response(client):
    _, h = register(client)
    d1 = date(2026, 9, 1)
    for i in range(2):
        day = d1 + timedelta(days=i)
        plan(client, h, day)
        client.post("/api/v1/sync", headers=h, json={"sessions": [
            session(day, pkg="com.instagram.android", minutes=40, hour=h_, fast=False) for h_ in (10, 18)]})
    plan(client, h, d1 + timedelta(days=2))
    items = client.get("/api/v1/suggestions/pending", headers=h).json()["items"]
    assert items and items[0]["kind"] == "add_app" and items[0]["package"] == "com.instagram.android"
    r = client.post("/api/v1/sync", headers=h, json={"suggestion_responses": [{"suggestion_id": items[0]["id"], "response": "added"}]}).json()
    assert r["plan_changed"] is True
    assert "com.instagram.android" in client.get("/api/v1/devices/me", headers=h).json()["tracked_packages"]


def test_gaming_mode_switch_applies_next_plan(client):
    _, h = register(client, tracked=(TIKTOK, GAME))
    d1 = date(2026, 8, 1)
    for i in range(4):
        day = d1 + timedelta(days=i)
        plan(client, h, day)
        client.post("/api/v1/sync", headers=h, json={"daily_usage": [{"date": day.isoformat(), "fast_content_min": 240}],
                                                      "sessions": [session(day, pkg=GAME, minutes=59, hour=h_, game=True) for h_ in (12, 16, 20)]})
    # Gamer suggestion after the baseline.
    kinds = [i["kind"] for i in client.get("/api/v1/suggestions/pending", headers=h).json()["items"]]
    assert "gaming_mode" in kinds
    client.patch("/api/v1/devices/me", headers=h, json={"gaming_mode_next": True})
    p = plan(client, h, d1 + timedelta(days=4))
    assert p["gaming_mode"] is True and p["games_cap_min"] == round(0.75 * p["limit_min"])


def test_tasks_crud_and_smart_order(client):
    _, h = register(client)
    day = date.today().isoformat()
    ids = []
    for title, prio, dur in (("Gym", "medium", 60), ("Report", "high", 90), ("Read", "low", 30)):
        tid = str(uuid.uuid4())
        ids.append(tid)
        r = client.post("/api/v1/tasks", headers=h, json={"id": tid, "date": day, "title": title, "priority": prio, "duration_min": dur, "status": "pending"})
        assert r.status_code == 201 and r.json()["status"] == "todo"
    assert client.post("/api/v1/tasks", headers=h, json={"id": ids[0], "date": day, "title": "Gym"}).status_code == 200
    assert client.patch(f"/api/v1/tasks/{ids[2]}", headers=h, json={"status": "done"}).json()["status"] == "done"
    assert len(client.get("/api/v1/tasks", headers=h, params={"date": day}).json()["items"]) == 3
    so = client.post("/api/v1/tasks/smart-order", headers=h, json={"date": day, "wake_time": "07:30", "sleep_time": "23:30", "task_ids": ids}).json()
    assert so["source"] == "smart" and [s["task_id"] for s in so["schedule"]][0] == ids[1]
    assert client.delete(f"/api/v1/tasks/{ids[0]}", headers=h).status_code == 204
    assert client.patch(f"/api/v1/tasks/{ids[0]}", headers=h, json={"status": "done"}).status_code == 404


def test_challenge_done_and_delete_everything(client):
    _, h = register(client)
    today = date.today()
    plan(client, h, today)
    r = client.post("/api/v1/sync", headers=h, json={"challenge_done": [{"date": today.isoformat(), "done_at": f"{today}T18:00:00+02:00"}]}).json()
    assert r["accepted"]["challenge_done"] == 1
    assert plan(client, h, today)["challenge"]["done"] is True
    assert client.delete("/api/v1/devices/me", headers=h).status_code == 204
    assert client.get("/api/v1/devices/me", headers=h).status_code == 401
