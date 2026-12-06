# DopaGuard (Flutter, Android)

Less scrolling, more you. The app tracks phone use on the device, enforces the plan (Morning Lock,
daily limit, gaming cap) and syncs with the FastAPI server, which scores the day with the ML team's model.

```
ML/final_model.joblib  ←  Backend (FastAPI)  ⇄  this app (Flutter + native Kotlin)
```

## Run

```bash
flutter pub get
flutter build apk --release --dart-define=API_URL=https://<your-tunnel>/api/v1
flutter test
```

The server URL can also be changed in the app: Settings → Server URL (restart the app after).
Integration test against a running backend:
`flutter test test/api_integration_test.dart --dart-define=API_URL=http://localhost:8000/api/v1`

## Structure (feature-first + Cubit)

```
lib/
├── main.dart / app.dart          # AppServices → providers → MaterialApp.router
├── core/
│   ├── config/                   # app_config (API_URL), rules_config (file 04 constants)
│   ├── di/app_services.dart      # builds every repository; pushes config to the native layer
│   ├── network/                  # ApiClient (file 03 endpoints, X-Device-Id), ConnectionRepository
│   ├── platform/                 # PlatformService → MainActivity.kt over `dopaguard/native`
│   ├── rules/                    # Focus level + Gaming split (display only; the server owns scoring)
│   ├── router/ storage/ theme/ widgets/ utils/
└── features/
    onboarding · dashboard · tasks · lock · challenges · survey · settings · plan · notifications
    each = data/ (repository) → cubit/ → ui/
android/app/src/main/kotlin/com/example/dopaguard/
    Store (SQLite) · Engine (usage, per-app sessions, wake, daily usage) · PhoneSessions (ML inputs)
    Limits (locks + bypass) · Notifier · Sync (every 30 min) · TrackerService · DgAccessibilityService
```

Rules: `ui` only talks to its cubit, a cubit only talks to repositories, only `data` touches dio / storage / the platform.

## What goes to the server

| Data | Built by | Used for |
|---|---|---|
| `phone_sessions` (unlock → screen off, the 17 model inputs) | `PhoneSessions.kt` | **ML model** → rabbit-hole probability → Focus Score |
| `sessions` (one per app, file 01 features) | `Engine.kt` | rule score → Focus Mode, suggestions, survey labels |
| `daily_usage`, `lock_events`, answers | `Engine.kt`, `Limits.kt`, Flutter | tapering, history, ML export |

## Notes

- `phosphor_flutter` doesn't compile on Flutter 3.47 (`IconData` is final): the icons used are in
  `lib/core/theme/dg_icons.dart`, fonts in `assets/fonts/`.
- Android 13+: Accessibility is "restricted" for sideloaded APKs → App info → ⋮ → Allow restricted settings
  (the Permissions screen explains it).
