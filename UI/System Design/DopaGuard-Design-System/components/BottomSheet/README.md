# BottomSheet

For decisions in context: unlock requests, add/edit task, pick apps, set a limit.

- Props: `open`, `title`, `description`, children, `actions` (array of Buttons), `onClose`, `inline` (preview only).
- `surface-raised`, top corners `radius-lg`, `shadow-3`, `scrim` behind, a drag handle, `space-6` padding.
- Title in `headline-md` (Fraunces). Actions stacked full-width, healthiest choice as primary.
- Swipe down or tap the scrim to dismiss, except when an unlock decision is required.
- Flutter: `showModalBottomSheet(isScrollControlled: true, showDragHandle: true, backgroundColor: surfaceRaised, shape: top radius 24)`.
