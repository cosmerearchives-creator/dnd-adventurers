# Cinder Circle — agent guide

An original co-op wizard arena game (PvE), in the genre of MageQuit: do not copy that game's names, characters, art, spells, levels or music.

It replaced Stickman Swordsman, Shooter & Sorcerer (history up to v0.3.1). It is **not** Forests of Hell / The Amnesia Dimension.

- Local folder: `D:\Cinder Circle`
- GitHub: https://github.com/cosmerearchives-creator/dnd-adventurers (branch `main`). The repository name is historical; the Android updater downloads from its releases.

## The game
- Top-down 2D, landscape. Three wizards (player plus two computer allies) against nine rounds of monsters, rival wizards and two bosses.
- Spells knock targets around, lava burns, the platform shrinks. One spell pick before each round (slots: bolt, blast, step, ward; up to level 3).
- Phone: left-half stick, drag a spell button to aim and release to cast, tap to auto-aim. PC: WASD, mouse aim, LMB/Q, RMB/E, Space, R/F, Esc.
- Planned: online co-op so two friends can take over the ally wizards (Android and Windows together). Controllers only set `move` and `casts` on an actor; keep it that way so a network controller can slot in. Not built yet.

## Layout (`game/`)
- `data.gd` spells, monsters, rounds, draft offers (tune balance here).
- `arena.gd` one round: simulation, spells, local controls. `brain.gd` computer control. `actor.gd` wizard/monster state.
- `art.gd` all drawing, `hud.gd` in-round HUD, `main.gd` menus and run flow, `game.gd` autoload (save, theme, synthesised sounds).
- No image or audio assets: everything is generated in code.
- `app/` Android WebView wrapper with the GitHub auto-updater (`GitHubUpdates.java`). Keep the updater working.

## Hard constraints
- Don't change the application ID `com.silverlight.dndadventurers`, the signing setup, or the release asset names (`dnd-adventurers.apk`, `update.json`): installed copies would stop updating.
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
