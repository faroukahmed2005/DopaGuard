# DopaGuard Design System

> Version: 2026-10-20 (latest) · Live link: https://claude.ai/artifact/47NmzxkMcLuovLz1A29J1v (private until shared from the page's Share menu)

## Contents
1. Summary
2. Brand book
3. Tokens (full list)
4. Components
5. Assets

---

# 1. Summary


Live link (private until shared from the page's Share menu): https://claude.ai/artifact/47NmzxkMcLuovLz1A29J1v
Last updated: 2026-10-20 · Built from: Farouk's brief, file 04 (§2 Focus Score), file 05 (screens), palette image.

### Decisions
| Area | Choice |
|---|---|
| Fonts | Fraunces (display: score numeral, screen/sheet titles) + Inter (everything else) — `google_fonts` |
| Icons | Phosphor (`phosphor_flutter`) — Regular by default, Fill for active/selected |
| Radius | Soft: 8 / 12 (buttons) / 16 (cards) / 24 (sheets, dialogs) / full (chips, switches, bars) |
| Spacing | 4px base: 2, 4, 8, 12, 16, 20 (screen gutter), 24, 32, 40, 48 |
| Elevation | shadow-1 cards · shadow-2 bottom nav/banner · shadow-3 sheets/dialogs (Dark relies on surface → raised) |
| App icon | Temporary "D-ring" monogram: Tan mark on Space Cadet, until the final logo |
| Splash | Mark + "DopaGuard" in Fraunces + "Less scrolling. More you." on bg (Light #F7F2EA / Dark #1A2438) |

### Colors
Palette (fixed): Space Cadet #25344F · Slate Gray #617891 · Tan #D5B893 · Coffee #6F4D38 · Caput Mortuum #632024

| Token | Light | Dark |
|---|---|---|
| bg | #F7F2EA | #1A2438 |
| surface | #FFFFFF | #25344F |
| surface-raised | #FFFFFF | #2F4161 |
| surface-sunken | #EFE7DA | #1A2438 |
| primary / on-primary | #25344F / #F7F2EA | #D5B893 / #1A2438 |
| secondary | #6F4D38 | #D5B893 (Coffee fails on navy) |
| text / text-muted | #1E2A3F / #4E6178 | #F1E9DC / #A9B6C6 |
| line / line-strong | #E3D9CA / #74839A | #3A4D70 / #7F8FA6 |
| primary-soft | #E4E8EE | #3A4D70 |

### Focus Score (file 04 §2)
| Level | Score | Badge fill / text | Ink for ring, bar, text (Light / Dark) |
|---|---|---|---|
| Healthy | 61–100 | Slate Gray / white | #617891 / #93A7BE |
| Moderate | 31–60 | Tan / #1E2A3F (white fails) | #8E6D43 / #D5B893 |
| At risk | 0–30 | Caput Mortuum / white | #632024 / #D99896 |

The three "ink" tints are the only colors added beyond the brief, so rings/bars stay visible (WCAG 3:1+). Level comes from the rounded score.

### Type scale
score-xl 56/60 · display 34/40 · headline-lg 28/34 · headline-md 22/28 (Fraunces 600) · title 17/24 · body-lg 16/24 · body 14/20 · label 15/20 · label-sm 13/16 · caption 12/16 · overline 11/16 (Inter). Flutter TextTheme mapping is in README.md.

### Components (23)
Button · Card · PriorityChip · AppChip · ScoreBadge · Switch · ProgressBar · FocusScoreCard · BottomNav · BottomSheet · Dialog · Notification · Skeleton · Spinner · EmptyState · AppIcon · SplashScreen · Icon · LockScreen · SurveySheet · PermissionCard · TaskRow · StatusBanner.
Each has `components/<Name>/README.md` (usage + Flutter notes) and `preview.html` (live React preview used by the page).

### Folder contents
- `README.md` — the full brand book (voice, color, type, spacing, icons, motion, screen patterns, Flutter theme map)
- `tokens.json` — every token with values per theme and a usage note
- `components/` — guidelines, previews, bundle.js / bundle.css (web reference), index.d.ts (props)
- `assets/Logos/` — app icon SVGs, 1024 PNG, adaptive foreground, monochrome, splash PNGs (+ README)


---

# 2. Brand book

DopaGuard helps people scroll less. It measures how they use their phone, gives them a **Focus Score** out of 100, locks distracting apps (Morning Lock and a daily limit) and offers daily tasks and challenges. Android, built in Flutter, English only, Light and Dark.

The feeling: **calm, confident, never punitive, never clinical.** DopaGuard is a steady friend on your side, not a parent or a doctor.

### Content fundamentals

- Speak to the user as **you**; DopaGuard says **we** only when doing something together ("Let's reset together"). No "I".
- Sentence case everywhere: titles, buttons, tabs. The only all-caps text is the `overline` style ("FOCUS SCORE").
- State facts, then the next step. "You've used 1h 26m of your 1h 30m limit. Take 5 more minutes, or call it a day."
- Kind, never shaming. Write "A few long scrolls today", not "You failed your goal". Write "Not today — try again tomorrow", not "Challenge lost".
- No medical words: no "addicted", "brain damage", "symptoms", "diagnosis". The score is a behavioral estimate. Say "habit", "focus", "scrolling".
- No exclamation marks in warnings or locks. One is allowed in a celebration, at most.
- Emoji only where the approved copy uses them: ☀️ in the morning greeting, 🎮 in Gaming Mode prompts, ✓ after "healthy zone", and the 😊 😐 😞 survey answers. Never as decoration on cards or buttons. In UI chrome, the Focus Mode 🔒 becomes the Phosphor `lock-simple` icon.
- Numbers: "1h 26m", "9:00 AM", "3 of 5". Use tabular figures in stats.
- Buttons are verbs, 1–4 words: "Start focus", "Give me 5 minutes", "I'm done for today", "Not now".

### Color

Two themes from one palette: Space Cadet `#25344F`, Slate Gray `#617891`, Tan `#D5B893`, Coffee `#6F4D38`, Caput Mortuum `#632024` (the `palette-*` tokens, fixed in both themes).

- Page: `bg`. Containers: `surface`. Anything floating above a card (sheet, dialog, menu): `surface-raised`. Tracks, skeletons, inactive fills: `surface-sunken`.
- Text: `text` for primary copy, `text-muted` for secondary. Both pass 4.5:1 on `bg`, `surface` and `surface-raised` in both themes.
- **Primary** is Space Cadet in Light and Tan in Dark. Text on it is always `on-primary`.
- **Secondary** is Coffee in Light (accents, category icons). Dark has no Coffee — it is 1.7:1 on navy — so `secondary` falls back to Tan there.
- `primary-soft` tints the active nav pill, selected chips and icon wells.
- Never set Slate Gray as small text on Dark (2.7:1). That is why every score color has an `-ink` twin.

#### Focus Score levels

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

### Typography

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

### Spacing, radius, elevation

- 4px base. Screen gutter `space-5` (20). Card padding `space-4` (16). Sheet and dialog padding `space-6` (24). Gap between cards `space-3`–`space-4`. Section gap `space-8`.
- Radius is soft: `radius-sm` 12 (buttons, inputs, rows, banner), `radius-md` 16 (cards), `radius-lg` 24 (sheets, dialogs, app icon), `radius-full` (chips, badges, switches, bars). `radius-xs` 8 for small inner shapes.
- Elevation: `shadow-1` cards, `shadow-2` bottom nav and banner, `shadow-3` sheets and dialogs. In Dark, depth comes from `surface` → `surface-raised`; shadows stay faint.
- Touch targets at least `touch-min` (48). Buttons `button-height` (52) or `button-height-sm` (40).

### Iconography

- **Phosphor** only (`phosphor_flutter`). Regular weight (1.5px-feel stroke) by default; **Fill** for active/selected (active tab, selected state). Bold only for tiny 16px icons that look thin.
- Sizes: `icon-sm` 16, `icon-md` 24 (default), `icon-lg` 32, `icon-xl` 56 (empty states).
- Core map: Home `house` · Tasks `check-square` · Challenges `trophy` · Settings `gear-six` · Morning Lock `sun-horizon` · locked `lock-simple` · daily limit `hourglass-medium` · Focus Score `target` · usage `chart-line-up` · alerts `bell` · Healthy `leaf` · At risk `warning-circle`.
- Icons take `text` or `text-muted`; `primary` only when active. No emoji, no Material icons mixed in.

### Motion and states

- Calm and short: 150–250ms ease-out for state changes, 600ms for the score ring filling. No bounces, no shakes on errors.
- Respect reduced motion: skeleton shimmer and spinners slow down; the ring jumps to its value.
- Pressed: buttons scale to 0.98. Disabled: 40% opacity. Focus: 2px solid `focus` ring, 2px offset, on every control.

### Loading and empty

- Screen states from the screens contract: Dashboard (loading, baseline, normal, focus mode, no data yet), Tasks (empty, fewer than 3, AI loading, AI preview, AI failed → rule result), Lock (morning, limit + survey, countdown, bypass exhausted, focus tag).
- Screen loads use **Skeleton** shaped like the real content (ring circle, badge pill, text lines). Short actions use **Spinner** (and buttons show it inline with `loading`).
- Empty screens use **EmptyState**: a `primary-soft` circle with one icon, a Fraunces title, one sentence, one small primary button.

### Screen patterns

- **Dashboard**: `StatusBanner` (baseline) → `FocusScoreCard` → limit `ProgressBar` (two bars in Gaming Mode, none in baseline) → 7-day Focus Score chart (fl_chart line in `primary`, healthy zone 61+ shaded with `primary-soft`) → tasks done → today's challenge `Card`.
- **Tasks**: `TaskRow` list, `StatusBanner` "Add N more tasks to unlock", Add → `BottomSheet`, **Auto-order with AI** (secondary, `sparkle`).
- **Lock overlay**: `LockScreen` (morning / limit + `SurveySheet`).
- **Permissions**: five `PermissionCard`s. **Setup**: `AppChip`s or app rows with checkboxes, Games in their own section.
- **Settings**: grouped `Card`s of `Switch` rows (Theme, Gaming Mode, Focus Mode, Pause tracking); every mode change confirms with a `Dialog` and shows a `StatusBanner` ("Starts tomorrow", "Ends tomorrow at 9:15").

### Brand mark

- Temporary mark: a **D whose bowl becomes a focus ring**; the left half of the ring is a faint track. Tan on Space Cadet for the app icon; Space Cadet on Light UI; Tan on Dark UI. See `assets/Logos/README.md` and the AppIcon and SplashScreen components.
- The wordmark is "DopaGuard" in Fraunces 600, one word, capital D and G. Never "Dopa Guard" or "DOPAGUARD".

### Flutter theme map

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


---

# 3. Tokens

## Color

| Token | Light | Dark | Usage |
|---|---|---|---|
| `bg` | #F7F2EA | #1A2438 | Scaffold / page background behind every screen. |
| `surface` | #FFFFFF | #25344F | Cards, bottom navigation, list rows. |
| `surface-raised` | #FFFFFF | #2F4161 | Bottom sheets, dialogs, menus, and anything above a card. In Light it relies on shadow-3; in Dark the lighter fill does the lifting. |
| `surface-sunken` | #EFE7DA | #1A2438 | Progress-bar tracks, skeleton blocks, input fills, the inactive switch track, chip fills on a card. |
| `line` | #E3D9CA | #3A4D70 | Hairline dividers and card outlines (decorative, not meaningful). |
| `line-strong` | #74839A | #7F8FA6 | Borders that carry meaning: outlined (secondary) button, switch thumb outline, focusable input border. 3:1+ on surface in both themes. |
| `text` | #1E2A3F | #F1E9DC | Primary text on bg, surface and surface-raised (12.9:1 Light, 12.9:1 Dark on bg). |
| `text-muted` | #4E6178 | #A9B6C6 | Secondary text, captions, metadata on bg, surface and surface-raised (5.7:1 / 5.0:1 minimum). |
| `primary` | #25344F | #D5B893 | Primary buttons, active tab, selected switch track, focus emphasis. Space Cadet in Light, Tan in Dark. |
| `on-primary` | #F7F2EA | #1A2438 | Text and icons on a primary fill (11.2:1 Light, 8.2:1 Dark). |
| `primary-soft` | #E4E8EE | #3A4D70 | Tinted fill behind the active bottom-nav icon, selected chips, icon wells. |
| `secondary` | #6F4D38 | #D5B893 | Coffee in Light: secondary accents, links inside body copy, task-category icons. Dark has no Coffee (it fails on navy), so it falls back to Tan. |
| `focus` | #25344F | #D5B893 | 2px solid focus ring, offset 2px, on every interactive element. |
| `scrim` | rgba(20, 28, 44, 0.48) | rgba(8, 12, 22, 0.64) | Overlay behind bottom sheets and dialogs. |
| `score-healthy` | #617891 | #617891 | Slate Gray. FILL for the Healthy badge (white text 4.6:1). Never as small text on Dark. |
| `on-score-healthy` | #FFFFFF | #FFFFFF | Text on a score-healthy fill. |
| `score-healthy-ink` | #617891 | #93A7BE | Healthy ring stroke, bar fill, and level text. Dark uses a lighter Slate tint (5.1:1 on surface) because pure Slate is 2.7:1. |
| `score-moderate` | #D5B893 | #D5B893 | Tan. FILL for the Moderate badge (dark text, not white: white on Tan is 1.9:1). |
| `on-score-moderate` | #1E2A3F | #1E2A3F | Text on a score-moderate fill (7.6:1). |
| `score-moderate-ink` | #8E6D43 | #D5B893 | Moderate ring stroke, bar fill, and level text. Light uses a deepened Tan (4.8:1 on white) because pure Tan is 1.9:1. |
| `score-risk` | #632024 | #632024 | Caput Mortuum. FILL for the At risk badge (white text 11.9:1). |
| `on-score-risk` | #FFFFFF | #FFFFFF | Text on a score-risk fill. |
| `score-risk-ink` | #632024 | #D99896 | At risk ring stroke, bar fill, and level text. Dark uses a Caput Mortuum tint (5.3:1) because the pure color is 1.05:1 on navy. |
| `palette-space-cadet` | #25344F | #25344F | Brand palette (fixed). App icon background, Light primary. |
| `palette-slate-gray` | #617891 | #617891 | Brand palette (fixed). Healthy level. |
| `palette-tan` | #D5B893 | #D5B893 | Brand palette (fixed). Dark primary, app-icon mark. |
| `palette-coffee` | #6F4D38 | #6F4D38 | Brand palette (fixed). Light secondary. |
| `palette-caput-mortuum` | #632024 | #632024 | Brand palette (fixed). At risk level, high priority. Never a large decorative area. |

## Typography

| Style | Family | Size / line | Weight | Usage |
|---|---|---|---|---|
| `score-xl` | Fraunces | 56px / 60px, tracking -1px | 600 | The Focus Score numeral only. Flutter: displayLarge. |
| `display` | Fraunces | 34px / 40px, tracking -0.5px | 600 | Onboarding and splash headlines, one per screen. Flutter: displaySmall. |
| `headline-lg` | Fraunces | 28px / 34px, tracking -0.3px | 600 | Screen titles (Home, Tasks, Challenges, Settings). Flutter: headlineMedium. |
| `headline-md` | Fraunces | 22px / 28px | 600 | Bottom sheet and dialog titles, empty-state titles. Flutter: headlineSmall. |
| `title` | Inter | 17px / 24px | 600 | Card titles, section headers, list-row primary text. Flutter: titleMedium. |
| `body-lg` | Inter | 16px / 24px | 400 | Lead copy in cards, dialogs and sheets. Flutter: bodyLarge. |
| `body` | Inter | 14px / 20px | 400 | Default body text and list secondary lines. Flutter: bodyMedium. |
| `label` | Inter | 15px / 20px | 600 | Button labels. Sentence case, never all caps. Flutter: labelLarge. |
| `label-sm` | Inter | 13px / 16px | 600 | Chips, badges, bottom-nav labels. Flutter: labelMedium. |
| `caption` | Inter | 12px / 16px | 500 | Timestamps, helper text, chart axes. Flutter: bodySmall. |
| `overline` | Inter | 11px / 16px, tracking 0.8px | 600 | Tiny uppercase eyebrow above a card value. The only all-caps style. Flutter: labelSmall. |

## Spacing

| Token | Value | Usage |
|---|---|---|
| `space-0-5` | 2px | Hairline gaps: badge dot to label. |
| `space-1` | 4px | Icon to label inside chips; skeleton line gap. |
| `space-2` | 8px | Gap between chips; button icon gap; dense row padding. |
| `space-3` | 12px | Gap between stacked cards' inner items; list-row vertical padding. |
| `space-4` | 16px | Card padding; gap between cards. |
| `space-5` | 20px | Screen side gutter (horizontal padding of every screen). |
| `space-6` | 24px | Bottom sheet and dialog padding; gap between sections. |
| `space-8` | 32px | Space above a section title; empty-state block spacing. |
| `space-10` | 40px | Splash and onboarding vertical rhythm. |
| `space-12` | 48px | Minimum touch target; top padding of empty states. |

## Radius

| Token | Value | Usage |
|---|---|---|
| `radius-xs` | 8px | Skeleton lines, small icon wells, app avatars inside chips. |
| `radius-sm` | 12px | Buttons, inputs, list rows, notification banner. |
| `radius-md` | 16px | Cards, Focus Score card, Android notification card. |
| `radius-lg` | 24px | Bottom sheet top corners, dialogs, app-icon squircle. |
| `radius-full` | 999px | Chips, badges, switches, progress bars, bottom-nav active pill. |

## Sizes

| Token | Value | Usage |
|---|---|---|
| `touch-min` | 48px | Minimum tap target for any control. |
| `button-height` | 52px | Primary and secondary buttons (md). |
| `button-height-sm` | 40px | Small buttons inside cards. |
| `icon-sm` | 16px | Icons in chips and captions. |
| `icon-md` | 24px | Default icon size: nav, list rows, buttons. |
| `icon-lg` | 32px | Icons in dialogs and notification wells. |
| `icon-xl` | 56px | Empty-state illustration icon. |
| `bottom-nav-height` | 72px | Bottom navigation bar height (excluding system inset). |
| `progress-height` | 8px | Default linear progress bar. |
| `score-ring` | 132px | Focus Score ring diameter on Home. |
| `score-ring-stroke` | 12px | Focus Score ring stroke width. |

## Shadows

| Token | Light | Dark | Usage |
|---|---|---|---|
| `shadow-0` | `none` | `none` | Flat: cards on bg in Dark, list rows. |
| `shadow-1` | `0 1px 2px rgba(30, 42, 63, 0.06), 0 1px 3px rgba(30, 42, 63, 0.08)` | `0 1px 2px rgba(0, 0, 0, 0.24)` | Cards and the Focus Score card. Flutter elevation 1. |
| `shadow-2` | `0 2px 6px rgba(30, 42, 63, 0.08), 0 8px 20px rgba(30, 42, 63, 0.08)` | `0 4px 16px rgba(0, 0, 0, 0.32)` | Bottom navigation (cast upward), pressed-and-lifted cards, notification banner. Flutter elevation 3. |
| `shadow-3` | `0 -2px 12px rgba(30, 42, 63, 0.06), 0 16px 40px rgba(30, 42, 63, 0.16)` | `0 16px 40px rgba(0, 0, 0, 0.48)` | Bottom sheets and dialogs. Flutter elevation 6. |

---

# 4. Components

## Button

Three variants, one job each: **primary** for the single action a screen exists for, **secondary** (outlined) for the calm alternative, **text** for dismissive or low-weight actions.

- Props: `variant` (`primary` | `secondary` | `text`), `size` (`md` 52px | `sm` 40px), `icon` / `iconRight` (Phosphor name), `fullWidth`, `loading`, `disabled`, `onClick`, children = label.
- At most one primary per screen or sheet. In sheets and dialogs stack actions vertically, primary on top, all `fullWidth`.
- Labels are sentence case, verb first, 1–4 words: "Start focus", "Give me 5 minutes", "Not now". Never "OK", never all caps.
- The healthier choice gets the primary. Unlock flows: "I'm done for today" is primary, "Give me 5 minutes" is secondary.
- `loading` swaps the leading icon for a spinner and disables the button; keep the label.
- Flutter: `FilledButton` (primary), `OutlinedButton` with `line-strong` 1.5px side (secondary), `TextButton` (text); `minimumSize: Size.fromHeight(52)`, `shape: RoundedRectangleBorder(radius-sm)`.

## Card

The default container on Home, Tasks and Challenges: `surface` fill, `radius-md`, `space-4` padding, `shadow-1`.

- Props: `title`, `trailing` (an icon, caption or chip on the right of the title), `variant` (`default` | `outlined` | `raised`), `onClick` (makes the whole card tappable), children.
- Use `outlined` for secondary information inside a list; `raised` only for a card that floats over other content.
- Stack cards with a `space-3`–`space-4` gap and a `space-5` screen gutter. Never nest a card inside a card.
- Flutter: `Card(elevation: 1, shape: RoundedRectangleBorder(borderRadius: 16), color: surface)`, or a `Container` with `BoxShadow` from `shadow-1`.

## PriorityChip

Shows a task's priority as a colored dot plus a word, so the meaning never rests on color alone.

- Props: `level` (`high` | `medium` | `low`), optional children to override the label.
- Dots use the score inks: high = `score-risk-ink`, medium = `score-moderate-ink`, low = `score-healthy-ink`. The chip itself stays neutral (`surface-sunken` with a `line` border).
- Place it trailing in a task row or under the task title. One priority chip per task.
- Flutter: a `Container` (height 28, `radius-full`) with an 8px `CircleAvatar`-style dot and `label-sm` text.

## AppChip

Represents an installed app in pickers (what to lock, what to limit) and in usage summaries.

- Props: `name`, `initial`, `color` (app avatar fallback), `usage` (e.g. "1h 12m"), `locked`, `selected`, `onClick`.
- In Flutter show the real app icon (from `installed_apps` / `device_apps`) in the 28px avatar with `radius-xs`; the colored initial is only a fallback.
- `selected` uses `primary-soft` fill + `primary` border; also expose it as `aria-pressed` / `Semantics(selected:)`.
- A lock icon (`lock-simple`) marks apps currently blocked by Morning Lock or the daily limit.
- Wrap chips with an 8px gap; 40px height keeps them tappable.

## ScoreBadge

The Focus Score level as a pill: icon + word on a level fill.

- Props: `level` (`healthy` | `moderate` | `risk`) or `score` (level is derived), optional children.
- Healthy = `score-healthy` with white text, Moderate = `score-moderate` with `on-score-moderate` (dark) text, At risk = `score-risk` with white text. White on Tan fails contrast, so Moderate never uses white.
- Words are fixed: "Healthy", "Moderate", "At risk". Icons: `leaf`, `wave-sine`, `warning-circle` (fill).
- Levels from the rounded Focus Score (file 04 §2): 61–100 Healthy, 31–60 Moderate, 0–30 At risk.

## Switch

On/off settings such as Morning Lock, daily-limit reminders and strict mode.

- Props: `checked`, `onChange(next)`, `label`, `description`, `disabled`, `ariaLabel` (when there is no visible label).
- On: `primary` track, `on-primary` thumb. Off: `surface-sunken` track with a 1.5px `line-strong` outline and a `line-strong` thumb, so the off state is visible in both themes.
- The whole row is the tap target (min 48px). Label in `title` at 15px, description in `body`.
- Flutter: `Switch` with `activeTrackColor: primary`, `activeColor: onPrimary`, `inactiveTrackColor: surfaceSunken`, `trackOutlineColor: lineStrong`.

## ProgressBar

Linear progress for daily limits, task completion and challenge streaks.

- Props: `value`, `max` (default 100), `label`, `valueLabel`, `tone` (`primary` | `healthy` | `moderate` | `risk`), `size` (`md` 8px | `sm` 4px).
- Tasks and challenges use `primary`. The daily-limit bar is `primary` until the 80% warning, then `moderate`; at 100% the lock takes over. Never use `risk` on a limit bar (the limit is not a score).
- Gaming Mode ON: two bars, "Games 1h 20m / 3h" and "Other apps 25m / 1h". No bar during baseline.
- Fills use the `*-ink` tokens (readable on both themes); the track is `surface-sunken`.
- Always pair with a text value ("56m of 1h 30m"); tabular numerals.

## FocusScoreCard

The hero of the Dashboard (file 04 §2): score ring with "42 / 100", the level badge, how far the healthy zone is, the recent history and where the estimate came from.

- Props: `score` (0–100, rounded before anything else), `level` (optional, derived), `yesterday`, `avg3`, `estimatedBy` ("Rules" | "ML model v1"), `stats` ([{value, label}] up to 3), `onClick`.
- Levels from the **rounded** score: Healthy 61–100, Moderate 31–60, At risk 0–30. `HEALTHY_FOCUS = 61`.
- Headline: "{61 − score} points to the healthy zone", or "You're in the healthy zone ✓" when healthy. Under it: "Yesterday: 38 · 3-day average: 40". Last line: "Estimated by: Rules".
- Ring: 132px, 12px stroke, track `surface-sunken`, arc in the level's `*-ink` token, round caps, starting at 12 o'clock. Numeral in Fraunces 48, "/ 100" under it.
- The level is always said in words in the badge too, never by ring color alone.
- Shown from day 1, including baseline days (pair with `StatusBanner` baseline).
- Flutter: `CustomPaint` arc or `CircularProgressIndicator(strokeWidth: 12, strokeCap: StrokeCap.round)` in a `SizedBox(132)`, animate with a 600ms ease-out tween.

## BottomNav

Four fixed tabs: Home · Tasks · Challenges · Settings.

- Props: `active` (`home` | `tasks` | `challenges` | `settings`), `onChange(id)`, optional `items`.
- Icons (Phosphor): `house`, `check-square`, `trophy`, `gear-six`. Active tab uses the **fill** weight inside a `primary-soft` pill (56×32) with `primary` icon; inactive tabs use regular weight in `text-muted`. Labels always visible.
- 72px tall plus the system inset, `surface` fill, `shadow-2`.
- Flutter: `NavigationBar(height: 72, indicatorColor: primarySoft, labelBehavior: alwaysShow)` with `PhosphorIconsFill` for `selectedIcon`.

## BottomSheet

For decisions in context: unlock requests, add/edit task, pick apps, set a limit.

- Props: `open`, `title`, `description`, children, `actions` (array of Buttons), `onClose`, `inline` (preview only).
- `surface-raised`, top corners `radius-lg`, `shadow-3`, `scrim` behind, a drag handle, `space-6` padding.
- Title in `headline-md` (Fraunces). Actions stacked full-width, healthiest choice as primary.
- Swipe down or tap the scrim to dismiss, except when an unlock decision is required.
- Flutter: `showModalBottomSheet(isScrollControlled: true, showDragHandle: true, backgroundColor: surfaceRaised, shape: top radius 24)`.

## Dialog

Centered popups for moments that need a full stop: challenge complete, confirm turning off Morning Lock, permissions.

- Examples: Gaming Mode on/off (use the user's real limit: "today that would be 3h"), Focus Mode on/off (explain the 24 h delay), "Looks like you're a gamer 🎮 Turn on Gaming Mode?" (Turn on / No thanks), challenge complete.
- Props: `open`, `icon` (Phosphor name), `tone` (`default` | `risk`), `title`, `body`, `actions`, `inline` (preview only).
- Max width 320px, `radius-lg`, `surface-raised`, `shadow-3`, centered text, icon in a 56px `primary-soft` circle.
- `risk` tone (Caput Mortuum circle) only for destructive confirmations ("Turn off Morning Lock for today?"), never for celebration.
- Prefer a bottom sheet for anything with more than two actions or any input.
- Flutter: `Dialog` with `shape: RoundedRectangleBorder(24)`, custom content column.

## Notification

Two styles: the Android **system** notification and the in-app **banner** (snackbar).

- Props: `variant` (`system` | `banner`), `title`, `body`, `time`, `actions` ([{label, onClick}], system only), `icon` + `actionLabel` + `onAction` (banner).
- System: small icon = the D-ring mark in Tan on a Space Cadet circle (Android small icon must be single-color on transparent: use `dopaguard-monochrome` (only its alpha is used); set `color: #25344F` on the notification). Title states the fact; body says what happens next.
- Banner: Space Cadet fill in both themes, `#F1E9DC` text, Tan icon and action. Auto-dismiss after 4s; one action max.
- Copy: calm, factual, no exclamation marks, no guilt. Contract notifications: wake check "Good morning ☀️ Did you wake up around 8:10?" (Yes / No, set time); app suggestion "You spent 2h 10m on TikTok today. Add it to your limited apps?" (Add / Not now / It's useful); Focus Mode auto-add (OK / It's useful — don't lock it); "You've used 80% of today's time."; "10 minutes of gaming left today."
- Flutter: `flutter_local_notifications` for system; `SnackBar(behavior: floating, backgroundColor: #25344F, shape: radius 12)` for banner.

## Skeleton

Placeholder blocks while usage stats load; match the shape of the content that will appear.

- Props: `width`, `height`, `radius`, `circle`, or `lines` (n text lines, last one 60%).
- `surface-sunken` fill with a soft shimmer (1.4s). Slowed under reduced motion.
- Use for first load of Home, Tasks and Challenges. Show the real layout (score ring circle, badge pill, text lines) rather than generic bars.
- Flutter: `shimmer` package with base `surfaceSunken`, highlight white at 35% (Light) / 6% (Dark).

## Spinner

An indeterminate ring for short waits (under ~2s) and inside buttons.

- Props: `size`, `label` (accessible name, default "Loading").
- 28px, 3px stroke, `primary` arc on a `surface-sunken` track.
- Use for actions (saving, permission checks). For screen loads use Skeleton instead.
- Flutter: `CircularProgressIndicator(strokeWidth: 3, color: primary, backgroundColor: surfaceSunken, strokeCap: StrokeCap.round)`.

## EmptyState

What a screen says when there's nothing yet: no tasks, no active challenge, no usage data.

- Props: `icon` (Phosphor name), `title`, `body`, `action` (one Button, usually primary `sm`).
- 96px `primary-soft` circle with a 48px icon, title in `headline-md`, body in `body` max 280px wide.
- Copy invites a small step: "No tasks yet — Add one small thing to do instead of opening an app." Never shaming ("You have nothing done").
- Examples: Tasks → `check-square`; Challenges → `trophy` "No challenge running"; Usage → `chart-line-up` "We're learning your rhythm — check back tomorrow".

## AppIcon

The DopaGuard mark: a D whose bowl becomes a focus ring (the ring's left half is a faint track). Temporary until the final logo.

- Props: `size`, `shape` (`squircle` | `circle`), `bare` (mark only, no background). `Logo` (mark + "DopaGuard" in Fraunces) and `Mark` are also exported.
- App icon: Tan (`palette-tan`) mark on Space Cadet (`palette-space-cadet`). Never place it on a gradient or photo.
- On light UI use the Space Cadet mark; on dark UI the Tan mark (the bundle's `Mark` follows `primary`).
- Android: adaptive icon background `#25344F` + `dopaguard-adaptive-foreground` (mark sits inside the 66dp safe zone); themed icon from `dopaguard-monochrome`. Play Store: `dopaguard-icon-1024.png`.

## SplashScreen

The launch screen: centered mark, the name in Fraunces, a quiet tagline at the bottom.

- Props: `markSize` (default 96), `tagline` (default "Less scrolling. More you."), `loading`.
- Light: `bg` #F7F2EA with the Space Cadet mark. Dark: `bg` #1A2438 with the Tan mark. No gradients, no animation beyond an optional spinner after 1s.
- Android 12+ only shows the icon on a flat color, so the native splash is mark-only; the Flutter first frame then shows this full layout.
- flutter_native_splash: `color: "#F7F2EA"`, `image: dopaguard-splash-light-288.png`, `color_dark: "#1A2438"`, `image_dark: dopaguard-splash-dark-288.png`, `android_12: { color, color_dark, image, image_dark }` the same.

## Icon

Phosphor icons, one set for the whole app: **regular** weight by default, **fill** for selected/active states.

- Props: `name` (Phosphor name, kebab-case), `weight` (`regular` | `fill` | `bold`), `size` (16 / 24 / 32 / 56 from the `icon-*` tokens), `color`, `label` (only when the icon stands alone and means something).
- Flutter: `phosphor_flutter` — `PhosphorIcon(PhosphorIcons.house())`, active `PhosphorIconsFill.house`.
- Core map: Home `house`, Tasks `check-square`, Challenges `trophy`, Settings `gear-six`, Morning Lock `sun-horizon`, lock `lock-simple`, daily limit `hourglass-medium`, timer `timer`, Focus Score `target`, usage `chart-line-up`, notifications `bell`, healthy `leaf`, at risk `warning-circle`, add `plus`, apps `device-mobile`, night `moon`.
- Icons take `text` or `text-muted`; `primary` only when active. Never mix in Material icons.

## LockScreen

The full-screen overlay shown when a limited app opens while locked (file 04 §8–9, file 05 #8). Calm and kind: it explains, then offers the healthier next step first.

- Props: `variant` (`morning` | `limit`), `appName`, `limit` (min), `focusMode` (shows the Focus Mode tag), `bypassLeft` (3, or 1 in Focus Mode; 0 hides the button and shows "No more unlocks today"), `phase` (`idle` | `countdown`), `seconds`, `onPrimary`, `onBypass`, `onCancel`, children (the limit version embeds `SurveySheet`).
- Morning: "Good morning ☀️" / "Plan your day first — add 3 tasks to unlock {AppName}." → primary **Add tasks**, text **I need it now (N left)**.
- Limit: "You've reached today's limit ({limit} min)." → daily survey → primary **See challenge**.
- Bypass: a 30 s countdown in a 132px ring (same size as the score ring), "Unlocking for 10 minutes", secondary **Cancel**. Cancelling logs `bypass_started`.
- Uses `bg`, never Caput Mortuum or red: a lock is a pause, not a punishment.
- Flutter: rendered by `flutter_overlay_window`; keep it a single `Scaffold` with the same theme.

## SurveySheet

The daily survey content (file 05 #11): the top 2 apps of the day rated in one tap, plus "Is DopaGuard helping?" every 3 days.

- Props: `apps` ([{app, time, value}]), `onAnswer(index, value)`, `askHelping`, `helping`, `onHelping`. `SurveyRow` is exported for single rows.
- Answers: 😊 Useful / 😐 Mixed / 😞 Wasted as a 3-way segmented control (44px tall). Selected = `primary` fill.
- Every row is optional and **Skip** is always visible. Never block the user on the survey.
- Opened as a `BottomSheet` from the 21:30 notification, or embedded in the Limit `LockScreen`.
- The three emoji are the only emoji in the app's controls; they help one-tap answers.

## PermissionCard

One row per Android permission on the Permissions screen (file 05 #4): icon, name, why we need it, and status.

- Props: `icon`, `title`, `description`, `granted`, `onGrant` (opens Android settings).
- Not granted: secondary **Grant** button. Granted: `check-circle` (fill) + "Granted" in `score-healthy-ink`.
- The five: Usage Access `chart-bar`, Accessibility `hand-pointing`, Display over apps `stack`, Notifications `bell`, Battery `battery-charging`.
- Descriptions say what we do and what we don't: "Measure scrolling, never what you read or type." Re-check on `onResume`.

## TaskRow

A task in the Tasks / Day Plan list (file 05 #7): checkbox, title, time · duration, priority chip.

- Props: `title`, `time`, `duration`, `priority` (`high` | `medium` | `low`), `done`, `onToggle(next)`.
- Done: filled `primary` check, title in `text-muted` with a strike-through. Rows are `surface`, `radius-sm`, min 64px tall, 8px apart.
- While fewer than 3 tasks exist on a lock day, show a `StatusBanner`: "Add N more tasks to unlock your apps".
- The **Auto-order with AI** button is a secondary `sm` Button with the `sparkle` icon; the add button is primary `sm` with `plus`.

## StatusBanner

A quiet one-line strip for app-wide state, plus the small Focus Mode tag.

- Props: `variant` (`baseline` | `focus` | `other`), `day` (baseline 1–3), `text`, `icon`.
- Baseline: "Learning your habits — day X of 3" with 3 progress dots (`binoculars` icon). Shown on Home during days 1–3.
- Focus: a `primary` pill with a filled lock and "Focus Mode" (replaces the 🔒 emoji in the contract with the Phosphor `lock-simple` icon so iconography stays consistent).
- Other: "Focus Mode ends tomorrow at 9:15", "Gaming Mode starts tomorrow", "Add 1 more task to unlock your apps".
- `primary-soft` fill, `radius-sm`. Never use score colors here.


---

# 5. Assets

## Logos

The temporary DopaGuard mark (D-ring) until the final logo is designed. All files are fixed-ink SVG/PNG; they do not follow the theme.

- `dopaguard-app-icon.svg` — rounded app icon: Tan `#D5B893` mark on Space Cadet `#25344F`. Docs, store listing art, about screen.
- `dopaguard-app-icon-square.svg` / `dopaguard-icon-1024.png` — full-bleed square for flutter_launcher_icons and the Play Store (512/1024).
- `dopaguard-adaptive-foreground.svg` / `-432.png` — Android adaptive icon foreground (Tan mark, transparent); background color `#25344F`.
- `dopaguard-monochrome.svg` — Android 13 themed icon and notification small icon (alpha only).
- `dopaguard-mark-cadet.svg` — Space Cadet ink, for light surfaces.  `dopaguard-mark-tan.svg` — Tan ink, for dark surfaces.
- `dopaguard-splash-light-288.png` / `dopaguard-splash-dark-288.png` — flutter_native_splash images (Light / Dark).

Keep clear space of half the mark's width on every side. Never recolor outside Space Cadet, Tan, `#F1E9DC` or white.
