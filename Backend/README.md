# DopaGuard API (FastAPI)

The server decides, the phone enforces (file 03). Python 3.12 + FastAPI + SQLAlchemy.
SQLite by default (one file, nothing to install); MySQL by changing `DATABASE_URL`.

## Run

```bash
cd Backend
python -m venv .venv                       # once
.venv\Scripts\pip install -r requirements.txt
.venv\Scripts\uvicorn app.main:app --host 0.0.0.0 --port 8000
```

- Docs + try every endpoint: <http://localhost:8000/docs>
- Base URL for the app: `http://<pc-ip>:8000/api/v1` on the same Wi-Fi, or the tunnel URL
  (`cloudflared tunnel --url http://localhost:8000` / ngrok) → build the app with `--dart-define=API_URL=<that URL>/api/v1`.
- Tests: `.venv\Scripts\python -m pytest -q` (32 tests: file 04 worked examples + every endpoint).
- ML export: `.venv\Scripts\python scripts\export.py --from 2026-11-01 --out exports` → CSVs with file 01 columns.

Settings go in `.env` (see `.env.example`): `DATABASE_URL`, `MODEL_PATH`, `S_REF`.

The ML model is `../ML/final_model.joblib` (the ML team's file, used as is). `app/services/ml_model.py`
copies `add_features` / `predict_blend` from their notebook, so a screen session is scored exactly like in training.

## Structure

```
app/
├── main.py            # FastAPI app, CORS, error format, creates tables + seeds challenges
├── config.py          # env + every constant of file 04 §12
├── models.py          # the 10 tables of file 02
├── schemas.py         # request bodies (pydantic) of file 03
├── deps.py / errors.py# X-Device-Id auth · {"error": {code, message, fields}}
├── routers/           # plan (health, plan/today, dashboard, suggestions) · devices · sync · tasks
└── services/
    ├── rules.py       # rule score, daily score, Focus Score, tapering, gaming split, Smart order (pure, tested)
    ├── ml_model.py    # loads ML/final_model.joblib + the notebook's add_features / predict_blend
    ├── scoring.py     # rule score for per-app sessions, ML probability for phone sessions
    └── planner.py     # closes yesterday + builds today's plan: baseline, tapering, reward,
                       # Focus Mode auto-add, app/gamer suggestions, challenge rotation, weak labels
scripts/export.py      # CSV export for the ML team
tests/                 # pytest
```

## Endpoints (file 03)

| # | Method | Path |
|---|---|---|
| 1 | GET | `/health` |
| 2 | POST | `/devices/register` (201 new · 200 existing) |
| 3 | GET / PATCH | `/devices/me` (Focus Mode rules enforced) |
| 4 | DELETE | `/devices/me` |
| 5 | GET | `/plan/today?date=&wake_ts=` (closes yesterday on the first call of the day) |
| 6 | POST | `/sync` (idempotent, per-row `rejected`) |
| 7 | GET | `/dashboard?days=7` |
| 8 | GET / POST / PATCH / DELETE | `/tasks`, `/tasks/{id}` (priority `high/medium/low`, status `todo/done/skipped`) |
| 9 | POST | `/tasks/smart-order` |
| 10 | GET | `/suggestions/pending` |
| + | GET | `/challenges/history?days=7` |

## Differences from file 03 (written for Laravel)

- Python instead of Laravel; the ML model file is loaded directly (**no m2cgen / PHP**).
- `/sync` also takes `phone_sessions` (screen on → off, the 17 inputs of the ML model). The Focus Score uses
  their rabbit-hole probability, weighted by the time spent in limited apps; without it, the rule score.
- No "raise today's limit": the limit is fixed by the rules.
- `lock_events.reason`: the phone's `limit_reached` is stored as `daily_limit` (file 02 name).
- `GET /tasks` returns `{ "items": [...] }`.
- See `DECISIONS.md` for what's still open and who decides it.
