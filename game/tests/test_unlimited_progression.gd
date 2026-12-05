extends SceneTree
## Regression for approved XP, HP, ASI, CR gem, proficiency and round rules.
const DndCombat = preload("res://scripts/dnd_combat.gd")
var failures: Array[String] = []
func check(ok: bool, desc: String) -> void:
    if not ok:
        failures.append(desc)
        push_error(desc)
func _initialize() -> void:
    call_deferred("_run")
func _run() -> void:
    check(DndCombat.total_xp_for_level(2) == 300 and DndCombat.total_xp_for_level(3) == 900,
        "Official D&D thresholds through level 3")
    check(DndCombat.total_xp_for_level(20) == 355000 and
        DndCombat.total_xp_for_level(21) == 410000 and
        DndCombat.total_xp_for_level(25) == 680000,
        "Official XP through level20 and custom 5k additional requirement thereafter")
    check(DndCombat.proficiency(1) == 2 and DndCombat.proficiency(5) == 3 and
        DndCombat.proficiency(9) == 4 and DndCombat.proficiency(29) == 9,
        "Proficiency advances every four levels without a cap")
    check(DndCombat.dice_for_basic_attack(1) == 1 and
        DndCombat.dice_for_basic_attack(5) == 2,
        "Basic attacks gain dice at proficiency milestones")
    check(DndCombat.class_starting_hp("archer") == 12 and
        DndCombat.class_starting_hp("druid") == 9,
        "Approved starting hit dice and Constitution")
    var choice: Node = root.get_node("CharacterChoice")
    var old_choice: String = choice.selected_character
    choice.selected_character = "archer"
    var world: Node = load("res://scenes/wilderness.tscn").instantiate()
    root.add_child(world)
    check(world.ARENA_DURATION == 180.0 and world.FINAL_RUSH_START == 165.0,
        "Arena lasts three minutes and ends in a 15 second rush")
    check(world.xp_needed == 300, "Level2 requires 300 XP")
    check(world._gem_color("1/4") != world._gem_color("1"),
        "XP gems differ by Challenge Rating")
    var victim := {"pos": Vector2.ZERO, "kind": "ironhide", "hp": 1.0}
    world.enemies.append(victim)
    world._damage_enemy(victim, 10.0, "fire")
    check(world.pickups.size() == 1 and world.pickups[0]["cr"] == "1" and
        world.pickups[0]["xp"] == 200, "CR1 enemy drops 200 XP gem")
    world.pickups.clear()
    world.player_hp = 1.0
    world._gain_experience(300)
    check(world.player_level == 2 and world.xp_needed == 600 and
        world.player_hp == world.player_max_hp, "Level up rolls HP and fully heals")
    world._gain_experience(6200)
    check(world.player_level == 5 and world.xp_needed == 7500 and
        world.pending_asi_points == 2 and world.asi_panel.visible,
        "At level5, two uncapped ability score points can be assigned")
    var old_bonus: int = world._attack_bonus("dex")
    world._spend_asi("dex")
    world._spend_asi("dex")
    check(world.pending_asi_points == 0 and world._attack_bonus("dex") == old_bonus + 1,
        "DEX ASI changes attack modifier and exits improvement screen")
    world.queue_free()
    await process_frame
    choice.selected_character = old_choice
    if failures.is_empty():
        print("UNLIMITED_PROGRESSION_TESTS_PASSED")
        quit(0)
    else:
        print("UNLIMITED_PROGRESSION_TESTS_FAILED ", failures)
        quit(1)
