# TaskRow

A task in the Tasks / Day Plan list (file 05 #7): checkbox, title, time · duration, priority chip.

- Props: `title`, `time`, `duration`, `priority` (`high` | `medium` | `low`), `done`, `onToggle(next)`.
- Done: filled `primary` check, title in `text-muted` with a strike-through. Rows are `surface`, `radius-sm`, min 64px tall, 8px apart.
- While fewer than 3 tasks exist on a lock day, show a `StatusBanner`: "Add N more tasks to unlock your apps".
- The **Auto-order with AI** button is a secondary `sm` Button with the `sparkle` icon; the add button is primary `sm` with `plus`.
