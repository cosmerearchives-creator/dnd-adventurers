extends SceneTree
# Wildheart model, locked selection, saved unlock flag, heavy blunt rock and
# splash, delayed throw release, and Floor 3 Ironhide population regression.
var failures: Array[String] = []

func check(ok: bool, description: String) -> void:
    if not ok:
        failures.append(description)
        push_error(description)

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var progress: Node = root.get_node("ArenaProgress")
    var choice: Node = root.get_node("CharacterChoice")
    var store: Node = root.get_node("EquipmentStore")
    var path: String = progress.SAVE_PATH
    var had_save := FileAccess.file_exists(path)
    var previous_save := FileAccess.get_file_as_string(path) if had_save else ""
    var old_progress: Array = [progress.fragments, progress.soul_level,
        progress.highest_unlocked_floor, progress.selected_floor,
        progress.ice_witch_unlocked, progress.wildheart_unlocked]
    var old_character: String = choice.selected_character
    var inventory_path: String = store.SAVE_PATH
    var had_inventory := FileAccess.file_exists(inventory_path)
    var previous_inventory := FileAccess.get_file_as_string(inventory_path) if had_inventory else ""

    progress.wildheart_unlocked = false
    progress.highest_unlocked_floor = 3
    progress.selected_floor = 3
    choice.selected_character = "wildheart"
    var before: Control = load("res://scenes/landing.tscn").instantiate()
    root.add_child(before)
    check(before.character_buttons.has("wildheart") and before.character_buttons["wildheart"].disabled,
        "Wildheart starts locked until the unlock condition is decided")
    before._select_character("wildheart")
    check(before.selected_character == "druid",
        "Locked Wildheart cannot be chosen even by a direct selection attempt")
    before.queue_free()
    await process_frame
    check(progress.unlock_wildheart(), "Wildheart unlock helper can save the character")
    progress.load_data()
    check(progress.wildheart_unlocked, "Wildheart unlock survives reloading the existing v1 progression save")
    check(not progress.unlock_wildheart(), "Wildheart unlock cannot be awarded twice")

    var landing: Control = load("res://scenes/landing.tscn").instantiate()
    root.add_child(landing)
    check(not landing.character_buttons["wildheart"].disabled,
        "Wildheart can be selected once the saved unlock flag is true")
    landing._select_character("wildheart")
    check(landing.selected_character == "wildheart" and
        landing.portrait.texture.resource_path.contains("/wildheart/"),
        "Wildheart preparation portrait is sourced from the user GLB")
    check(landing.stats.text.contains("45.0 blunt") and landing.stats.text.contains("1.45s"),
        "Preparation shows heavy blunt damage and slower attack cycle")
    check(store.item_name("", "wildheart", "weapon") == "Stone Focus",
        "Existing staff collection supplies optional Wildheart attack modifiers")
    landing.queue_free()
    await process_frame
    check(store.can_equip("wildheart", "armor", ""),
        "Wildheart retains the existing armor equipment system")

    var world: Node = load("res://scenes/wilderness.tscn").instantiate()
    root.add_child(world)
    check(world.selected_character == "wildheart" and world.wildheart_frames.size() == 144,
        "Wildheart loads all 144 eight-direction walking and real pickup/throw frames")
    check(is_equal_approx(world.WILDHEART_THROW_COOLDOWN, 1.45) and
        world.WILDHEART_THROW_COOLDOWN > world.ATTACK_COOLDOWN,
        "Wildheart's throw cooldown is substantially slower than ranged characters")
    check(is_equal_approx(world.WILDHEART_DIRECT_DAMAGE, 45.0) and
        is_equal_approx(world.WILDHEART_SPLASH_DAMAGE, 16.0) and
        is_equal_approx(world._wildheart_splash_radius(), 70.0),
        "Rock deals stronger blunt direct damage and a separate small AoE")

    check(world._ironhide_spawn_chance(30.0) == 0.16 and
        world._ironhide_spawn_chance(165.0) == 0.04,
        "Floor 3 final 15 seconds dramatically reduce stone-enemy spawn probability")
    world.elapsed = 169.0
    for i in range(150):
        world._spawn_enemy(1)
    var ironhide_count: int = world._living_ironhide_count()
    check(ironhide_count <= 3, "Floor 3 never has more than three active Ironhides")
    check(world.enemies.size() == 150,
        "Reducing Ironhides does not remove the ordinary wave enemies")
    world.enemies.clear()
    world.spawn_timer = 1000.0
    world.elapsed = 0.0

    var direct: Dictionary = {
        "kind": "ironhide", "pos": Vector2(160, 0), "hp": 115.0,
        "walk_clock": 0.0, "rock_cooldown": 0.0
    }
    var nearby: Dictionary = {
        "kind": "goblin", "pos": Vector2(420, 15), "hp": 100.0,
        "walk_clock": 0.0
    }
    var distant: Dictionary = {
        "kind": "skeleton", "pos": Vector2(430, 70), "hp": 100.0,
        "walk_clock": 0.0
    }
    world.enemies.append(direct)
    world.enemies.append(nearby)
    world.enemies.append(distant)
    var direct_damage: float = world.player_damage
    world._auto_attack()
    check(is_equal_approx(world.attack_timer, 1.45) and world.cast_timer > 1.0,
        "Auto attack starts the real pickup and throw animation")
    check(world.wildheart_rocks.is_empty() and not world.wildheart_throw_target.is_empty(),
        "Rock appears after pickup windup, not at animation start")
    world._process(0.30)
    check(world.wildheart_rocks.is_empty() and world.wildheart_blasts.is_empty(),
        "Rock is still being picked up during early windup")
    world._process(0.35)
    check(world.wildheart_blasts.size() == 1 and world.wildheart_rocks.is_empty(),
        "Throw launches exactly one rock and detonates on first enemy")
    check(is_equal_approx(float(direct["hp"]), 115.0 - direct_damage * 2.0),
        "Direct impact deals full blunt damage to Ironhide despite physical resistance")
    check(is_equal_approx(float(nearby["hp"]), 100.0) and is_equal_approx(float(distant["hp"]), 100.0),
        "Rock explosion does not harm enemies outside its small radius")
    world.enemies.clear()
    var splash_primary: Dictionary = {"kind": "ironhide", "pos": Vector2.ZERO, "hp": 115.0, "walk_clock": 0.0, "rock_cooldown": 0.0}
    var splash_nearby: Dictionary = {"kind": "goblin", "pos": Vector2(40, 0), "hp": 100.0, "walk_clock": 0.0}
    var splash_far: Dictionary = {"kind": "skeleton", "pos": Vector2(150, 0), "hp": 100.0, "walk_clock": 0.0}
    world.enemies.append(splash_primary)
    world.enemies.append(splash_nearby)
    world.enemies.append(splash_far)
    world._wildheart_rock_impact(Vector2.ZERO, splash_primary)
    check(is_equal_approx(float(splash_primary["hp"]), 115.0 - direct_damage * 2.0),
        "Primary target receives the full blunt impact, not additional splash")
    check(is_equal_approx(float(splash_nearby["hp"]), 100.0 - direct_damage * 16.0 / 45.0),
        "Nearby secondary target receives scaled splash exactly once")
    check(is_equal_approx(float(splash_far["hp"]), 100.0),
        "The 70-unit AoE does not damage distant enemies")

    world.wildheart_rock_bonus = 0.0
    world._choose_upgrade("rock_power")
    check(is_equal_approx(world.wildheart_rock_bonus, 0.10) and
        is_equal_approx(world.player_damage, direct_damage * 1.10),
        "Rock Power increases blunt damage by 10 percent")
    world.wildheart_splash_level = 5
    check(is_equal_approx(world._wildheart_splash_radius(), 120.0),
        "Five Aftershock upgrades increase the explosion radius")

    world.queue_free()
    await process_frame
    if had_save:
        var progress_file := FileAccess.open(path, FileAccess.WRITE)
        progress_file.store_string(previous_save)
        progress_file.close()
    else:
        DirAccess.remove_absolute(path)
    progress.load_data()
    progress.fragments = old_progress[0]
    progress.soul_level = old_progress[1]
    progress.highest_unlocked_floor = old_progress[2]
    progress.selected_floor = old_progress[3]
    progress.ice_witch_unlocked = old_progress[4]
    progress.wildheart_unlocked = old_progress[5]
    if had_inventory:
        var inventory_file := FileAccess.open(inventory_path, FileAccess.WRITE)
        inventory_file.store_string(previous_inventory)
        inventory_file.close()
    else:
        DirAccess.remove_absolute(inventory_path)
    store.load_data()
    choice.selected_character = old_character
    if failures.is_empty():
        print("WILDHEART_INTEGRATION_TESTS_PASSED")
        quit(0)
    else:
        print("WILDHEART_INTEGRATION_TESTS_FAILED ", failures)
        quit(1)
