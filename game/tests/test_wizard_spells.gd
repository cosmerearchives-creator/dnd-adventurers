extends SceneTree

var failures: Array[String] = []
func check(ok: bool, note: String) -> void:
    if not ok:
        failures.append(note)
        push_error(note)

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var choice: Node = root.get_node("CharacterChoice")
    var old: String = choice.selected_character
    choice.selected_character = "druid"
    var world: Node = load("res://scenes/wilderness.tscn").instantiate()
    root.add_child(world)
    check(world.WizardSpells.IDS.size() == 10, "Ten Wizard actives")
    check(world.ACTIVE_POOLS["druid"].size() == 10, "Wizard pool contains ten choices")
    check(world.active_ranks.is_empty(), "Wizard begins with no actives")
    for id in world.WizardSpells.IDS:
        check(world._available_upgrade_ids().has(id), "Spell selectable: " + id)
        check(int(world.ACTIVE_MAX_RANKS[id]) == 5, "Spell rank cap 5: " + id)
    for id in world.WizardSpells.IDS.slice(0, 5):
        world._choose_upgrade(id)
    check(world.active_ranks.size() == 5, "Five different Wizard active lines")
    for id in world.WizardSpells.IDS.slice(5):
        check(not world._available_upgrade_ids().has(id), "Sixth active excluded: " + id)
    for i in range(4):
        world._choose_upgrade("chromatic_orb")
    check(world._wizard_rank("chromatic_orb") == 5, "Chromatic Orb mastery rank")
    check(not world._available_upgrade_ids().has("chromatic_orb"), "Max rank removed from pool")
    world._toggle_wizard_preview()
    check(world.wizard_preview_mode and world.active_ranks.size() == 10, "Preview unlocks ten spells")
    for id in world.WizardSpells.IDS:
        world._wizard_cast(id)
    world._toggle_wizard_preview()
    check(not world.wizard_preview_mode and world.active_ranks.size() == 5 and world._wizard_rank("chromatic_orb") == 5, "Preview restores prior selections")
    world.enemies.clear()
    var foe: Dictionary = {"kind": "skeleton", "pos": Vector2(80.0, 0.0), "hp": 100000.0, "hurt": 0.0}
    world.enemies.append(foe)
    for id in world.WizardSpells.IDS:
        world.active_ranks[id] = 5
        world._wizard_cast(id)
    check(not world.wizard_effects.is_empty() and not world.wizard_projectiles.is_empty(), "Spells create visual effects and projectiles")
    for i in range(30):
        world._update_wizard_spells(0.1)
    check(float(foe["hp"]) < 100000.0, "Wizard spells damage enemies")
    world.queue_free()
    choice.selected_character = old
    await process_frame
    if failures.is_empty():
        print("WIZARD_SPELL_TESTS_PASSED")
        quit(0)
    else:
        print("WIZARD_SPELL_TESTS_FAILED ", failures)
        quit(1)
