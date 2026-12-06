# AppChip

Represents an installed app in pickers (what to lock, what to limit) and in usage summaries.

- Props: `name`, `initial`, `color` (app avatar fallback), `usage` (e.g. "1h 12m"), `locked`, `selected`, `onClick`.
- In Flutter show the real app icon (from `installed_apps` / `device_apps`) in the 28px avatar with `radius-xs`; the colored initial is only a fallback.
- `selected` uses `primary-soft` fill + `primary` border; also expose it as `aria-pressed` / `Semantics(selected:)`.
- A lock icon (`lock-simple`) marks apps currently blocked by Morning Lock or the daily limit.
- Wrap chips with an 8px gap; 40px height keeps them tappable.
