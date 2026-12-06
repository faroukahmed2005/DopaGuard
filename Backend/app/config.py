"""Settings (env) + every rule constant from file 04 §12."""
import os
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent.parent

# Minimal .env loader (KEY=value lines); real environment variables win.
_env = BASE_DIR / ".env"
if _env.exists():
    for _line in _env.read_text(encoding="utf-8").splitlines():
        if "=" in _line and not _line.lstrip().startswith("#"):
            _k, _v = _line.split("=", 1)
            os.environ.setdefault(_k.strip(), _v.strip())

# SQLite file by default; MySQL later: mysql+pymysql://user:pass@host/dopaguard
DATABASE_URL = os.getenv("DATABASE_URL", f"sqlite:///{BASE_DIR / 'dopaguard.db'}")

# The ML team's model (ML/final_model.joblib next to this folder). Missing file = rules only.
MODEL_PATH = os.getenv("MODEL_PATH", str(BASE_DIR.parent / "ML" / "final_model.joblib"))

API_PREFIX = "/api/v1"


class Rules:
    # Sessions
    SCORED_SESSION_MIN_SEC = 60
    S_REF_SCROLL_PER_MIN = float(os.getenv("S_REF", "30"))

    # Levels
    HEALTHY_FOCUS = 61
    MODERATE_FOCUS = 31

    # Baseline + tapering
    BASELINE_DAYS = 3
    LIMIT_FLOOR_MIN = 30
    TAPER_MIN_CUT = 0.05
    TAPER_MAX_EXTRA = 0.10  # 5% at 60 → 15% at 0
    TAPER_STRUGGLE_BYPASS = 2
    TAPER_STRUGGLE_BEFORE_HOUR = 18
    TAPER_SOFTEN = 0.5
    TAPER_IMPROVE_POINTS = 10
    REWARD_FOCUS = 80
    REWARD_DAYS = 3
    REWARD_PCT = 0.05

    # Locks
    MORNING_TASKS_REQUIRED = 3
    MORNING_LOCK_MAX_HOURS = 3
    BYPASS_MAX_PER_DAY = 3
    BYPASS_MAX_FOCUS = 1

    # Daily score
    VOLUME_CAP_MIN = 180

    # Suggestions
    SUGGEST_MIN_DAILY_MIN = 60
    SUGGEST_DAYS = 2
    SUGGEST_RISK = 50
    SUGGEST_SNOOZE_DAYS = 3

    # Focus Mode
    FOCUS_MIN_DAILY_MIN = 45
    FOCUS_RISK = 60
    FOCUS_WINDOW_DAYS = 3
    FOCUS_OFF_DELAY_H = 24

    # Gaming
    GAMING_CAP_SHARE = 0.75
    GAMER_SUGGEST_SHARE = 0.40
    GAMER_SUGGEST_MIN = 60
    GAMER_SUGGEST_SNOOZE_DAYS = 7

    # Smart order
    SMART_START_AFTER_WAKE_MIN = 30
    SMART_GAP_MIN = 10
    SMART_LUNCH = ("13:00", "14:00")
    SMART_STOP_BEFORE_SLEEP_MIN = 60


# Known fast-content apps (file 01 §1).
KNOWN_FAST_APPS = {
    "com.zhiliaoapp.musically",
    "com.ss.android.ugc.trill",
    "com.instagram.android",
    "com.google.android.youtube",
    "com.facebook.katana",
    "com.snapchat.android",
}

# Never auto-added or suggested (file 04 §11).
NEVER_LOCK_PREFIXES = (
    "com.android.",
    "com.google.android.dialer",
    "com.google.android.apps.messaging",
    "com.example.dopaguard",
    "com.huawei.",
    "com.samsung.",
    "com.miui.",
    "android",
)
