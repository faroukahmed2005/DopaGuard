"""ML data export (file 02 §2): sessions, daily_usage, daily_plans, daily_surveys as CSV with file 01 columns.

Usage:  .venv\\Scripts\\python scripts\\export.py --from 2026-11-01 --out exports
"""
import argparse
import csv
import sys
from datetime import date
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

from sqlalchemy import select  # noqa: E402

from app.db import Base, SessionLocal, engine  # noqa: E402
from app.models import AppSession, DailyPlan, DailySurvey, DailyUsage, PhoneSession  # noqa: E402

SESSION_COLS = [
    "session_id", "device_id", "package", "is_fast_app", "is_game", "start_ts", "end_ts", "duration_sec",
    "scroll_count", "scroll_per_min", "app_switches_15min", "fast_ratio_60min", "unlocks_60min",
    "minutes_since_wake", "hour_of_day", "day_of_week", "is_night", "opened_from_notification",
    "rule_score", "model_score", "label", "label_source", "app_version",
]


def _v(x):
    if isinstance(x, bool):
        return int(x)
    if x is None:
        return ""
    return x.isoformat() if hasattr(x, "isoformat") else x


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--from", dest="since", type=date.fromisoformat, default=date(2000, 1, 1))
    ap.add_argument("--out", default="exports")
    a = ap.parse_args()
    out = Path(a.out)
    out.mkdir(parents=True, exist_ok=True)
    Base.metadata.create_all(engine)
    with SessionLocal() as db:
        rows = db.scalars(select(AppSession).where(AppSession.day >= a.since).order_by(AppSession.start_ts))
        with open(out / "sessions.csv", "w", newline="", encoding="utf-8") as f:
            w = csv.writer(f)
            w.writerow(SESSION_COLS)
            for s in rows:
                w.writerow([_v(s.id if c == "session_id" else getattr(s, c)) for c in SESSION_COLS])
        cols = [c.name for c in PhoneSession.__table__.columns]
        with open(out / "phone_sessions.csv", "w", newline="", encoding="utf-8") as f:
            w = csv.writer(f)
            w.writerow(cols)
            for r in db.scalars(select(PhoneSession).where(PhoneSession.day >= a.since).order_by(PhoneSession.start_ts)):
                w.writerow([_v(getattr(r, c)) for c in cols])
        for model, name in ((DailyUsage, "daily_usage"), (DailyPlan, "daily_plans"), (DailySurvey, "daily_surveys")):
            cols = [c.name for c in model.__table__.columns]
            with open(out / f"{name}.csv", "w", newline="", encoding="utf-8") as f:
                w = csv.writer(f)
                w.writerow(cols)
                for r in db.scalars(select(model).where(model.date >= a.since)):
                    w.writerow([_v(getattr(r, c)) for c in cols])
    print(f"Wrote CSVs to {out.resolve()}")


if __name__ == "__main__":
    main()
