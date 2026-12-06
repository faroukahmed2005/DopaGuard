"""Endpoints 8–9: tasks + Smart order (the team's algorithm, no external AI)."""
from datetime import date

from fastapi import APIRouter, Depends, Query, Response
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..db import get_db
from ..deps import current_device
from ..errors import ApiError
from ..models import Device, Task
from ..schemas import INT_TO_PRIORITY, PRIORITY_TO_INT, SmartOrderIn, TaskIn, TaskPatch
from ..services.rules import smart_order

router = APIRouter(tags=["tasks"])


def _prio(v) -> int:
    return v if isinstance(v, int) and v in (1, 2, 3) else PRIORITY_TO_INT.get(v, 2)


def _status(v: str) -> str:
    return "todo" if v == "pending" else v


def task_json(t: Task) -> dict:
    return {
        "id": t.id,
        "date": t.date.isoformat(),
        "title": t.title,
        "duration_min": t.duration_min,
        "priority": INT_TO_PRIORITY.get(t.priority, "medium"),
        "start_time": t.start_time.strftime("%H:%M") if t.start_time else None,
        "sort_order": t.sort_order,
        "status": t.status,
        "source": t.source,
    }


def _own(db: Session, d: Device, task_id: str) -> Task:
    t = db.get(Task, task_id)
    if t is None or t.device_id != d.id:
        raise ApiError(404, "not_found", "Task not found")
    return t


@router.get("/tasks")
def list_tasks(date_: date | None = Query(None, alias="date"), d: Device = Depends(current_device), db: Session = Depends(get_db)):
    day = date_ or date.today()
    rows = db.scalars(select(Task).where(Task.device_id == d.id, Task.date == day).order_by(Task.sort_order))
    return {"items": [task_json(t) for t in rows]}


@router.post("/tasks", status_code=201)
def create_task(body: TaskIn, response: Response, d: Device = Depends(current_device), db: Session = Depends(get_db)):
    t = db.get(Task, body.id)
    if t is not None and t.device_id != d.id:
        raise ApiError(422, "validation_error", "Task id already used", {"id": ["Generate a new UUID"]})
    if t is not None:
        response.status_code = 200  # re-sent from the offline queue
    t = t or Task(id=body.id, device_id=d.id)
    t.date, t.title, t.duration_min = body.date, body.title, body.duration_min
    t.priority, t.start_time, t.sort_order = _prio(body.priority), body.start_time, body.sort_order
    t.status, t.source = _status(body.status), body.source
    db.add(t)
    db.commit()
    return task_json(t)


@router.patch("/tasks/{task_id}")
def update_task(task_id: str, body: TaskPatch, d: Device = Depends(current_device), db: Session = Depends(get_db)):
    t = _own(db, d, task_id)
    for k, v in body.model_dump(exclude_unset=True).items():
        if k == "priority":
            v = _prio(v)
        elif k == "status":
            v = _status(v)
        setattr(t, k, v)
    db.commit()
    return task_json(t)


@router.delete("/tasks/{task_id}", status_code=204)
def delete_task(task_id: str, d: Device = Depends(current_device), db: Session = Depends(get_db)):
    db.delete(_own(db, d, task_id))
    db.commit()
    return Response(status_code=204)


@router.post("/tasks/smart-order")
def smart(body: SmartOrderIn, d: Device = Depends(current_device), db: Session = Depends(get_db)):
    tasks = [_own(db, d, tid) for tid in body.task_ids]
    schedule, unscheduled = smart_order([(t.id, t.priority, t.duration_min) for t in tasks], body.wake_time, body.sleep_time)
    return {"source": "smart", "schedule": schedule, "unscheduled": unscheduled}
