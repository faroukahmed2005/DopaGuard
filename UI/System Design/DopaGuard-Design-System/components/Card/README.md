# Card

The default container on Home, Tasks and Challenges: `surface` fill, `radius-md`, `space-4` padding, `shadow-1`.

- Props: `title`, `trailing` (an icon, caption or chip on the right of the title), `variant` (`default` | `outlined` | `raised`), `onClick` (makes the whole card tappable), children.
- Use `outlined` for secondary information inside a list; `raised` only for a card that floats over other content.
- Stack cards with a `space-3`–`space-4` gap and a `space-5` screen gutter. Never nest a card inside a card.
- Flutter: `Card(elevation: 1, shape: RoundedRectangleBorder(borderRadius: 16), color: surface)`, or a `Container` with `BoxShadow` from `shadow-1`.
