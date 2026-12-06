# Dialog

Centered popups for moments that need a full stop: challenge complete, confirm turning off Morning Lock, permissions.

- Examples: Gaming Mode on/off (use the user's real limit: "today that would be 3h"), Focus Mode on/off (explain the 24 h delay), "Looks like you're a gamer 🎮 Turn on Gaming Mode?" (Turn on / No thanks), challenge complete.
- Props: `open`, `icon` (Phosphor name), `tone` (`default` | `risk`), `title`, `body`, `actions`, `inline` (preview only).
- Max width 320px, `radius-lg`, `surface-raised`, `shadow-3`, centered text, icon in a 56px `primary-soft` circle.
- `risk` tone (Caput Mortuum circle) only for destructive confirmations ("Turn off Morning Lock for today?"), never for celebration.
- Prefer a bottom sheet for anything with more than two actions or any input.
- Flutter: `Dialog` with `shape: RoundedRectangleBorder(24)`, custom content column.
