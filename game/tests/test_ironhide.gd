extends SceneTree
## Floor 3 Ironhide CR1 ranged tank stats, vulnerabilities and progression.
var problems: Array[String] = []
func check(value: bool, label: String) -> void:
    if not value:
        problems.append(label)
        push_error(label)
func _initialize() -> void:
    call_deferred("_run")
func _run() -> void:
    var progress: Node = root.get_node("ArenaProgress")
    var choice: Node = root.get_node("CharacterChoice")
    var old_character: String = choice.selected_character
    var path: String = progress.SAVE_PATH
    var had_save := FileAccess.file_exists(path)
    var previous_saved := FileAccess.get_file_as_string(path) if had_save else ""
    var memory := [progress.fragments, progress.soul_level, progress.highest_unlocked_floor,
        progress.selected_floor, progress.ice_witch_unlocked]
    progress.soul_level = 0
    progress.ice_witch_unlocked = true
    progress.highest_unlocked_floor = 2
    progress.selected_floor = 2
    check(not progress.can_choose_floor(3), "Floor 3 starts locked")
    check(progress.award_run(180.0, true, 2) == 3, "Three-minute Floor 2 clear grants three fragments")
    check(progress.highest_unlocked_floor == 3, "Floor 2 clear unlocks Floor 3")
    choice.selected_character = "archer"
    progress.selected_floor = 2
    var floor_two: Node = load("res://scenes/wilderness.tscn").instantiate()
    root.add_child(floor_two)
    for i in range(45):
        floor_two._spawn_enemy(1)
    check(floor_two.enemies.all(func(enemy: Dictionary) -> bool: return enemy["kind"] != "ironhide"),
        "Ironhide is exclusive to floor 3")
    floor_two.queue_free()
    await process_frame
    progress.selected_floor = 3
    var world: Node = load("res://scenes/wilderness.tscn").instantiate()
    root.add_child(world)
    var stats: Dictionary = world.ENEMY_TYPES["ironhide"]
    check(stats["cr"] == "1" and stats["hp"] == 33.0 and stats["ac"] == 14,
        "Ironhide CR1 HP33 AC14")
    check(stats["damage_dice"] == 1 and stats["damage_sides"] == 10 and stats["damage_bonus"] == 4,
        "Ironhide ranged attack is 1d10+4 bludgeoning")
    check(stats["attack_bonus"] == 4 and stats["speed"] == 21.0,
        "Ironhide ranged attack modifier and slow speed")
    check(is_equal_approx(stats["physical_resistance"], 0.5) and
        is_equal_approx(stats["bludgeoning_vulnerability"], 2.0),
        "Ironhide resists piercing and slashing 50 percent, takes double bludgeoning")
    check(is_equal_approx(world._ironhide_spawn_chance(164.9), 0.16) and
        is_equal_approx(world._ironhide_spawn_chance(165.0), 0.04),
        "Final fifteen seconds lower Ironhide spawn chance")
    check(world.enemy_frames.has("ironhide_attack_0_2"),
        "Ironhide animation remains available")
    var ironhide := {"pos": Vector2(220,0), "kind": "ironhide", "hp": 200.0,
        "walk_clock": 0.0, "rock_cooldown": 0.0}
    world.enemies.clear()
    world.enemies.append(ironhide)
    world._damage_enemy(ironhide, 40.0, "piercing")
    check(is_equal_approx(ironhide["hp"], 180.0), "Piercing damage is halved")
    world._damage_enemy(ironhide, 40.0, "slashing")
    check(is_equal_approx(ironhide["hp"], 160.0), "Slashing damage is halved")
    world._damage_enemy(ironhide, 20.0, "bludgeoning")
    check(is_equal_approx(ironhide["hp"], 120.0), "Bludgeoning damage doubles")
    world._damage_enemy(ironhide, 40.0, "magic")
    check(is_equal_approx(ironhide["hp"], 80.0), "Magic damage remains unchanged")
    world.enemies.clear()
    for i in range(50):
        world._spawn_enemy(1)
    check(world._living_ironhide_count() <= 3 and
        world._living_ironhide_count() > 0, "Ironhide spawns on Floor 3 with three-creature cap")
    world.enemies.clear()
    ironhide["hp"] = 200.0
    ironhide["pos"] = Vector2(220,0)
    ironhide["rock_cooldown"] = 0.0
    world.enemies.append(ironhide)
    world.player_hp = 1000.0
    world.player_max_hp = 1000.0
    world._update_enemies(0.01)
    check(float(ironhide.get("attack_age", -1.0)) == 0.0, "Ironhide winds up rock throw")
    world._update_enemies(0.50)
    check(world.enemy_rocks.size() == 1, "Rock launches on stomp impact")
    if world.enemy_rocks.size() == 1:
        var damage := float(world.enemy_rocks[0]["damage"])
        check(damage >= 5.0 and damage <= 14.0, "Ranged rock rolls 1d10+4")
    var before: float = world.player_hp
    world._update_enemy_rocks(0.80)
    check(world.enemy_rocks.is_empty() and world.player_hp <= before,
        "Rock projectile resolves against player AC")
    world.queue_free()
    await process_frame
    if had_save:
        var file := FileAccess.open(path, FileAccess.WRITE)
        file.store_string(previous_saved)
        file.close()
    else:
        DirAccess.remove_absolute(path)
    progress.load_data()
    progress.fragments = memory[0]
    progress.soul_level = memory[1]
    progress.highest_unlocked_floor = memory[2]
    progress.selected_floor = memory[3]
    progress.ice_witch_unlocked = memory[4]
    choice.selected_character = old_character
    if problems.is_empty():
        print("IRONHIDE_INTEGRATION_TESTS_PASSED")
        quit(0)
    else:
        print("IRONHIDE_INTEGRATION_TESTS_FAILED", problems)
        quit(1)
