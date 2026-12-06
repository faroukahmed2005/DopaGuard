# DopaGuard Design System — Summary

Live link (private until shared from the page's Share menu): https://claude.ai/artifact/47NmzxkMcLuovLz1A29J1v
Last updated: 2026-10-20 · Built from: Farouk's brief, file 04 (§2 Focus Score), file 05 (screens), palette image.

## Decisions
| Area | Choice |
|---|---|
| Fonts | Fraunces (display: score numeral, screen/sheet titles) + Inter (everything else) — `google_fonts` |
| Icons | Phosphor (`phosphor_flutter`) — Regular by default, Fill for active/selected |
| Radius | Soft: 8 / 12 (buttons) / 16 (cards) / 24 (sheets, dialogs) / full (chips, switches, bars) |
| Spacing | 4px base: 2, 4, 8, 12, 16, 20 (screen gutter), 24, 32, 40, 48 |
| Elevation | shadow-1 cards · shadow-2 bottom nav/banner · shadow-3 sheets/dialogs (Dark relies on surface → raised) |
| App icon | Temporary "D-ring" monogram: Tan mark on Space Cadet, until the final logo |
| Splash | Mark + "DopaGuard" in Fraunces + "Less scrolling. More you." on bg (Light #F7F2EA / Dark #1A2438) |

## Colors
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

## Focus Score (file 04 §2)
| Level | Score | Badge fill / text | Ink for ring, bar, text (Light / Dark) |
|---|---|---|---|
| Healthy | 61–100 | Slate Gray / white | #617891 / #93A7BE |
| Moderate | 31–60 | Tan / #1E2A3F (white fails) | #8E6D43 / #D5B893 |
| At risk | 0–30 | Caput Mortuum / white | #632024 / #D99896 |

The three "ink" tints are the only colors added beyond the brief, so rings/bars stay visible (WCAG 3:1+). Level comes from the rounded score.

## Type scale
score-xl 56/60 · display 34/40 · headline-lg 28/34 · headline-md 22/28 (Fraunces 600) · title 17/24 · body-lg 16/24 · body 14/20 · label 15/20 · label-sm 13/16 · caption 12/16 · overline 11/16 (Inter). Flutter TextTheme mapping is in README.md.

## Components (23)
Button · Card · PriorityChip · AppChip · ScoreBadge · Switch · ProgressBar · FocusScoreCard · BottomNav · BottomSheet · Dialog · Notification · Skeleton · Spinner · EmptyState · AppIcon · SplashScreen · Icon · LockScreen · SurveySheet · PermissionCard · TaskRow · StatusBanner.
Each has `components/<Name>/README.md` (usage + Flutter notes) and `preview.html` (live React preview used by the page).

## Folder contents
- `README.md` — the full brand book (voice, color, type, spacing, icons, motion, screen patterns, Flutter theme map)
- `tokens.json` — every token with values per theme and a usage note
- `components/` — guidelines, previews, bundle.js / bundle.css (web reference), index.d.ts (props)
- `assets/Logos/` — app icon SVGs, 1024 PNG, adaptive foreground, monochrome, splash PNGs (+ README)
