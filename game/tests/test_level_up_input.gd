extends SceneTree

# Regression: level-up pauses gameplay, but upgrade buttons must remain clickable.
var problems: Array[String] = []

func check(ok: bool, msg: String) -> void:
    if not ok:
        problems.append(msg)
        push_error(msg)

func _initialize() -> void:
    call_deferred("_run")

func _tap(world: Node, point: Vector2) -> void:
    var tap := InputEventMouseButton.new()
    tap.button_index = MOUSE_BUTTON_LEFT
    tap.position = point
    tap.global_position = point
    tap.pressed = true
    world.get_viewport().push_input(tap, true)
    await process_frame
    tap.pressed = false
    world.get_viewport().push_input(tap, true)
    await process_frame

func _run() -> void:
    for kind in ["druid", "archer"]:
        change_scene_to_file("res://scenes/landing.tscn")
        await process_frame
        await process_frame
        var landing := current_scene
        await process_frame
        await _tap(landing, landing.character_buttons[kind].get_global_rect().get_center())
        landing.get_node("PreparationScroll").ensure_control_visible(landing.enter_button)
        await process_frame
        var enter_point: Vector2 = landing.enter_button.get_global_rect().get_center()
        await _tap(landing, enter_point)
        await process_frame
        var world := current_scene
        check(world.selected_character == kind and world.player_level == 1, "Landing starts a level-one " + kind)
        world.pending_levels = 1
        world._show_level_menu()
        check(world.leveling and world.level_panel.visible, "Level-up visible and gameplay paused: " + kind)
        check(world.upgrade_list.get_child_count() == 3, "Three upgrade buttons presented: " + kind)
        var first: Button = world.upgrade_list.get_child(0) as Button
        await process_frame
        var rect: Rect2 = first.get_global_rect()
        check(rect.size.x > 250.0 and rect.size.y > 95.0, "Upgrade hit target valid: " + kind)
        await _tap(world, rect.get_center())
        check(not world.leveling and world.pending_levels == 0 and not world.level_panel.visible,
            "Upgrade selection responds to tap and resumes the run: " + kind)
        world.pending_levels = 2
        world._show_level_menu()
        await process_frame
        var second_rect: Rect2 = (world.upgrade_list.get_child(1) as Button).get_global_rect()
        await _tap(world, second_rect.get_center())
        check(world.leveling and world.pending_levels == 1 and world.level_panel.visible,
            "Consecutive levels retain one pending choice: " + kind)
        await process_frame
        var final_rect: Rect2 = (world.upgrade_list.get_child(2) as Button).get_global_rect()
        await _tap(world, final_rect.get_center())
        check(not world.leveling and world.pending_levels == 0 and not world.level_panel.visible,
            "Consecutive upgrades both work and resume combat: " + kind)
    if problems.is_empty():
        print("LEVEL_UP_INPUT_TESTS_PASSED")
        quit(0)
    else:
        print("LEVEL_UP_INPUT_TESTS_FAILED ", problems)
        quit(1)
