"""Request bodies (file 03). Responses are plain dicts shaped exactly like the contract."""
from datetime import date, datetime, time
from typing import Literal

from pydantic import BaseModel, ConfigDict, Field, field_validator


def naive(dt: datetime | None) -> datetime | None:
    """Keep the phone's wall-clock time, drop the offset (all of one device's data shares it)."""
    return dt.replace(tzinfo=None) if dt and dt.tzinfo else dt


class _In(BaseModel):
    model_config = ConfigDict(extra="ignore")


class RegisterIn(_In):
    device_id: str = Field(min_length=8, max_length=36)
    app_version: str | None = None
    consent_at: datetime | None = None
    tracked_packages: list[str] = []
    wake_mode: Literal["auto", "fixed"] = "auto"
    wake_fixed: time | None = None
    sleep_fixed: time | None = None


class DevicePatch(_In):
    tracked_packages: list[str] | None = None
    auto_added_packages: list[str] | None = None
    trusted_packages: list[str] | None = None
    focus_mode: bool | None = None
    gaming_mode_next: bool | None = None
    wake_mode: Literal["auto", "fixed"] | None = None
    wake_fixed: time | None = None
    sleep_fixed: time | None = None
    theme: Literal["light", "dark", "system"] | None = None


class SessionIn(_In):
    session_id: str
    package: str
    is_fast_app: bool = False
    is_game: bool = False
    start_ts: datetime
    end_ts: datetime
    duration_sec: int = Field(ge=0)
    scroll_count: int = 0
    scroll_per_min: float = 0
    app_switches_15min: int = 0
    fast_ratio_60min: float = Field(0, ge=0, le=1)
    unlocks_60min: int = 0
    minutes_since_wake: int | None = None
    hour_of_day: int = Field(ge=0, le=23)
    day_of_week: int = Field(ge=0, le=6)
    is_night: bool = False
    opened_from_notification: bool = False
    app_version: str | None = None


class PhoneSessionIn(_In):
    """Screen session (unlock → screen off) with the 17 inputs of the ML model."""
    id: str
    start_ts: datetime
    end_ts: datetime
    limited_sec: int = Field(0, ge=0)
    duration_sec: float = Field(ge=0)
    click_per_min: float = Field(0, ge=0)
    scroll_per_min: float = Field(0, ge=0)
    social_media_ratio: float = Field(0, ge=0, le=1)
    visual_entertainment_ratio: float = Field(0, ge=0, le=1)
    communication_ratio: float = Field(0, ge=0, le=1)
    gaming_ratio: float = Field(0, ge=0, le=1)
    internet_ratio: float = Field(0, ge=0, le=1)
    app_switches_session: int = Field(0, ge=0)
    time_since_last_session_sec: float | None = None
    glances_since_last_session: int = Field(0, ge=0)
    hour_of_day: int = Field(ge=0, le=23)
    is_night: int = Field(0, ge=0, le=1)
    weekday: int = Field(ge=0, le=6)
    sessions_last_1h: int = Field(0, ge=0)
    notif_posted: int = Field(0, ge=0)
    app_opened_after_notif: int = Field(0, ge=0)


class DailyUsageIn(_In):
    date: date
    wake_ts: datetime | None = None
    wake_source: Literal["detected", "confirmed", "user", "manual"] | None = None
    sleep_ts: datetime | None = None
    total_screen_min: int = 0
    fast_content_min: int = 0
    gaming_min: int = 0
    pickups: int = 0
    night_use_min: int = 0
    bypass_count: int = 0
    limit_reached_at: datetime | None = None


Rating = Literal["useful", "mixed", "wasted"]


class SurveyIn(_In):
    survey_id: str
    date: date
    trigger: Literal["limit_reached", "evening"]
    shown_ts: datetime | None = None
    answered_ts: datetime | None = None
    app1_pkg: str | None = None
    app1_minutes: int | None = None
    app1_rating: Rating | None = None
    app2_pkg: str | None = None
    app2_minutes: int | None = None
    app2_rating: Rating | None = None
    q_app_helpful: Literal["yes", "a_bit", "no"] | None = None


class LockEventIn(_In):
    id: str
    ts: datetime
    package: str
    reason: str
    action: str

    @field_validator("reason")
    @classmethod
    def _reason(cls, v: str) -> str:
        # The phone sends limit_reached; file 02 calls it daily_limit.
        return "daily_limit" if v == "limit_reached" else v


class SuggestionResponseIn(_In):
    suggestion_id: int
    response: Literal["added", "dismissed", "trusted", "accepted"]


class ChallengeDoneIn(_In):
    date: date
    done_at: datetime | None = None
    done: bool = True


class SyncIn(_In):
    sessions: list[dict] = Field(default=[], max_length=500)
    phone_sessions: list[dict] = Field(default=[], max_length=500)
    daily_usage: list[DailyUsageIn] = Field(default=[], max_length=500)
    surveys: list[SurveyIn] = Field(default=[], max_length=500)
    lock_events: list[LockEventIn] = Field(default=[], max_length=500)
    suggestion_responses: list[SuggestionResponseIn] = Field(default=[], max_length=500)
    challenge_done: list[ChallengeDoneIn] = Field(default=[], max_length=500)


Priority = Literal["high", "medium", "low"]
PRIORITY_TO_INT = {"high": 1, "medium": 2, "low": 3}
INT_TO_PRIORITY = {v: k for k, v in PRIORITY_TO_INT.items()}


class TaskIn(_In):
    id: str
    date: date
    title: str = Field(min_length=1, max_length=200)
    duration_min: int = Field(30, ge=1, le=24 * 60)
    priority: Priority | int = "medium"
    start_time: time | None = None
    sort_order: int = 0
    status: Literal["todo", "pending", "done", "skipped"] = "todo"
    source: Literal["manual", "smart", "rule"] = "manual"


class TaskPatch(_In):
    title: str | None = Field(None, min_length=1, max_length=200)
    duration_min: int | None = Field(None, ge=1, le=24 * 60)
    priority: Priority | int | None = None
    start_time: time | None = None
    sort_order: int | None = None
    status: Literal["todo", "pending", "done", "skipped"] | None = None
    source: Literal["manual", "smart", "rule"] | None = None


class SmartOrderIn(_In):
    date: date
    wake_time: time = time(7, 30)
    sleep_time: time = time(23, 30)
    task_ids: list[str]
