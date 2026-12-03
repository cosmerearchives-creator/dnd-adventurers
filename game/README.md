# DnD Adventurers — top-down wilderness survival

The playable gameplay source is a **Godot 4.3 / GDScript** top-down survival prototype. The Android shell embeds a Godot **Web export in an Android WebView** while preserving the Android package and the existing GitHub Releases updater. The repository is not Forests of Hell.

## Run the game locally

Open `game/project.godot` with Godot 4.3 and run the main scene.

- Move with WASD / arrows or the left-side touchscreen drag joystick.
- After Play Wilderness, choose Druid or Archer and select Start Adventure.
- The Druid launches homing firebolts; the Archer fires straight-line arrows after a short bow-draw animation. Unlimited ammunition.
- Fight wolves, goblins, and skeletons in escalating waves; collect cyan XP orbs.
- Leveling pauses gameplay and gives three randomized choices from the eligible upgrade pool.
- Survive 10 minutes to win; Restart Adventure retains the character, and Change Character returns to the chooser. The native MENU button returns to the app's home screen, allowing a fresh choice.

## Implemented upgrades

- Swift Casting: +2.5% attack speed per choice, max +20%.
- Forest Stride: +10% movement speed, max +100%.
- Wild Instinct: +5% dodge, max 25%.
- Twin Flame: one additional firebolt (one-time).
- Ember Seeds: one split firebolt, max five.
- Growing Flame: +5% projectile size, max +35%.
- Wildfire: increasing blast radius, currently uncapped.

## Archer upgrades

- Swift Shot: 2.5% shorter cooldown per choice, max 20%.
- Forest Stride: +10% movement speed per choice, max +100%.
- Evasive Footwork: +5% dodge chance, max 25%.
- Twin Shot: a second simultaneous arrow, once, prioritizing a different enemy.
- Piercing Shot: +1 additional enemy hit per arrow, max +5, full damage to each.
- Ricochet Shot: +1 bounce per selection, max five, to the nearest previously unhit enemy within 200 units, dealing 65% damage after bouncing.
- Heavy Arrows: +5% base damage per choice, max 35%.

Archer starting values: 100 HP, 245 movement speed, 18 damage, 0.55-second attack cooldown, 450-unit target acquisition, 1,000-unit/s arrows, 600-unit arrow travel limit. Ricochets reset that limit. Arrows travel straight, can miss moving targets, and stop at the first enemy unless they have Pierce. Druid target range remains 370; firebolt rules are unchanged. Both characters start fresh at level 1 for each run.

## Graphics and packaging

Each playable character has 96 committed Blender-rendered directional frames (Druid: idle, walk, cast, hit; Archer: idle, walk, shoot, hit). Archer artwork includes a wooden bow and back quiver based on the same female model. The original rigged GLB is kept outside Git; committed PNG frames are enough to build without re-downloading it. The CI release pipeline generates 288 directional enemy frames using `game/tools/render_enemies.py`. The firebolt texture is bundled as `game/assets/firebolt.png`, so release builds do not require a Google Drive model download. Procedural drawing remains as a fallback where sprites are missing; terrain and decorations are procedural. Trees and rocks currently do not block movement.

The GitHub Actions **Publish DnD Adventurers Android** job exports Godot to Web, embeds the files into the Android app, signs the APK with the existing release identity and publishes the APK plus checksum/update metadata to GitHub Releases. The Android app checks for updates. Do not change the package ID or signing identity.

## Validation

Run Python scripts/validate_project.py from the repository root for fast static smoke checks. Run Godot headless --path game --script res://tests/test_archer.gd for Archer/Druid integration checks; CI runs this during release packaging. Those checks verify source contracts and assets but do **not** simulate full gameplay. Test on a physical Android device to verify joystick and WebView input, performance over ten minutes, XP/upgrade behavior, defeat/victory and updates. The README does not claim a complete device test.

## Next work

Add runtime gameplay tests, verify a full ten-minute Android session, collision, improved monster AI, weapon variety, audio/settings and polished touch HUD. Most gameplay currently lives in `game/scripts/wilderness.gd`; break it into focused systems as mechanics expand without changing behavior accidentally.
