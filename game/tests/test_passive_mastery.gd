extends SceneTree

# Universal passive ranks, line selection limits and combat mastery regression.
var failures: Array[String] = []

func check(ok: bool, description: String) -> void:
    if not ok:
        failures.append(description)
        push_error(description)

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var choice: Node = root.get_node("CharacterChoice")
    var previous: String = choice.selected_character
    choice.selected_character = "druid"
    var world: Node = load("res://scenes/wilderness.tscn").instantiate()
    root.add_child(world)
    check(world.PASSIVE_ORDER.size() == 10, "Exactly ten universal passive choices")
    check(world.passive_ranks.is_empty() and world.active_ranks.is_empty(), "Each run starts with empty upgrade selections")
    check(not world._available_upgrade_ids().has("attack_speed"), "Wizard cannot upgrade attack speed")
    for id in ["attack_power", "move_speed", "dodge", "crit_chance", "max_health"]:
        check(world._available_upgrade_ids().has(id), "Passive available initially: " + id)
        world._choose_upgrade(id)
    check(world.passive_ranks.size() == 5, "Exactly five different passive lines selected")
    for id in ["crit_damage", "armor", "experience", "life_steal", "area"]:
        check(not world._available_upgrade_ids().has(id), "Sixth passive line must not appear: " + id)
        var rank_count: int = world.passive_ranks.size()
        world._choose_upgrade(id)
        check(world.passive_ranks.size() == rank_count, "Direct sixth-passive attempt rejected")
    check(world._available_upgrade_ids().has("attack_power"), "Previously selected passive remains upgradable")
    for rank in range(2, 6):
        world._choose_upgrade("attack_power")
        check(world._passive_rank("attack_power") == rank, "Passive progresses through rank %d" % rank)
    check(is_equal_approx(world._passive_bonus("attack_power"), 0.50), "Attack Power final rank gives +50% base damage")
    check(not world._available_upgrade_ids().has("attack_power"), "Fully mastered passive no longer offered")
    check(is_equal_approx(world._passive_bonus("move_speed"), 0.10), "Rank I uses weighted +10% of max bonus")
    check(world.passive_ranks.size() == 5, "Upgrading a passive does not take a sixth slot")

    # Mastery deals doubled damage on some hits without requiring history storage.
    world.passive_ranks.erase("crit_chance")
    var target: Dictionary = {"kind": "skeleton", "hp": 10000.0, "pos": Vector2(250, 0), "walk_clock": 0.0}
    world.enemies.append(target)
    var doubled := 0
    for i in range(40):
        var before: float = target["hp"]
        world._damage_enemy(target, 10.0, "magic")
        var done: float = before - float(target["hp"])
        if is_equal_approx(done, 30.0):
            doubled += 1
        else:
            check(is_equal_approx(done, 15.0), "Non-crit hit is +50% or doubled +50%")
    check(doubled > 0 and doubled < 40, "Rank V Attack Power procs in approximately half of hits")

    world.passive_ranks["crit_chance"] = 5
    world.damage_hit_counter = 4
    world._damage_enemy(target, 10.0, "magic")
    check(bool(world.damage_popups.back()["critical"]), "Rank V critical chance guarantees the fifth hit")
    world.enemies.clear()

    # Armor mastery: exactly one full hit blocked during each ten-second window.
    world.passive_ranks = {"armor": 5}
    world.player_hp = world.player_max_hp
    world.armor_mastery_cooldown = 0.0
    world._take_player_hit(10.0)
    check(is_equal_approx(world.player_hp, world.player_max_hp) and is_equal_approx(world.armor_mastery_cooldown, 10.0), "Armor mastery absorbs first hit")
    var armor_hit_expected: float = 10.0 * (1.0 - world._armor_protection())
    world._take_player_hit(10.0)
    check(is_equal_approx(world.player_hp, world.player_max_hp - armor_hit_expected), "Second hit applies existing equipment plus passive armor reduction")

    world.passive_ranks = {"dodge": 5}
    world.dodge_chance = 1.0 # force dodge to test the healing mastery, not probability
    world.rng.seed = 212121
    world.player_hp = 4.0
    for i in range(30):
        world._take_player_hit(10.0)
    check(world.player_hp > 4.0 and world.player_hp <= world.player_max_hp,
        "Dodge mastery heals from actual avoided damage with no damage-history tracking")
    world.dodge_chance = 0.0

    var enemy_block: Dictionary = {"kind": "wolf", "pos": Vector2.ZERO, "hp": 22.0}
    world.enemies.append(enemy_block)
    world.player_pos = Vector2.ZERO
    world.passive_ranks = {}
    world._resolve_player_collision()
    check(world.player_pos.distance_to(Vector2.ZERO) >= 34.0,
        "Without movement mastery, player collides with enemy unit bodies")
    world.passive_ranks = {"move_speed": 5}
    world.player_pos = Vector2.ZERO
    world._resolve_player_collision()
    check(world.player_pos == Vector2.ZERO,
        "Movement mastery allows passing through enemy bodies")
    world.enemies.clear()
    world.passive_ranks = {"max_health": 5}
    world._refresh_soul_scaling()
    check(is_equal_approx(world.player_max_hp, 13.5), "Max Health mastery gives +50% of Wizard base 9 HP")
    world.passive_ranks = {"experience": 5}
    world.player_xp = 0
    world.xp_fraction = 0.0
    world._gain_experience(1)
    world._gain_experience(1)
    check(world.player_xp == 3, "Fractional +50% XP is carried across pickups")

    world.selected_character = "archer"
    check(world._available_upgrade_ids().has("ensnaring_strike"), "Archer has its class-only Ranger abilities")
    for id in world.ACTIVE_POOLS["archer"]:
        world._choose_upgrade(id)
    check(world.active_ranks.size() == 5, "Five distinct active lines can be selected")
    world.selected_character = "druid"
    check(not world._available_upgrade_ids().has("chromatic_orb"), "Active selection is limited to five distinct lines")
    world.queue_free()
    choice.selected_character = previous
    await process_frame
    if failures.is_empty():
        print("PASSIVE_MASTERY_TESTS_PASSED")
        quit(0)
    else:
        print("PASSIVE_MASTERY_TESTS_FAILED ", failures)
        quit(1)
