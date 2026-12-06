# PermissionCard

One row per Android permission on the Permissions screen (file 05 #4): icon, name, why we need it, and status.

- Props: `icon`, `title`, `description`, `granted`, `onGrant` (opens Android settings).
- Not granted: secondary **Grant** button. Granted: `check-circle` (fill) + "Granted" in `score-healthy-ink`.
- The five: Usage Access `chart-bar`, Accessibility `hand-pointing`, Display over apps `stack`, Notifications `bell`, Battery `battery-charging`.
- Descriptions say what we do and what we don't: "Measure scrolling, never what you read or type." Re-check on `onResume`.
