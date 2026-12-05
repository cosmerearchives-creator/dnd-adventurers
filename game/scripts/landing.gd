extends Control

const DndCombat = preload("res://scripts/dnd_combat.gd")
const GOLD := Color("#e9b86e")
const TEXT := Color("#f6e5c6")
const PANEL := Color("#241e20")
const SLOT := Color("#32282a")
const MUTED := Color("#b7a28d")
const PURPLE := Color("#cd8aff")

var selected_character: String
var portrait: TextureRect
var stats: Label
var weapon_button: Button
var armor_button: Button
var character_buttons: Dictionary
var item_buttons: Dictionary
var inspector: Label
var equip_button: Button
var enter_button: Button
var soul_info: Label
var soul_upgrade: Button
var soul_effect: Label
var arena_button: Button
var floor_picker: VBoxContainer
var floor_buttons: Dictionary = {}
var inspected_slot := ""
var inspected_item := ""

func _ready() -> void:
    selected_character = CharacterChoice.selected_character if CharacterChoice.selected_character in ["archer", "druid", "ice_witch", "wildheart"] else "druid"
    if (selected_character == "ice_witch" and not ArenaProgress.ice_witch_unlocked) or (selected_character == "wildheart" and not ArenaProgress.wildheart_unlocked):
        selected_character = "druid"
    var scroll := ScrollContainer.new()
    scroll.name = "PreparationScroll"
    scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    scroll.follow_focus = true
    add_child(scroll)

    var centered := VBoxContainer.new()
    centered.alignment = BoxContainer.ALIGNMENT_CENTER
    centered.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    centered.size_flags_vertical = Control.SIZE_EXPAND_FILL
    centered.mouse_filter = Control.MOUSE_FILTER_IGNORE
    scroll.add_child(centered)

    var margin := MarginContainer.new()
    margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
    margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    for side in ["left", "right", "top", "bottom"]:
        margin.add_theme_constant_override("margin_" + side, 26)
    centered.add_child(margin)

    var panel := _panel(margin, GOLD, 4, 24, 16)
    var content := VBoxContainer.new()
    content.add_theme_constant_override("separation", 10)
    panel.add_child(content)

    var choices := HBoxContainer.new()
    content.add_child(choices)
    for kind in ["druid", "archer", "ice_witch", "wildheart"]:
        var name := "Wildheart" if kind == "wildheart" else ("Ice Witch" if kind == "ice_witch" else ("Wizard" if kind == "druid" else "Archer"))
        var choice := _button(choices, name, 64, GOLD, 17)
        choice.disabled = (kind == "ice_witch" and not ArenaProgress.ice_witch_unlocked) or (kind == "wildheart" and not ArenaProgress.wildheart_unlocked)
        if choice.disabled:
            choice.text = name + "\nLOCKED"
        choice.toggle_mode = true
        choice.pressed.connect(_select_character.bind(kind))
        character_buttons[kind] = choice
    _label(content, "ARENA PREPARATION", 34)
    _divider(content)

    var overview := HBoxContainer.new()
    overview.add_theme_constant_override("separation", 10)
    content.add_child(overview)
    var loadout := HBoxContainer.new()
    loadout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    loadout.alignment = BoxContainer.ALIGNMENT_CENTER
    overview.add_child(loadout)
    weapon_button = _button(loadout, "", 82, GOLD)
    weapon_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    weapon_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    weapon_button.custom_minimum_size.x = 76
    weapon_button.pressed.connect(_open_slot.bind("weapon"))

    var frame := _panel(loadout, Color("#806347"), 3, 68, 5)
    frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
    portrait = TextureRect.new()
    portrait.custom_minimum_size = Vector2(140, 188)
    portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
    frame.add_child(portrait)

    armor_button = _button(loadout, "", 82, GOLD)
    armor_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    armor_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    armor_button.custom_minimum_size.x = 76
    armor_button.pressed.connect(_open_slot.bind("armor"))

    var stats_panel := _panel(overview, GOLD, 2, 14, 8)
    stats_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    var stat_rows := VBoxContainer.new()
    stats_panel.add_child(stat_rows)
    _label(stat_rows, "STATS", 24)
    _divider(stat_rows)
    stats = _label(stat_rows, "", 18)
    stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
    stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _label(stat_rows, "Damage types · Coming later", 16, MUTED)

    var progression := _panel(content, GOLD, 2, 15, 10)
    progression.custom_minimum_size.y = 130
    var progression_row := HBoxContainer.new()
    progression_row.add_theme_constant_override("separation", 12)
    progression.add_child(progression_row)
    var soul_details := VBoxContainer.new()
    soul_details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    soul_details.add_theme_constant_override("separation", 5)
    progression_row.add_child(soul_details)
    soul_info = _label(soul_details, "SOUL LEVEL 0", 20, TEXT)
    soul_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
    var fragments_label := _label(soul_details, "Soul Fragments: 0 / 10", 18, TEXT)
    fragments_label.name = "SoulFragmentsLabel"
    fragments_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
    soul_effect = _label(soul_details, "Next: HP, +0.1% per run level", 16, MUTED)
    soul_effect.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
    soul_effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    soul_effect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    soul_upgrade = _button(progression_row, "LEVEL UP", 76, GOLD, 19)
    soul_upgrade.size_flags_horizontal = Control.SIZE_SHRINK_END
    soul_upgrade.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    soul_upgrade.custom_minimum_size.x = 146
    soul_upgrade.pressed.connect(_buy_soul_level)

    _label(content, "SHARED INVENTORY", 26)
    _divider(content)
    var grid := GridContainer.new()
    grid.columns = 8
    grid.add_theme_constant_override("h_separation", 7)
    grid.add_theme_constant_override("v_separation", 7)
    content.add_child(grid)
    var collection: Array[String] = []
    for kind in ["staff", "bow", "armor"]:
        for rarity in EquipmentStore.RARITIES:
            var item_id: String = kind + "_" + rarity
            if EquipmentStore.owned.has(item_id):
                collection.append(item_id)
    for index in range(maxi(32, collection.size())):
        var item_id := collection[index] if index < collection.size() else ""
        var cell := _button(grid, "", 72, GOLD)
        if item_id.is_empty():
            cell.disabled = true
            _button_styles(cell, Color("#8e7358"))
            continue
        cell.tooltip_text = EquipmentStore.item_name(item_id)
        _set_icon(cell, item_id.get_slice("_", 0))
        _button_styles(cell, EquipmentStore.rarity_color(item_id))
        cell.pressed.connect(_inspect.bind(item_id, "armor" if item_id.begins_with("armor_") else "weapon"))
        item_buttons[item_id] = cell

    var details := HBoxContainer.new()
    content.add_child(details)
    inspector = _label(details, "", 19)
    inspector.custom_minimum_size = Vector2(0, 62)
    inspector.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    inspector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    equip_button = _button(details, "EQUIP", 62, GOLD, 21)
    equip_button.custom_minimum_size.x = 130
    equip_button.size_flags_horizontal = Control.SIZE_SHRINK_END
    equip_button.pressed.connect(_equip_inspected)

    var actions := HBoxContainer.new()
    content.add_child(actions)
    arena_button = _button(actions, "CHOOSE ARENA", 84, GOLD, 20)
    arena_button.pressed.connect(_toggle_floor_choices)
    enter_button = _button(actions, "ENTER ARENA", 84, PURPLE, 24)
    enter_button.pressed.connect(_start_adventure)
    floor_picker = VBoxContainer.new()
    floor_picker.name = "ArenaFloorPicker"
    floor_picker.visible = false
    content.add_child(floor_picker)
    for floor in [1, 2, 3]:
        var floor_button := _button(floor_picker, "Arena Floor %d" % floor, 72, GOLD, 21)
        floor_button.pressed.connect(_choose_floor.bind(floor))
        floor_buttons[floor] = floor_button
    if OS.has_feature("web") and bool(JavaScriptBridge.eval("typeof window.DnDAndroid !== 'undefined'", true)):
        var updates := _button(content, "CHECK FOR UPDATES", 64, GOLD, 20)
        updates.pressed.connect(func() -> void:
            JavaScriptBridge.eval("window.DnDAndroid.checkForUpdates()", true))
    _select_character(selected_character)
    _refresh_soul_ui()
    _refresh_floor_ui()

func _select_character(kind: String) -> void:
    if (kind == "ice_witch" and not ArenaProgress.ice_witch_unlocked) or (kind == "wildheart" and not ArenaProgress.wildheart_unlocked):
        return
    selected_character = kind
    portrait.texture = load("res://assets/%s/idle_1_0.png" % kind) as Texture2D
    for character in character_buttons:
        var choice: Button = character_buttons[character]
        choice.set_pressed_no_signal(character == kind)
        _button_styles(choice, GOLD if character == kind else Color("#806347"))
    _refresh_loadout()
    _clear_inspection()

func _refresh_loadout() -> void:
    var weapon := EquipmentStore.equipped(selected_character, "weapon")
    var armor := EquipmentStore.equipped(selected_character, "armor")
    _set_icon(weapon_button, "bow" if selected_character == "archer" else "staff")
    _set_icon(armor_button, "armor")
    _button_styles(weapon_button, GOLD if weapon.is_empty() else EquipmentStore.rarity_color(weapon))
    _button_styles(armor_button, GOLD if armor.is_empty() else EquipmentStore.rarity_color(armor))
    weapon_button.tooltip_text = EquipmentStore.item_name(weapon, selected_character, "weapon")
    armor_button.tooltip_text = EquipmentStore.item_name(armor, selected_character, "armor")
    var base_health := float(DndCombat.class_starting_hp(selected_character)) if selected_character in ["druid", "archer"] else EquipmentStore.STARTING_HEALTH
    var health := base_health * (1.0 + ArenaProgress.soul_bonus("health", 1))
    var protection := EquipmentStore.bonus(armor) + ArenaProgress.soul_bonus("armor", 1)
    var physical := ArenaProgress.soul_bonus("physical", 1)
    var magic := ArenaProgress.soul_bonus("magic", 1)
    var damage := EquipmentStore.starting_damage(selected_character) * (1.0 + (physical if selected_character == "archer" else magic))
    if selected_character == "druid":
        var a: Dictionary = DndCombat.WIZARD_ABILITIES
        stats.text = "HP %.0f  |  AC %d\nSTR %d  DEX %d  CON %d\nINT %d  WIS %d  CHA %d\nSpell Attack +%d  |  DC %d\nFire Bolt 1d10 + INT fire\n0.5s cooldown\nArmor reduction %.1f%%" % [
            health, DndCombat.wizard_ac(), int(a["str"]), int(a["dex"]), int(a["con"]),
            int(a["int"]), int(a["wis"]), int(a["cha"]), DndCombat.wizard_spell_attack(),
            DndCombat.wizard_spell_dc(), protection * 100.0]
    elif selected_character == "wildheart":
        stats.text = "Health    %.1f / %.1f\nArmor    %.2f%% reduction\nPhysical power    +%.2f%%\nMagic power    +%.2f%%\nRock throw    %.1f blunt\nSplash    %.0f at 70 radius\nAttack cycle    1.45s" % [
            health, health, protection * 100.0, physical * 100.0, magic * 100.0,
            45.0 * (1.0 + EquipmentStore.bonus(weapon)) * (1.0 + physical), 16.0 * (1.0 + EquipmentStore.bonus(weapon))]
    elif selected_character == "ice_witch":
        var ice_dps := 45.0 * (1.0 + EquipmentStore.bonus(weapon)) * (1.0 + magic)
        stats.text = "Health    %.1f / %.1f\nArmor    %.2f%% reduction\nPhysical power    +%.2f%%\nMagic power    +%.2f%%\nIce trail    %.1f DPS\nSlow    40%%" % [
            health, health, protection * 100.0, physical * 100.0, magic * 100.0, ice_dps]
    else:
        var a: Dictionary = DndCombat.ARCHER_ABILITIES
        stats.text = "HP %.0f  |  AC 13\nSTR %d  DEX %d  CON %d\nINT %d  WIS %d  CHA %d\nLongbow +5: 1d8 + DEX piercing\n0.5s cooldown\nWeapon bonus +%.0f%%\nArmor reduction %.1f%%" % [
            health, int(a["str"]), int(a["dex"]), int(a["con"]),
            int(a["int"]), int(a["wis"]), int(a["cha"]),
            EquipmentStore.bonus(weapon) * 100.0, protection * 100.0]

func _open_slot(slot: String) -> void:
    _inspect(EquipmentStore.equipped(selected_character, slot), slot)

func _inspect(item_id: String, slot: String) -> void:
    inspected_item = item_id
    inspected_slot = slot
    var equipped := EquipmentStore.equipped(selected_character, slot) == item_id
    var compatible := EquipmentStore.can_equip(selected_character, slot, item_id)
    var detail := "%d%% damage reduction" % roundi(EquipmentStore.bonus(item_id) * 100.0)
    if slot == "weapon":
        detail = "+%d%% base damage" % roundi(EquipmentStore.bonus(item_id) * 100.0)
    if not compatible:
        detail += " · " + ("Archer only" if item_id.begins_with("bow_") else "Wizard / Ice Witch / Wildheart only")
    elif equipped:
        detail += " · Equipped"
    inspector.text = EquipmentStore.item_name(item_id, selected_character, slot) + "\n" + detail
    equip_button.show()
    var can_reset := equipped and not item_id.is_empty()
    equip_button.text = "USE STARTER" if can_reset else "EQUIP"
    equip_button.disabled = not compatible or (equipped and not can_reset)

func _clear_inspection() -> void:
    inspected_slot = ""
    inspected_item = ""
    inspector.text = "%s  ·  Tap an item or equipment slot" % ("Wildheart" if selected_character == "wildheart" else ("Ice Witch" if selected_character == "ice_witch" else ("Wizard" if selected_character == "druid" else "Archer")))
    equip_button.hide()

func _equip_inspected() -> void:
    var item_to_equip := inspected_item
    if EquipmentStore.equipped(selected_character, inspected_slot) == inspected_item:
        item_to_equip = ""
    if EquipmentStore.equip(selected_character, inspected_slot, item_to_equip):
        _refresh_loadout()
        _inspect(item_to_equip, inspected_slot)
    else:
        inspector.text = "Could not save equipment. Try again."

func _refresh_soul_ui() -> void:
    soul_info.text = "SOUL LEVEL %d" % ArenaProgress.soul_level
    var fragments_label: Label = soul_info.get_parent().get_node("SoulFragmentsLabel")
    if ArenaProgress.soul_level >= ArenaProgress.MAX_SOUL_LEVEL:
        fragments_label.text = "Soul Fragments: %d" % ArenaProgress.fragments
    else:
        fragments_label.text = "Soul Fragments: %d / %d" % [ArenaProgress.fragments, ArenaProgress.level_cost()]
    if ArenaProgress.soul_level >= ArenaProgress.MAX_SOUL_LEVEL:
        soul_upgrade.text = "MAX LEVEL"
        soul_upgrade.disabled = true
    else:
        soul_upgrade.text = "LEVEL UP\n%d FRAGMENTS" % ArenaProgress.level_cost()
        soul_upgrade.disabled = ArenaProgress.fragments < ArenaProgress.level_cost()
    var unlocks := ["HP", "Armor Class", "Physical Power", "Magic Power"]
    var active: Array[String] = []
    for i in range(ArenaProgress.soul_level):
        active.append(unlocks[i])
    soul_effect.text = ("Next: %s, +0.1%% per run level" % unlocks[ArenaProgress.soul_level] if ArenaProgress.soul_level < 4
        else "All four Soul bonuses unlocked") + ("\nActive: " + ", ".join(active) if not active.is_empty() else "")

func _buy_soul_level() -> void:
    if ArenaProgress.purchase_soul_level():
        _refresh_soul_ui()
        _refresh_loadout()
    else:
        soul_effect.text = "Not enough fragments, or progression could not be saved."

func _refresh_floor_ui() -> void:
    arena_button.text = "CHOOSE ARENA\nFloor %d" % ArenaProgress.selected_floor
    enter_button.text = "ENTER ARENA\nLEVEL %d" % ArenaProgress.selected_floor
    for floor in [1, 2, 3]:
        var button: Button = floor_buttons[floor]
        button.disabled = not ArenaProgress.can_choose_floor(floor)
        button.text = "ARENA FLOOR %d%s" % [
            floor, " · LOCKED (clear Floor %d)" % (floor - 1) if button.disabled else (
            " · SELECTED" if ArenaProgress.selected_floor == floor else " · UNLOCKED")]

func _toggle_floor_choices() -> void:
    floor_picker.visible = not floor_picker.visible
    _refresh_floor_ui()

func _choose_floor(floor: int) -> void:
    if ArenaProgress.choose_floor(floor):
        floor_picker.hide()
    _refresh_floor_ui()

func _start_adventure() -> void:
    if not ArenaProgress.can_choose_floor(ArenaProgress.selected_floor):
        _refresh_floor_ui()
        return
    CharacterChoice.selected_character = selected_character
    get_tree().change_scene_to_file("res://scenes/wilderness.tscn")

func _label(parent: Control, value: String, font_size: int, color: Color = TEXT) -> Label:
    var label := Label.new()
    label.text = value
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", color)
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(label)
    return label

func _divider(parent: Control) -> void:
    var line := Control.new()
    line.custom_minimum_size.y = 12
    line.draw.connect(_draw_divider.bind(line))
    line.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(line)

func _draw_divider(line: Control) -> void:
    var center := line.size * 0.5
    line.draw_line(Vector2(0, center.y), center - Vector2(12, 0), Color("#9b724c"), 2.0)
    line.draw_line(center + Vector2(12, 0), Vector2(line.size.x, center.y), Color("#9b724c"), 2.0)
    line.draw_polyline(PackedVector2Array([center + Vector2(-6, 0), center + Vector2(0, -5),
        center + Vector2(6, 0), center + Vector2(0, 5), center + Vector2(-6, 0)]), GOLD, 2.0, true)

func _panel(parent: Control, border: Color, width: int, radius: int, padding: int) -> PanelContainer:
    var panel := PanelContainer.new()
    panel.add_theme_stylebox_override("panel", _style(PANEL, border, width, radius, padding))
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(panel)
    return panel

func _style(fill: Color, border: Color, width: int, radius: int, padding: int) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = fill
    style.border_color = border
    style.set_border_width_all(width)
    style.set_corner_radius_all(radius)
    for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
        style.set_content_margin(side, padding)
    return style

func _button(parent: Control, value: String, height: float, border: Color, font_size: int = 24) -> Button:
    var button := Button.new()
    button.text = value
    button.custom_minimum_size.y = height
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.add_theme_font_size_override("font_size", font_size)
    button.add_theme_color_override("font_color", TEXT)
    button.add_theme_color_override("font_disabled_color", MUTED)
    _button_styles(button, border)
    parent.add_child(button)
    return button

func _button_styles(button: Button, border: Color) -> void:
    button.add_theme_stylebox_override("normal", _style(SLOT, border, 2, 13, 5))
    button.add_theme_stylebox_override("hover", _style(Color("#493737"), border, 3, 13, 5))
    button.add_theme_stylebox_override("pressed", _style(Color("#594134"), border, 3, 13, 5))
    button.add_theme_stylebox_override("disabled", _style(PANEL, border.darkened(0.28), 2, 13, 5))
    button.add_theme_stylebox_override("focus", _style(Color.TRANSPARENT, TEXT, 2, 13, 5))

func _set_icon(button: Button, kind: String) -> void:
    if not button.has_meta("icon_kind"):
        button.draw.connect(_draw_icon.bind(button))
    button.set_meta("icon_kind", kind)
    button.queue_redraw()

func _draw_icon(button: Button) -> void:
    var center := button.size * 0.5
    var kind: String = button.get_meta("icon_kind")
    if kind == "armor":
        var shape := PackedVector2Array([center + Vector2(-10, -21), center + Vector2(-23, -11),
            center + Vector2(-18, 0), center + Vector2(-12, -3), center + Vector2(-13, 21),
            center + Vector2(13, 21), center + Vector2(12, -3), center + Vector2(18, 0),
            center + Vector2(23, -11), center + Vector2(10, -21), center + Vector2(0, -13)])
        button.draw_colored_polygon(shape, Color("#b58155"))
        shape.append(shape[0])
        button.draw_polyline(shape, GOLD, 2.0, true)
        button.draw_line(center + Vector2(-12, 11), center + Vector2(12, 11), PANEL, 4.0, true)
    elif kind == "bow":
        var tip := center + Vector2(2, -23)
        var end := center + Vector2(-15, 18)
        button.draw_line(tip, end, TEXT, 2.0, true)
        button.draw_polyline(PackedVector2Array([tip, center + Vector2(15, -12),
            center + Vector2(14, 0), center + Vector2(5, 13), end]), GOLD, 5.0, true)
    else:
        var head := center + Vector2(11, -16)
        button.draw_line(center + Vector2(-12, 21), head, GOLD, 6.0, true)
        button.draw_circle(head, 8.0, Color("#8db29a"))
        button.draw_arc(head, 8.0, 0.0, TAU, 16, TEXT, 2.0, true)

func _draw() -> void:
    draw_rect(Rect2(Vector2.ZERO, size), Color("#293e2c"))
    for index in range(72):
        var base := Vector2((index * 137) % 720, (index * 211) % 1280) * size / Vector2(720, 1280)
        for offset in [-1, 0, 1]:
            draw_line(base + Vector2(offset * 3, 3), base + Vector2(offset * 7, -6), Color("#486044"), 2.0)

    for point in [Vector2(20, 210), Vector2(701, 560), Vector2(16, 990), Vector2(707, 1190)]:
        var trunk: Vector2 = point * size / Vector2(720, 1280)
        draw_rect(Rect2(trunk - Vector2(5, 0), Vector2(10, 20)), Color("#574937"))
        draw_circle(trunk - Vector2(0, 17), 25, Color("#1c352a"))
        draw_circle(trunk - Vector2(9, 26), 16, Color("#325440"))
    for point in [Vector2(22, 68), Vector2(706, 818), Vector2(21, 1150)]:
        var rock: Vector2 = point * size / Vector2(720, 1280)
        draw_colored_polygon(PackedVector2Array([rock + Vector2(-14, 3), rock + Vector2(-4, -12),
            rock + Vector2(11, -8), rock + Vector2(16, 5), rock + Vector2(2, 12)]), Color("#737366"))
