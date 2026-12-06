# FocusScoreCard

The hero of the Dashboard (file 04 §2): score ring with "42 / 100", the level badge, how far the healthy zone is, the recent history and where the estimate came from.

- Props: `score` (0–100, rounded before anything else), `level` (optional, derived), `yesterday`, `avg3`, `estimatedBy` ("Rules" | "ML model v1"), `stats` ([{value, label}] up to 3), `onClick`.
- Levels from the **rounded** score: Healthy 61–100, Moderate 31–60, At risk 0–30. `HEALTHY_FOCUS = 61`.
- Headline: "{61 − score} points to the healthy zone", or "You're in the healthy zone ✓" when healthy. Under it: "Yesterday: 38 · 3-day average: 40". Last line: "Estimated by: Rules".
- Ring: 132px, 12px stroke, track `surface-sunken`, arc in the level's `*-ink` token, round caps, starting at 12 o'clock. Numeral in Fraunces 48, "/ 100" under it.
- The level is always said in words in the badge too, never by ring color alone.
- Shown from day 1, including baseline days (pair with `StatusBanner` baseline).
- Flutter: `CustomPaint` arc or `CircularProgressIndicator(strokeWidth: 12, strokeCap: StrokeCap.round)` in a `SizedBox(132)`, animate with a 600ms ease-out tween.
