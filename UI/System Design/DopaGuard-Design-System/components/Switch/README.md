# Switch

On/off settings such as Morning Lock, daily-limit reminders and strict mode.

- Props: `checked`, `onChange(next)`, `label`, `description`, `disabled`, `ariaLabel` (when there is no visible label).
- On: `primary` track, `on-primary` thumb. Off: `surface-sunken` track with a 1.5px `line-strong` outline and a `line-strong` thumb, so the off state is visible in both themes.
- The whole row is the tap target (min 48px). Label in `title` at 15px, description in `body`.
- Flutter: `Switch` with `activeTrackColor: primary`, `activeColor: onPrimary`, `inactiveTrackColor: surfaceSunken`, `trackOutlineColor: lineStrong`.
