extends SceneTree
# Floor-3 Ironhide regression: locked progression, spawn exclusivity, damage type,
# slow movement, stomp-to-rock timing, dodge, impact damage and saved unlocks.
var problems: Array[String] = []
func check(ok: bool, message: String) -> void:
    if not ok:
        problems.append(message)
        push_error(message)

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var progress: Node = root.get_node("ArenaProgress")
    var path: String = progress.SAVE_PATH
    var previous_saved := FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
    var had_save := FileAccess.file_exists(path)
    var previous_memory := [progress.fragments, progress.soul_level,
        progress.highest_unlocked_floor, progress.selected_floor]
    var choice: Node = root.get_node("CharacterChoice")
    var old_character: String = choice.selected_character
    progress.fragments = 0
    progress.soul_level = 0
    progress.highest_unlocked_floor = 2
    progress.selected_floor = 2
    check(not progress.can_choose_floor(3), "Floor 3 is locked before clearing Floor 2")
    check(progress.award_run(60.0, true, 2) == 3, "Floor 2 clear still grants three Soul Fragments")
    check(progress.highest_unlocked_floor == 3, "Floor 2 clear unlocks Floor 3")
    check(progress.choose_floor(3), "Floor 3 can be selected after unlocking")
    progress.highest_unlocked_floor = 2
    progress.selected_floor = 2
    choice.selected_character = "archer"
    var floor_two: Node = load("res://scenes/wilderness.tscn").instantiate()
    root.add_child(floor_two)
    check(is_equal_approx(floor_two._spawn_rate_multiplier(0.0, 3), 1.5),
        "Floor 3 retains the Floor 2 opening spawn cadence")
    check(is_equal_approx(floor_two._spawn_rate_multiplier(45.0, 3), 3.0),
        "Floor 3 final 15 seconds retains the threefold spawn cadence")
    for i in range(36):
        floor_two._spawn_enemy(1)
    check(floor_two.enemies.all(func(e: Dictionary) -> bool: return e["kind"] != "ironhide"),
        "Ironhide cannot spawn on Floor 2")
    floor_two.queue_free()
    await process_frame

    progress.highest_unlocked_floor = 3
    progress.selected_floor = 3
    var world: Node = load("res://scenes/wilderness.tscn").instantiate()
    root.add_child(world)
    check(world.arena_floor == 3, "Selected Floor 3 starts correctly")
    check(world.ENEMY_TYPES["ironhide"]["speed"] < world.ENEMY_TYPES["skeleton"]["speed"],
        "Ironhide moves slower than Skeleton")
    check(world.ENEMY_TYPES["ironhide"]["physical_resistance"] >= 0.70,
        "Ironhide has very high physical defense")
    check(world.enemy_frames.has("ironhide_attack_0_2"),
        "Ironhide stomp texture is loaded on Floor 3")
    for i in range(32):
        world._spawn_enemy(1)
    check(world.enemies.any(func(e: Dictionary) -> bool: return e["kind"] == "ironhide"),
        "Ironhide is included in Floor 3 enemy spawns")
    world.enemies.clear()

    var ironhide: Dictionary = {"kind": "ironhide", "hp": 115.0,
        "pos": Vector2(200, 0), "walk_clock": 0.0, "rock_cooldown": 0.0}
    world.enemies.append(ironhide)
    world._damage_enemy(ironhide, 40.0, "piercing")
    check(is_equal_approx(float(ironhide["hp"]), 105.0),
        "Ironhide resists piercing damage by 75 percent")
    world._damage_enemy(ironhide, 40.0, "slashing")
    check(is_equal_approx(float(ironhide["hp"]), 95.0),
        "Ironhide resists slashing damage by 75 percent")
    world._damage_enemy(ironhide, 20.0, "blunt")
    check(is_equal_approx(float(ironhide["hp"]), 75.0),
        "Blunt damage bypasses Ironhide physical resistance")
    world._damage_enemy(ironhide, 40.0, "magic")
    check(is_equal_approx(float(ironhide["hp"]), 35.0),
        "Wizard magic deals its full damage to Ironhide")
    ironhide["hp"] = 115.0
    ironhide["pos"] = Vector2(200, 100)
    world._spawn_arrow(Vector2.ZERO, Vector2(200, 0))
    world._update_arrows(0.30)
    check(is_equal_approx(float(ironhide["hp"]), 115.0),
        "Arrow outside its flight path misses without damage")
    world.arrows.clear()
    ironhide["pos"] = Vector2(200, 0)
    world._spawn_arrow(Vector2.ZERO, Vector2(250, 0))
    world._update_arrows(0.30)
    check(is_equal_approx(float(ironhide["hp"]), 115.0 - world.player_damage * 0.25),
        "Archer arrows are piercing and receive Ironhide's 75 percent resistance")
    world.arrows.clear()
    ironhide["hp"] = 115.0
    ironhide["pos"] = Vector2(540, 0)
    ironhide["rock_cooldown"] = 100.0
    world._update_enemies(1.0)
    check(is_equal_approx(float(ironhide["pos"].x), 502.0),
        "Ironhide advances at 38 units per second when outside attack range")
    ironhide["pos"] = Vector2(220, 0)
    ironhide["rock_cooldown"] = 0.0
    world._update_enemies(0.01)
    check(is_equal_approx(float(ironhide["attack_age"]), 0.0) and world.enemy_rocks.is_empty(),
        "Ironhide starts stomp wind-up without launching a rock")
    world._update_enemies(0.50)
    check(world.enemy_rocks.size() == 1,
        "Rock is summoned when the stomp reaches its impact frame")
    var previous_hp: float = world.player_hp
    world._update_enemy_rocks(0.8)
    check(world.enemy_rocks.is_empty() and world.player_hp < previous_hp,
        "Stomp rock travels to and damages the player")
    previous_hp = world.player_hp
    world.dodge_chance = 1.0
    ironhide["pos"] = Vector2(220, 0)
    ironhide["attack_aim"] = Vector2.LEFT
    world._summon_ironhide_rock(ironhide)
    world._update_enemy_rocks(0.8)
    check(is_equal_approx(world.player_hp, previous_hp),
        "Guaranteed dodge prevents rock damage")
    world.queue_free()
    await process_frame

    var landing: Control = load("res://scenes/landing.tscn").instantiate()
    root.add_child(landing)
    check(landing.floor_buttons.size() == 3, "Arena selection shows three floors")
    landing._refresh_floor_ui()
    check(not landing.floor_buttons[3].disabled and landing.enter_button.text.contains("LEVEL 3"),
        "Unlocked Floor 3 is selectable and shown on Enter Arena")
    landing.queue_free()
    await process_frame
    if had_save:
        var file := FileAccess.open(path, FileAccess.WRITE)
        file.store_string(previous_saved)
        file.close()
    else:
        DirAccess.remove_absolute(path)
    progress.load_data()
    progress.fragments = previous_memory[0]
    progress.soul_level = previous_memory[1]
    progress.highest_unlocked_floor = previous_memory[2]
    progress.selected_floor = previous_memory[3]
    choice.selected_character = old_character
    if problems.is_empty():
        print("IRONHIDE_INTEGRATION_TESTS_PASSED")
        quit(0)
    else:
        print("IRONHIDE_INTEGRATION_TESTS_FAILED ", problems)
        quit(1)
