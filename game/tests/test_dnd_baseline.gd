extends SceneTree
const DndCombat = preload("res://scripts/dnd_combat.gd")
var failures: Array[String] = []

func check(ok: bool, description: String) -> void:
    if not ok:
        failures.append(description)
        push_error(description)

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var choice: Node = root.get_node("CharacterChoice")
    var old_choice: String = choice.selected_character
    choice.selected_character = "druid"
    var world: Node = load("res://scenes/wilderness.tscn").instantiate()
    root.add_child(world)
    check(DndCombat.WIZARD_ABILITIES == {"str": 8, "dex": 14, "con": 16, "int": 17, "wis": 12, "cha": 10}, "Wizard approved ability scores")
    check(DndCombat.modifier(8) == -1 and DndCombat.modifier(17) == 3, "D&D ability modifiers")
    check(DndCombat.wizard_hp() == 9 and world.player_max_hp == 9.0 and world.player_hp == 9.0, "Wizard starts at 9 HP")
    check(world._player_armor_class() == 12, "Wizard AC 12")
    check(DndCombat.wizard_spell_attack() == 5 and DndCombat.wizard_spell_dc() == 13, "Wizard spell attack +5 and DC 13")
    check(world.ENEMY_TYPES["wolf"]["hp"] == 11.0 and world.ENEMY_TYPES["wolf"]["ac"] == 12, "2024 Wolf HP 11 AC 12")
    check(world.ENEMY_TYPES["goblin"]["hp"] == 10.0 and world.ENEMY_TYPES["goblin"]["ac"] == 15, "2024 Goblin HP 10 AC 15")
    check(world.ENEMY_TYPES["wolf"]["damage_dice"] == 1 and world.ENEMY_TYPES["wolf"]["damage_bonus"] == 2, "Wolf bite 1d6+2")
    check(world.ENEMY_TYPES["goblin"]["damage_dice"] == 1 and world.ENEMY_TYPES["goblin"]["attacks"] == 2, "Goblin double scimitar attack, 1d6+2 each")
    world.enemies.clear()
    world._spawn_enemy(1)
    var generated: Dictionary = world.enemies[0]
    check(float(generated["hp"]) == float(world.ENEMY_TYPES[generated["kind"]]["hp"]), "Spawn uses D&D monster HP")
    var random := RandomNumberGenerator.new()
    random.seed = 12345
    for i in range(50):
        var rolled := DndCombat.roll_dice(random, 1, 6, 2)
        check(rolled >= 3 and rolled <= 8, "Enemy damage remains in 1d6+2 range")
    var hits := 0
    var misses := 0
    for i in range(120):
        if DndCombat.attack_hits(random, 5, 15):
            hits += 1
        else:
            misses += 1
    check(hits > 0 and misses > 0, "Armor Class governs attack rolls")
    var landing: Node = load("res://scenes/landing.tscn").instantiate()
    root.add_child(landing)
    check(landing.stats.text.contains("HP 9") and landing.stats.text.contains("AC 12") and landing.stats.text.contains("Spell Attack +5"), "Preparation screen displays Wizard combat stats")
    landing.queue_free()
    world.queue_free()
    await process_frame
    choice.selected_character = old_choice
    if failures.is_empty():
        print("DND_BASELINE_TESTS_PASSED")
        quit(0)
    else:
        print("DND_BASELINE_TESTS_FAILED ", failures)
        quit(1)
