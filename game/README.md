# DnD Adventurers — top-down wilderness survival

The playable gameplay source is a **Godot 4.3 / GDScript** top-down survival prototype. The Android shell embeds a Godot **Web export in an Android WebView** while preserving the Android package and the existing GitHub Releases updater. The repository is not Forests of Hell.

## Run the game locally

Open `game/project.godot` with Godot 4.3 and run the main scene.

- Move with WASD / arrows or the left-side touchscreen drag joystick.
- Firebolts automatically target the nearest monster in range.
- Fight wolves, goblins, and skeletons in escalating waves; collect cyan XP orbs.
- Leveling pauses gameplay and gives three randomized choices from the eligible upgrade pool.
- Survive 10 minutes to win; use the result screen's **Restart Adventure** button to try again.

## Implemented upgrades

- Swift Casting: +2.5% attack speed per choice, max +20%.
- Forest Stride: +10% movement speed, max +100%.
- Wild Instinct: +5% dodge, max 25%.
- Twin Flame: one additional firebolt (one-time).
- Ember Seeds: one split firebolt, max five.
- Growing Flame: +5% projectile size, max +35%.
- Wildfire: increasing blast radius, currently uncapped.

## Graphics and packaging

The player has 96 committed Blender-rendered directional frames (idle, walk, cast, hit). The CI release pipeline generates 288 directional enemy frames using `game/tools/render_enemies.py`. The firebolt texture is bundled as `game/assets/firebolt.png`, so release builds do not require a Google Drive model download. Procedural drawing remains as a fallback where sprites are missing; terrain and decorations are procedural. Trees and rocks currently do not block movement.

The GitHub Actions **Publish DnD Adventurers Android** job exports Godot to Web, embeds the files into the Android app, signs the APK with the existing release identity and publishes the APK plus checksum/update metadata to GitHub Releases. The Android app checks for updates. Do not change the package ID or signing identity.

## Validation

Run `python scripts/validate_project.py` from the repository root for fast static smoke checks. Those checks verify source contracts and assets but do **not** simulate full gameplay. Test on a physical Android device to verify joystick and WebView input, performance over ten minutes, XP/upgrade behavior, defeat/victory and updates. The README does not claim a complete device test.

## Next work

Add runtime gameplay tests, verify a full ten-minute Android session, collision, improved monster AI, weapon variety, audio/settings and polished touch HUD. Most gameplay currently lives in `game/scripts/wilderness.gd`; break it into focused systems as mechanics expand without changing behavior accidentally.
