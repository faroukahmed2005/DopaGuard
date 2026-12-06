# ProgressBar

Linear progress for daily limits, task completion and challenge streaks.

- Props: `value`, `max` (default 100), `label`, `valueLabel`, `tone` (`primary` | `healthy` | `moderate` | `risk`), `size` (`md` 8px | `sm` 4px).
- Tasks and challenges use `primary`. The daily-limit bar is `primary` until the 80% warning, then `moderate`; at 100% the lock takes over. Never use `risk` on a limit bar (the limit is not a score).
- Gaming Mode ON: two bars, "Games 1h 20m / 3h" and "Other apps 25m / 1h". No bar during baseline.
- Fills use the `*-ink` tokens (readable on both themes); the track is `surface-sunken`.
- Always pair with a text value ("56m of 1h 30m"); tabular numerals.
