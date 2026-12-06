# Open decisions

What I chose for now (so everything runs), and who should confirm it.

## For the ML team

| # | Decision | Chosen for now | Why it matters |
|---|---|---|---|
| ML-1 | ✅ **Model** | `ML/final_model.joblib` loaded by the server as is; `add_features` + `predict_blend` copied unchanged from their notebook. Decision threshold = the bundle's (0.305) | Nothing to change on their side |
| ML-2 | **Phone-session inputs** (their dataset had no Android categories) | The phone maps apps to their 5 categories with a fixed list + Android's category (`PhoneSessions.kt`): TikTok/Instagram/Facebook/Snapchat → Social_Media, YouTube/Netflix → Visual_Entertainment, WhatsApp/Telegram/Gmail → Communication, games → Gaming, browsers → Internet. `weekday` Monday = 0 (checked against their CSV) | Ask them if TikTok should count as Visual_Entertainment instead |
| ML-3 | `S_REF` (scroll reference) | 30 (file 04). Spike suggests **40** (Instagram median 21/min, p75 41) | Changes every rule score. Set with `S_REF=` in `.env` |
| ML-4 | Rule weights (file 04 §1) | Unchanged | Their `rule_score.py` must give the same 3 worked examples (tests pass here) |
| ML-5 | Export columns | `scripts/export.py` = file 01 columns, booleans 0/1, ISO timestamps | They train from these CSVs |

## For you (Farouk)

| # | Decision | Chosen for now |
|---|---|---|
| F-1 | Database | **SQLite** file (`dopaguard.db`). Enough for 2 phones × 10 days. MySQL = change `DATABASE_URL` + `pip install pymysql` |
| F-2 | Where the server runs | ✅ Decided: on demand behind a tunnel (phones and server on different networks). The phone keeps its data and syncs when the server is up |
| F-3 | Challenges list | Server uses the 10 from **file 02** (walk_20, stretch_10, …). The app's demo data still has the design's placeholders |
| F-4 | Baseline with no data | If the 3 baseline days have no usage at all, the first limit is **120 min** |
| F-5 | Apps never auto-locked | Phone, Messages, Settings, launcher, DopaGuard + system packages (`com.android.*`, `com.huawei.*`, `com.samsung.*`, `com.miui.*`) |
