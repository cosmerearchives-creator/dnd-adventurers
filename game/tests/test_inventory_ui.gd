extends SceneTree

var problems: Array[String] = []
var store: Node
var original_items: Dictionary
var original_loadouts: Dictionary
var world: Node

func check(ok: bool, reason: String) -> void:
    if not ok:
        problems.append(reason)
        push_error(reason)

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    store = root.get_node("EquipmentStore")
    original_items = store.owned.duplicate(true)
    original_loadouts = store.loadouts.duplicate(true)
    root.get_node("CharacterChoice").selected_character = ""
    world = load("res://scenes/wilderness.tscn").instantiate()
    root.add_child(world)
    check(world.choosing_character and world.screen_mode == "menu", "Initial launch opens character/equipment prep menu")
    check(world.menu_background.visible and world.character_panel.visible, "Menu covers game scene")
    check(not world.status_label.visible and not world.hint_label.visible, "Gameplay HUD hidden in menu")
    check(world.character_panel.get_parent().get_index() > world.menu_background.get_index(), "Character GUI appears in front of backdrop")
    check(world.loadout_summary.text.contains("Starting Staff") and world.loadout_summary.text.contains("Starting Armor"), "Druid starting equipment has meaningful names")
    world._preview_character("archer")
    check(world.loadout_summary.text.contains("Starting Bow"), "Archer starter equipment labeled")
    world._open_equipment_panel("archer")
    check(world.equipment_panel.visible and world.screen_mode == "inventory", "Equipment panel opened from prep")
    check(world.inventory_done_button.text == "DONE", "Prep inventory has Done control")
    check(not world.character_panel.visible, "Only one menu panel visible at a time")
    check(world.equipment_panel.get_parent().get_index() > world.menu_background.get_index(), "Inventory panel is above backdrop and clickable")
    check(world.equipment_list.get_child_count() >= 4, "Empty loadout still lists starting weapon and armor")
    check(world.equipment_list.get_child(1).text.contains("Starting Bow"), "Archer equipment uses Starting Bow")
    await process_frame
    var done_rect: Rect2 = world.inventory_done_button.get_global_rect()
    check(done_rect.size.y >= 60.0 and done_rect.size.x >= 100.0, "Done button has a large tap target")
    var tap := InputEventMouseButton.new()
    tap.button_index = MOUSE_BUTTON_LEFT
    tap.position = done_rect.get_center()
    tap.global_position = tap.position
    tap.pressed = true
    world.get_viewport().push_input(tap, true)
    await process_frame
    tap.pressed = false
    world.get_viewport().push_input(tap, true)
    await process_frame
    check(world.screen_mode == "menu" and not world.equipment_panel.visible and world.character_panel.visible, "Tapping Done returns to character selection")
    world._preview_character("archer")
    world._start_character()
    check(world.screen_mode == "adventure" and not world.menu_background.visible, "Start Adventure opens gameplay")
    check(world.status_label.visible and world.hint_label.visible, "Combat HUD visible during gameplay")
    check(world.selected_character == "archer" and world.player_level == 1, "Archer begins at level one")
    world.queue_free()
    await process_frame

    root.get_node("CharacterChoice").selected_character = ""
    var second: Node = load("res://scenes/wilderness.tscn").instantiate()
    root.add_child(second)
    check(second.screen_mode == "menu", "A new launch starts in preparation UI")
    second.inventory_from_home = true
    second._open_equipment_panel("druid", true)
    check(second.screen_mode == "inventory" and second.inventory_is_browsing, "Main menu inventory is read-only browsing")
    check(second.inventory_done_button.text == "BACK TO MAIN MENU", "Browsing Done labels its destination")
    check(not second.equipment_character_picker.visible, "All-character collection does not filter by class")
    store.owned["bow_rare"] = true
    store.owned["staff_epic"] = true
    store.owned["armor_common"] = true
    second._populate_equipment_list()
    var found_bow := false
    var found_staff := false
    var found_armor := false
    for child in second.equipment_list.get_children():
        if child is Label:
            found_bow = found_bow or child.text.contains("Rare Bow")
            found_staff = found_staff or child.text.contains("Epic Staff")
            found_armor = found_armor or child.text.contains("Common Armor")
    check(found_bow and found_staff and found_armor, "Shared collection lists bow, staff and armor together")
    await process_frame
    var home_rect: Rect2 = second.inventory_done_button.get_global_rect()
    # Viewport.injected mouse input exercises the clickable GUI layer in headless tests.
    # Synthetic touch events are not mouse-emulated by the headless driver.
    var home_tap := InputEventMouseButton.new()
    home_tap.button_index = MOUSE_BUTTON_LEFT
    home_tap.position = home_rect.get_center()
    home_tap.global_position = home_tap.position
    home_tap.pressed = true
    second.get_viewport().push_input(home_tap, true)
    await process_frame
    home_tap.pressed = false
    second.get_viewport().push_input(home_tap, true)
    await process_frame
    # Headless Godot falls back to its in-game prep menu. Android WebView bridges to the native home.
    check(second.screen_mode == "menu" and second.character_panel.visible and not second.equipment_panel.visible, "Done leaves inventory without revealing wilderness")
    second.queue_free()
    store.owned = original_items
    store.loadouts = original_loadouts
    if problems.is_empty():
        print("INVENTORY_UI_TESTS_PASSED")
        quit(0)
    else:
        print("INVENTORY_UI_TESTS_FAILED", problems)
        quit(1)
