"""Endpoints 2–4: register, device settings, delete everything."""
from datetime import datetime, timedelta

from fastapi import APIRouter, Depends, Response
from sqlalchemy import delete
from sqlalchemy.orm import Session

from ..config import Rules as R
from ..db import get_db
from ..deps import current_device
from ..errors import ApiError
from ..models import (AppSession, AppSuggestion, DailyChallenge, DailyPlan, DailySurvey, DailyUsage, Device,
                      LockEvent, Task)
from ..schemas import DevicePatch, RegisterIn, naive

router = APIRouter(tags=["devices"])


def device_json(d: Device) -> dict:
    return {
        "device_id": d.id,
        "tracked_packages": d.tracked_packages or [],
        "auto_added_packages": d.auto_added_packages or [],
        "trusted_packages": d.trusted_packages or [],
        "focus_mode": d.focus_mode,
        "focus_mode_off_at": d.focus_mode_off_at.isoformat() if d.focus_mode_off_at else None,
        "gaming_mode": d.gaming_mode,
        "gaming_mode_next": d.gaming_mode_next,
        "wake_mode": d.wake_mode,
        "wake_fixed": d.wake_fixed.strftime("%H:%M") if d.wake_fixed else None,
        "sleep_fixed": d.sleep_fixed.strftime("%H:%M") if d.sleep_fixed else None,
        "baseline_min": d.baseline_min,
        "theme": d.theme,
    }


@router.post("/devices/register")
def register(body: RegisterIn, response: Response, db: Session = Depends(get_db)):
    d = db.get(Device, body.device_id)
    if d:
        response.status_code = 200
        return device_json(d)
    d = Device(
        id=body.device_id,
        app_version=body.app_version,
        consent_at=naive(body.consent_at),
        tracked_packages=list(dict.fromkeys(body.tracked_packages)),
        auto_added_packages=[],
        trusted_packages=[],
        wake_mode=body.wake_mode,
        wake_fixed=body.wake_fixed,
        sleep_fixed=body.sleep_fixed,
    )
    db.add(d)
    db.commit()
    response.status_code = 201
    return device_json(d)


@router.get("/devices/me")
def get_me(d: Device = Depends(current_device)):
    return device_json(d)


@router.patch("/devices/me")
def patch_me(body: DevicePatch, d: Device = Depends(current_device), db: Session = Depends(get_db)):
    changes = body.model_dump(exclude_unset=True)
    trusted = list(dict.fromkeys(changes.get("trusted_packages", d.trusted_packages) or []))
    auto = list(changes.get("auto_added_packages", d.auto_added_packages) or [])
    newly_trusted = set(trusted) - set(d.trusted_packages or [])

    # Removing an auto-added app is only allowed through "It's useful" while Focus Mode is on.
    removed_auto = set(d.auto_added_packages or []) - set(auto)
    if d.focus_mode and (removed_auto - newly_trusted):
        raise ApiError(422, "validation_error", "Apps added by Focus Mode can't be removed while it is on",
                       {"auto_added_packages": ["Mark the app as trusted instead"]})

    if "focus_mode" in changes:
        if changes["focus_mode"] and not d.focus_mode:
            from ..models import DailyPlan as _P  # Focus Mode needs the 3 baseline days.
            days = db.query(_P).filter(_P.device_id == d.id).count()
            if days <= R.BASELINE_DAYS:
                raise ApiError(422, "validation_error", "Focus Mode can be turned on from day 4",
                               {"focus_mode": ["Needs 3 days of data first"]})
            d.focus_mode, d.focus_mode_off_at = True, None
        elif changes["focus_mode"] and d.focus_mode:
            d.focus_mode_off_at = None  # cancels a pending turn-off
        elif not changes["focus_mode"] and d.focus_mode and d.focus_mode_off_at is None:
            d.focus_mode_off_at = datetime.now() + timedelta(hours=R.FOCUS_OFF_DELAY_H)

    if "tracked_packages" in changes:
        d.tracked_packages = list(dict.fromkeys(changes["tracked_packages"]))
    if "gaming_mode_next" in changes:
        d.gaming_mode_next = changes["gaming_mode_next"]
    for key in ("wake_mode", "wake_fixed", "sleep_fixed", "theme"):
        if key in changes:
            setattr(d, key, changes[key])

    # A trusted app leaves every locked list right away and is never suggested again.
    d.trusted_packages = trusted
    d.tracked_packages = [p for p in (d.tracked_packages or []) if p not in newly_trusted]
    d.auto_added_packages = [p for p in auto if p not in trusted]
    db.commit()
    return device_json(d)


@router.delete("/devices/me", status_code=204)
def delete_me(d: Device = Depends(current_device), db: Session = Depends(get_db)):
    for model in (AppSession, DailyUsage, DailyPlan, DailySurvey, Task, DailyChallenge, LockEvent, AppSuggestion):
        db.execute(delete(model).where(model.device_id == d.id))
    db.delete(d)
    db.commit()
    return Response(status_code=204)
