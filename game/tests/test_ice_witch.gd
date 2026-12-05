extends SceneTree
# Ice Witch first-death unlock, persistent save, skating/damage/slow,
# upgrade progression, spikes, shatter, and Ironhide range regression.
var errors: Array[String] = []

func check(condition: bool, description: String) -> void:
    if not condition:
        errors.append(description)
        push_error(description)

func _initialize() -> void:
    call_deferred("_run")

func _tap_button(world: Node, button: Button) -> void:
    await process_frame
    var rect := button.get_global_rect()
    check(rect.size.x >= 100 and rect.size.y >= 40, "Unlock dialogue button has a touch-sized target")
    var tap := InputEventMouseButton.new()
    tap.button_index = MOUSE_BUTTON_LEFT
    tap.position = rect.get_center()
    tap.global_position = tap.position
    tap.pressed = true
    world.get_viewport().push_input(tap, true)
    await process_frame
    tap.pressed = false
    world.get_viewport().push_input(tap, true)
    await process_frame

func _run() -> void:
    var progress: Node = root.get_node("ArenaProgress")
    var choice: Node = root.get_node("CharacterChoice")
    var path: String = progress.SAVE_PATH
    var had_save := FileAccess.file_exists(path)
    var original := FileAccess.get_file_as_string(path) if had_save else ""
    var old_memory: Array = [progress.fragments, progress.soul_level,
        progress.highest_unlocked_floor, progress.selected_floor,
        progress.ice_witch_unlocked]
    var old_choice: String = choice.selected_character
    progress.ice_witch_unlocked = false
    choice.selected_character = "archer"
    var first: Node = load("res://scenes/wilderness.tscn").instantiate()
    root.add_child(first)
    first.enemies.append({"kind": "wolf", "pos": Vector2(100, 0), "hp": 22.0, "walk_clock": 0.0})
    first.enemy_rocks.append({"pos": Vector2.ZERO, "direction": Vector2.RIGHT, "damage": 10.0, "life": 1.0})
    first.game_over = true
    first.elapsed = 63.0
    first._show_result()
    check(progress.ice_witch_unlocked, "First death unlocks Ice Witch persistently")
    check(progress.fragments == int(old_memory[0]) + 1, "Death rewards are saved before the cinematic begins")
    check(first.unlock_scene_phase == 1 and first.enemies.is_empty() and first.enemy_rocks.is_empty(),
        "First death clears enemies and projectiles and starts the skate-in scene")
    check(not first.result_panel.visible and not first.unlock_dialogue_panel.visible,
        "Result and dialogue remain hidden while Ice Witch approaches")
    first._process(4.0)
    check(first.unlock_scene_phase == 2 and first.unlock_dialogue_panel.visible,
        "Ice Witch skates up to fallen player before speaking")
    check(first.unlock_dialogue_label.text == "I see you're struggling. Let me show you how to reach your potential.",
        "The exact introduction dialogue is displayed")
    await _tap_button(first, first.unlock_dialogue_button)
    check(first.unlock_scene_phase == 3 and first.unlock_dialogue_label.text == "You have unlocked the Ice Witch",
        "Unlock announcement follows the dialogue")
    await _tap_button(first, first.unlock_dialogue_button)
    check(first.unlock_scene_phase == 0 and first.result_panel.visible and first.earned_soul_fragments == 1,
        "Arena result and earned Soul Fragment appear after unlock acknowledgement")
    first._show_result()
    check(progress.fragments == int(old_memory[0]) + 1,
        "Reopening death results does not duplicate the reward")
    first.queue_free()
    await process_frame
    progress.load_data()
    check(progress.ice_witch_unlocked, "Ice Witch unlock survives a save reload")

    var landing: Control = load("res://scenes/landing.tscn").instantiate()
    root.add_child(landing)
    check(landing.character_buttons.has("ice_witch") and not landing.character_buttons["ice_witch"].disabled,
        "Third character button becomes selectable after death")
    landing._select_character("ice_witch")
    check(landing.selected_character == "ice_witch" and
        landing.portrait.texture.resource_path.contains("/ice_witch/"),
        "Ice Witch portrait uses the uploaded skating character")
    landing.queue_free()
    await process_frame

    choice.selected_character = "ice_witch"
    var world: Node = load("res://scenes/wilderness.tscn").instantiate()
    root.add_child(world)
    check(world.selected_character == "ice_witch" and world.ice_witch_frames.size() == 80,
        "Ice Witch loads the complete eight-direction skating sprites")
    check(is_equal_approx(world.IRONHIDE_ROCK_RANGE, 250.0),
        "Ironhide rock throw range reduced to 250 world units")
    check(is_equal_approx(world._ice_damage_per_second(), 45.0 * (1.0 +
        root.get_node("EquipmentStore").bonus(root.get_node("EquipmentStore").equipped("ice_witch", "weapon"))) *
        (1.0 + progress.soul_bonus("magic", 1))), "Ice base damage is 45 DPS plus equipment/Soul bonuses")
    world._auto_attack()
    check(world.firebolts.is_empty() and world.arrows.is_empty(),
        "Ice Witch does not launch automatic ranged attacks")
    world._lay_ice_between(Vector2.ZERO, Vector2(180, 0))
    check(world.ice_trail.size() >= 7 and world.ice_trail.size() <= world.ICE_MAX_TRAIL_NODES,
        "Ice trail smoothly spans movement and is bounded")
    check(is_equal_approx(world._ice_trail_width(), 60.0) and is_equal_approx(world._ice_trail_lifetime(), 2.0),
        "Baseline Ice Witch trail is 60 units wide and persists for 2 seconds")
    world.enemies.append({"kind": "skeleton", "pos": Vector2(110, 0), "hp": 200.0, "walk_clock": 0.0})
    var enemy: Dictionary = world.enemies[0]
    world._update_ice_trails(0.1)
    check(bool(enemy.get("ice_slow", false)) and float(enemy["hp"]) < 200.0,
        "Enemy on ice is slowed and takes damage over time")
    world.ice_cold_level = 2
    world._update_ice_trails(0.1)
    enemy["pos"] = Vector2(500, 0)
    var before_frostbite: float = enemy["hp"]
    world._update_ice_trails(0.1)
    check(bool(enemy.get("ice_slow", false)) and float(enemy["hp"]) < before_frostbite,
        "Ice Cold II provides lingering slow and a separate frostbite DOT")
    world.ice_cold_level = 3
    world.enemies.clear()
    world.ice_trail.clear()
    var victim: Dictionary = {"kind": "wolf", "pos": Vector2.ZERO, "hp": 1.0, "walk_clock": 0.0}
    var bystander: Dictionary = {"kind": "skeleton", "pos": Vector2(45, 0), "hp": 150.0, "walk_clock": 0.0}
    world.enemies.append(victim)
    world.enemies.append(bystander)
    world._damage_enemy(victim, 2.0, "ice")
    check(not world.enemies.has(victim) and is_equal_approx(float(bystander["hp"]),
        150.0 - world.ICE_SHATTER_DAMAGE) and world.ice_shatters.size() == 1,
        "Ice Cold III shatters enemies killed by ice, damaging neighbors")

    world.slice_of_ice_level = 5
    world.permanent_ice_level = 5
    check(is_equal_approx(world._ice_trail_width(), 135.0), "Five Slice of Ice upgrades expand width to 135")
    check(is_equal_approx(world._ice_trail_lifetime(), 4.5), "Five Permanent Ice upgrades last 4.5 seconds")
    var cooldowns: Array[float] = [3.0, 2.55, 2.10, 1.65, 1.20]
    for level in range(1, 6):
        world.stalagmice_level = level
        check(is_equal_approx(world._stalagmice_cooldown(), cooldowns[level - 1]),
            "StalagmICE level %d cooldown" % level)
    world.stalagmice_level = 1
    world.slice_of_ice_level = 0
    world.permanent_ice_level = 0
    world.ice_spike_cooldown = 0.0
    world.enemies.clear()
    world.ice_trail.clear()
    world._lay_ice_between(Vector2.ZERO, Vector2(100, 0))
    world.enemies.append({"kind": "skeleton", "pos": Vector2(100, 0), "hp": 200.0, "walk_clock": 0.0})
    world._update_ice_trails(1.01)
    check(world.ice_spikes.size() == 1 and is_equal_approx(world.ice_spike_cooldown, 3.0),
        "StalagmICE erupts 1 second after ice forms and observes its cooldown")
    var spikes: int = world.ice_spikes.size()
    world._update_ice_trails(0.1)
    check(world.ice_spikes.size() == spikes, "StalagmICE does not repeatedly erupt during cooldown")
    world.queue_free()
    await process_frame

    if had_save:
        var file := FileAccess.open(path, FileAccess.WRITE)
        file.store_string(original)
        file.close()
    else:
        DirAccess.remove_absolute(path)
    progress.load_data()
    progress.fragments = old_memory[0]
    progress.soul_level = old_memory[1]
    progress.highest_unlocked_floor = old_memory[2]
    progress.selected_floor = old_memory[3]
    progress.ice_witch_unlocked = old_memory[4]
    choice.selected_character = old_choice
    if errors.is_empty():
        print("ICE_WITCH_INTEGRATION_TESTS_PASSED")
        quit(0)
    else:
        print("ICE_WITCH_INTEGRATION_TESTS_FAILED ", errors)
        quit(1)
