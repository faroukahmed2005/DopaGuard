# Spinner

An indeterminate ring for short waits (under ~2s) and inside buttons.

- Props: `size`, `label` (accessible name, default "Loading").
- 28px, 3px stroke, `primary` arc on a `surface-sunken` track.
- Use for actions (saving, permission checks). For screen loads use Skeleton instead.
- Flutter: `CircularProgressIndicator(strokeWidth: 3, color: primary, backgroundColor: surfaceSunken, strokeCap: StrokeCap.round)`.
