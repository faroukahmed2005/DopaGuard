"""Server tables (file 02 §1). Timestamps are stored as the phone's local wall-clock time."""
from datetime import date, datetime, time

from sqlalchemy import JSON, Boolean, Date, DateTime, Float, ForeignKey, Integer, String, Time, UniqueConstraint, Index
from sqlalchemy.orm import Mapped, mapped_column

from .db import Base


class Device(Base):
    __tablename__ = "devices"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    created_at: Mapped[datetime] = mapped_column(DateTime, default=datetime.now)
    consent_at: Mapped[datetime | None] = mapped_column(DateTime)
    app_version: Mapped[str | None] = mapped_column(String(20))
    tracked_packages: Mapped[list] = mapped_column(JSON, default=list)
    auto_added_packages: Mapped[list] = mapped_column(JSON, default=list)
    trusted_packages: Mapped[list] = mapped_column(JSON, default=list)
    focus_mode: Mapped[bool] = mapped_column(Boolean, default=False)
    focus_mode_off_at: Mapped[datetime | None] = mapped_column(DateTime)
    gaming_mode: Mapped[bool] = mapped_column(Boolean, default=False)
    gaming_mode_next: Mapped[bool] = mapped_column(Boolean, default=False)
    wake_mode: Mapped[str] = mapped_column(String(10), default="auto")
    wake_fixed: Mapped[time | None] = mapped_column(Time)
    sleep_fixed: Mapped[time | None] = mapped_column(Time)
    baseline_min: Mapped[int | None] = mapped_column(Integer)
    theme: Mapped[str] = mapped_column(String(10), default="system")


class AppSession(Base):
    __tablename__ = "app_sessions"
    __table_args__ = (Index("ix_sessions_device_start", "device_id", "start_ts"),)

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    device_id: Mapped[str] = mapped_column(ForeignKey("devices.id", ondelete="CASCADE"))
    package: Mapped[str] = mapped_column(String(200))
    is_fast_app: Mapped[bool] = mapped_column(Boolean, default=False)
    is_game: Mapped[bool] = mapped_column(Boolean, default=False)
    start_ts: Mapped[datetime] = mapped_column(DateTime)
    end_ts: Mapped[datetime] = mapped_column(DateTime)
    duration_sec: Mapped[int] = mapped_column(Integer)
    scroll_count: Mapped[int] = mapped_column(Integer, default=0)
    scroll_per_min: Mapped[float] = mapped_column(Float, default=0)
    app_switches_15min: Mapped[int] = mapped_column(Integer, default=0)
    fast_ratio_60min: Mapped[float] = mapped_column(Float, default=0)
    unlocks_60min: Mapped[int] = mapped_column(Integer, default=0)
    minutes_since_wake: Mapped[int | None] = mapped_column(Integer)
    hour_of_day: Mapped[int] = mapped_column(Integer)
    day_of_week: Mapped[int] = mapped_column(Integer)
    is_night: Mapped[bool] = mapped_column(Boolean, default=False)
    opened_from_notification: Mapped[bool] = mapped_column(Boolean, default=False)
    app_version: Mapped[str | None] = mapped_column(String(20))
    day: Mapped[date] = mapped_column(Date, index=True)  # the wake-to-wake day it belongs to
    rule_score: Mapped[float | None] = mapped_column(Float)
    model_score: Mapped[float | None] = mapped_column(Float)
    model_version: Mapped[str | None] = mapped_column(String(40))
    label: Mapped[str | None] = mapped_column(String(20))
    label_source: Mapped[str | None] = mapped_column(String(20))

    @property
    def risk(self) -> float | None:
        return self.model_score if self.model_score is not None else self.rule_score


class PhoneSession(Base):
    """One screen session (unlock → screen off) with the 17 inputs of the ML model."""
    __tablename__ = "phone_sessions"
    __table_args__ = (Index("ix_phone_sessions_device_start", "device_id", "start_ts"),)

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    device_id: Mapped[str] = mapped_column(ForeignKey("devices.id", ondelete="CASCADE"))
    start_ts: Mapped[datetime] = mapped_column(DateTime)
    end_ts: Mapped[datetime] = mapped_column(DateTime)
    day: Mapped[date] = mapped_column(Date, index=True)
    limited_sec: Mapped[int] = mapped_column(Integer, default=0)  # time in limited apps (weights the daily score)
    duration_sec: Mapped[float] = mapped_column(Float)
    click_per_min: Mapped[float] = mapped_column(Float, default=0)
    scroll_per_min: Mapped[float] = mapped_column(Float, default=0)
    social_media_ratio: Mapped[float] = mapped_column(Float, default=0)
    visual_entertainment_ratio: Mapped[float] = mapped_column(Float, default=0)
    communication_ratio: Mapped[float] = mapped_column(Float, default=0)
    gaming_ratio: Mapped[float] = mapped_column(Float, default=0)
    internet_ratio: Mapped[float] = mapped_column(Float, default=0)
    app_switches_session: Mapped[int] = mapped_column(Integer, default=0)
    time_since_last_session_sec: Mapped[float | None] = mapped_column(Float)
    glances_since_last_session: Mapped[int] = mapped_column(Integer, default=0)
    hour_of_day: Mapped[int] = mapped_column(Integer)
    is_night: Mapped[int] = mapped_column(Integer, default=0)
    weekday: Mapped[int] = mapped_column(Integer)
    sessions_last_1h: Mapped[int] = mapped_column(Integer, default=0)
    notif_posted: Mapped[int] = mapped_column(Integer, default=0)
    app_opened_after_notif: Mapped[int] = mapped_column(Integer, default=0)
    p_rabbit_hole: Mapped[float | None] = mapped_column(Float)
    is_rabbit_hole: Mapped[bool | None] = mapped_column(Boolean)
    model_version: Mapped[str | None] = mapped_column(String(40))

    def features(self) -> dict:
        from .services.ml_model import FEATURES
        return {f: getattr(self, f) for f in FEATURES}


class DailyUsage(Base):
    __tablename__ = "daily_usage"
    __table_args__ = (UniqueConstraint("device_id", "date"),)

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    device_id: Mapped[str] = mapped_column(ForeignKey("devices.id", ondelete="CASCADE"))
    date: Mapped[date] = mapped_column(Date)
    wake_ts: Mapped[datetime | None] = mapped_column(DateTime)
    wake_source: Mapped[str | None] = mapped_column(String(10))
    sleep_ts: Mapped[datetime | None] = mapped_column(DateTime)
    total_screen_min: Mapped[int] = mapped_column(Integer, default=0)
    fast_content_min: Mapped[int] = mapped_column(Integer, default=0)
    gaming_min: Mapped[int] = mapped_column(Integer, default=0)
    pickups: Mapped[int] = mapped_column(Integer, default=0)
    night_use_min: Mapped[int] = mapped_column(Integer, default=0)
    bypass_count: Mapped[int] = mapped_column(Integer, default=0)
    limit_reached_at: Mapped[datetime | None] = mapped_column(DateTime)


class DailyPlan(Base):
    __tablename__ = "daily_plans"
    __table_args__ = (UniqueConstraint("device_id", "date"),)

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    device_id: Mapped[str] = mapped_column(ForeignKey("devices.id", ondelete="CASCADE"))
    date: Mapped[date] = mapped_column(Date)
    day_index: Mapped[int] = mapped_column(Integer)  # 1 = first day
    is_baseline: Mapped[bool] = mapped_column(Boolean)
    limit_min: Mapped[int | None] = mapped_column(Integer)
    taper_pct: Mapped[float | None] = mapped_column(Float)
    taper_reason: Mapped[str | None] = mapped_column(String(200))
    rewarded: Mapped[bool] = mapped_column(Boolean, default=False)
    gaming_mode: Mapped[bool] = mapped_column(Boolean, default=False)
    games_cap_min: Mapped[int | None] = mapped_column(Integer)
    others_reserved_min: Mapped[int | None] = mapped_column(Integer)
    locked_packages: Mapped[list] = mapped_column(JSON, default=list)
    focus_mode: Mapped[bool] = mapped_column(Boolean, default=False)
    daily_score: Mapped[float | None] = mapped_column(Float)
    focus_score: Mapped[float | None] = mapped_column(Float)
    focus_level: Mapped[str | None] = mapped_column(String(10))
    closed: Mapped[bool] = mapped_column(Boolean, default=False)
    challenge_code: Mapped[str | None] = mapped_column(ForeignKey("challenges.code"))


class DailySurvey(Base):
    __tablename__ = "daily_surveys"
    __table_args__ = (UniqueConstraint("device_id", "date"),)

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    device_id: Mapped[str] = mapped_column(ForeignKey("devices.id", ondelete="CASCADE"))
    date: Mapped[date] = mapped_column(Date)
    trigger: Mapped[str] = mapped_column(String(20))
    shown_ts: Mapped[datetime | None] = mapped_column(DateTime)
    answered_ts: Mapped[datetime | None] = mapped_column(DateTime)
    app1_pkg: Mapped[str | None] = mapped_column(String(200))
    app1_minutes: Mapped[int | None] = mapped_column(Integer)
    app1_rating: Mapped[str | None] = mapped_column(String(10))
    app2_pkg: Mapped[str | None] = mapped_column(String(200))
    app2_minutes: Mapped[int | None] = mapped_column(Integer)
    app2_rating: Mapped[str | None] = mapped_column(String(10))
    q_app_helpful: Mapped[str | None] = mapped_column(String(10))


class Task(Base):
    __tablename__ = "tasks"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    device_id: Mapped[str] = mapped_column(ForeignKey("devices.id", ondelete="CASCADE"), index=True)
    date: Mapped[date] = mapped_column(Date)
    title: Mapped[str] = mapped_column(String(200))
    duration_min: Mapped[int] = mapped_column(Integer, default=30)
    priority: Mapped[int] = mapped_column(Integer, default=2)  # 1 high · 2 medium · 3 low
    start_time: Mapped[time | None] = mapped_column(Time)
    sort_order: Mapped[int] = mapped_column(Integer, default=0)
    status: Mapped[str] = mapped_column(String(10), default="todo")  # todo / done / skipped
    source: Mapped[str] = mapped_column(String(10), default="manual")  # manual / smart / rule


class Challenge(Base):
    __tablename__ = "challenges"

    code: Mapped[str] = mapped_column(String(30), primary_key=True)
    title: Mapped[str] = mapped_column(String(120))
    description: Mapped[str] = mapped_column(String(300), default="")
    duration_min: Mapped[int | None] = mapped_column(Integer)
    position: Mapped[int] = mapped_column(Integer)


class DailyChallenge(Base):
    __tablename__ = "daily_challenges"
    __table_args__ = (UniqueConstraint("device_id", "date"),)

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    device_id: Mapped[str] = mapped_column(ForeignKey("devices.id", ondelete="CASCADE"))
    date: Mapped[date] = mapped_column(Date)
    challenge_code: Mapped[str] = mapped_column(ForeignKey("challenges.code"))
    done: Mapped[bool] = mapped_column(Boolean, default=False)
    done_at: Mapped[datetime | None] = mapped_column(DateTime)


class LockEvent(Base):
    __tablename__ = "lock_events"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    device_id: Mapped[str] = mapped_column(ForeignKey("devices.id", ondelete="CASCADE"), index=True)
    ts: Mapped[datetime] = mapped_column(DateTime)
    package: Mapped[str] = mapped_column(String(200))
    reason: Mapped[str] = mapped_column(String(30))
    action: Mapped[str] = mapped_column(String(30))


class AppSuggestion(Base):
    __tablename__ = "app_suggestions"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    device_id: Mapped[str] = mapped_column(ForeignKey("devices.id", ondelete="CASCADE"), index=True)
    package: Mapped[str | None] = mapped_column(String(200))
    kind: Mapped[str] = mapped_column(String(20))  # add_app / focus_auto_add / gaming_mode
    minutes_today: Mapped[int | None] = mapped_column(Integer)
    suggested_at: Mapped[datetime] = mapped_column(DateTime, default=datetime.now)
    response: Mapped[str | None] = mapped_column(String(20))  # added / dismissed / trusted / accepted
    snooze_until: Mapped[datetime | None] = mapped_column(DateTime)
