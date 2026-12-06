# Button

Three variants, one job each: **primary** for the single action a screen exists for, **secondary** (outlined) for the calm alternative, **text** for dismissive or low-weight actions.

- Props: `variant` (`primary` | `secondary` | `text`), `size` (`md` 52px | `sm` 40px), `icon` / `iconRight` (Phosphor name), `fullWidth`, `loading`, `disabled`, `onClick`, children = label.
- At most one primary per screen or sheet. In sheets and dialogs stack actions vertically, primary on top, all `fullWidth`.
- Labels are sentence case, verb first, 1–4 words: "Start focus", "Give me 5 minutes", "Not now". Never "OK", never all caps.
- The healthier choice gets the primary. Unlock flows: "I'm done for today" is primary, "Give me 5 minutes" is secondary.
- `loading` swaps the leading icon for a spinner and disables the button; keep the label.
- Flutter: `FilledButton` (primary), `OutlinedButton` with `line-strong` 1.5px side (secondary), `TextButton` (text); `minimumSize: Size.fromHeight(52)`, `shape: RoundedRectangleBorder(radius-sm)`.
