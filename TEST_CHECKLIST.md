# Android device smoke-test checklist

These tests must be performed on an actual Android device; the automated checks only verify static code and packaging.

- [ ] Install signed release APK v0.3.14 (versionCode 21) and confirm game loads from **PLAY WILDERNESS**.
- [ ] Move in all eight directions using the touchscreen drag joystick, including diagonal movement and finger release.
- [ ] Confirm nearest-target firebolt auto-cast, collision and enemy damage.
- [ ] Confirm wolf, goblin and skeleton appear (skeletons from wave 4), chase and attack.
- [ ] Pick up experience orbs, trigger level-up, choose from three upgrades and verify effect.
- [ ] Verify multishot, firebolt splitting, explosions and projectile size upgrades.
- [ ] Verify health reduction, defeat overlay and restart.
- [ ] Survive ten minutes and verify victory overlay and restart.
- [ ] Watch for freezing, FPS drop, memory growth, thermal issues or WebView crashes in later waves.
- [ ] Confirm screen orientation, text readability, touch targets and Android back/menu behavior.
- [ ] Test an update from older signed v0.3.13 to v0.3.14 and confirm existing signing identity permits installation.
- [ ] Check failed/offline update behavior leaves the installed game usable.
