# ScoreBadge

The Focus Score level as a pill: icon + word on a level fill.

- Props: `level` (`healthy` | `moderate` | `risk`) or `score` (level is derived), optional children.
- Healthy = `score-healthy` with white text, Moderate = `score-moderate` with `on-score-moderate` (dark) text, At risk = `score-risk` with white text. White on Tan fails contrast, so Moderate never uses white.
- Words are fixed: "Healthy", "Moderate", "At risk". Icons: `leaf`, `wave-sine`, `warning-circle` (fill).
- Levels from the rounded Focus Score (file 04 §2): 61–100 Healthy, 31–60 Moderate, 0–30 At risk.
