extends SceneTree
# Regression for arena thresholds, unlocks, repeatable Soul rewards, and
# character-level-scaled permanent bonuses. Restore the local save on exit.
var problems: Array[String] = []

func check(value: bool, message: String) -> void:
    if not value:
        problems.append(message)
        push_error(message)

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var progress: Node = root.get_node("ArenaProgress")
    var path: String = progress.SAVE_PATH
    var had_save := FileAccess.file_exists(path)
    var original := FileAccess.get_file_as_string(path) if had_save else ""
    var prior_memory := [progress.fragments, progress.soul_level,
        progress.highest_unlocked_floor, progress.selected_floor, progress.ice_witch_unlocked]
    # This regression tests ordinary defeat rewards, not the separate first-death unlock.
    progress.ice_witch_unlocked = true
    progress.fragments = 0
    progress.soul_level = 0
    progress.highest_unlocked_floor = 1
    progress.selected_floor = 1

    for pair in [[0.0, 0], [19.99, 0], [20.0, 1], [39.99, 1],
                 [40.0, 2], [59.99, 2], [60.0, 3], [80.0, 3]]:
        check(progress.fragments_for_seconds(pair[0]) == pair[1],
              "Fragment threshold for %s seconds" % str(pair[0]))
    check(not progress.can_choose_floor(2), "Floor 2 begins locked")
    check(not progress.choose_floor(2) and progress.selected_floor == 1,
          "Locked floor cannot be selected")
    check(progress.award_run(20.0, false, 1) == 1 and progress.fragments == 1,
          "One fragment is awarded for 20 seconds")
    check(progress.award_run(40.0, false, 1) == 2 and progress.fragments == 3,
          "Two additional fragments are awarded on a later 40-second run")
    check(progress.award_run(60.0, true, 1) == 3 and progress.fragments == 6,
          "Clearing Floor 1 grants three fragments")
    check(progress.can_choose_floor(2), "Clearing Floor 1 permanently unlocks Floor 2")
    check(progress.award_run(60.0, true, 1) == 3 and progress.fragments == 9,
          "Replay of Floor 1 awards fragments again")
    check(progress.choose_floor(2) and progress.selected_floor == 2,
          "Unlocked Floor 2 can be selected and saved")

    progress.fragments = 70
    for target in range(1, 5):
        check(progress.level_cost() == 5 + target * 5, "Soul level cost increments by five")
        check(progress.purchase_soul_level() and progress.soul_level == target,
              "Soul level %d can be purchased" % target)
    check(progress.fragments == 0 and not progress.purchase_soul_level(),
          "Costs total 70 and only the first four Soul Levels are implemented")
    for kind in ["health", "armor", "physical", "magic"]:
        check(is_equal_approx(progress.soul_bonus(kind, 1), 0.001),
              kind + " is +0.1 percent at character level one")
        check(is_equal_approx(progress.soul_bonus(kind, 5), 0.005),
              kind + " scales to +0.5 percent at character level five")
    check(progress.soul_bonus("unknown", 7) == 0.0, "Unknown Soul bonuses do nothing")

    progress.save_data()
    progress.fragments = 999
    progress.soul_level = 0
    progress.highest_unlocked_floor = 1
    progress.selected_floor = 1
    progress.load_data()
    check(progress.fragments == 0 and progress.soul_level == 4 and
          progress.highest_unlocked_floor == 2 and progress.selected_floor == 2,
          "Progression round-trips independently of equipment saves")

    root.get_node("CharacterChoice").selected_character = "archer"
    var world: Node = load("res://scenes/wilderness.tscn").instantiate()
    root.add_child(world)
    check(world.arena_floor == 2 and world.player_level == 1,
          "Chosen floor loads with character starting at level one")
    check(is_equal_approx(world._spawn_rate_multiplier(0.0, 1), 1.0),
          "Floor 1 begins at standard enemy spawn rate")
    check(is_equal_approx(world._spawn_rate_multiplier(44.99, 1), 1.0),
          "Floor 1 keeps standard spawn rate before final 15 seconds")
    check(is_equal_approx(world._spawn_rate_multiplier(45.0, 1), 3.0),
          "Floor 1 final 15 seconds triples the enemy spawn rate")
    check(is_equal_approx(world._spawn_rate_multiplier(0.0, 2), 1.5),
          "Floor 2 begins at 1.5x spawn rate")
    check(is_equal_approx(world._spawn_rate_multiplier(45.0, 2), 3.0),
          "Floor 2 final 15 seconds uses 3x spawn rate")
    world.player_level = 5
    world._refresh_soul_scaling()
    check(is_equal_approx(world.player_max_hp, 100.5), "HP +0.5 percent at level five")
    check(is_equal_approx(world.player_damage, root.get_node("EquipmentStore").starting_damage("archer") * 1.005),
          "Physical damage scales with current character level")
    world.elapsed = 42.0
    world.game_over = true
    world._show_result()
    check(world.earned_soul_fragments == 2 and progress.fragments == 2,
          "Defeat after 40 seconds awards two fragments")
    world._show_result()
    check(progress.fragments == 2, "Result screen cannot award the same run twice")
    world.queue_free()
    await process_frame

    progress.selected_floor = 1
    var complete: Node = load("res://scenes/wilderness.tscn").instantiate()
    root.add_child(complete)
    complete.elapsed = 59.95
    complete._process(0.05)
    check(complete.victory and complete.game_over and is_equal_approx(complete.elapsed, 60.0),
          "One-minute arena run ends with victory")
    check(complete.earned_soul_fragments == 3 and progress.fragments == 5,
          "60-second victory awards three fragments")
    complete.queue_free()
    await process_frame

    root.get_node("CharacterChoice").selected_character = "druid"
    var wizard: Node = load("res://scenes/wilderness.tscn").instantiate()
    root.add_child(wizard)
    wizard.player_level = 5
    wizard._refresh_soul_scaling()
    check(is_equal_approx(wizard.player_damage, root.get_node("EquipmentStore").starting_damage("druid") * 1.005),
          "Wizard magic power scales with character level five")
    wizard.queue_free()
    await process_frame

    var landing: Control = load("res://scenes/landing.tscn").instantiate()
    root.add_child(landing)
    check(landing.arena_button.text.contains("Floor 1"), "Landing shows selected floor")
    landing._toggle_floor_choices()
    check(landing.floor_picker.visible, "Floor switcher opens")
    landing._choose_floor(2)
    check(landing.enter_button.text.contains("LEVEL 2") and not landing.floor_picker.visible,
          "Unlocked floor can be selected from preparation")
    landing.queue_free()
    await process_frame

    if had_save:
        var file := FileAccess.open(path, FileAccess.WRITE)
        file.store_string(original)
        file.close()
    else:
        DirAccess.remove_absolute(path)
    progress.load_data()
    # Restore memory values in case the caller had modified them without saving.
    progress.fragments = prior_memory[0]
    progress.soul_level = prior_memory[1]
    progress.highest_unlocked_floor = prior_memory[2]
    progress.selected_floor = prior_memory[3]
    progress.ice_witch_unlocked = prior_memory[4]
    if problems.is_empty():
        print("ARENA_PROGRESS_TESTS_PASSED")
    else:
        print("ARENA_PROGRESS_TESTS_FAILED ", problems)
    quit(0 if problems.is_empty() else 1)
