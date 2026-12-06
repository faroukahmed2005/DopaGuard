"""The ML team's model (ML/final_model.joblib), used exactly as their notebook does.

`add_features`, `logit` and `predict_blend` below are copied unchanged from
ML/Final_Notebook_ML.ipynb ("Feature Engineering" and "Calibration" cells), so the server
scores a phone session the same way the model was trained and evaluated.
"""
import logging
from pathlib import Path

import joblib
import numpy as np
import pandas as pd

from ..config import MODEL_PATH

log = logging.getLogger("dopaguard.ml")

MODEL_NAMES = ["LogReg", "ExtraTrees", "LightGBM"]

# The 17 inputs of one phone session (notebook cell 18), in the notebook's order.
FEATURES = [
    "duration_sec", "click_per_min", "scroll_per_min",
    "social_media_ratio", "visual_entertainment_ratio", "communication_ratio",
    "gaming_ratio", "internet_ratio",
    "app_switches_session", "time_since_last_session_sec", "glances_since_last_session",
    "hour_of_day", "is_night", "weekday", "sessions_last_1h", "notif_posted", "app_opened_after_notif",
]

# --- copied from the notebook ---------------------------------------------------------------
RATIOS = ["social_media_ratio", "visual_entertainment_ratio", "communication_ratio", "gaming_ratio", "internet_ratio"]


def add_features(d):
    f = d[FEATURES].copy()
    mins = d["duration_sec"] / 60

    f["ts_missing"]       = d["time_since_last_session_sec"].isna().astype(int)

    # log transforms
    f["log_duration"]     = np.log1p(d["duration_sec"])
    f["log_time_since"]   = np.log1p(d["time_since_last_session_sec"])
    f["log_notif"]        = np.log1p(d["notif_posted"])
    f["log_glances"]      = np.log1p(d["glances_since_last_session"])
    f["log_switches"]     = np.log1p(d["app_switches_session"])

    # rates
    f["switches_per_min"]    = d["app_switches_session"] / mins
    f["notif_per_min"]       = d["notif_posted"] / mins
    f["interaction_rate"]    = d["click_per_min"] + d["scroll_per_min"]
    f["scroll_click_ratio"]  = d["scroll_per_min"] / (d["click_per_min"] + 1)
    f["notif_open_rate"]     = d["app_opened_after_notif"] / (d["notif_posted"] + 1)

    # app-category mix
    f["other_ratio"]      = (1 - d[RATIOS].sum(axis=1)).clip(lower=0)
    f["dominant_ratio"]   = d[RATIOS].max(axis=1)
    P_ = pd.concat([d[RATIOS], f["other_ratio"]], axis=1)
    P_ = P_.div(P_.sum(axis=1).replace(0, 1), axis=0)
    f["cat_entropy"]      = -(P_ * np.log(P_ + 1e-12)).sum(axis=1)
    f["addictive_mix"]    = d["social_media_ratio"] + d["visual_entertainment_ratio"] + d["gaming_ratio"]

    # cyclical time
    f["hour_sin"] = np.sin(2 * np.pi * d["hour_of_day"] / 24)
    f["hour_cos"] = np.cos(2 * np.pi * d["hour_of_day"] / 24)
    f["wd_sin"]   = np.sin(2 * np.pi * d["weekday"] / 7)
    f["wd_cos"]   = np.cos(2 * np.pi * d["weekday"] / 7)

    # interactions
    f["long_x_social"] = f["log_duration"] * d["social_media_ratio"]
    f["sw_x_dur"]      = f["log_switches"] * f["log_duration"]
    return f


def logit(p):
    p = np.clip(p, 1e-4, 1 - 1e-4)
    return np.log(p / (1 - p)).reshape(-1, 1)


def predict_blend(bundle, X):
    return np.mean([bundle["platt"][n].predict_proba(logit(bundle["pipes"][n].predict_proba(X)[:, 1]))[:, 1]
                    for n in MODEL_NAMES], axis=0)
# --- end of the copied code ---------------------------------------------------------------------


class Model:
    """Loads the bundle once. If the file is missing the server keeps working on rules."""

    def __init__(self, path: str) -> None:
        self.bundle = None
        self.version: str | None = None
        p = Path(path)
        if not p.exists():
            log.warning("ML model not found at %s — using rules only", p)
            return
        self.bundle = joblib.load(p)
        self.version = p.stem
        log.info("Loaded ML model %s (threshold %.3f)", self.version, self.threshold)

    @property
    def loaded(self) -> bool:
        return self.bundle is not None

    @property
    def threshold(self) -> float:
        return float(self.bundle["threshold"]) if self.bundle else 0.5

    def predict(self, rows: list[dict]) -> list[float]:
        """Rabbit-hole probability (0–1) for each phone session (dicts with the 17 FEATURES)."""
        if not self.loaded or not rows:
            return []
        d = pd.DataFrame([{k: r.get(k) for k in FEATURES} for r in rows], dtype="float64")
        X = add_features(d)[self.bundle["feature_names"]]
        return [float(x) for x in predict_blend(self.bundle, X)]


model = Model(MODEL_PATH)
