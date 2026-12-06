"""Endpoints 1, 5, 7, 10: health, today's plan, dashboard, pending suggestions."""
from datetime import date, datetime, timedelta

from fastapi import APIRouter, Depends, Query
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..db import get_db
from ..deps import current_device
from ..models import AppSuggestion, Challenge, DailyChallenge, DailyPlan, Device, Task
from ..schemas import naive
from ..services import rules
from ..services.planner import day_scores, get_today_plan, plan_json, usage_of
from ..services.ml_model import model

router = APIRouter()


@router.get("/health", tags=["health"])
def health():
    return {"status": "ok", "model_version": model.version}


@router.get("/plan/today", tags=["plan"])
def plan_today(
    date_: date | None = Query(None, alias="date"),
    wake_ts: datetime | None = None,
    d: Device = Depends(current_device),
    db: Session = Depends(get_db),
):
    day = date_ or (naive(wake_ts).date() if wake_ts else date.today())
    plan = get_today_plan(db, d, day)
    body = plan_json(db, d, plan)
    db.commit()
    return body


@router.get("/dashboard", tags=["dashboard"])
def dashboard(days: int = Query(7, ge=1, le=60), d: Device = Depends(current_device), db: Session = Depends(get_db)):
    today = date.today()
    plans = {p.date: p for p in db.scalars(select(DailyPlan).where(
        DailyPlan.device_id == d.id, DailyPlan.date > today - timedelta(days=days)))}
    out = []
    for i in range(days - 1, -1, -1):
        day = today - timedelta(days=i)
        p = plans.get(day)
        if p is None and day != today:
            continue  # no data that day (before install)
        if p is not None and p.closed:
            focus = int(p.focus_score)
        else:
            _, focus = day_scores(db, d.id, day)
        u = usage_of(db, d.id, day)
        tasks = list(db.scalars(select(Task).where(Task.device_id == d.id, Task.date == day)))
        out.append({
            "date": day.isoformat(),
            "focus_score": focus,
            "focus_level": rules.focus_level(focus),
            "fast_content_min": u.fast_content_min if u else 0,
            "gaming_min": u.gaming_min if u else 0,
            "limit_min": p.limit_min if p else None,
            "tasks_done": sum(t.status == "done" for t in tasks),
            "tasks_planned": len(tasks),
        })
    closed = [x["focus_score"] for x in out[:-1]][-3:]
    today_focus = out[-1]["focus_score"] if out else 100
    return {
        "days": out,
        "three_day_avg": round(sum(closed) / len(closed)) if closed else None,
        "points_to_healthy": rules.points_to_healthy(today_focus),
    }


@router.get("/challenges/history", tags=["challenges"])
def challenge_history(days: int = Query(7, ge=1, le=60), d: Device = Depends(current_device), db: Session = Depends(get_db)):
    """The challenge of each of the last days (newest first) and whether it was done."""
    rows = db.scalars(select(DailyChallenge).where(DailyChallenge.device_id == d.id)
                      .order_by(DailyChallenge.date.desc()).limit(days))
    out = []
    for dc in rows:
        ch = db.get(Challenge, dc.challenge_code)
        out.append({"date": dc.date.isoformat(), "code": dc.challenge_code, "title": ch.title if ch else dc.challenge_code,
                    "description": ch.description if ch else "", "duration_min": ch.duration_min if ch else None, "done": dc.done})
    return {"items": out}


@router.get("/suggestions/pending", tags=["suggestions"])
def pending(d: Device = Depends(current_device), db: Session = Depends(get_db)):
    items = db.scalars(select(AppSuggestion).where(
        AppSuggestion.device_id == d.id, AppSuggestion.response.is_(None)
    ).order_by(AppSuggestion.suggested_at))
    return {"items": [
        {"id": s.id, "kind": s.kind, "package": s.package, "minutes_today": s.minutes_today}
        for s in items
    ]}
