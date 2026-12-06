# StatusBanner

A quiet one-line strip for app-wide state, plus the small Focus Mode tag.

- Props: `variant` (`baseline` | `focus` | `other`), `day` (baseline 1–3), `text`, `icon`.
- Baseline: "Learning your habits — day X of 3" with 3 progress dots (`binoculars` icon). Shown on Home during days 1–3.
- Focus: a `primary` pill with a filled lock and "Focus Mode" (replaces the 🔒 emoji in the contract with the Phosphor `lock-simple` icon so iconography stays consistent).
- Other: "Focus Mode ends tomorrow at 9:15", "Gaming Mode starts tomorrow", "Add 1 more task to unlock your apps".
- `primary-soft` fill, `radius-sm`. Never use score colors here.
