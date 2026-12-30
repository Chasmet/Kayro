# KAYRO – Google multiplatform candidate 0.1.30 (versionCode 3)

## Identity and distribution

- Public package: `com.sync30.kayro.play`, distinct from the personal APK `com.sync30.kayro`.
- Base: Play 0.1.28 (code 2), confirmed in production on December 30, 2026.
- Existing Play upload secrets, billing SKU, receipt verification, local saves, chapter access and seven languages remain separate from personal APK signing.
- Public AAB: ARM64 and x86_64; Gradle and the existing Godot 4.7 / Android SDK 36 production pipeline.
- The CI validates the final signed bundle, billing permission, native 64-bit binaries and 16 KB ELF LOAD alignment, TV and phone launchers, optional touchscreen/leanback/gamepad features, and a TV banner.
- No direct release to production is performed by CI. Android TV distribution needs a separate Play Console form-factor opt-in, TV screenshot(s), listing/banner, device validation and Google approval.

## Input and display

- Phone portrait / landscape, tablet and foldable resizing: logical 720×1280 or 1600×900, expanded aspect; centered, scrollable menu columns and scroll-follow-focus.
- TV detection uses the Android PackageManager's television/leanback features, selects landscape, lightweight graphics by default, safe-area HUD, and hides touch controls. The TV remote operates menus; a controller is required for 3D gameplay.
- A disconnected sole controller clears held actions and returns TV gameplay to the menu (existing save routine).
- Standard Godot pad bindings: left stick/D-pad move, right stick look, A/Cross jump, X/Square punch, Y/Triangle kick, B/Circle dodge, LB/L1 crouch, RB/R1 sprint, LT/L2 quest/vehicle interaction, RT/R2 power, R3 camera, Select/Back journal, Start menu. Android mappings must be checked on the actual controllers.
- Keyboard/mouse: WASD/ZQSD/arrows movement, Space jump, F punch, T kick, C crouch, Ctrl sprint, Shift dodge, G/E interaction, R power, V view, J journal, Tab profile, Escape menu, right-mouse drag camera.
- TV and desktop keyboard users can navigate menus via focus, without touching the screen. Touch input restores virtual controls on compatible devices.

## Validation

Automated Godot 4.8 headless checks: touch/camera/combat, localization, Play Billing/receipts, multiplatform layout classification, controller actions, controller disconnection, touch fallback and TV no-controller guard.

Physical TV, Chromebook, Android XR and Windows Google Play Games testing remain required. Native AAB must pass CI before upload. PC certification may require the Play Games Input SDK and additional performance/certification work; no Wear OS build is claimed. Local saves are unchanged, not synchronized across separate devices. Real Bluetooth controller models and TV performance are not yet certified.
