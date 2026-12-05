extends SceneTree

var problems: Array[String] = []
var store: Node
var landing: Control

func check(ok: bool, reason: String) -> void:
    if not ok:
        problems.append(reason)
        push_error(reason)

func _initialize() -> void:
    call_deferred("_run")

func _tap(button: Button) -> void:
    landing.get_node("PreparationScroll").ensure_control_visible(button)
    await process_frame
    await process_frame
    var tap := InputEventMouseButton.new()
    tap.button_index = MOUSE_BUTTON_LEFT
    tap.position = button.get_global_rect().get_center()
    tap.global_position = tap.position
    tap.pressed = true
    root.push_input(tap, true)
    await process_frame
    tap.pressed = false
    root.push_input(tap, true)
    await process_frame

func _run() -> void:
    store = root.get_node("EquipmentStore")
    var progression: Node = root.get_node("ArenaProgress")
    var previous_progression := [progression.fragments, progression.soul_level, progression.highest_unlocked_floor, progression.selected_floor]
    progression.fragments = 0
    progression.soul_level = 0
    progression.highest_unlocked_floor = 1
    progression.selected_floor = 1
    var path: String = store.SAVE_PATH
    var had_save := FileAccess.file_exists(path)
    var previous_save := FileAccess.get_file_as_string(path) if had_save else ""
    # Seed an existing v1 save to exercise compatibility through the real store.
    var save := FileAccess.open(path, FileAccess.WRITE)
    save.store_string('{"version":1,"owned":["staff_epic","bow_rare","armor_common"],"loadouts":{"druid":{"weapon":"staff_epic","armor":""},"archer":{"weapon":"","armor":""}}}')
    save.close()
    store.load_data()

    change_scene_to_file("res://scenes/landing.tscn")
    await process_frame
    await process_frame
    landing = current_scene
    check(landing.selected_character == "druid" and landing.character_buttons["druid"].text == "Wizard", "New launch shows Wizard with save-compatible internal character ID")
    check(landing.character_buttons.has("ice_witch"), "Landing includes Ice Witch as a third character")
    check(landing.character_buttons["ice_witch"].disabled == not progression.ice_witch_unlocked,
        "Ice Witch button lock follows saved first-death unlock")
    check(landing.portrait.texture.resource_path.contains("/druid/"), "Wizard has the new sprite")
    check(landing.stats.text.contains("HP 9") and landing.stats.text.contains("Fire Bolt 1d10 + INT") and is_equal_approx(store.starting_damage("druid"), 27.0), "Wizard displays D&D base stats while preserving equipped staff loadout")
    check(landing.arena_button.text.contains("Floor 1"), "First floor selected by default")
    check(landing.soul_upgrade.disabled, "Soul upgrade disabled until fragments are earned")
    check(landing.soul_info.text == "SOUL LEVEL 0", "Soul Level has a dedicated heading")
    var fragment_text: Label = landing.soul_info.get_parent().get_node("SoulFragmentsLabel")
    check(fragment_text.text == "Soul Fragments: 0 / 10", "Fragments have their own line and cost")
    check(landing.soul_effect.get_parent() == landing.soul_info.get_parent(), "Bonus description shares the vertically stacked text column")
    await process_frame
    var info_rect: Rect2 = landing.soul_info.get_global_rect()
    var fragments_rect: Rect2 = fragment_text.get_global_rect()
    var effect_rect: Rect2 = landing.soul_effect.get_global_rect()
    var button_rect: Rect2 = landing.soul_upgrade.get_global_rect()
    check(info_rect.end.y <= fragments_rect.position.y and fragments_rect.end.y <= effect_rect.position.y,
        "Soul text lines never overlap vertically")
    check(info_rect.end.x < button_rect.position.x and fragments_rect.end.x < button_rect.position.x and effect_rect.end.x < button_rect.position.x,
        "Soul text and level-up button stay in separate columns")
    check(landing.item_buttons.size() == 3, "Shared grid includes armor and both classes' weapons")
    await _tap(landing.weapon_button)
    check(landing.inspector.text.contains("Epic Staff"), "Weapon slot inspects equipped weapon")
    await _tap(landing.character_buttons["archer"])
    check(landing.portrait.texture.resource_path.contains("/archer/"), "Switching changes the sprite")
    check(landing.stats.text.contains("HP 12") and landing.stats.text.contains("1d8 + DEX"), "Archer starts with an independent loadout")
    await _tap(landing.item_buttons["staff_epic"])
    check(landing.inspector.text.contains("Wizard / Ice Witch / Wildheart only") and landing.equip_button.disabled, "Other-class weapon can be inspected but cannot be equipped")
    await _tap(landing.item_buttons["bow_rare"])
    check(landing.inspector.text.contains("Rare Bow") and not landing.equip_button.disabled, "Compatible item can be equipped directly")
    await _tap(landing.equip_button)
    check(store.equipped("archer", "weapon") == "bow_rare", "Equipping updates Archer")
    check(landing.stats.text.contains("Weapon bonus +35%"), "Weapon damage updates immediately")
    await _tap(landing.item_buttons["armor_common"])
    await _tap(landing.equip_button)
    check(landing.stats.text.contains("Armor reduction 5.0%"), "Armor updates live damage reduction")
    await _tap(landing.armor_button)
    check(landing.inspector.text.contains("Common Armor"), "Armor slot inspects equipped armor")
    await _tap(landing.equip_button)
    check(store.equipped("archer", "armor").is_empty(), "Use Starter resets the armor slot")
    await _tap(landing.character_buttons["druid"])
    check(store.equipped("druid", "weapon") == "staff_epic", "Archer changes preserve Druid equipment")
    await _tap(landing.character_buttons["archer"])
    landing.get_node("PreparationScroll").ensure_control_visible(landing.enter_button)
    await _tap(landing.enter_button)
    await process_frame
    var adventure := current_scene
    check(adventure.scene_file_path == "res://scenes/wilderness.tscn", "Enter Wilderness starts combat")
    if adventure.scene_file_path == "res://scenes/wilderness.tscn":
        check(adventure.selected_character == "archer" and adventure.player_level == 1, "Adventure starts with selected character at level one")
        check(is_equal_approx(adventure.player_damage, 24.3), "Combat uses the equipped weapon")
    store.load_data()
    check(store.equipped("archer", "weapon") == "bow_rare" and store.owned.size() == 3, "Collection and loadout round-trip through v1 save")
    if had_save:
        save = FileAccess.open(path, FileAccess.WRITE)
        save.store_string(previous_save)
        save.close()
    else:
        DirAccess.remove_absolute(path)
    store.load_data()
    progression.fragments = previous_progression[0]
    progression.soul_level = previous_progression[1]
    progression.highest_unlocked_floor = previous_progression[2]
    progression.selected_floor = previous_progression[3]
    if problems.is_empty():
        print("INVENTORY_UI_TESTS_PASSED")
    quit(0 if problems.is_empty() else 1)
