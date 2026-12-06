from fastapi import Depends, Header
from sqlalchemy.orm import Session

from .db import get_db
from .errors import ApiError
from .models import Device


def current_device(x_device_id: str | None = Header(default=None), db: Session = Depends(get_db)) -> Device:
    """`X-Device-Id` on every request except /health and /devices/register."""
    if not x_device_id:
        raise ApiError(401, "unknown_device", "Missing X-Device-Id header")
    device = db.get(Device, x_device_id)
    if device is None:
        raise ApiError(401, "unknown_device", "This device is not registered")
    return device
