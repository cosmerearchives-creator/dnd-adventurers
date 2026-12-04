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

## Shared equipment and loot (v0.3.16)

- Each kill has a 5% equipment drop chance. Of drops, 50% armor, 25% bows, 25% staffs. Rarity distribution: common 60%, uncommon 25%, rare 10%, epic 4%, legendary 1%.
- Five rarities grant weapon damage +10/+20/+35/+50/+75%, or armor damage reduction 5/10/15/20/30%. Druid equips staffs; Archer equips bows; both share armor. Starting equipment always available.
- Each weapon/armor rarity combination is a single collectible item (15 total); duplicate pickups are discarded and counted. Items drop on the ground with rarity-colored markers, remain until the run ends, and are collected within the XP pickup radius (44 units).
- Collection saves immediately to `user://equipment_v1.json`, independent of runs. Each character remembers its weapon/armor loadout; level and upgrades reset to level 1 each run, without loss of equipment.
- Native **Shared Inventory** opens a read-only collection of every owned bow, staff and armor, with the wilderness and combat HUD hidden. **Back to Main Menu** returns to the Android home screen. **Play Wilderness** opens the **Prepare Your Adventure** GUI to select Druid or Archer, inspect stats, and **Choose Weapon & Armor**; the equipment screen's **Done** button returns to character preparation. Re-equipping mid-run is not supported; Restart retains the loadout. End screens show collected loot and duplicates.
- Saves reside in app-local persistent storage and are not cloud-synced between devices. Uninstalling the app or clearing its app data can erase inventory; installing updates normally preserves it. Loot appearance does not alter character art.
- The integration test `game/tests/test_equipment.gd` checks acquisition, duplicates, persistent loadouts, weapon bonuses, pickup tracking and Archer/Druid compatibility.

## Graphics and packaging

Each playable character has 96 committed transparent 320x448 Blender-rendered directional frames (Druid: idle, walk, cast, hit; Archer: idle, walk, shoot, hit). Since v0.3.20 the Archer uses the user's **Meshy Amazonian Archer** instead of the original Druid/female model. Its 75-bone Mixamo-style rig and textured mesh/quiver are retained. Blender uses the supplied Walking clip and makes two bow-shooting poses plus a fitted procedural bow/arrow because the GLB has Walking and Running clips but no shoot clip. The Druid artwork was not modified. The Archer's exact source GLB is saved locally at `Source Models/amazonian_archer_animated.glb` (SHA256 `cc30f21bde75cfa5a83cf72f79d5303d00002e0c9675d7c42adb60c270b06ac1`) and backed up outside Git; run `game/tools/render_archer.py` using Blender 5.3 to regenerate the sprites. Source GLBs stay outside Git and are not packaged into Android. All committed PNG frames are sufficient for CI builds without re-downloading large model assets. The CI release pipeline generates 288 directional enemy frames using `game/tools/render_enemies.py`. The firebolt texture is bundled as `game/assets/firebolt.png`, so release builds do not require a Google Drive model download. Procedural drawing remains as a fallback where sprites are missing; terrain and decorations are procedural. Trees and rocks currently do not block movement.

The GitHub Actions **Publish DnD Adventurers Android** job exports Godot to Web, embeds the files into the Android app, signs the APK with the existing release identity and publishes the APK plus checksum/update metadata to GitHub Releases. The Android app checks for updates. Do not change the package ID or signing identity.

## Level-up UI fix (v0.3.18)

The v0.3.17 full-screen character-selection parent remained active after entering combat and intercepted upgrade-button taps. Its mouse filter now ignores input so the level-up panel receives clicks while gameplay is paused. The `test_level_up_input.gd` regression suite taps each character's upgrade choices, including two consecutive levels. Actual touchscreen verification remains necessary after updating the APK.

## Validation

Run Python scripts/validate_project.py from the repository root for fast static smoke checks. Run Godot headless --path game --script res://tests/test_archer.gd, res://tests/test_equipment.gd, res://tests/test_inventory_ui.gd and res://tests/test_level_up_input.gd (each in a separate run) for combat, persistent equipment, clickable inventory UI and upgrade-button input checks; CI runs all four during release packaging. Those checks verify source contracts and assets but do **not** simulate full gameplay. Test on a physical Android device to verify joystick and WebView input, performance over ten minutes, XP/upgrade behavior, defeat/victory and updates. The README does not claim a complete device test.

## Next work

Add runtime gameplay tests, verify a full ten-minute Android session, collision, improved monster AI, weapon variety, audio/settings and polished touch HUD. Most gameplay currently lives in `game/scripts/wilderness.gd`; break it into focused systems as mechanics expand without changing behavior accidentally.
