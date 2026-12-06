# BottomNav

Four fixed tabs: Home · Tasks · Challenges · Settings.

- Props: `active` (`home` | `tasks` | `challenges` | `settings`), `onChange(id)`, optional `items`.
- Icons (Phosphor): `house`, `check-square`, `trophy`, `gear-six`. Active tab uses the **fill** weight inside a `primary-soft` pill (56×32) with `primary` icon; inactive tabs use regular weight in `text-muted`. Labels always visible.
- 72px tall plus the system inset, `surface` fill, `shadow-2`.
- Flutter: `NavigationBar(height: 72, indicatorColor: primarySoft, labelBehavior: alwaysShow)` with `PhosphorIconsFill` for `selectedIcon`.
