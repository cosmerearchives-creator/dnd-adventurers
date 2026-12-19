# Kickin' Chitin — agent guide (formerly Cinder Circle; the local folder `D:\Cinder Circle` and the GitHub repo `dnd-adventurers` keep their old names)

An original co-op wizard arena game (PvE), in the genre of MageQuit: do not copy that game's names, characters, art, spells, levels or music.

It replaced Stickman Swordsman, Shooter & Sorcerer (history up to v0.3.1). It is **not** Forests of Hell / The Amnesia Dimension.

- Local folder: `D:\Cinder Circle`
- GitHub: https://github.com/cosmerearchives-creator/dnd-adventurers (branch `main`). The repository name is historical; the Android updater downloads from its releases.

## The game
- Top-down 2D, landscape. In Arena, three wizards (player plus two computer allies) against nine rounds of monsters, rival wizards and two bosses.
- Eleven elements, shown in game as Ember (`fire`, bug: Moth), Static (`plasma`, bug: Cicada), Charge (`beetle`, bug: Beetle), Silk (`spider`, bug: Spider), Ambush (`grass`, bug: Mantis), Glow (`firefly`, bug: Firefly), Gale (`air`), Burrow (`earth`), Swarm (`ant`, bug: Ant), Tide (`crab`, bug: Crab) and Venom (`wasp`, bug: Wasp); the code keys are unchanged (fire: burn damage over time, plasma: wide damage rolls, firefly: heals while it hurts, grass: heavy hits, leaf cloak and finishing blows, air: little damage and big shoves, earth: slow, tough and hard-hitting), each a kit of seven slots: primary, secondary, melee, movement, utility, ultimate and a defensive of its own (the shared Ward is only a fallback; Duel still uses it). Abilities are drafted at the start of a run as a race: for each of the seven slots the player and two allies each grab a different element's version (first to pick keeps it), so kits mix elements. Each Arena run and duel draws three of the eight elements (`Data.draw_pool`); rivals use the same three. The ally race can be turned off on the title screen (`Game.data.race`): you then choose without a timer and allies share what is left. The Practice Range offers all eight. Two modes. Arena: nine rounds; before each round the team races for the slots in `Data.ARENA_PICKS` (round 1 primary and movement, then one a round up to the ultimate in round 6, none in rounds 7-9); your side also gets +3.5% damage per round. Adventure (`arena.adventure`): single player, about an hour a run, every run starts fresh (`game/run.gd`, saved in `Game.data.adventure`). You choose the Beetle, Mantis or Pill Bug and have only its primary; rival bugs leave three parts to choose from, which lock that slot for the run; XP cracks your shell and you molt (`molt.gd`), choosing which of three body parts grows (ability max level 5); one spare shell is a second chance. The world is one large map, the Bloom, explored freely; three petals from its major sites open the boss's den. See `design/adventure-progression.md`. Ability level: +20% damage/healing and -6% recharge per level above 1. Every attack starts at the caster and goes along the facing direction. Holding a controller trigger (or Z/C) bends your shots in flight.
- Walking is aiming: the body turns (smoothly, `TURN_RATE`) toward the way you walk (`Arena.TURN_RATE` 5, slow on purpose so precise angles are possible) and attacks fly that way; holding Ctrl with WASD turns at `FINE_TURN` without walking (`Actor.turn_only`); there is no separate aim stick or mouse aim. Phone: left stick (left 45% of the screen) walks. Big attack button: tap = primary, hold and swipe = right secondary, down melee, left utility, up ultimate; small buttons for movement and shield. PC: WASD, LMB primary, E secondary, RMB melee, Space movement, Q utility, F ultimate, Shift shield, Z/C bend shots, Esc pauses. Controller: left stick, A primary, X secondary, B melee, LB movement, D-pad up utility, Y ultimate, RB shield (defensive); triggers bend shots, Start pauses. Molt: R, D-pad down or the on-screen button. Every menu must work on a controller (focus via `UI.focus_first`, A accepts, B backs out).
- Practice Range (title menu): `practice.gd`, pick an element and read every ability; enemies do not fight back until spawned, player cannot die, dummies heal and return home.
- Planned: online co-op so two friends can take over the ally wizards (Android and Windows together). Controllers only set `move` and `casts` on an actor; keep it that way so a network controller can slot in. Not built yet.

## Layout (`game/`)
- `run.gd` an Adventure run's rules, `molt.gd` the molt screen, `partpicker.gd` the choice of parts.
- `practice.gd` practice range menu, `layer.gd` slow-redraw scenery layers.
- `data.gd` elements, abilities, monsters, rounds (tune balance here).
- `arena.gd` one round: simulation, spells, local controls. `brain.gd` computer control. `actor.gd` wizard/monster state.
- `art.gd` all drawing, `hud.gd` in-round HUD, `main.gd` menus and run flow, `game.gd` autoload (save, theme, synthesised sounds).
- No image or audio assets: everything is generated in code.
- `app/` Android WebView wrapper with the GitHub auto-updater (`GitHubUpdates.java`). Keep the updater working.

## Working with several chats
- Topic chats (maps, adventure, art, ...) each work on their own branch (own worktree if they run at the same time), commit there, and report: branch name, what changed, which tests ran.
- A topic chat never bumps the version, never pushes to `main`, never publishes. One release chat merges the branches the user names into `cinder-circle`, runs the tests, bumps the version, pushes and checks the build.
- Merging branches and publishing each need the user's say-so.
- Design notes for later work (for example the planned Adventure progression overhaul) go in `design/` in the repo, so any chat can read the intent: see `design/adventure-progression.md`.

## Title, logo and icons
- `game/logo.gd` draws the title logo in code (KICKIN' / CHITIN, a millipede curling out of the C's tail as an S; `icon_mode` draws just the C and millipede). `game/titlescene.gd` is the animated cave behind the title menu: a still layer painted once and a living layer (embers, wind, fireflies, parade of bugs, monsters, plus a code-drawn ant, wasp and crab). The live layer must sit above the still one.
- `game/icon.png`, `game/splash.png` (boot splash, set in `project.godot`) and the Android icon `app/src/main/res/drawable/kickin_icon.png` are rendered by `godot --path game -- --makeart` (writes to `user://`); `-- --logoshots` renders the logo. `.import` files are gitignored; CI imports the PNGs before exporting. The Windows exe's file icon is still the default (would need rcedit).

## Drafting, defensives and the Ant (branch `creatures`)
- Seven slots are all drafted. Arena: `Data.ARENA_PICKS` lists the slots raced for each round: round 1 primary and movement, then secondary, melee, utility, defensive, ultimate (rounds 2-6), nothing in rounds 7-9. No repeat picks, so no Arena levelling. Duel still uses the shared Ward. In Adventure all seven are won as parts from rivals (`Run.roll`), the defensive included; there is no race there. Only `Run.unlocked()` bugs turn up (Beetle, Mantis, Pill Bug until unlocks are decided).
- Defensives (slot 6, kind `shield` with a twist: `thorns`, `heal`, `push`, `slow`) are one per element; the Ant's is `ant_ring` (kind `ringguard`: circling ants each with their own hp, `Actor.ring`, holes where one fell).
- Ant abilities mostly send small ants: shots with `ants`/`home` (curve towards a foe, `Arena._ant_shots`, `_make_ant`, `_ant_target`); melee `mark` (marked foes take 25% more and draw the ants); dash `leave`; ultimate `swarm`. Errand Ant (`errand`): a summoned `kind: "errand"` actor wearing the summoner's melee part (`Bugs.errand_parts`), strikes once then burrows; cannot be hurt, ignored by win/lose and the HUD. Checks: `--headless -- --errandtest`.
- Crab (Tide): Brine Spray (`fan`, `slow`), Clamp Throw (negative `kb` drags the foe to you), Crushing Pinch (`root`, `crack` strips shields and ant rings), Sidestep (dash with `side`: scuttles across and keeps `facing`), Tide Pool (kind `pool`, zone `tide`: slows foes, hastes your side), Tidal Surge (a wide piercing `wave` shot) and Raised Claws (kind `counter`): windup 0.25 s, then a 0.17 s perfect window, then a 1.2 s hold; one catch per cast. Shots are turned round (`_catch_shot`), other blows return their damage to the attacker (`_catch_hit`); a perfect catch returns 1.5x damage and resets the recharge. Strong boss blows (warden, Ember Queen) are only returned by a perfect catch, capped at the catcher's ultimate damage (`_counter_cap`). Check with `--headless -- --countertest`.
- Wasp (Venom): everything stacks venom (`Arena.envenom`: up to 5 stacks, each hurts over time, refreshed by each new sting for 5 s). Stinger Dart and Venom Barb (shots with `venom`), Sting (melee, `per_stack` bonus damage per stack already in the foe), Dive Strike (dash `ram` with `venom`), Toxic Cloud (kind `cloud`, zone `toxic`: +1 stack per 0.6 s to foes inside), Lethal Dose (kind `dose`: every foe in range goes to 5 stacks and takes a burst) and Wing Blur (kind `dodge`: untouchable for 0.8 s, shots pass through). Check with `--headless -- --venomtest`.
- The Practice menu's element rows are at the width limit with eight elements; a ninth needs the kit row and options to wrap.
- Mantis (Ambush, `grass`) is the heavy hitter with no healing: Scythe Flick (piercing shot), Crescent Cut (wide piercing `wave`), Raptor Strike (melee, `execute`: +60% against foes under 40% health), Pounce (dash `ram`), Leaf Mimic (kind `cloak`: `Actor.cloak_t`, foes do not target it beyond 95 px, and the next attack out of hiding does 1.6x), Death Spin (`nova`) and Raised Scythes (shield with `thorns`). The healing kit moved to the Firefly (Glow, `firefly`, hp 100, speed 190, damage 0.8), which keeps the old ability ids (`thorn_shot`, `seed_bomb`, `vine_whip`, `vine_vault`, `bloom`, `overgrowth`, `spore_cloak`) with new names. Check with `--headless -- --mantistest`. 
- Beetle and Spider were split from Ember and Static the same way: the key `fire` is Ember on the Moth and `plasma` is Static on the Cicada (old kits and ability ids unchanged), while the new keys `beetle` (Charge: Dung Pellet, Dung Roller, Horn Toss, Rhino Charge, Wing-Case Flare, Titan Slam, Hardened Elytra) and `spider` (Silk: Silk Shot with `slow`, Web Snare shot with `root`, Fang Bite, Web Swing, Web Trap kind `web` zone `web`, Silk Cocoon kind `cocoon`, Sticky Silk shield with `snare`) hold the new kits. Adventure's starters are `Data.STARTERS` = beetle, grass, earth. The Practice menu's rows are flow containers so more elements wrap.
- Practice menu: the kit as a bar (click a slot, then pick which element's version goes in it) with a description and demonstration of the hovered option. A new element is one more option button per slot.

## Hard constraints
- Don't change the application ID `com.silverlight.kickinchitin`, the signing setup, or the release asset names (`kickin-chitin.apk`, `update.json`, `KickinChitin-Windows.zip`): installed copies would stop updating. (They were renamed once, at 1.7.1, from `com.silverlight.dndadventurers` and `dnd-adventurers.apk`; that release needed a fresh install.)
- CI exports with **Godot 4.3**. Don't use newer features. Avoid `:=` where the value comes from an untyped Dictionary.
- Never commit credentials or keystores.

## Testing
Godot 4.5.1 is at `D:\The Amnesia Dimension\Local Toolchain\Godot451\` (newer than CI).
- Parse check: `godot --headless --path game --editor --quit`
- Computer-played runs: `godot --headless --fixed-fps 30 --path game -- --autotest 4`
- Screenshots: `godot --path game -- --shots`

## Releasing
- Bump `versionCode` and `versionName` in `app/build.gradle` and `config/version` in `game/project.godot` together.
- Pushing to `main` builds the signed APK and the Windows zip and publishes a GitHub release. Only publish when the user says so.

## Bugs (player, allies and rivals)
- Characters are top-down bugs built from parts: Beetle (fire), Spider (plasma), Mantis (grass), Dragonfly (air), Pill Bug (earth). `game/bugs.gd` holds the shapes; each ability slot owns a part (primary right claw, secondary back gland, melee left claw, movement legs, utility abdomen, ultimate head). Parts without an ability come from the bug picked first (`Actor.base`). A new family (water, say) is one more `PARTS` entry with the same six parts.
- Wild bugs (monsters) are drawn in `bugs.gd` `draw_monster`; the code keys are unchanged: `imp` = Cinder Tick, `spitter` = Bile Bug, `brute` = Slag Stag, `warden` = Magma Scorpion. The dummy is still a dummy.

## Testing
- Run tests so no window ever appears: `--headless` for logic tests (`--autotest`, `--adventuretest`, `--spelltest`), and `scripts/run_hidden.ps1 -Test shots|advshots|padtest` for anything that needs rendering.

## Phone drawing
- Drawing a bug shape by shape costs ~100 draw calls. Both builds paint every part once into an atlas (`Bugs.bake`) and stamp quads; the shapes are only drawn directly if baking fails. A new bug shape must work both ways; check with `scripts/run_hidden.ps1 -Test "perftest --baked"`.

## Windows updates
- `game/updater.gd`: an exported Windows build reads `update.json` from the latest release at start (`versionName`, `windows_sha256`, written by the publish workflow), shows an Install button on the title screen when a newer version is out, downloads `KickinChitin-Windows.zip`, renames the running exe to `.old`, writes the new one and relaunches. Check with `--headless -- --updatetest` (needs the network). Keep `KickinChitin-Windows.zip` and the fields in `update.json` as they are.

## Pace
- `Data.PACE_COOLDOWN` (per slot), `PACE_DAMAGE` (primary, melee), `PACE_SPEED` and `PACE_MONSTER` set how fast the game plays; `data.gd` ability numbers are the base values they scale. Targets come from the MageQuit wiki's cooldown medians (primary 3.5 s, secondary 11, melee 5, movement 11, utility 17, ultimate 35, defensive 22). Arena shrink starts at 35 s. Retune these, not each ability.

- Ability picks: draft cards show the short `desc` and a looping demonstration of the attack hitting a training dummy (`abilitydemo.gd`, drawn from the ability's kind and fields: a new ability needs no extra art; check with `run_hidden.ps1 -Test demoshots`). No damage numbers there; the Practice Range still shows them.

## Maps
- `game/maps.gd` holds the arena maps (themes: lava, trap, grove, sky, earth) as data in `LAYOUTS`, plus how each feature behaves and is drawn. Arena mode takes a new one each round (`Maps.run_order`); the Practice Range menu steps through them; Adventure has none yet.
- `--headless -- --hazardtest` checks each map mechanic; `scripts/run_hidden.ps1 -Test "maptest --baked"` screenshots them all.
- Maps are not circles: each has a `shape` (union of polygons; outside is lava), `spawns`, and `ways` for computer players to get round gaps. Use `map.on_floor(pos)`, never `pos.length() > radius`. The plain practice platform and Adventure are still circles (empty `shapes`).
- Friendly hits: a bug's attacks land on teammate bugs with knockback only (`arena.teammate` / `arena.shove`), never damage, burn or self-heal. Monsters don't hit each other. Healing bursts and patches don't push teammates.

## Duel
- `main.gd` `start_duel`: 1v1 best of 3 against one computer rival. Exclusive draft: bug + two slots before round 1, two more before rounds 2 and 3; the one behind (else last round's loser) picks first. `arena.duel` turns off allies, monsters and the rival cooldown handicap. Test with `--headless -- --dueltest N` and `run_hidden.ps1 -Test duelshots`.
- Bug stats: `Data.STATS` (HP, speed, damage per bug), averaged over the six parts by `Bugs.stats`; `arena.apply_stats` must be called after a bug's abilities or base change.
- Computer players route round obstacles with an `AStarGrid2D` in `maps.gd` (`path_dir`, `steer`); check with `--headless -- --pathtest`. Difficulty is `Data.DIFFICULTY`, chosen on the title screen.

## Adventure world
- `game/world.gd`: a stage is one large area (`bloom`, 7200x4800) built by `_large()` from `SITES` placed by `BLOOM` (`+` and `-` are places filled per run from `BLOOM_BIG`/`BLOOM_SMALL`, seeded by `adv.seed`; a new site needs an entry in `SITES` and in one of those lists), plus seeded scenery and camps (`_scatter`); `warren`, `under` and `den` are small areas entered through `links`, left through `out`. Progress is saved in `Game.data.adventure.world`.
- Only what is near the player is live: `map.follow()` keeps `features` and the route grid round them (point checks must loop over `map.here(p)`, not `features`), `arena._stir()` puts camps on the map and away again, `_lay_ground()` paints grass and trees in tiles. Paint big ground shapes with few draw calls in `World.draw_land`.
- `garden.gd`: the plants (features `flytrap`, `sundew`, `pitcher`: p, r) and the great flower (spot `flower`, fixed site `garden`). `arena._feed` counts foes that die while `Garden.holding` them, `_scent` draws more. Checked by `--adventuretest garden` and `run_hidden.ps1 -Test gardenshots`.
- `orchid.gd`: the Orchid Mantis (kind `orchid`, state in `Actor.mind`; `falseflower` actors are her decoys), boss of area `den`. `Actor.boss()` is true for her and the `warden`: use it, not the kind, for what bosses shrug off. Checked by `--adventuretest orchid`, `--orchidfights 4 beetle` (the computer fights her) and `run_hidden.ps1 -Test orchidshots`.
- A site's `spot` (well, husk, egg, snail, stone) is handled in `arena._visit()`, drawn in `World._draw_spot`, spent ones are in `world.used`; the snail and stone screens are `visit.gd`.
- Check with `--headless --fixed-fps 30 -- --adventuretest rules`, `... sites`, `... garden`, `... orchid`, `... walks 7` (three layouts from seed 7; run several numbers) and `... world` (side by side; no word runs all), `--bigtest` (cost of following the player), `--openingtest 4 grass` (the computer plays the Low Meadow), `run_hidden.ps1 -Test worldmap` (a picture of the whole world), `advpadtest` (controller) and `advshots`.
- Height (`maps.gd`): features `high` (box, h), `ramp` (box, up, h) and `pit` (box). `height()`, `passable()`, `rises()`; `arena._settle` enforces it (up by ramps, drop anywhere, pits only by knockback or a dash ending there). Attacks never reach higher ground. Check with `--headless -- --heighttest`.
- Wind (`maps.gd` feature `gale`: box, dir): carries bugs faster than they walk, and can sweep them into pits. A shot that enters one is turned along it, gains 25% speed and 20% damage and shove once, and becomes `wild`: it then hurts anyone, its shooter included. Computer routes lean away from going upwind. Checked by `--hazardtest`.
- Burrow maps (theme `earth`, walled in: the edge is a wall, `map.walled()`, `wall_stop`; Seesaw, Heaving Ground, The Breathing Pit, Quake Strips, Cave-In, Four Rooms with walls that split the floor in four) use feature `shift` (box, period, phase, up, d): ground that shakes for `SHIFT_WARN` s, then for `up` s rises a level (d 1; whoever stood on it is lifted, `arena._settle` via `map.rising_at`) or opens as a pit (d -1; whoever is over it falls, `opening_at`, `dry_spot`). Route cells near it are dynamic (`shifting_at`); `danger` avoids open pits. Checked in `--hazardtest`.
- Adventure links (`links` in an `AREAS` entry: kind `hole` or `stairs`, box, to, at, hurt, msg): step in and `arena.load_area(to, "", at, hurt)` runs; a `burrow` link is a mound in a large world, shut until you hold its `petals`. The Burrow Warren (`warren`, `_maze()`) is a one-way spiral of walls and winds, with holes to steer between (`_holes()`; check changes with `--headless --fixed-fps 30 -- --warrentest`) and guards on its chest; the holes drop you into `under`, an open cave whose stairs lead back up. `start` is where you arrive when no side or point is given. Checked in `--adventuretest`.
- Sky maps (`map.deadly()`) have no lava: `height()` is -1 off the floor, so the edge behaves like a pit (walking stops there; knockback, a gale or a dash ending past it drops you) and any fall there, holes included, kills. The warden only loses health and climbs back.
- Fair play: every bug (player, allies, rivals) turns only by walking and attacks only the way it faces (`arena._turn`, `arena._aim_of`). `brain.gd` lines a shot up by walking toward it (`_line_up`); never set a computer bug's `facing` directly. Wild bugs are exempt.
