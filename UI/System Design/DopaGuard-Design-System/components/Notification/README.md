# Notification

Two styles: the Android **system** notification and the in-app **banner** (snackbar).

- Props: `variant` (`system` | `banner`), `title`, `body`, `time`, `actions` ([{label, onClick}], system only), `icon` + `actionLabel` + `onAction` (banner).
- System: small icon = the D-ring mark in Tan on a Space Cadet circle (Android small icon must be single-color on transparent: use `dopaguard-monochrome` (only its alpha is used); set `color: #25344F` on the notification). Title states the fact; body says what happens next.
- Banner: Space Cadet fill in both themes, `#F1E9DC` text, Tan icon and action. Auto-dismiss after 4s; one action max.
- Copy: calm, factual, no exclamation marks, no guilt. Contract notifications: wake check "Good morning ☀️ Did you wake up around 8:10?" (Yes / No, set time); app suggestion "You spent 2h 10m on TikTok today. Add it to your limited apps?" (Add / Not now / It's useful); Focus Mode auto-add (OK / It's useful — don't lock it); "You've used 80% of today's time."; "10 minutes of gaming left today."
- Flutter: `flutter_local_notifications` for system; `SnackBar(behavior: floating, backgroundColor: #25344F, shape: radius 12)` for banner.
