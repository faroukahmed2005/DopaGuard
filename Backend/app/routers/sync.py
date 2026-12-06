"""Endpoint 6: one upload for everything the phone collected (idempotent: same ids twice = no duplicates)."""
from datetime import date, datetime, timedelta

from fastapi import APIRouter, Depends
from pydantic import ValidationError
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..config import Rules as R
from ..db import get_db
from ..deps import current_device
from ..models import AppSession, PhoneSession, AppSuggestion, DailyChallenge, DailyPlan, DailySurvey, DailyUsage, Device, LockEvent
from ..schemas import PhoneSessionIn, SessionIn, SyncIn, naive
from ..services import rules
from ..services.planner import apply_labels, day_of, day_scores, locked_packages
from ..services.scoring import estimated_by, score_phone_sessions, score_sessions

router = APIRouter(tags=["sync"])


@router.post("/sync")
def sync(body: SyncIn, d: Device = Depends(current_device), db: Session = Depends(get_db)):
    accepted = {"phone_sessions": 0, "sessions": 0, "daily_usage": 0, "surveys": 0, "lock_events": 0, "suggestion_responses": 0, "challenge_done": 0}
    rejected: list[dict] = []

    # 1. Daily usage first: its wake_ts decides which day each session belongs to.
    for u in body.daily_usage:
        row = db.scalars(select(DailyUsage).where(DailyUsage.device_id == d.id, DailyUsage.date == u.date)).first()
        row = row or DailyUsage(device_id=d.id, date=u.date)
        for k, v in u.model_dump().items():
            if k != "date":
                setattr(row, k, naive(v) if isinstance(v, datetime) else v)
        db.add(row)
        accepted["daily_usage"] += 1
    db.flush()

    # 2. Sessions (upsert by session_id), scored by the server (rules + the ML API in one batch).
    new_sessions: list[AppSession] = []
    for raw in body.sessions:
        sid = raw.get("session_id") if isinstance(raw, dict) else None
        try:
            s = SessionIn.model_validate(raw)
        except ValidationError as e:
            rejected.append({"type": "sessions", "id": sid, "reason": e.errors()[0]["msg"]})
            continue
        start, end = naive(s.start_ts), naive(s.end_ts)
        if end < start:
            rejected.append({"type": "sessions", "id": s.session_id, "reason": "end_ts before start_ts"})
            continue
        row = db.get(AppSession, s.session_id)
        if row and row.device_id != d.id:
            rejected.append({"type": "sessions", "id": s.session_id, "reason": "id belongs to another device"})
            continue
        row = row or AppSession(id=s.session_id, device_id=d.id)
        for k, v in s.model_dump(exclude={"session_id", "start_ts", "end_ts"}).items():
            setattr(row, k, v)
        row.start_ts, row.end_ts = start, end
        row.day = day_of(db, d.id, start)
        db.add(row)
        new_sessions.append(row)
        accepted["sessions"] += 1
    score_sessions(new_sessions)
    db.flush()

    # 2b. Phone sessions (screen on → off) → the ML model.
    new_phone: list[PhoneSession] = []
    for raw in body.phone_sessions:
        pid = raw.get("id") if isinstance(raw, dict) else None
        try:
            ps = PhoneSessionIn.model_validate(raw)
        except ValidationError as e:
            rejected.append({"type": "phone_sessions", "id": pid, "reason": e.errors()[0]["msg"]})
            continue
        start, end = naive(ps.start_ts), naive(ps.end_ts)
        if end < start:
            rejected.append({"type": "phone_sessions", "id": ps.id, "reason": "end_ts before start_ts"})
            continue
        row = db.get(PhoneSession, ps.id)
        if row and row.device_id != d.id:
            rejected.append({"type": "phone_sessions", "id": ps.id, "reason": "id belongs to another device"})
            continue
        row = row or PhoneSession(id=ps.id, device_id=d.id)
        for k, v in ps.model_dump(exclude={"id", "start_ts", "end_ts"}).items():
            setattr(row, k, v)
        row.start_ts, row.end_ts = start, end
        row.day = day_of(db, d.id, start)
        db.add(row)
        new_phone.append(row)
        accepted["phone_sessions"] += 1
    score_phone_sessions(new_phone)
    db.flush()

    # 3. Surveys (one per day) → weak labels.
    for sv in body.surveys:
        row = db.scalars(select(DailySurvey).where(DailySurvey.device_id == d.id, DailySurvey.date == sv.date)).first()
        if row is None:
            row = db.get(DailySurvey, sv.survey_id) or DailySurvey(id=sv.survey_id, device_id=d.id, date=sv.date)
        for k, v in sv.model_dump(exclude={"survey_id"}).items():
            setattr(row, k, naive(v) if isinstance(v, datetime) else v)
        db.add(row)
        db.flush()
        apply_labels(db, row)
        accepted["surveys"] += 1

    # 4. Lock events.
    for ev in body.lock_events:
        if db.get(LockEvent, ev.id) is None:
            db.add(LockEvent(id=ev.id, device_id=d.id, ts=naive(ev.ts), package=ev.package, reason=ev.reason, action=ev.action))
        accepted["lock_events"] += 1

    # 5. Answers to suggestions.
    plan_changed = False
    now = datetime.now()
    for r in body.suggestion_responses:
        sug = db.get(AppSuggestion, r.suggestion_id)
        if sug is None or sug.device_id != d.id:
            rejected.append({"type": "suggestion_responses", "id": r.suggestion_id, "reason": "unknown suggestion"})
            continue
        sug.response = r.response
        if r.response == "dismissed":
            days = R.GAMER_SUGGEST_SNOOZE_DAYS if sug.kind == "gaming_mode" else R.SUGGEST_SNOOZE_DAYS
            sug.snooze_until = now + timedelta(days=days)
        elif r.response == "added" and sug.package:
            d.tracked_packages = list(dict.fromkeys([*(d.tracked_packages or []), sug.package]))
            plan_changed = True
        elif r.response == "trusted" and sug.package:
            d.trusted_packages = list(dict.fromkeys([*(d.trusted_packages or []), sug.package]))
            d.tracked_packages = [p for p in d.tracked_packages or [] if p != sug.package]
            d.auto_added_packages = [p for p in d.auto_added_packages or [] if p != sug.package]
            plan_changed = True
        elif r.response == "accepted" and sug.kind == "gaming_mode":
            d.gaming_mode_next = True
        accepted["suggestion_responses"] += 1

    # 6. Challenge done.
    for c in body.challenge_done:
        dc = db.scalars(select(DailyChallenge).where(DailyChallenge.device_id == d.id, DailyChallenge.date == c.date)).first()
        if dc is None:
            rejected.append({"type": "challenge_done", "id": c.date.isoformat(), "reason": "no challenge that day"})
            continue
        dc.done, dc.done_at = c.done, naive(c.done_at) if c.done else None
        accepted["challenge_done"] += 1
    db.flush()

    # Keep today's plan in line with the device's app lists.
    today = date.today()
    plan = db.scalars(select(DailyPlan).where(DailyPlan.device_id == d.id, DailyPlan.date == today)).first()
    if plan is None:
        plan_changed = True
    elif plan.locked_packages != locked_packages(d):
        plan.locked_packages = locked_packages(d)
        plan_changed = True

    _, focus = day_scores(db, d.id, today)
    db.commit()
    return {
        "accepted": accepted,
        "rejected": rejected,
        "today": {"focus_score": focus, "focus_level": rules.focus_level(focus), "estimated_by": estimated_by()},
        "plan_changed": plan_changed,
    }
