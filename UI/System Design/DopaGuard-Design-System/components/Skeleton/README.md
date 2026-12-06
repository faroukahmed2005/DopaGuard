# Skeleton

Placeholder blocks while usage stats load; match the shape of the content that will appear.

- Props: `width`, `height`, `radius`, `circle`, or `lines` (n text lines, last one 60%).
- `surface-sunken` fill with a soft shimmer (1.4s). Slowed under reduced motion.
- Use for first load of Home, Tasks and Challenges. Show the real layout (score ring circle, badge pill, text lines) rather than generic bars.
- Flutter: `shimmer` package with base `surfaceSunken`, highlight white at 35% (Light) / 6% (Dark).
