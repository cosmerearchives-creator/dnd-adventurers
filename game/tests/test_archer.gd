extends SceneTree

# Executable headless Godot integration smoke test.
var problems: Array[String] = []

func check(condition: bool, message: String) -> void:
    if not condition:
        problems.append(message)
        push_error(message)

func _initialize() -> void:
    if root.get_node_or_null("CharacterChoice") == null:
        var state: Node = load("res://scripts/character_choice.gd").new()
        state.name = "CharacterChoice"
        root.add_child(state)
    call_deferred("_run")

func _make_world(kind: String) -> Node:
    root.get_node("CharacterChoice").selected_character = kind
    var world: Node = load("res://scenes/wilderness.tscn").instantiate()
    root.add_child(world)
    return world

func _run() -> void:
    root.get_node("CharacterChoice").selected_character = ""
    var choose := _make_world("")
    check(choose.choosing_character, "Fresh launch must show character selection")
    check(choose.character_panel.visible, "Character panel should be visible")
    choose.pending_character = "archer"
    choose._start_character()
    check(not choose.choosing_character and choose.selected_character == "archer", "Starting Archer must begin gameplay")
    check(root.get_node("CharacterChoice").selected_character == "archer", "Character choice must persist through restart")
    choose.queue_free()
    await process_frame

    var world := _make_world("archer")
    check(not world.choosing_character, "Restart must bypass chooser")
    check(world.selected_character == "archer", "Restart must preserve Archer")
    world.enemies.clear()
    world.enemies.append({"pos": Vector2(250, 0), "kind": "wolf", "hp": 100.0, "walk_clock": 0.0})
    world._auto_attack()
    check(world.pending_arrows.size() == 1, "Archer draws before releasing")
    world._release_pending_arrows()
    check(world.arrows.size() == 1 and world.firebolts.is_empty(), "Archer shoots arrows instead of firebolts")
    world._update_arrows(0.35)
    check(absf(float(world.enemies[0]["hp"]) - 82.0) < 0.01, "Normal arrow deals 18 damage")
    check(world.arrows.is_empty(), "Arrow stops at first hit")

    world.enemies.clear()
    world.enemies.append({"pos": Vector2(200, 0), "kind": "wolf", "hp": 100.0, "walk_clock": 0.0})
    world.enemies.append({"pos": Vector2(310, 0), "kind": "wolf", "hp": 100.0, "walk_clock": 0.0})
    world.piercing_level = 1
    world._spawn_arrow(Vector2.ZERO, Vector2(400, 0))
    world._update_arrows(0.5)
    check(absf(float(world.enemies[0]["hp"]) - 82.0) < 0.01, "Piercing damages first enemy")
    check(absf(float(world.enemies[1]["hp"]) - 82.0) < 0.01, "Piercing damages second enemy")

    world.arrows.clear()
    world.piercing_level = 0
    world.ricochet_level = 1
    world.enemies.clear()
    world.enemies.append({"pos": Vector2(200, 0), "kind": "wolf", "hp": 100.0, "walk_clock": 0.0})
    world.enemies.append({"pos": Vector2(260, 100), "kind": "wolf", "hp": 100.0, "walk_clock": 0.0})
    world._spawn_arrow(Vector2.ZERO, Vector2(300, 0))
    world._update_arrows(0.25)
    check(world.arrows.size() == 1, "Ricochet continues from first hit")
    if world.arrows.size() == 1:
        world._update_arrows(0.25)
    check(absf(float(world.enemies[1]["hp"]) - 88.3) < 0.01, "Ricochet deals 65% damage")

    world.arrows.clear()
    world.enemies.clear()
    world.enemies.append({"pos": Vector2(200, 70), "kind": "wolf", "hp": 100.0, "walk_clock": 0.0})
    world._spawn_arrow(Vector2.ZERO, Vector2(200, 0))
    world._update_arrows(0.3)
    check(float(world.enemies[0]["hp"]) == 100.0, "Straight arrows must miss targets outside the flight path")
    world.arrows.clear()
    world.enemies.clear()
    world._spawn_arrow(Vector2.ZERO, Vector2(1000, 0))
    world._update_arrows(1.0)
    check(world.arrows.is_empty(), "Arrows expire after 600 units")
    world.enemies.append({"pos": Vector2(200, 0), "kind": "wolf", "hp": 100.0, "walk_clock": 0.0})
    world.heavy_arrow_bonus = 0.35
    world._spawn_arrow(Vector2.ZERO, Vector2(250, 0))
    world._update_arrows(0.3)
    check(absf(float(world.enemies[0]["hp"]) - 75.7) < 0.01, "Heavy Arrows add 35% damage at the cap")
    world.arrows.clear()
    world.extra_arrow = true
    world.attack_timer = 0.0
    world._auto_attack()
    world._release_pending_arrows()
    check(world.arrows.size() == 2, "Twin Shot fires two arrows")

    world.queue_free()
    await process_frame
    var druid := _make_world("druid")
    druid.enemies.clear()
    druid.enemies.append({"pos": Vector2(250, 0), "kind": "wolf", "hp": 100.0, "walk_clock": 0.0})
    druid._auto_attack()
    check(druid.firebolts.size() == 1 and druid.arrows.is_empty(), "Druid retains original firebolt mechanic")
    druid.queue_free()

    if problems.is_empty():
        print("ARCHER_INTEGRATION_TESTS_PASSED")
        quit(0)
    else:
        print("ARCHER_INTEGRATION_TESTS_FAILED", problems)
        quit(1)
