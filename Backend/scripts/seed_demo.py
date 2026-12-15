"""Demo week: turn one person's answers about a normal phone week into 7 days of usage and send it
to the server day by day, exactly like the phone would (POST /sync + GET /plan/today).

The server does everything else: the ML model scores every screen session, then the Focus Score,
the 3 baseline days, the limit and the tapering are calculated as usual. Nothing here sets a score.

Usage:
    python scripts/seed_demo.py --api https://<server>/api/v1 --device <uuid> --answers answers.json
    (re-running wipes that device first, so it always gives the same clean week)
"""
import argparse
import json
import random
import ssl
import urllib.error
import urllib.request
import uuid
from datetime import date, datetime, timedelta, timezone

TZ = timezone(timedelta(hours=2))  # Cairo

try:  # Windows' own certificate store can be out of date; certifi's is not.
    import certifi
    SSL_CTX = ssl.create_default_context(cafile=certifi.where())
except ImportError:
    SSL_CTX = ssl.create_default_context()

# Same app categories as PhoneSessions.kt.
SOCIAL = {"com.zhiliaoapp.musically", "com.ss.android.ugc.trill", "com.instagram.android", "com.facebook.katana",
          "com.snapchat.android", "com.twitter.android", "com.reddit.frontpage"}
VIDEO = {"com.google.android.youtube", "com.netflix.mediaclient"}
COMMUNICATION = {"com.whatsapp", "org.telegram.messenger", "com.facebook.orca"}
INTERNET = {"com.android.chrome"}
GAMES = {"com.tencent.ig", "com.dts.freefireth", "com.supercell.clashofclans"}

WINDOWS = {"Morning": (None, 12 * 60), "Afternoon": (12 * 60, 17 * 60), "Evening": (17 * 60, 22 * 60 + 30), "Night (after 12)": (24 * 60, None)}
SCROLL = {"Light": (8, 6.0), "Medium": (20, 4.0), "Heavy": (40, 2.0)}        # scroll/min, clicks/min
SESSION_MIN = {"Useful": (2, 8), "Mixed": (4, 15), "Wasted": (8, 30)}          # typical length of one sitting


CAT_OF: dict[str, str] = {}  # the category the person picked for each app


def category(pkg: str) -> str:
    if pkg in CAT_OF: return CAT_OF[pkg]
    if pkg in SOCIAL: return "social"
    if pkg in VIDEO: return "video"
    if pkg in COMMUNICATION: return "communication"
    if pkg in INTERNET: return "internet"
    if pkg in GAMES: return "gaming"
    return "other"


def hm(s: str) -> int:
    h, m = s.split(":")
    return int(h) * 60 + int(m)


class Api:
    def __init__(self, base: str, device: str):
        self.base, self.device = base.rstrip("/"), device

    def call(self, method: str, path: str, body=None, ok404=False):
        req = urllib.request.Request(self.base + path, method=method,
                                     data=json.dumps(body).encode() if body is not None else None,
                                     headers={"Content-Type": "application/json", "X-Device-Id": self.device})
        try:
            with urllib.request.urlopen(req, timeout=60, context=SSL_CTX) as r:
                text = r.read()
                return json.loads(text) if text else {}
        except urllib.error.HTTPError as e:
            if ok404 and e.code in (401, 404):
                return None
            raise SystemExit(f"{method} {path} → HTTP {e.code}: {e.read()[:300]!r}")


def build_day(a: dict, day: date, rnd: random.Random, limited: set[str]):
    weekend = day.weekday() in {int(x) for x in a["weekend"].split(",")}
    wake = hm(a["wakeWe" if weekend else "wakeWd"])
    sleep = hm(a["sleepWe" if weekend else "sleepWd"])
    if sleep <= wake:
        sleep += 24 * 60                                  # after midnight
    scale = float(a["screenWe"]) / max(float(a["screenWd"]), 0.5) if weekend else 1.0
    day0 = datetime(day.year, day.month, day.day, tzinfo=TZ)

    # 1. App sittings placed in the times the person said, without overlaps.
    busy: list[tuple[int, int]] = []
    sittings = []
    first_done = False
    for app in a["apps"]:
        total = max(5, app["minutes"] * scale * rnd.uniform(0.75, 1.25))
        lo_len, hi_len = SESSION_MIN.get(app["feel"], (4, 15))
        wins = [WINDOWS[w] for w in app["when"] if w in WINDOWS] or [WINDOWS["Evening"]]
        while total > 1:
            length = min(total, rnd.uniform(lo_len, hi_len))
            w0, w1 = wins[rnd.randrange(len(wins))]
            start_lo = wake + (int(a["firstMin"]) if not first_done else 0) if w0 is None else max(w0, wake)
            end_hi = sleep if w1 is None else min(w1, sleep)
            if end_hi - start_lo < length + 1:
                start_lo, end_hi = wake + 30, sleep - 10
            for _ in range(40):
                s = rnd.uniform(start_lo, end_hi - length)
                if all(s + length + 1 < b0 or s > b1 + 1 for b0, b1 in busy):
                    busy.append((s, s + length))
                    sittings.append((s, s + length, app))
                    first_done = True
                    break
            total -= length
    sittings.sort(key=lambda x: x[0])

    # 2. Group sittings less than 2 min apart into screen sessions (unlock → screen off).
    screens: list[list] = []
    for s in sittings:
        if screens and s[0] - screens[-1][-1][1] < 2:
            screens[-1].append(s)
        else:
            screens.append([s])

    notif_p = float(a["notif"])
    phone, apps_out = [], []
    prev_end = None
    starts = [g[0][0] for g in screens]
    for gi, g in enumerate(screens):
        s0, s1 = g[0][0], g[-1][1]
        dur = (s1 - s0) * 60
        mins = dur / 60
        cat_sec: dict[str, float] = {}
        scroll = clicks = 0.0
        limited_sec = 0.0
        notif_posted = opened_after = 0
        for (a0, a1, app) in g:
            sec = (a1 - a0) * 60
            cat_sec[category(app["package"])] = cat_sec.get(category(app["package"]), 0) + sec
            sp, cp = SCROLL.get(app["scroll"], (20, 4.0))
            scroll += sp * rnd.uniform(0.7, 1.3) * (a1 - a0)
            clicks += cp * rnd.uniform(0.6, 1.4) * (a1 - a0)
            if app["package"] in limited:
                limited_sec += sec
            n = rnd.choice([0, 0, 1, 1, 2, 3]) + (2 if category(app["package"]) == "communication" else 0)
            notif_posted += n
            from_notif = n > 0 and rnd.random() < notif_p
            opened_after += int(from_notif)
            ts = day0 + timedelta(minutes=a0)
            apps_out.append({
                "session_id": str(uuid.uuid5(uuid.NAMESPACE_URL, f"{ts.isoformat()}|{app['package']}")),
                "package": app["package"], "is_fast_app": app["package"] in limited, "is_game": category(app["package"]) == "gaming",
                "start_ts": ts.isoformat(), "end_ts": (day0 + timedelta(minutes=a1)).isoformat(),
                "duration_sec": int(sec), "scroll_count": int(sp * (a1 - a0)), "scroll_per_min": round(sp, 1),
                "app_switches_15min": rnd.randint(1, 4) + len(g) - 1,
                "fast_ratio_60min": round(min(1.0, limited_sec / max(dur, 1) * rnd.uniform(0.8, 1.1)), 2),
                "unlocks_60min": max(1, round(float(a["unlocks"]) / 16 * rnd.uniform(0.5, 1.5))),
                "minutes_since_wake": max(0, int(a0 - wake)), "hour_of_day": ts.hour, "day_of_week": ts.weekday(),
                "is_night": ts.hour < 5, "opened_from_notification": from_notif, "app_version": "1.0.0",
            })
        ts = day0 + timedelta(minutes=s0)
        hour = ts.hour
        phone.append({
            "id": str(uuid.uuid5(uuid.NAMESPACE_URL, f"screen|{ts.isoformat()}")),
            "start_ts": ts.isoformat(), "end_ts": (day0 + timedelta(minutes=s1)).isoformat(),
            "limited_sec": int(limited_sec), "duration_sec": round(dur, 1),
            "click_per_min": round(clicks / max(mins, 1 / 60), 2), "scroll_per_min": round(scroll / max(mins, 1 / 60), 2),
            "social_media_ratio": round(min(1, cat_sec.get("social", 0) / dur), 2),
            "visual_entertainment_ratio": round(min(1, cat_sec.get("video", 0) / dur), 2),
            "communication_ratio": round(min(1, cat_sec.get("communication", 0) / dur), 2),
            "gaming_ratio": round(min(1, cat_sec.get("gaming", 0) / dur), 2),
            "internet_ratio": round(min(1, cat_sec.get("internet", 0) / dur), 2),
            "app_switches_session": len(g),
            "time_since_last_session_sec": None if prev_end is None else round((s0 - prev_end) * 60, 1),
            "glances_since_last_session": rnd.randint(0, 3), "hour_of_day": hour,
            "is_night": int(hour >= 22 or hour <= 5), "weekday": ts.weekday(),
            "sessions_last_1h": sum(1 for x in starts[:gi] if s0 - 60 <= x < s0),
            "notif_posted": notif_posted, "app_opened_after_notif": opened_after,
        })
        prev_end = s1

    total_min = sum(a1 - a0 for a0, a1, _ in sittings)
    fast_min = sum(a1 - a0 for a0, a1, app in sittings if app["package"] in limited)
    usage = {
        "date": day.isoformat(), "wake_ts": (day0 + timedelta(minutes=wake)).isoformat(), "wake_source": "detected",
        "total_screen_min": int(total_min), "fast_content_min": int(fast_min),
        "gaming_min": int(sum(a1 - a0 for a0, a1, app in sittings if category(app["package"]) == "gaming" and app["package"] in limited)),
        "pickups": int(float(a["unlocks"]) * scale * rnd.uniform(0.85, 1.15)),
        "night_use_min": int(sum(max(0, min(a1, 24 * 60 + 300) - max(a0, 24 * 60)) for a0, a1, _ in sittings)),
        "bypass_count": rnd.choice([0, 0, 1]),
    }
    # The evening survey: the 2 limited apps used most, rated as the person feels about them.
    per_app: dict[str, float] = {}
    for a0, a1, app in sittings:
        if app["package"] in limited:
            per_app[app["package"]] = per_app.get(app["package"], 0) + a1 - a0
    top = sorted(per_app.items(), key=lambda x: -x[1])[:2]
    feel = {x["package"]: x["feel"].lower() for x in a["apps"]}
    survey = None
    if top:
        survey = {"survey_id": str(uuid.uuid5(uuid.NAMESPACE_URL, f"survey|{day}")), "date": day.isoformat(), "trigger": "evening",
                  "app1_pkg": top[0][0], "app1_minutes": int(top[0][1]), "app1_rating": feel[top[0][0]]}
        if len(top) > 1:
            survey |= {"app2_pkg": top[1][0], "app2_minutes": int(top[1][1]), "app2_rating": feel[top[1][0]]}
    return phone, apps_out, usage, survey


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--api", required=True)
    ap.add_argument("--device", required=True)
    ap.add_argument("--answers", required=True)
    ap.add_argument("--days", type=int, default=7)
    ap.add_argument("--seed", type=int, default=7)
    args = ap.parse_args()
    a = json.load(open(args.answers, encoding="utf-8"))
    rnd = random.Random(args.seed)
    api = Api(args.api, args.device)
    for x in a["apps"]:
        if x.get("category"):
            CAT_OF[x["package"]] = x["category"]

    # Limited apps = everything the person doesn't call useful, except chats.
    limited = {x["package"] for x in a["apps"] if x["feel"] != "Useful" and category(x["package"]) != "communication"}

    if api.call("GET", "/devices/me", ok404=True) is not None:
        api.call("DELETE", "/devices/me")
    api.call("POST", "/devices/register", {
        "device_id": args.device, "app_version": "1.0.0", "consent_at": datetime.now(TZ).isoformat(),
        "tracked_packages": sorted(limited), "wake_mode": "auto",
        "sleep_fixed": a["sleepWd"] if hm(a["sleepWd"]) > 12 * 60 else None,
    })

    today = datetime.now(TZ).date()
    task_pool = a.get("tasks") or [a.get(k) for k in ("t1", "t2", "t3") if a.get(k)]
    for i in range(args.days, 0, -1):
        day = today - timedelta(days=i)
        plan = api.call("GET", f"/plan/today?date={day.isoformat()}")
        phone, apps, usage, survey = build_day(a, day, rnd, limited)
        body = {"phone_sessions": phone, "sessions": apps, "daily_usage": [usage]}
        if survey:
            body["surveys"] = [survey]
        if rnd.random() < 0.6:
            body["challenge_done"] = [{"date": day.isoformat(), "done_at": f"{day}T19:00:00+02:00"}]
        res = api.call("POST", "/sync", body)
        for j, t in enumerate(rnd.sample(task_pool, min(3, len(task_pool)))):  # 3 different tasks a day
            api.call("POST", "/tasks", {"id": str(uuid.uuid5(uuid.NAMESPACE_URL, f"task|{day}|{j}")), "date": day.isoformat(),
                                        "title": t, "duration_min": 60, "priority": ["high", "medium", "low"][j % 3],
                                        "status": "done" if rnd.random() < 0.65 else "todo"})
        mode = "baseline" if plan["is_baseline"] else f"limit {plan['limit_min']} min"
        print(f"{day} (day {args.days - i + 1}, {mode}): {len(phone)} screen sessions, "
              f"{usage['fast_content_min']} min in limited apps, {res['accepted']['phone_sessions']} scored by the model")

    plan = api.call("GET", f"/plan/today?date={today.isoformat()}")
    dash = api.call("GET", "/dashboard?days=8")
    print("\nToday:", plan["date"], "| baseline:", plan["is_baseline"], "| limit:", plan["limit_min"], "min |",
          plan["taper_reason"], "| morning lock:", plan["morning_lock"]["enabled"])
    print("Locked apps:", ", ".join(plan["locked_packages"]))
    print("Focus Score by day:", [(d["date"][5:], d["focus_score"]) for d in dash["days"]])


if __name__ == "__main__":
    main()
