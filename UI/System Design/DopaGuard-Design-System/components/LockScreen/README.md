# LockScreen

The full-screen overlay shown when a limited app opens while locked (file 04 §8–9, file 05 #8). Calm and kind: it explains, then offers the healthier next step first.

- Props: `variant` (`morning` | `limit`), `appName`, `limit` (min), `focusMode` (shows the Focus Mode tag), `bypassLeft` (3, or 1 in Focus Mode; 0 hides the button and shows "No more unlocks today"), `phase` (`idle` | `countdown`), `seconds`, `onPrimary`, `onBypass`, `onCancel`, children (the limit version embeds `SurveySheet`).
- Morning: "Good morning ☀️" / "Plan your day first — add 3 tasks to unlock {AppName}." → primary **Add tasks**, text **I need it now (N left)**.
- Limit: "You've reached today's limit ({limit} min)." → daily survey → primary **See challenge**.
- Bypass: a 30 s countdown in a 132px ring (same size as the score ring), "Unlocking for 10 minutes", secondary **Cancel**. Cancelling logs `bypass_started`.
- Uses `bg`, never Caput Mortuum or red: a lock is a pause, not a punishment.
- Flutter: rendered by `flutter_overlay_window`; keep it a single `Scaffold` with the same theme.
