#!/usr/bin/env python3
"""Fast dependency-free checks for our Godot wilderness and Android release."""
import re
import struct
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))
from release_version import release_identity


class ProjectSmokeChecks(unittest.TestCase):
    def test_release_version(self):
        code, name = release_identity(ROOT)
        self.assertGreater(code, 0)
        self.assertRegex(name, r"^[0-9]+(?:\.[0-9]+)+$")

    def test_project_and_scene(self):
        project = (ROOT / "game/project.godot").read_text(encoding="utf-8")
        scene = (ROOT / "game/scenes/wilderness.tscn").read_text(encoding="utf-8")
        self.assertIn('run/main_scene="res://scenes/landing.tscn"', project)
        self.assertIn('path="res://scripts/wilderness.gd"', scene)

    def test_wilderness_contract(self):
        script = (ROOT / "game/scripts/wilderness.gd").read_text(encoding="utf-8")
        for function in ["_ready", "_process", "_spawn_enemy", "_auto_attack",
                         "_update_firebolts", "_collect_pickups", "_show_level_menu",
                         "_choose_upgrade", "_show_result", "_draw"]:
            with self.subTest(function=function):
                self.assertRegex(script, rf"(?m)^func {function}\(")
        for enemy in ["wolf", "goblin", "skeleton"]:
            self.assertRegex(script, rf'"{enemy}"\s*:')
        for upgrade in ["attack_speed", "move_speed", "dodge", "multishot",
                        "split", "hitbox", "explosion"]:
            self.assertIn(f'"{upgrade}"', script)
        self.assertIn("ARENA_DURATION := 180.0", script)
        self.assertIn("elapsed >= ARENA_DURATION", script)
        self.assertIn("FINAL_RUSH_START := 165.0", script)
        self.assertIn("_spawn_batch_size", script)
        self.assertIn("pending_levels", script)

    def test_arena_progress_and_wizard_art(self):
        project = (ROOT / "game/project.godot").read_text(encoding="utf-8")
        progress = (ROOT / "game/scripts/arena_progress.gd").read_text(encoding="utf-8")
        wilderness = (ROOT / "game/scripts/wilderness.gd").read_text(encoding="utf-8")
        landing = (ROOT / "game/scripts/landing.gd").read_text(encoding="utf-8")
        renderer = (ROOT / "game/tools/render_wizard.py").read_text(encoding="utf-8")
        workflow = (ROOT / ".github/workflows/publish.yml").read_text(encoding="utf-8")
        self.assertIn('ArenaProgress="*res://scripts/arena_progress.gd"', project)
        for rule in ["fragments_for_seconds", "award_run", "purchase_soul_level",
                     "soul_bonus", "highest_unlocked_floor", "selected_floor", "10 + soul_level * 5"]:
            self.assertIn(rule, progress)
        for rule in ["_spawn_rate_multiplier", "ArenaProgress.award_run", "_refresh_soul_scaling"]:
            self.assertIn(rule, wilderness)
        for rule in ["_choose_floor", "_buy_soul_level", "ARENA FLOOR"]:
            self.assertIn(rule, landing)
        for rule in ["amethyst_arcana_wizard_animated.glb", "WIZARD_MODEL", "cast", "Walking"]:
            self.assertIn(rule, renderer)
        self.assertIn("test_arena_progress.gd", workflow)
        self.assertTrue((ROOT / "game/tests/test_arena_progress.gd").is_file())
        folder = ROOT / "game/assets/druid"
        for image in folder.glob("*.png"):
            data = image.read_bytes()
            self.assertEqual(data[:8], bytes.fromhex("89504e470d0a1a0a"))
            self.assertEqual(struct.unpack(">II", data[16:24]), (320, 448))
            self.assertEqual(data[25], 6)
            self.assertGreater(len(data), 10000)

    def test_ironhide_floor_three_and_stomp_assets(self):
        progress = (ROOT / "game/scripts/arena_progress.gd").read_text(encoding="utf-8")
        landing = (ROOT / "game/scripts/landing.gd").read_text(encoding="utf-8")
        world = (ROOT / "game/scripts/wilderness.gd").read_text(encoding="utf-8")
        renderer = (ROOT / "game/tools/render_ironhide.py").read_text(encoding="utf-8")
        workflow = (ROOT / ".github/workflows/publish.yml").read_text(encoding="utf-8")
        self.assertIn("MAX_FLOOR := 3", progress)
        self.assertIn("for floor in [1, 2, 3]", landing)
        for symbol in ['"ironhide":', '"physical_resistance": 0.50',
                       "_summon_ironhide_rock", "_update_enemy_rocks",
                       "IRONHIDE_ROCK_SPEED", 'kind == "ironhide"',
                       '"piercing", "slashing", "physical"']:
            self.assertIn(symbol, world)
        for symbol in ["ironhide_valkyrie_animated.glb", "Step_in_High_Kick",
                       "Walking", "IRONHIDE_MODEL"]:
            self.assertIn(symbol, renderer)
        self.assertIn("test_ironhide.gd", workflow)
        self.assertIn('wc -l)" -eq 384', workflow)
        self.assertTrue((ROOT / "game/tests/test_ironhide.gd").is_file())
        folder = ROOT / "game/assets/enemies"
        names = []
        for direction in range(8):
            for frame in range(4):
                names.append(f"ironhide_{direction}_{frame}.png")
            for action, count in [("attack", 4), ("hit", 1), ("death", 3)]:
                for frame in range(count):
                    names.append(f"ironhide_{action}_{direction}_{frame}.png")
        self.assertEqual(len(names), 96)
        self.assertEqual(set(names), {f.name for f in folder.glob("ironhide*.png")})
        for name in names:
            data = (folder / name).read_bytes()
            self.assertEqual(data[:8], bytes.fromhex("89504e470d0a1a0a"))
            self.assertEqual(struct.unpack(">II", data[16:24]), (192, 240))
            self.assertEqual(data[25], 6)
            self.assertGreater(len(data), 3000)

    def test_ice_witch_first_death_skating_and_ice_bundle(self):
        world = (ROOT / "game/scripts/wilderness.gd").read_text(encoding="utf-8")
        progress = (ROOT / "game/scripts/arena_progress.gd").read_text(encoding="utf-8")
        landing = (ROOT / "game/scripts/landing.gd").read_text(encoding="utf-8")
        store = (ROOT / "game/scripts/equipment_store.gd").read_text(encoding="utf-8")
        renderer = (ROOT / "game/tools/render_ice_witch.py").read_text(encoding="utf-8")
        workflow = (ROOT / ".github/workflows/publish.yml").read_text(encoding="utf-8")
        self.assertIn('"ice_witch": ["ice_cold", "slice_of_ice", "permanent_ice", "stalagmice"]', world)
        self.assertIn("IRONHIDE_ROCK_RANGE := 250.0", world)
        for symbol in ["_lay_ice_between", "_update_ice_trails", "_ice_shatter",
                       "_stalagmice_cooldown", "ICE_MAX_TRAIL_NODES",
                       "_begin_ice_witch_unlock_scene", "_draw_ice_witch_visitor",
                       "I see you're struggling. Let me show you how to reach your potential.",
                       "You have unlocked the Ice Witch"]:
            self.assertIn(symbol, world)
        for value in ["ice_witch_unlocked", "unlock_ice_witch"]:
            self.assertIn(value, progress)
        self.assertIn('for kind in ["druid", "archer", "ice_witch", "wildheart"]', landing)
        self.assertIn('"ice_witch": {"weapon": "", "armor": ""}', store)
        for symbol in ["violet_astral_ice_witch_animated.glb", "Skating",
                       "ICE_WITCH_MODEL", "mixamorig:RightFoot"]:
            self.assertIn(symbol, renderer)
        self.assertIn("test_ice_witch.gd", workflow)
        self.assertTrue((ROOT / "game/tests/test_ice_witch.gd").is_file())
        self.assertIn(" -eq 80", workflow)
        folder = ROOT / "game/assets/ice_witch"
        names = [f"{animation}_{direction}_{frame}.png"
                 for direction in range(8)
                 for animation, count in [("idle", 1), ("skate", 8), ("hit", 1)]
                 for frame in range(count)]
        self.assertEqual(set(names), {f.name for f in folder.glob("*.png")})
        for name in names:
            data = (folder / name).read_bytes()
            self.assertEqual(data[:8], bytes.fromhex("89504e470d0a1a0a"))
            self.assertEqual(struct.unpack(">II", data[16:24]), (320, 448))
            self.assertEqual(data[25], 6)
            self.assertGreater(len(data), 10000)

    def test_wildheart_rock_throw_and_floor_three_population(self):
        world = (ROOT / "game/scripts/wilderness.gd").read_text(encoding="utf-8")
        progress = (ROOT / "game/scripts/arena_progress.gd").read_text(encoding="utf-8")
        landing = (ROOT / "game/scripts/landing.gd").read_text(encoding="utf-8")
        store = (ROOT / "game/scripts/equipment_store.gd").read_text(encoding="utf-8")
        renderer = (ROOT / "game/tools/render_wildheart.py").read_text(encoding="utf-8")
        workflow = (ROOT / ".github/workflows/publish.yml").read_text(encoding="utf-8")
        for value in ["IRONHIDE_MAX_ACTIVE := 3", "IRONHIDE_SPAWN_CHANCE := 0.16",
                      "IRONHIDE_FINAL_SPAWN_CHANCE := 0.04", "_living_ironhide_count",
                      "_ironhide_spawn_chance", "WILDHEART_THROW_COOLDOWN := 1.45",
                      "WILDHEART_DIRECT_DAMAGE := 45.0", "WILDHEART_SPLASH_DAMAGE := 16.0",
                      "WILDHEART_SPLASH_RADIUS := 70.0", "_launch_wildheart_rock",
                      "_wildheart_rock_impact", "_update_wildheart_rocks",
                      "ACTIVE_POOLS", "rock_power", "rock_splash"]:
            self.assertIn(value, world)
        for name in ["wildheart_unlocked", "unlock_wildheart"]:
            self.assertIn(name, progress)
        self.assertIn('for kind in ["druid", "archer", "ice_witch", "wildheart"]', landing)
        self.assertIn('"wildheart": {"weapon": "", "armor": ""}', store)
        for name in ["crimson_wildheart_animated.glb",
                     "Female_Crouch_Pick_Throw_Forward", "Walking",
                     "WILDHEART_MODEL", "mixamorig:RightHand"]:
            self.assertIn(name, renderer)
        self.assertIn("test_wildheart.gd", workflow)
        self.assertTrue((ROOT / "game/tests/test_wildheart.gd").is_file())
        self.assertIn(" -eq 144", workflow)
        folder = ROOT / "game/assets/wildheart"
        expected = [f"{animation}_{direction}_{frame}.png"
                    for direction in range(8)
                    for animation, count in [("idle", 1), ("walk", 8), ("throw", 8), ("hit", 1)]
                    for frame in range(count)]
        self.assertEqual(len(expected), 144)
        self.assertEqual(set(expected), {p.name for p in folder.glob("*.png")})
        for name in expected:
            data = (folder / name).read_bytes()
            self.assertEqual(data[:8], bytes.fromhex("89504e470d0a1a0a"))
            self.assertEqual(struct.unpack(">II", data[16:24]), (320, 448))
            self.assertEqual(data[25], 6)
            self.assertGreater(len(data), 10000)

    def test_all_player_atlas_frames(self):
        folder = ROOT / "game/assets/druid"
        frames = list(folder.glob("*.png"))
        self.assertEqual(len(frames), 96)
        for direction in range(8):
            for action, count in [("idle", 1), ("walk", 8), ("cast", 2), ("hit", 1)]:
                for frame in range(count):
                    with self.subTest(action=action, direction=direction, frame=frame):
                        self.assertTrue((folder / f"{action}_{direction}_{frame}.png").is_file())

    def test_archer_frames_and_character_selection(self):
        folder = ROOT / "game/assets/archer"
        frames = list(folder.glob("*.png"))
        self.assertEqual(len(frames), 96)
        for direction in range(8):
            for action, count in [("idle", 1), ("walk", 8), ("shoot", 2), ("hit", 1)]:
                for frame in range(count):
                    sprite = folder / f"{action}_{direction}_{frame}.png"
                    with self.subTest(sprite=sprite.name):
                        self.assertTrue(sprite.is_file())
                        data = sprite.read_bytes()
                        self.assertEqual(data[:8], bytes.fromhex("89504e470d0a1a0a"))
                        self.assertEqual(struct.unpack(">II", data[16:24]), (320, 448))
                        self.assertEqual(data[25], 6)  # Transparent RGBA
                        self.assertGreater(len(data), 10000)
        self.assertNotEqual((folder / "walk_0_0.png").read_bytes(),
                            (folder / "walk_0_4.png").read_bytes())
        renderer = (ROOT / "game/tools/render_archer.py").read_text(encoding="utf-8")
        for symbol in ["amazonian_archer_animated.glb", "mixamorig:LeftHand",
                       "Walking", "walk", "shoot", "ARCHER_MODEL"]:
            self.assertIn(symbol, renderer)
        script = (ROOT / "game/scripts/wilderness.gd").read_text(encoding="utf-8")
        for symbol in ["_auto_shoot", "_update_arrows",
                       "_first_arrow_hit", "_ricochet_target", "_release_pending_arrows",
                       "ACTIVE_POOLS", "heavy_arrow_bonus", "piercing_level", "ricochet_level"]:
            self.assertIn(symbol, script)
        self.assertTrue((ROOT / "game/scripts/character_choice.gd").is_file())
        self.assertTrue((ROOT / "game/tests/test_archer.gd").is_file())

    def test_equipment_system(self):
        store = (ROOT / "game/scripts/equipment_store.gd").read_text(encoding="utf-8")
        wilderness = (ROOT / "game/scripts/wilderness.gd").read_text(encoding="utf-8")
        project = (ROOT / "game/project.godot").read_text(encoding="utf-8")
        activity = (ROOT / "app/src/main/java/com/silverlight/dndadventurers/MainActivity.java").read_text(encoding="utf-8")
        workflow = (ROOT / ".github/workflows/publish.yml").read_text(encoding="utf-8")
        for symbol in ["SAVE_PATH", "load_data", "save_data", "acquire", "random_drop",
                       "loadouts", "ARMOR_REDUCTIONS", "WEAPON_BONUSES", "RARITY_WEIGHTS"]:
            self.assertIn(symbol, store)
        for symbol in ["_roll_equipment_drop", "_collect_equipment_drops",
                       "_apply_equipment_loadout", "run_loot", "loot_result"]:
            self.assertIn(symbol, wilderness)
        self.assertIn('EquipmentStore="*res://scripts/equipment_store.gd"', project)
        self.assertIn('launchGame()', activity)
        self.assertIn('test_equipment.gd', workflow)
        self.assertIn('test_inventory_ui.gd', workflow)
        self.assertIn('test_level_up_input.gd', workflow)
        self.assertIn('overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE', wilderness)
        self.assertTrue((ROOT / 'game/tests/test_level_up_input.gd').is_file())
        self.assertIn('@android.webkit.JavascriptInterface', activity)
        self.assertIn('new GameNavigationBridge()', activity)
        landing = (ROOT / 'game/scripts/landing.gd').read_text(encoding='utf-8')
        self.assertIn('window.DnDAndroid.checkForUpdates()', landing)
        self.assertIn('cell.pressed.connect(_inspect.bind', landing)
        self.assertTrue((ROOT / "game/tests/test_inventory_ui.gd").is_file())
        self.assertTrue((ROOT / "game/tests/test_equipment.gd").is_file())

    def test_bundled_firebolt_png(self):
        data = (ROOT / "game/assets/firebolt.png").read_bytes()
        self.assertEqual(data[:8], bytes.fromhex("89504e470d0a1a0a"))
        self.assertGreaterEqual(len(data), 33)
        width, height = struct.unpack(">II", data[16:24])
        self.assertGreaterEqual(width, 32)
        self.assertGreaterEqual(height, 32)

    def test_publish_workflow_not_pinned_to_old_release(self):
        workflow = (ROOT / ".github/workflows/publish.yml").read_text(encoding="utf-8")
        self.assertIn("release_version.py --github-env", workflow)
        self.assertIn("validate_project.py", workflow)
        self.assertIn("game/assets/firebolt.png", workflow)
        self.assertNotIn("drive.google.com", workflow)
        self.assertNotIn("gh release view v0.3.13", workflow)

    def test_android_integration(self):
        activity = (ROOT / "app/src/main/java/com/silverlight/dndadventurers/MainActivity.java").read_text(encoding="utf-8")
        self.assertIn('game.loadUrl("https://appassets.androidplatform.net/assets/game/index.html"', activity)
        self.assertIn("checkForUpdate(false)", activity)


if __name__ == "__main__":
    unittest.main(verbosity=2)
