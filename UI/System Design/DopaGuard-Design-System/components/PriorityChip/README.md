# PriorityChip

Shows a task's priority as a colored dot plus a word, so the meaning never rests on color alone.

- Props: `level` (`high` | `medium` | `low`), optional children to override the label.
- Dots use the score inks: high = `score-risk-ink`, medium = `score-moderate-ink`, low = `score-healthy-ink`. The chip itself stays neutral (`surface-sunken` with a `line` border).
- Place it trailing in a task row or under the task title. One priority chip per task.
- Flutter: a `Container` (height 28, `radius-full`) with an 8px `CircleAvatar`-style dot and `label-sm` text.
