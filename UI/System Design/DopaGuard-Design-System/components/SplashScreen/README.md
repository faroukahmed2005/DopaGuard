# SplashScreen

The launch screen: centered mark, the name in Fraunces, a quiet tagline at the bottom.

- Props: `markSize` (default 96), `tagline` (default "Less scrolling. More you."), `loading`.
- Light: `bg` #F7F2EA with the Space Cadet mark. Dark: `bg` #1A2438 with the Tan mark. No gradients, no animation beyond an optional spinner after 1s.
- Android 12+ only shows the icon on a flat color, so the native splash is mark-only; the Flutter first frame then shows this full layout.
- flutter_native_splash: `color: "#F7F2EA"`, `image: dopaguard-splash-light-288.png`, `color_dark: "#1A2438"`, `image_dark: dopaguard-splash-dark-288.png`, `android_12: { color, color_dark, image, image_dark }` the same.
