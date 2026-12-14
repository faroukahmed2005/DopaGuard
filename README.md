<p align="center">
  <img src="UI/System%20Design/DopaGuard-Design-System/assets/Logos/dopaguard-app-icon.svg" width="120" alt="DopaGuard logo">
</p>

<h1 align="center">DopaGuard</h1>

<p align="center"><b>Less scrolling, more you.</b></p>

<p align="center">An Android app that helps you take back the time you lose to endless feeds.</p>

---

## The idea

Social media, short videos and games are built to keep you scrolling. Every swipe gives a small hit of **dopamine**, so you keep going and an hour disappears. These are called "rabbit holes". Most screen-time apps only show you a number at the end of the day, or put a hard block on an app that you switch off after two days.

DopaGuard works differently:

1. **It learns your habits first.** For the first 3 days it only watches. No locks, no limits.
2. **It recognises rabbit holes.** A machine-learning model reads each phone session (how long it lasted, how fast you scrolled, how often you switched apps, the time of day, notifications…) and estimates how likely it was mindless scrolling.
3. **It guides you, a little every day.** Instead of cutting you off, it lowers your daily limit step by step. It goes easier when you struggle and rewards you when you do well.

### The name

**Dopa** + **Guard**: it guards your **dopamine**, and so your attention and your time, against apps designed to capture it.

### The logo

The mark is a **"D" shaped like a ring**: a protective circle around your attention. It uses the two brand colours, **Tan `#D5B893`** on **Space Cadet `#25344F`**, which are also the app's colours in light and dark mode. All logo files (app icon, Android adaptive icon, splash, monochrome) are in [`UI/System Design/DopaGuard-Design-System/assets/Logos/`](UI/System%20Design/DopaGuard-Design-System/assets/Logos/).

---

## How it works for you (as a user)

<p align="center">
  <img src="UI/Screens/02%20Welcome%201%20%C2%B7%20Light.png" width="180" alt="Welcome">
  <img src="UI/Screens/06%20Dashboard%20normal%20%C2%B7%20Light.png" width="180" alt="Dashboard">
  <img src="UI/Screens/08%20Lock%20morning%20%C2%B7%20Light.png" width="180" alt="Morning Lock">
  <img src="UI/Screens/09%20Challenges%20not%20done%20%C2%B7%20Light.png" width="180" alt="Challenges">
</p>

**Day 1: setup (2 minutes).** Install the app, read what is collected and agree, then grant the permissions. Pick the apps that take your time (TikTok, Instagram, YouTube, games…) and set your usual wake and sleep times. DopaGuard only counts *how* you use apps: which app, for how long, how much you scroll. It never sees what is on your screen, your messages or your accounts.

**Days 1–3: learning.** Use your phone as usual. The dashboard shows "Learning your habits — day X of 3" while DopaGuard builds your baseline.

**From day 4: your daily plan.** Every morning you get a plan for the day:

| Feature | What you see |
|---|---|
| **Focus Score** (0–100) | One number for how healthy yesterday was: Healthy, Moderate or At risk. It comes from the ML model's rabbit-hole estimate for your sessions. |
| **Morning Lock** | When you wake up, your limited apps stay locked until you plan your day: add **3 tasks** and they unlock. If you don't, they unlock by themselves after at most 3 hours. |
| **Daily limit that tapers** | Your limited apps share a daily time limit. It goes down by **5–15 %** a day depending on how you did, never below 30 minutes. If you are struggling it goes down more slowly. After 3 good days in a row (Focus Score ≥ 80) you get 5 % back as a reward. You get a warning at 80 % of the limit. |
| **Lock screen + "I need it now"** | When the limit is reached the app locks. If you really need it, you can unlock it for 10 minutes after a 30-second pause to rethink, up to 3 times a day. |
| **Tasks + Smart order** | A simple to-do list. *Smart order* lays your tasks out across the day between your wake and sleep times. |
| **Daily challenges** | One small challenge a day (for example a 20-minute walk without your phone, or a meal with the phone in another room) to build better habits. |
| **Focus Mode** | For hard days: stricter rules, only 1 emergency unlock, and apps that are eating your time get added to the limited list automatically. |
| **Gaming Mode** | For gamers: games can use up to ¾ of your daily time and ¼ is always kept for your other apps. DopaGuard suggests it when games take most of your time. |
| **Evening survey** | A few short questions each evening ("Is DopaGuard helping?"). Your answers help improve the model. |
| **Privacy controls** | In Settings: pause tracking, choose trusted apps that are never locked, export your data, or delete everything. |

> The Focus Score is an estimate of usage patterns, not a medical or psychological diagnosis. DopaGuard is a university course project.

---

## What's in this repository

This repository holds the whole project:

| Folder | What it is | Tech |
|---|---|---|
| [`Backend/`](Backend/) | REST API that stores the data, scores sessions and builds each day's plan | Python 3.12, FastAPI, SQLAlchemy, SQLite |
| [`Flutter/`](Flutter/) | The Android app (UI in Flutter, tracking and locks in native Kotlin) | Flutter / Dart 3.13+, Kotlin |
| [`ML/`](ML/) | Dataset, training notebooks and the trained model the backend loads | Jupyter, scikit-learn, LightGBM, TensorFlow |
| [`UI/`](UI/) | Screen designs (light and dark) and the design system | PNG, HTML previews, `tokens.json` |

---

## How the parts connect

```
 ┌───────────────────────┐        HTTPS  /api/v1        ┌──────────────────────────┐
 │  Flutter app (phone)  │  ───────────────────────────▶ │  Backend (FastAPI :8000) │
 │  Kotlin: tracking,    │   X-Device-Id header          │  SQLite  dopaguard.db    │
 │  locks, sync /30 min  │ ◀───────────────────────────  │  rules + planner         │
 └───────────────────────┘    plan, dashboard, tasks     └────────────┬─────────────┘
                                                                      │ joblib.load
                                                         ┌────────────▼─────────────┐
                                                         │  ML/final_model.joblib   │
                                                         └──────────────────────────┘
```

- The **phone** collects usage (per-app sessions, screen sessions, locks, survey answers) and sends it to `POST /api/v1/sync`.
- The **backend** scores every screen session with `ML/final_model.joblib` (rabbit-hole probability), computes the Focus Score and returns the plan for the day (`GET /api/v1/plan/today`). The server decides, the phone enforces.
- If the model file is missing, the backend still runs on rules only.
- `UI/` is design material only. Nothing runs from it; the Flutter app already implements those screens.

| Setting | Where | Default |
|---|---|---|
| Backend port | `uvicorn ... --port` | `8000` |
| API base path | `Backend/app/config.py` (`API_PREFIX`) | `/api/v1` |
| Database | `DATABASE_URL` in `Backend/.env` | `sqlite:///dopaguard.db` (file inside `Backend/`) |
| Model file | `MODEL_PATH` in `Backend/.env` | `../ML/final_model.joblib` |
| Scroll reference | `S_REF` in `Backend/.env` | `30` |
| Server URL used by the app | `--dart-define=API_URL=...` at build time, or in the app: Settings → Server URL | empty |

---

## Prerequisites

- **Git**
- **Python 3.12** (3.11+ works; pandas 3 needs at least 3.11)
- **Flutter SDK** with Dart 3.13.7 or newer, plus **Android Studio** (Android SDK, an emulator or a real Android phone, Android 8.0 / API 26 or newer)
- **ngrok** or **cloudflared**, to give the backend an HTTPS URL the phone can reach
- **Jupyter** (only if you want to re-run the ML notebooks)

```bash
git clone https://github.com/faroukahmed2005/DopaGuard.git
cd DopaGuard
```

---

## 1. Backend

```bash
cd Backend
python -m venv .venv
```

Activate the virtual environment:

```bash
# Windows (PowerShell / cmd)
.venv\Scripts\activate
# macOS / Linux
source .venv/bin/activate
```

Install and configure:

```bash
pip install -r requirements.txt
copy .env.example .env        # macOS / Linux: cp .env.example .env
```

The defaults in `.env` work as they are. Then start the server:

```bash
uvicorn app.main:app --host 0.0.0.0 --port 8000
```

On the first start the server creates `dopaguard.db`, seeds the challenges and loads the ML model. You should see `Loaded ML model final_model` in the log. If you see `ML model not found ... using rules only`, check that the `ML/` folder sits next to `Backend/` or set `MODEL_PATH`.

Check that it works:

- Health: <http://localhost:8000/api/v1/health> returns `{"status":"ok"}`
- Interactive API docs (try every endpoint): <http://localhost:8000/docs>

Run the tests:

```bash
python -m pytest -q
```

Export collected data as CSV for the ML team:

```bash
python scripts/export.py --from 2026-11-01 --out exports
```

To use MySQL instead of SQLite, install `pymysql` and set `DATABASE_URL=mysql+pymysql://user:pass@localhost/dopaguard` in `.env`.

More detail (structure, endpoints, design decisions): [`Backend/README.md`](Backend/README.md) and [`Backend/DECISIONS.md`](Backend/DECISIONS.md).

---

## 2. Expose the backend over HTTPS

The app does not allow plain `http://` traffic (Android blocks cleartext by default), so the phone needs an **HTTPS** URL for the backend. Leave the backend running and, in a second terminal, start a tunnel to port 8000:

```bash
# ngrok, with a free static domain so the URL never changes
ngrok http --url=<your-name>.ngrok-free.app 8000

# or cloudflared (a named tunnel keeps the same URL; a quick tunnel changes it on every run)
cloudflared tunnel --url http://localhost:8000
```

Open `https://<your-domain>/api/v1/health` in the phone's browser. It should return `{"status":"ok"}`.

Your app's API URL is then:

```
https://<your-domain>/api/v1
```

---

## 3. Flutter app (Android)

```bash
cd Flutter
flutter pub get
```

Run it on a connected phone or emulator, pointing it at your backend:

```bash
flutter run --dart-define=API_URL=https://<your-domain>/api/v1
```

Or build an APK to install on any phone:

```bash
flutter build apk --release --dart-define=API_URL=https://<your-domain>/api/v1
```

The APK is written to `build/app/outputs/flutter-apk/app-release.apk`.

If the URL changes later, you don't need to rebuild: in the app go to **Settings → Server URL**, save, then close and reopen the app.

### First launch on the phone

1. Welcome → Consent → **Agree**.
2. Permissions: grant all five. If **Accessibility** is greyed out (Android 13+ restricts it for sideloaded APKs), open **App info → ⋮ → Allow restricted settings**, then try again. On Huawei and Xiaomi also turn **Autostart** on and set battery to **No restrictions**.
3. Pick the apps to limit, set wake and sleep times, then **Finish**.
4. A permanent notification "DopaGuard is on" means tracking is running. The app syncs with the server every 30 minutes.

Locks do not trigger during the first 3 days. That is the baseline period, by design.

### Tests

```bash
flutter test
# integration test against a running backend
flutter test test/api_integration_test.dart --dart-define=API_URL=http://localhost:8000/api/v1
```

More detail: [`Flutter/README.md`](Flutter/README.md), the full on-device test scenarios in [`Flutter/TESTING_ON_PHONE.md`](Flutter/TESTING_ON_PHONE.md) (Arabic), and how the Kotlin side works in [`Flutter/docs/kotlin_android_explained.md`](Flutter/docs/kotlin_android_explained.md).

---

## 4. ML (optional)

You don't need to run anything here to use the app: the trained model `ML/final_model.joblib` is already in the repo and the backend loads it directly.

To re-run the notebooks:

```bash
cd ML
python -m venv .venv
.venv\Scripts\activate             # macOS / Linux: source .venv/bin/activate
pip install numpy pandas matplotlib seaborn scikit-learn lightgbm optuna joblib jupyter
pip install tensorflow              # only for the ResNet notebook
jupyter notebook
```

| Notebook | What it does |
|---|---|
| `Final_Notebook_ML.ipynb` | Main pipeline: features, Optuna tuning, calibrated blend of Logistic Regression + Extra Trees + LightGBM. Saves `final_model.joblib`. |
| `Final_Notebook_ML.executed.ipynb` | Same notebook with all outputs already run. Read it without running anything. |
| `Final_Notebook_ResNet_DL.ipynb` | Deep-learning comparison (tabular ResNet, TensorFlow). |

Run cells top to bottom; the dataset `smartphone_sessions_with_features.csv` must stay in the same folder.

> If you retrain and overwrite `final_model.joblib`, train with the same scikit-learn and LightGBM versions pinned in `Backend/requirements.txt`, otherwise the backend may fail to load it. `final_model.backup.joblib` is the previous model.

Dataset, method and results: [`ML/README.md`](ML/README.md).

---

## 5. UI designs

Open the folder directly, nothing to install:

- `UI/Screens/` has every app screen and state, in light and dark (`01 Splash` … `11f Gamer suggestion popup`).
- `UI/Pallet.jpg` is the colour palette.
- `UI/System Design/DopaGuard-Design-System/` is the design system: `tokens.json` (colours, spacing, type), logos in `assets/Logos/`, and one `preview.html` per component that you can open in a browser.

---

## Troubleshooting

| Problem | Fix |
|---|---|
| Backend log says `ML model not found` | Keep `ML/` next to `Backend/`, or set `MODEL_PATH` in `Backend/.env` to the full path of `final_model.joblib`. |
| Error or warning loading the model | Install exactly the versions in `Backend/requirements.txt` in a fresh virtual environment. |
| App shows no data / "server offline" | Check Settings → Server URL ends with `/api/v1`, the tunnel is running, and `https://<domain>/api/v1/health` opens on the phone. |
| `http://<pc-ip>:8000` does not work from the phone | Expected: Android blocks plain HTTP. Use the HTTPS tunnel from step 2. |
| Accessibility permission is greyed out | App info → ⋮ → Allow restricted settings. |
| Tracking stops after a while | Disable battery optimisation for DopaGuard and allow autostart (Huawei, Xiaomi, Samsung). |
| Want to start fresh | Stop the server and delete `Backend/dopaguard.db`; uninstall and reinstall the app. |
