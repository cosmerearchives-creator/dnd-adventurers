# Stickman Swordsman, Shooter & Sorcerer — agent guide

This is its own game. It is **not** Forests of Hell / The Amnesia Dimension: don't read, copy from or push to that project, and don't apply its rules here.

- Local folder: `F:\Stickman Swordsman and Sorcerers`
- GitHub: https://github.com/cosmerearchives-creator/dnd-adventurers (branch `main`). The repository name is historical; it is the correct home for this game, and the Android updater downloads from its releases.

## The game
Top-down, portrait, touch-first wave survival for Android. The player picks a **Swordsman** (sword), **Shooter** (bow) or **Sorcerer** (staff) stickman and fights through levels made of waves of enemies.
- Each level starts the hero at character level 1. Enemies drop XP; a level should give roughly 10–20 level-ups (more on harder levels). Each level-up offers 3 random upgrades; about half of each hero's upgrade pool is unique to that hero (see `RUN_UPGRADES` in `data.gd`).
- Clearing a level unlocks the next one and pays gold. Gold buys permanent upgrades that make every level easier.
- Controls: drag anywhere to move (floating joystick), attacks are automatic, ability button bottom-right, pause top-right. WASD/arrows, Space and Esc work on desktop.

## Layout
- `game/` — Godot 4.3 project (GDScript, GL Compatibility, 720x1280 portrait, `canvas_items` stretch with `expand` aspect).
  - `data.gd` heroes, enemies, levels, run upgrades, permanent upgrades (tune balance here).
  - `arena.gd` one level: waves, combat, XP curve, overlays. `hud.gd` in-level HUD. `stickman.gd` figure drawing.
  - `main.gd` menus and level launching. `game.gd` autoload `Game`: save file (`user://save.json`) and UI theme. `ui.gd`, `preview.gd` UI helpers.
  - Everything is drawn in code; there are no image assets yet.
- `app/` — Android wrapper: a WebView that loads the Godot Web export, plus the GitHub auto-updater (`GitHubUpdates.java`). Keep the updater working.
- `.github/workflows/publish.yml` — builds and publishes on every push to `main` that touches `game/`, `app/`, `scripts/` or the workflow.

## Hard constraints
- Don't change the application ID `com.silverlight.dndadventurers`, the signing setup, or the release asset names (`dnd-adventurers.apk`, `update.json`): installed copies would stop updating.
- CI exports with **Godot 4.3**. Don't use features newer than 4.3 (typed dictionaries, etc.). Avoid `:=` where the value comes from an untyped Dictionary.
- Never commit credentials or keystores.

## Testing
Godot 4.5.1 is installed locally at `F:\The Amnesia Dimension\Local Toolchain\Godot451\` (newer than CI, so also keep code 4.3-compatible).
- Import/parse check: `godot --headless --path game --editor --quit`
- Balance bot (plays levels by itself, never touches the real save):
  `godot --headless --fixed-fps 20 --path game -- --autotest <level 1-10> [perm=N] [swordsman|shooter|sorcerer]`
  It prints `AUTOTEST victory/defeat` lines with level-ups reached, kills and time. Add `--shots` (without `--headless`) to save gameplay screenshots to the Godot user folder.
- Menu screenshots: `godot --path game -- --title-shot [classes|levels|shop|levelup]`.

## Releasing
- Bump `versionCode` and `versionName` in `app/build.gradle` and `config/version` in `game/project.godot` together; the code must be higher than the latest release or phones won't update.
- Commit and push to `main`; the workflow builds the signed APK and publishes the GitHub release. Check the run passes (`gh run list`, `gh run watch`).
- Report what changed, what was tested, and the release/run result honestly.
