extends SceneTree
## Archer regression: D&D attacks, accurate arrows, ten upgraded abilities and rank V.
var failures: Array[String] = []
func check(ok: bool, label: String) -> void:
    if not ok:
        failures.append(label)
        push_error(label)
func _initialize() -> void:
    call_deferred("_run")
func _run() -> void:
    var progress: Node = root.get_node("ArenaProgress")
    var old_soul: int = progress.soul_level
    var choice: Node = root.get_node("CharacterChoice")
    var old_choice: String = choice.selected_character
    progress.soul_level = 0
    choice.selected_character = "archer"
    var world: Node = load("res://scenes/wilderness.tscn").instantiate()
    root.add_child(world)
    check(world.selected_character == "archer", "Archer is selected")
    check(world.player_max_hp == 12.0 and world._player_armor_class() == 13, "D&D Archer HP and AC")
    check(is_equal_approx(world.ATTACK_COOLDOWN, 0.5), "Basic attack every half second")
    check(world.ACTIVE_POOLS["archer"].size() == 10, "Ten Archer active abilities are available")
    check(world._available_upgrade_ids().has("swift_quiver") and
          world._available_upgrade_ids().has("ensnaring_strike"), "New Archer abilities appear as upgrades")
    world.enemies.clear()
    var primary := {"pos": Vector2(220, 0), "kind": "wolf", "hp": 1000.0, "walk_clock": 0.0}
    var secondary := {"pos": Vector2(280, 20), "kind": "wolf", "hp": 1000.0, "walk_clock": 0.0}
    world.enemies.append(primary)
    world.enemies.append(secondary)
    world._auto_attack()
    check(world.pending_arrows.size() == 1, "Archer draws before shooting")
    world._release_pending_arrows()
    check(world.arrows.size() == 1 and world.firebolts.is_empty(), "Archer fires physical arrows")
    world._update_arrows(0.35)
    check(world.arrows.is_empty(), "Arrow resolves on its first obstacle")
    # Test repeated attack rolls because d20 misses are now intentional.
    for i in range(35):
        world._spawn_arrow(Vector2.ZERO, Vector2(270, 0))
        world._update_arrows(0.4)
    check(float(primary["hp"]) < 1000.0 and float(primary["hp"]) > 600.0,
        "Longbow rolls D&D damage and hit chance instead of fixed 18")
    world.enemies.clear()
    world.enemies.append({"pos": Vector2(200, 70), "kind": "wolf", "hp": 100.0})
    world._spawn_arrow(Vector2.ZERO, Vector2(200, 0))
    world._update_arrows(0.4)
    check(is_equal_approx(float(world.enemies[0]["hp"]), 100.0),
        "Straight arrows do not home into enemies off their flight path")
    world.arrows.clear()
    world.enemies.clear()
    primary = {"pos": Vector2(220, 0), "kind": "wolf", "hp": 1500.0}
    secondary = {"pos": Vector2(260, 15), "kind": "goblin", "hp": 1500.0}
    world.enemies.append(primary)
    world.enemies.append(secondary)
    world.active_ranks["hunters_mark"] = 5
    world._archer_cast("hunters_mark", 5, primary)
    check(float(primary.get("marked_until", 0.0)) > world.elapsed, "Hunter's Mark attaches to a target")
    world._archer_hit_effects(primary, primary["pos"], {}, true)
    check(float(primary["hp"]) < 1500.0, "Hunter's Mark adds force damage on impact")
    world.active_ranks["ensnaring_strike"] = 5
    world._archer_cast("ensnaring_strike", 5, primary)
    check(world.archer_ensnare_primed == 5, "Ensnaring Strike primes the next arrow")
    var prepared: Dictionary = world._archer_prepare_shot(primary)
    check(int(prepared.get("ensnare", 0)) == 5 and world.archer_ensnare_primed == 0,
        "Ensnaring Strike is consumed once")
    world.active_ranks["cordon_of_arrows"] = 5
    world._archer_cast("cordon_of_arrows", 5, primary)
    check(world.archer_traps.size() == 12, "Cordon of Arrows V plants twelve traps")
    world.active_ranks["conjure_volley"] = 5
    world._archer_cast("conjure_volley", 5, primary)
    check(world.archer_volleys.size() == 1, "Conjure Volley V queues two additional volleys")
    world.active_ranks["swift_quiver"] = 5
    world._archer_cast("swift_quiver", 5, primary)
    check(world.archer_swift_until > world.elapsed, "Swift Quiver lasts three seconds")
    world.arrows.clear()
    world._archer_swift_extras(primary)
    check(world.arrows.size() == 1, "Swift Quiver extra arrows require different targets")
    world.arrows.clear()
    world.active_ranks.clear()
    world.passive_ranks.clear()
    for id in world.ACTIVE_POOLS["archer"].slice(0, 5):
        world.active_ranks[id] = 5
    for id in world.PASSIVE_ORDER.slice(0, 5):
        world.passive_ranks[id] = 5
    check(world._available_upgrade_ids().is_empty(), "Ten mastered lines stop upgrade menus")
    world.queue_free()
    await process_frame
    progress.soul_level = old_soul
    choice.selected_character = old_choice
    if failures.is_empty():
        print("ARCHER_INTEGRATION_TESTS_PASSED")
        quit(0)
    else:
        print("ARCHER_INTEGRATION_TESTS_FAILED", failures)
        quit(1)
