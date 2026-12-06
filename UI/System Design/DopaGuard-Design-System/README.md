DopaGuard helps people scroll less. It measures how they use their phone, gives them a **Focus Score** out of 100, locks distracting apps (Morning Lock and a daily limit) and offers daily tasks and challenges. Android, built in Flutter, English only, Light and Dark.

The feeling: **calm, confident, never punitive, never clinical.** DopaGuard is a steady friend on your side, not a parent or a doctor.

## Content fundamentals

- Speak to the user as **you**; DopaGuard says **we** only when doing something together ("Let's reset together"). No "I".
- Sentence case everywhere: titles, buttons, tabs. The only all-caps text is the `overline` style ("FOCUS SCORE").
- State facts, then the next step. "You've used 1h 26m of your 1h 30m limit. Take 5 more minutes, or call it a day."
- Kind, never shaming. Write "A few long scrolls today", not "You failed your goal". Write "Not today — try again tomorrow", not "Challenge lost".
- No medical words: no "addicted", "brain damage", "symptoms", "diagnosis". The score is a behavioral estimate. Say "habit", "focus", "scrolling".
- No exclamation marks in warnings or locks. One is allowed in a celebration, at most.
- Emoji only where the approved copy uses them: ☀️ in the morning greeting, 🎮 in Gaming Mode prompts, ✓ after "healthy zone", and the 😊 😐 😞 survey answers. Never as decoration on cards or buttons. In UI chrome, the Focus Mode 🔒 becomes the Phosphor `lock-simple` icon.
- Numbers: "1h 26m", "9:00 AM", "3 of 5". Use tabular figures in stats.
- Buttons are verbs, 1–4 words: "Start focus", "Give me 5 minutes", "I'm done for today", "Not now".

## Color

Two themes from one palette: Space Cadet `#25344F`, Slate Gray `#617891`, Tan `#D5B893`, Coffee `#6F4D38`, Caput Mortuum `#632024` (the `palette-*` tokens, fixed in both themes).

- Page: `bg`. Containers: `surface`. Anything floating above a card (sheet, dialog, menu): `surface-raised`. Tracks, skeletons, inactive fills: `surface-sunken`.
- Text: `text` for primary copy, `text-muted` for secondary. Both pass 4.5:1 on `bg`, `surface` and `surface-raised` in both themes.
- **Primary** is Space Cadet in Light and Tan in Dark. Text on it is always `on-primary`.
- **Secondary** is Coffee in Light (accents, category icons). Dark has no Coffee — it is 1.7:1 on navy — so `secondary` falls back to Tan there.
- `primary-soft` tints the active nav pill, selected chips and icon wells.
- Never set Slate Gray as small text on Dark (2.7:1). That is why every score color has an `-ink` twin.

### Focus Score levels

| Level | Score | Fill (badge) | Badge text | Ink (ring, bar, text) |
|---|---|---|---|---|
| Healthy | 61–100 | `score-healthy` Slate Gray | `on-score-healthy` white | `score-healthy-ink` |
| Moderate | 31–60 | `score-moderate` Tan | `on-score-moderate` dark navy | `score-moderate-ink` |
| At risk | 0–30 | `score-risk` Caput Mortuum | `on-score-risk` white | `score-risk-ink` |

- Fills are the exact palette colors in both themes. Use them only behind text (badges).
- Rings, bars and level text use the `-ink` tokens: a deepened Tan (`#8E6D43`) on Light, and lighter tints of Slate (`#93A7BE`) and Caput Mortuum (`#D99896`) on Dark. Those three tints are added by this system so the marks stay visible; everything else is the brief's exact values.
- Moderate never takes white text (1.9:1 on Tan).
- The level is always written ("Healthy", "Moderate", "At risk") next to its color.
- The level always comes from the **rounded** Focus Score (`focus_score = round(100 − daily_score)`); "high risk" anywhere in the rules means Focus ≤ 30. The Dashboard adds "{61 − score} points to the healthy zone".

## Typography

- **Fraunces** (display, variable serif with optical size) for the score numeral, screen titles and sheet/dialog titles: `score-xl`, `display`, `headline-lg`, `headline-md`. Weight 600 only. It gives warmth and confidence without shouting.
- **Inter** (body) for everything else: `title`, `body-lg`, `body`, `label`, `label-sm`, `caption`, `overline`.
- One Fraunces element per region at most. Never set body copy, buttons or numbers in tables in Fraunces.
- Flutter (`google_fonts`):

```dart
final display = GoogleFonts.fraunces(fontWeight: FontWeight.w600);
final textTheme = GoogleFonts.interTextTheme().copyWith(
  displayLarge: display.copyWith(fontSize: 56, height: 60 / 56, letterSpacing: -1),   // score-xl
  displaySmall: display.copyWith(fontSize: 34, height: 40 / 34, letterSpacing: -0.5), // display
  headlineMedium: display.copyWith(fontSize: 28, height: 34 / 28, letterSpacing: -0.3), // headline-lg
  headlineSmall: display.copyWith(fontSize: 22, height: 28 / 22),                     // headline-md
  titleMedium: GoogleFonts.inter(fontSize: 17, height: 24 / 17, fontWeight: FontWeight.w600),
  bodyLarge: GoogleFonts.inter(fontSize: 16, height: 24 / 16),
  bodyMedium: GoogleFonts.inter(fontSize: 14, height: 20 / 14),
  labelLarge: GoogleFonts.inter(fontSize: 15, height: 20 / 15, fontWeight: FontWeight.w600),
  labelMedium: GoogleFonts.inter(fontSize: 13, height: 16 / 13, fontWeight: FontWeight.w600),
  bodySmall: GoogleFonts.inter(fontSize: 12, height: 16 / 12, fontWeight: FontWeight.w500),
  labelSmall: GoogleFonts.inter(fontSize: 11, height: 16 / 11, fontWeight: FontWeight.w600, letterSpacing: 0.8),
);
```

Bundle the two fonts as assets for release builds (`GoogleFonts.config.allowRuntimeFetching = false`) so the app works offline.

## Spacing, radius, elevation

- 4px base. Screen gutter `space-5` (20). Card padding `space-4` (16). Sheet and dialog padding `space-6` (24). Gap between cards `space-3`–`space-4`. Section gap `space-8`.
- Radius is soft: `radius-sm` 12 (buttons, inputs, rows, banner), `radius-md` 16 (cards), `radius-lg` 24 (sheets, dialogs, app icon), `radius-full` (chips, badges, switches, bars). `radius-xs` 8 for small inner shapes.
- Elevation: `shadow-1` cards, `shadow-2` bottom nav and banner, `shadow-3` sheets and dialogs. In Dark, depth comes from `surface` → `surface-raised`; shadows stay faint.
- Touch targets at least `touch-min` (48). Buttons `button-height` (52) or `button-height-sm` (40).

## Iconography

- **Phosphor** only (`phosphor_flutter`). Regular weight (1.5px-feel stroke) by default; **Fill** for active/selected (active tab, selected state). Bold only for tiny 16px icons that look thin.
- Sizes: `icon-sm` 16, `icon-md` 24 (default), `icon-lg` 32, `icon-xl` 56 (empty states).
- Core map: Home `house` · Tasks `check-square` · Challenges `trophy` · Settings `gear-six` · Morning Lock `sun-horizon` · locked `lock-simple` · daily limit `hourglass-medium` · Focus Score `target` · usage `chart-line-up` · alerts `bell` · Healthy `leaf` · At risk `warning-circle`.
- Icons take `text` or `text-muted`; `primary` only when active. No emoji, no Material icons mixed in.

## Motion and states

- Calm and short: 150–250ms ease-out for state changes, 600ms for the score ring filling. No bounces, no shakes on errors.
- Respect reduced motion: skeleton shimmer and spinners slow down; the ring jumps to its value.
- Pressed: buttons scale to 0.98. Disabled: 40% opacity. Focus: 2px solid `focus` ring, 2px offset, on every control.

## Loading and empty

- Screen states from the screens contract: Dashboard (loading, baseline, normal, focus mode, no data yet), Tasks (empty, fewer than 3, AI loading, AI preview, AI failed → rule result), Lock (morning, limit + survey, countdown, bypass exhausted, focus tag).
- Screen loads use **Skeleton** shaped like the real content (ring circle, badge pill, text lines). Short actions use **Spinner** (and buttons show it inline with `loading`).
- Empty screens use **EmptyState**: a `primary-soft` circle with one icon, a Fraunces title, one sentence, one small primary button.

## Screen patterns

- **Dashboard**: `StatusBanner` (baseline) → `FocusScoreCard` → limit `ProgressBar` (two bars in Gaming Mode, none in baseline) → 7-day Focus Score chart (fl_chart line in `primary`, healthy zone 61+ shaded with `primary-soft`) → tasks done → today's challenge `Card`.
- **Tasks**: `TaskRow` list, `StatusBanner` "Add N more tasks to unlock", Add → `BottomSheet`, **Auto-order with AI** (secondary, `sparkle`).
- **Lock overlay**: `LockScreen` (morning / limit + `SurveySheet`).
- **Permissions**: five `PermissionCard`s. **Setup**: `AppChip`s or app rows with checkboxes, Games in their own section.
- **Settings**: grouped `Card`s of `Switch` rows (Theme, Gaming Mode, Focus Mode, Pause tracking); every mode change confirms with a `Dialog` and shows a `StatusBanner` ("Starts tomorrow", "Ends tomorrow at 9:15").

## Brand mark

- Temporary mark: a **D whose bowl becomes a focus ring**; the left half of the ring is a faint track. Tan on Space Cadet for the app icon; Space Cadet on Light UI; Tan on Dark UI. See `assets/Logos/README.md` and the AppIcon and SplashScreen components.
- The wordmark is "DopaGuard" in Fraunces 600, one word, capital D and G. Never "Dopa Guard" or "DOPAGUARD".

## Flutter theme map

| Token | `ColorScheme` / theme slot |
|---|---|
| `primary` / `on-primary` | `primary` / `onPrimary` |
| `secondary` | `secondary` |
| `bg` | `scaffoldBackgroundColor`, `surfaceContainerLowest` |
| `surface` | `surface`, `cardTheme.color`, `navigationBarTheme.backgroundColor` |
| `surface-raised` | `surfaceContainerHigh`, `bottomSheetTheme`, `dialogTheme` |
| `surface-sunken` | `surfaceContainerHighest`, progress `trackColor` |
| `text` / `text-muted` | `onSurface` / `onSurfaceVariant` |
| `line` / `line-strong` | `outlineVariant` / `outline` |
| `score-risk` | `error` (only for destructive confirmations) |
| `primary-soft` | `navigationBarTheme.indicatorColor`, `secondaryContainer` |

Keep the score tokens in a `ThemeExtension<DopaColors>` so widgets read `context.dopa.scoreHealthyInk` rather than hard-coded hex.
