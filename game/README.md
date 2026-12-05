# DnD Adventurers — top-down arena survival

The playable gameplay source is a **Godot 4.3 / GDScript** top-down survival prototype. The Android shell embeds a Godot **Web export in an Android WebView** while preserving the Android package and the existing GitHub Releases updater. The repository is not Forests of Hell.

## Run the game locally

Open `game/project.godot` with Godot 4.3 and run the main scene.

- Move with WASD / arrows or the left-side touchscreen drag joystick.
- From Arena Preparation, choose Wizard or Archer (or the unlocked Ice Witch/Wildheart), select equipment and an unlocked arena floor, then enter.
- The Wizard launches homing firebolts; the Archer fires straight-line arrows after a short bow-draw animation. The Ice Witch does not attack automatically: skating lays down damaging, slowing ice. The locked Wildheart character is prepared for a slower, more powerful rock throw with a small blunt splash. Unlimited ammunition for the two ranged classes.
- Fight wolves, goblins, and skeletons in escalating waves; collect cyan XP orbs.
- Leveling pauses gameplay and gives three randomized choices from the eligible upgrade pool.
- Survive 60 seconds to clear the selected floor; Retry Arena retains the character, and Back to Preparation lets you switch character or floor. The native MENU button returns to the app's home screen, allowing a fresh choice.

## Implemented upgrades

- Swift Casting: +2.5% attack speed per choice, max +20%.
- Forest Stride: +10% movement speed, max +100%.
- Wild Instinct: +5% dodge, max 25%.
- Twin Flame: one additional firebolt (one-time).
- Ember Seeds: one split firebolt, max five.
- Growing Flame: +5% projectile size, max +35%.
- Wildfire: increasing blast radius, currently uncapped.

## Arena Floor 3 population fix and Wildheart setup (v0.3.26)

- **Ironhide population:** The earlier 28% chance on Floor 3 made the armored stone enemies dominate the frantic final 15 seconds. The chance is now **16% during the first 45 seconds** and **4% during the final 15 seconds**, with a hard cap of **three living Ironhides** at any time. When an Ironhide cannot spawn, an ordinary wolf/goblin/skeleton spawns instead; enemy spawn frequency, the one-minute timer, and the final 3x wave cadence are not reduced. Ironhide movement, resistance, stomp and 250-unit throwing range remain unchanged.
- **New fourth character — Wildheart (working name):** The user-supplied **Meshy Crimson Wildheart** GLB has a 28-joint rig with Walking, Running, `_360_Power_Spin_Jump`, and the real **`Female_Crouch_Pick_Throw_Forward`** animation. `game/tools/render_wildheart.py` generates **144 transparent 320×448 sprites**, covering eight facings × idle 1 / walk 8 / crouch pickup-and-throw 8 / hit 1. The original **13,806,412-byte** model is retained outside Git at `Source Models/crimson_wildheart_animated.glb` (SHA256 `1b0a09e191d79b48847f54d7b1f11d1f38192659ab3614243f88aa82e3051638`). Only ~14 MB of sprite PNGs are committed, so Android builds do not fetch or repackage the GLB.
- **Rock throw:** Wildheart's actual pickup-and-throw animation plays over a **1.45s attack cycle** (Wizard/Archer use 0.55s). A visible rock lifts from the ground toward the hand during windup. After about **0.84s**, one physical rock projectile releases at **550 world units/s**, toward the enemy's position at release time; it **does not home**, and the thrower selects enemies within **355 units**. The projectile flies up to **500 units**, uses swept collision to avoid tunneling, and creates a short-lived debris shockwave at impact or max travel.
- **Damage:** **45 blunt damage** to the primary target plus a small **16 blunt damage AoE within 70 units** to other enemies; the primary does not take splash twice. Blunt bypasses Ironhide's 75% piercing/slashing resistance. Optional existing staff items serve as a placeholder **Stone Focus** stat modifier while the model itself throws rocks; shared armor, inventory and equipment saves remain compatible. Physical Soul bonus and level scaling apply to her attack.
- **Run-level upgrade placeholders** (can be revised with the user later): Swift Casting (+2.5% attack speed up to +20%), Forest Stride, Wild Instinct, Stonebreaker (+10% throw damage per choice, capped +50%), and Aftershock (+10 blast radius per choice, max five).
- **Unlock not yet defined:** Wildheart appears as a **LOCKED** fourth character on the existing landing screen. A persistent `wildheart_unlocked` flag and `ArenaProgress.unlock_wildheart()` are implemented and covered by tests, but the user has **not chosen an unlock condition**, so there is **no automatic event that awards her** yet. No claim that she is currently obtainable through normal gameplay. Existing `user://arena_progress_v1.json` reads missing fields as false; saves retain the old schema version and existing progression.
- The new integration suite `game/tests/test_wildheart.gd` checks save roundtrip and locked selection, full directional frames, 1.45-second windup/attack, 45 blunt impact, 16-point single splash, range cutoff, basic rock upgrades, Floor 3 late-phase reduction, and hard three-Ironhide cap. The GitHub signed release pipeline now executes the test and validates the complete sprite bundle.

## Ice Witch and first-death introduction (v0.3.25)

The **Ice Witch is locked until the player dies in an arena run** (a completed 60-second victory or exiting voluntarily does not unlock her). On the first defeat only, all living enemies, corpses and enemy projectiles disappear; the Ice Witch skates in from the right using her **actual Skating animation**, approaches the fallen character, and presents the dialogue **"I see you're struggling. Let me show you how to reach your potential."** Choosing Continue displays **"You have unlocked the Ice Witch"** in the game's existing simple bordered dialogue graphic. View Results then shows the normal defeated-run Soul Fragment rewards. The unlock is saved once as an additional `ice_witch_unlocked` field in **`user://arena_progress_v1.json`**, with existing v1 saves loading as locked by default. There is no achievements screen yet. Once unlocked, Ice Witch joins Wizard and Archer in the landing-screen selector. The legacy inventory and arena saves are unchanged.

- Her actual uploaded **Meshy Violet Astral Enchantress** rigged model (28 bones, textures, Walking/Running/**Skating** clips) is sourced from `Source Models/violet_astral_ice_witch_animated.glb`, SHA256 **`bca150bf2c8dce5efcf0ad81532a10c2157a52b50bcdc7bcab356cf1dac8fe4b`**. Blender 5.3 script `game/tools/render_ice_witch.py` exports **80 transparent 320×448 8-way PNG sprites**, including 8 skating frames per direction, idle and hit. The 12.97 MB original GLB stays outside Git and Android; only the committed sprites ship. The death cutscene initially loads only its needed directional sprites; a playable Ice Witch loads the complete set.
- **Base skating trail:** 245 movement speed, 60-unit wide ice, ice lasts 2 seconds, deals **45 magic/ice damage per second** to enemies standing on it, and slows them by **40%** (60% movement speed). She never fires an automatic projectile. Equippable staffs function as magical **Ice Focus** equipment and scale her ice DPS; armor works normally. The Soul magic power bonus scales ice damage by current in-run level.
- **Ice Cold I:** enemies remain slowed for 2 seconds after exiting ice. **Ice Cold II:** applies separate **12 DPS frostbite** for 2 seconds after leaving (also active on ice). **Ice Cold III:** an enemy killed by her ice or frostbite shatters in a **50 damage, 90-unit radius ice explosion**; explosion deaths do not chain-shatter.
- **Slice of Ice:** +15 trail width per selection, up to 5 upgrades (maximum width 135).
- **Permanent Ice:** +0.5 seconds trail lifetime per selection, up to 5 upgrades (maximum lifetime 4.5 seconds).
- **StalagmICE:** spikes emerge from ice **1 second after creation**, dealing **60 magic damage** in their eruption area, once per patch. Five upgrade levels yield cooldowns **3.00, 2.55, 2.10, 1.65, 1.20 seconds** respectively. Only one spike can erupt per cooldown.
- **Forest Stride** and **Evasive Footwork** also remain available in the Ice Witch level-up pool for mobility/survival. Only one application of the base ice DOT/slow occurs per enemy regardless of overlapping patches. Ice patches expire automatically and the game caps them at **150 nodes** for mobile performance. The Ice Witch has no normal ranged attack.
- **Ironhide range adjustment:** Rock throw initiation range is reduced from **500 to 250 world units**. Ironhide walks to a **190-unit stopping distance** so it can still attack. Its other combat stats, stomp animation, rock damage, projectile speed and piercing/slashing defense remain unchanged.
- New `game/tests/test_ice_witch.gd` checks first-death unlock, persistent save, emptying the arena, the skate-in and exact dialogues, character selection, no autoattack, ice DPS and slow, chill/frostbite, kill shatter, wide/long trail, five spike cooldown tiers and the half-range rock throw. Existing integration tests continue to pass.

## Archer upgrades

- Swift Shot: 2.5% shorter cooldown per choice, max 20%.
- Forest Stride: +10% movement speed per choice, max +100%.
- Evasive Footwork: +5% dodge chance, max 25%.
- Twin Shot: a second simultaneous arrow, once, prioritizing a different enemy.
- Piercing Shot: +1 additional enemy hit per arrow, max +5, full damage to each.
- Ricochet Shot: +1 bounce per selection, max five, to the nearest previously unhit enemy within 200 units, dealing 65% damage after bouncing.
- Heavy Arrows: +5% base damage per choice, max 35%.

Archer starting values: 100 HP, 245 movement speed, 18 damage, 0.55-second attack cooldown, 450-unit target acquisition, 1,000-unit/s arrows, 600-unit arrow travel limit. Ricochets reset that limit. Arrows travel straight, can miss moving targets, and stop at the first enemy unless they have Pierce. Wizard target range remains 370; firebolt rules are unchanged. All playable characters start fresh at level 1 for each run.

## Shared equipment and loot (v0.3.16)

- Each kill has a 5% equipment drop chance. Of drops, 50% armor, 25% bows, 25% staffs. Rarity distribution: common 60%, uncommon 25%, rare 10%, epic 4%, legendary 1%.
- Five rarities grant weapon damage +10/+20/+35/+50/+75%, or armor damage reduction 5/10/15/20/30%. Wizard equips staffs; Archer equips bows; both share armor. Starting equipment always available.
- Each weapon/armor rarity combination is a single collectible item (15 total); duplicate pickups are discarded and counted. Items drop on the ground with rarity-colored markers, remain until the run ends, and are collected within the XP pickup radius (44 units).
- Collection saves immediately to `user://equipment_v1.json`, independent of runs. Each character remembers its weapon/armor loadout; level and upgrades reset to level 1 each run, without loss of equipment.
- Native **Shared Inventory** opens a read-only collection of every owned bow, staff and armor, with the wilderness and combat HUD hidden. **Back to Main Menu** returns to the Android home screen. **Play Wilderness** opens the **Prepare Your Adventure** GUI to select Wizard or Archer, inspect stats, and **Choose Weapon & Armor**; the equipment screen's **Done** button returns to character preparation. Re-equipping mid-run is not supported; Restart retains the loadout. End screens show collected loot and duplicates.
- Saves reside in app-local persistent storage and are not cloud-synced between devices. Uninstalling the app or clearing its app data can erase inventory; installing updates normally preserves it. Loot appearance does not alter character art.
- The integration test `game/tests/test_equipment.gd` checks acquisition, duplicates, persistent loadouts, weapon bonuses, pickup tracking and Archer/Wizard compatibility.

## Arena Floor 3 — Ironhide Valkyrie (v0.3.23)

- Clearing **Arena Floor 2** unlocks **Floor 3**, preserving earlier progress in the existing `user://arena_progress_v1.json` save. Floor 3 is selectable through the existing **Choose Arena** button and lasts 60 seconds; it keeps Floor 2's opening 1.5x spawn cadence and final-15-second 3x spawn cadence.
- The **Ironhide Valkyrie** is an additional Floor-3-only enemy (28% of spawn rolls) alongside the existing enemies. It walks at **38 world units/second**, compared with 72 for the Skeleton. It has 115 HP and **75% resistance to piercing and slashing** (Archer arrows deal piercing damage, including piercing and bouncing upgrades). **Blunt attacks ignore this resistance**, as do the Wizard's firebolts, splits and explosions. The new Ice Witch is added separately; Wizard/Archer save data remains compatible.
- At ranges of up to 250 world units it stops to perform a stomp (the source animation named `Step_in_High_Kick` is used for the stepping impact). A **rock is summoned at the impact frame**, travels toward the player's position when launched at 360 units/second, and deals 19 damage before armor mitigation if it hits. The rock does not home after launch; the player can move aside or dodge, and rocks have a finite lifetime. Stomps are limited to one per 2.6 seconds per Ironhide.
- The uploaded GLB is retained locally, not committed or packaged: `Source Models/ironhide_valkyrie_animated.glb` SHA256 `80cb56b754dd83050d776fbf5c98b2f414851d712dc517dbb4cf0923092f2fa5`. The model includes a 70-joint rig and embedded textures, Walking/Running/Step_in_High_Kick animations. `game/tools/render_ironhide.py` generated **96 transparent 192×240 sprites** covering eight directions and walking, stomp, hit and death poses. Only these ~2.8 MB PNGs ship; the extra sprites are loaded into memory only when entering Floor 3.
- New regression `game/tests/test_ironhide.gd` checks Floor-3 unlock, selection and Floor-2 exclusivity; physical resistance vs magic, slow walking, stomp wind-up timing, launched-rock collision/dodge, and arena pacing. Existing tests and progress rules remain.

## Soul Level panel layout fix (v0.3.22)

Android portrait preparation now stacks Soul Level, available fragments/next cost, and next bonus on separate lines beside the Level Up button. The panel is taller so text and button hit targets do not overlap. The inventory UI test checks the label and button rectangles; arena and Soul mechanics and save formats are unchanged.

## Arena floors and persistent Soul progression (v0.3.21)

- **Floor 1:** exactly 60 seconds in the existing wilderness, standard enemy spawn cadence for the first 45 seconds, then **3x enemy spawn rate** during the final 15 seconds. Clearing Floor 1 permanently unlocks Floor 2.
- **Floor 2:** same area, enemies and gameplay, with **1.5x** the standard spawn cadence for 45 seconds and **3x** during the final 15 seconds. Unlocked floors can be switched from **Choose Arena** on the landing screen. Both floors are replayable. Spawn rates remain subject to the existing simultaneous-enemy cap.
- Soul Fragments are earned per run, including repeats: survive **20 seconds = 1**, **40 seconds = 2**, **60 seconds = 3** fragments total for that run. Rewards are banked upon defeat, victory or voluntarily returning to preparation. No rewards below 20 seconds.
- Soul Fragments and arena unlocks are persisted in **`user://arena_progress_v1.json`**, separate from unchanged equipment save **`user://equipment_v1.json`**. Installing updates preserves both files under normal conditions; clearing app data or uninstalling can erase local saves.
- Soul Level purchases cost **10, 15, 20, 25** fragments for the first four levels. Each unlocks a distinct permanent passive in order: **HP, armor class, physical power, magic power**. The user has only defined four bonuses, so purchases stop at Soul Level 4 pending further rules.
- Each unlocked bonus grants **+0.1% multiplied by the character's current level within that run**. For example, a character at run level 5 receives +0.5% on each unlocked stat, regardless of Soul Level beyond that stat's unlock. HP and physical/magic attack update on run-level increases. The existing game models armor as damage reduction, not D&D attack-roll AC, so its Armor Class bonus is implemented as additional damage reduction.
- Every arena entry begins with a **level-one** Wizard, Archer or unlocked Ice Witch; in-run level-ups and weapon/armor equipment work as before. **Wizard** is the new player-facing name for the prior Druid; the save/autoload code retains its internal key `druid` so older loadouts and loot are not lost.

## Graphics and packaging

Wizard and Archer each have 96 committed transparent 320x448 Blender-rendered directional frames (Wizard: idle, walk, cast, hit; Archer: idle, walk, shoot, hit). Since v0.3.20 the Archer uses the user's **Meshy Amazonian Archer** instead of the original earlier female model. Its 75-bone Mixamo-style rig and textured mesh/quiver are retained. Blender uses the supplied Walking clip and makes two bow-shooting poses plus a fitted procedural bow/arrow because the GLB has Walking and Running clips but no shoot clip. The Archer artwork remains unchanged from v0.3.20. The Archer's exact source GLB is saved locally at `Source Models/amazonian_archer_animated.glb` (SHA256 `cc30f21bde75cfa5a83cf72f79d5303d00002e0c9675d7c42adb60c270b06ac1`) and backed up outside Git; run `game/tools/render_archer.py` using Blender 5.3 to regenerate the sprites. Source GLBs stay outside Git and are not packaged into Android. All committed PNG frames are sufficient for CI builds without re-downloading large model assets. Since v0.3.21, the Wizard uses the uploaded **Meshy Amethyst Arcana Mistress** rigged GLB, its embedded original staff and textures, and the supplied Walking animation. The GLB has no casting animation, so `game/tools/render_wizard.py` produces two casting poses. Its high-resolution source is stored locally at `Source Models/amethyst_arcana_wizard_animated.glb` (SHA256 `4edc8c3050e1de4ba8d26fa184ea9aee0168c358ce8c4b526bebf028bc1e256c`). All 96 Wizard frames are committed, and the large GLB remains outside Git and Android. The Archer renderer/model is unchanged. The CI release pipeline generates 288 original directional enemy frames plus 96 committed Ironhide Valkyrie frames (384 total) using `game/tools/render_enemies.py`. The firebolt texture is bundled as `game/assets/firebolt.png`, so release builds do not require a Google Drive model download. Procedural drawing remains as a fallback where sprites are missing; terrain and decorations are procedural. Trees and rocks currently do not block movement.

The GitHub Actions **Publish DnD Adventurers Android** job exports Godot to Web, embeds the files into the Android app, signs the APK with the existing release identity and publishes the APK plus checksum/update metadata to GitHub Releases. The Android app checks for updates. Do not change the package ID or signing identity.

## Level-up UI fix (v0.3.18)

The v0.3.17 full-screen character-selection parent remained active after entering combat and intercepted upgrade-button taps. Its mouse filter now ignores input so the level-up panel receives clicks while gameplay is paused. The `test_level_up_input.gd` regression suite taps each character's upgrade choices, including two consecutive levels. Actual touchscreen verification remains necessary after updating the APK.

## Validation

Run Python scripts/validate_project.py from the repository root for fast static smoke checks. Run Godot headless --path game --script res://tests/test_archer.gd, res://tests/test_equipment.gd, res://tests/test_inventory_ui.gd, res://tests/test_level_up_input.gd, res://tests/test_arena_progress.gd, res://tests/test_ironhide.gd, res://tests/test_ice_witch.gd and res://tests/test_wildheart.gd (each in a separate run) for combat, persistent equipment, clickable inventory UI and upgrade-button input checks; CI runs all eight during release packaging. Those checks verify source contracts and assets but do **not** simulate full gameplay. Test on a physical Android device to verify joystick and WebView input, performance during full one-minute runs, XP/upgrade behavior, defeat/victory and updates. The README does not claim a complete device test.

## Next work

Add runtime gameplay tests, verify complete one-minute arena sessions, collision, improved monster AI, weapon variety, audio/settings and polished touch HUD. Most gameplay currently lives in `game/scripts/wilderness.gd`; break it into focused systems as mechanics expand without changing behavior accidentally.
