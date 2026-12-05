extends SceneTree

# Headless integration test for persistent shared equipment and combat effects.
var problems: Array[String] = []
var store: Node
var previous_save: String = ""
var had_save := false

func check(condition: bool, description: String) -> void:
    if not condition:
        problems.append(description)
        push_error(description)

func _initialize() -> void:
    call_deferred("_run")

func _world(character: String) -> Node:
    root.get_node("CharacterChoice").selected_character = character
    var scene: Node = load("res://scenes/wilderness.tscn").instantiate()
    root.add_child(scene)
    return scene

func _run() -> void:
    store = root.get_node("EquipmentStore")
    var path: String = store.SAVE_PATH
    had_save = FileAccess.file_exists(path)
    if had_save:
        previous_save = FileAccess.get_file_as_string(path)
    store.owned.clear()
    store.loadouts = {"druid": {"weapon": "", "armor": ""}, "archer": {"weapon": "", "armor": ""}}
    store.save_data()

    check(store.random_drop(RandomNumberGenerator.new()).split("_").size() == 2, "Drop IDs must include type and rarity")
    for item_id in ["bow_common", "bow_uncommon", "bow_rare", "bow_epic", "bow_legendary",
                    "staff_common", "staff_uncommon", "staff_rare", "staff_epic", "staff_legendary",
                    "armor_common", "armor_uncommon", "armor_rare", "armor_epic", "armor_legendary"]:
        check(store.valid_id(item_id), "Valid equipment: " + item_id)
    check(not store.valid_id("axe_legendary"), "Invalid equipment excluded")
    check(not store.equip("archer", "weapon", "bow_legendary"), "Cannot equip unowned gear")
    check(store.acquire("bow_rare"), "First acquisition succeeds")
    check(not store.acquire("bow_rare"), "Duplicate acquisition fails")
    check(store.acquire("armor_legendary"), "Armor acquired")
    check(store.acquire("staff_uncommon"), "Staff acquired")
    check(not store.equip("druid", "weapon", "bow_rare"), "Druid cannot equip bow")
    check(store.equip("archer", "weapon", "bow_rare"), "Archer equips bow")
    check(store.equip("druid", "weapon", "staff_uncommon"), "Druid equips staff")
    check(store.equip("archer", "armor", "armor_legendary"), "Archer equips armor")
    check(store.equip("druid", "armor", "armor_legendary"), "Druid shares same armor")
    check(absf(store.bonus("bow_rare") - 0.35) < 0.001, "Rare bow +35% damage")
    check(absf(store.bonus("armor_legendary") - 0.30) < 0.001, "Legendary armor 30% reduction")
    check(store.item_list("archer", "weapon").has("bow_rare"), "Archer inventory lists owned bow")
    check(not store.item_list("druid", "weapon").has("bow_rare"), "Druid weapon inventory hides bow")
    store.load_data()
    check(store.owned.size() == 3, "Save reload retains exactly three distinct items")
    check(store.equipped("archer", "weapon") == "bow_rare", "Archer weapon persists")
    check(store.equipped("druid", "weapon") == "staff_uncommon", "Druid weapon persists")
    check(store.equipped("archer", "armor") == "armor_legendary" and store.equipped("druid", "armor") == "armor_legendary", "Shared armor loadouts persist")

    var archer := _world("archer")
    check(archer.player_level == 1 and absf(archer.player_damage - 24.3) < 0.01, "Fresh Archer level 1 with rare-bow damage")
    archer.enemies.clear()
    archer.enemies.append({"pos": Vector2(230.0, 0.0), "kind": "wolf", "hp": 1000.0, "walk_clock": 0.0})
    for i in range(20):
        archer._spawn_arrow(Vector2.ZERO, Vector2(270, 0))
        archer._update_arrows(0.40)
    check(float(archer.enemies[0]["hp"]) < 1000.0,
        "Rare bow boosts successful D&D arrow hits while misses remain possible")
    archer.enemies.clear()
    archer._roll_equipment_drop(Vector2.ZERO) # stochastic; next force a collectible for pickup logic
    archer.equipment_drops.clear()
    archer.equipment_drops.append({"pos": Vector2.ZERO, "id": "armor_epic"})
    archer._collect_equipment_drops()
    check(store.owned.has("armor_epic") and archer.run_loot.has("armor_epic"), "Pickup permanently owns and records new gear")
    archer.equipment_drops.append({"pos": Vector2.ZERO, "id": "armor_epic"})
    archer._collect_equipment_drops()
    check(archer.duplicate_count == 1, "Duplicate pickups counted but not stacked")
    archer.queue_free()
    await process_frame

    var druid := _world("druid")
    check(druid.player_level == 1 and absf(druid.player_damage - 21.6) < 0.01, "Druid starts level 1 with uncommon staff")
    druid.enemies.clear()
    druid.enemies.append({"pos": Vector2(220, 0), "kind": "wolf", "hp": 100.0, "walk_clock": 0.0})
    druid._damage_enemy(druid.enemies[0], druid.player_damage)
    check(absf(float(druid.enemies[0]["hp"]) - 78.4) < 0.02, "Staff bonus applies to druid damage")
    druid.queue_free()
    await process_frame
    store.load_data()
    check(store.owned.has("armor_epic"), "Collected drop persists after a run")

    if had_save:
        var previous := FileAccess.open(path, FileAccess.WRITE)
        previous.store_string(previous_save)
        previous.close()
    else:
        DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
    store.load_data()
    if problems.is_empty():
        print("EQUIPMENT_INTEGRATION_TESTS_PASSED")
        quit(0)
    else:
        print("EQUIPMENT_INTEGRATION_TESTS_FAILED", problems)
        quit(1)
