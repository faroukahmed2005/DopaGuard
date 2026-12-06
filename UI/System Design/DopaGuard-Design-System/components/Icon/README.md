# Icon

Phosphor icons, one set for the whole app: **regular** weight by default, **fill** for selected/active states.

- Props: `name` (Phosphor name, kebab-case), `weight` (`regular` | `fill` | `bold`), `size` (16 / 24 / 32 / 56 from the `icon-*` tokens), `color`, `label` (only when the icon stands alone and means something).
- Flutter: `phosphor_flutter` — `PhosphorIcon(PhosphorIcons.house())`, active `PhosphorIconsFill.house`.
- Core map: Home `house`, Tasks `check-square`, Challenges `trophy`, Settings `gear-six`, Morning Lock `sun-horizon`, lock `lock-simple`, daily limit `hourglass-medium`, timer `timer`, Focus Score `target`, usage `chart-line-up`, notifications `bell`, healthy `leaf`, at risk `warning-circle`, add `plus`, apps `device-mobile`, night `moon`.
- Icons take `text` or `text-muted`; `primary` only when active. Never mix in Material icons.
