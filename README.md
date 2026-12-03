# DnD Adventurers

Android top-down wilderness survival game developed in **Godot 4.3 / GDScript**, distributed as a Godot Web export inside a native Android **WebView** wrapper. The wrapper preserves package ID `com.silverlight.dndadventurers` and the GitHub Releases APK updater.

**Gameplay:** Choose the Druid (homing firebolts and magical upgrades) or Archer (straight arrows, piercing, ricochets and bow upgrades) after Play Wilderness. Enemy equipment drops persist to a shared inventory; equip one class-specific weapon and one armor piece in the pre-adventure GUI before a fresh level-1 run. The Shared Inventory home button opens an all-class collection view; its Done button returns to Android home. Move with keyboard or touch drag joystick; fight wolves, goblins and skeletons; collect XP, choose character-specific upgrades and survive ten minutes. See [game/README.md](game/README.md) for the exact systems and limitations.

## Development

- Open `game/project.godot` using Godot 4.3 and run the game.
- Run `python scripts/validate_project.py` to check the static gameplay and release contracts.
- To build the Android shell, use Android Studio / JDK 17 / Android SDK Platform 36 and `./gradlew :app:assembleDebug` (or `.\gradlew.bat` on Windows). A **local** shell build does not automatically include a fresh Godot export; GitHub Actions packaging does.
- GitHub Actions `Android APK` builds the native debug shell. `Publish DnD Adventurers Android` renders enemy sprites, checks bundled game assets, Web-exports Godot, packages the export, builds a signed release APK and publishes `dnd-adventurers.apk` and `update.json`.
- The publish workflow derives `versionCode` and `versionName` from `app/build.gradle` via `scripts/release_version.py`. Bump both values for **each release**. Keep a backup of the signing key and passwords outside this repository.

## Updates

When the app opens, it checks the latest GitHub release. If a newer APK is published, the app downloads it, validates its SHA-256 checksum and package/version metadata, and offers **Install update**. Android performs the installation and checks signature compatibility. **Check for updates** retries while the app is open.

**Do not change the existing signing identity** or package ID. The release pipeline uses GitHub Actions secrets for the permanent signing key.

[Releases](https://github.com/cosmerearchives-creator/dnd-adventurers/releases) · [Actions](https://github.com/cosmerearchives-creator/dnd-adventurers/actions)
