extends Node
# Persistent, account-wide equipment collection. A single item per type and rarity.
# Saved independently of characters, runs and scene reloads.
const STARTING_HEALTH := 100.0
const BASE_DAMAGE := 18.0
const SAVE_PATH := "user://equipment_v1.json"
const RARITIES := ["common", "uncommon", "rare", "epic", "legendary"]
const WEAPON_BONUSES := [0.10, 0.20, 0.35, 0.50, 0.75]
const ARMOR_REDUCTIONS := [0.05, 0.10, 0.15, 0.20, 0.30]
const RARITY_WEIGHTS := [60, 25, 10, 4, 1]
const COLORS := ["#c4c7cd", "#4dda76", "#579fff", "#bd7cff", "#ffbb49"]

var owned: Dictionary = {}
var loadouts: Dictionary = {"druid": {"weapon": "", "armor": ""}, "archer": {"weapon": "", "armor": ""}, "ice_witch": {"weapon": "", "armor": ""}, "wildheart": {"weapon": "", "armor": ""}}

func _ready() -> void:
    load_data()

func valid_id(item_id: String) -> bool:
    var parts := item_id.split("_")
    return parts.size() == 2 and parts[0] in ["bow", "staff", "armor"] and parts[1] in RARITIES

func item_name(item_id: String, character: String = "", slot: String = "") -> String:
    if item_id.is_empty():
        if slot == "armor":
            return "Starting Armor"
        if slot == "weapon":
            return "Starting Bow" if character == "archer" else ("Stone Focus" if character == "wildheart" else ("Ice Focus" if character == "ice_witch" else "Starting Staff"))
        return "Starting Equipment"
    if not valid_id(item_id):
        return "Unknown Item"
    var parts := item_id.split("_")
    return parts[1].capitalize() + " " + parts[0].capitalize()

func rarity_color(item_id: String) -> Color:
    if not valid_id(item_id):
        return Color("#c4c7cd")
    return Color(COLORS[RARITIES.find(item_id.split("_")[1])])

func bonus(item_id: String) -> float:
    if not valid_id(item_id):
        return 0.0
    var index := RARITIES.find(item_id.split("_")[1])
    return ARMOR_REDUCTIONS[index] if item_id.begins_with("armor_") else WEAPON_BONUSES[index]

func can_equip(character: String, slot: String, item_id: String) -> bool:
    if not loadouts.has(character) or slot not in ["weapon", "armor"]:
        return false
    if item_id.is_empty():
        return true
    if not valid_id(item_id) or not owned.has(item_id):
        return false
    if slot == "armor":
        return item_id.begins_with("armor_")
    if slot == "weapon":
        return item_id.begins_with("bow_" if character == "archer" else "staff_")
    return false

func equip(character: String, slot: String, item_id: String) -> bool:
    if not can_equip(character, slot, item_id):
        return false
    var before: String = str(loadouts[character].get(slot, ""))
    loadouts[character][slot] = item_id
    if not save_data():
        loadouts[character][slot] = before
        return false
    return true

func equipped(character: String, slot: String) -> String:
    if not loadouts.has(character):
        return ""
    return str(loadouts[character].get(slot, ""))

func starting_damage(character: String) -> float:
    return BASE_DAMAGE * (1.0 + bonus(equipped(character, "weapon")))

func item_list(character: String, slot: String) -> Array[String]:
    var result: Array[String] = [""]
    for rarity in RARITIES:
        var key: String = ("armor" if slot == "armor" else ("bow" if character == "archer" else "staff")) + "_" + rarity
        if owned.has(key):
            result.append(key)
    return result

func acquire(item_id: String) -> bool:
    if not valid_id(item_id) or owned.has(item_id):
        return false
    owned[item_id] = true
    if not save_data():
        owned.erase(item_id)
        return false
    return true

func random_drop(random: RandomNumberGenerator) -> String:
    var roll := random.randi_range(1, 100)
    var item_type := "armor" if roll <= 50 else ("bow" if roll <= 75 else "staff")
    var rarity_roll := random.randi_range(1, 100)
    var cumulative := 0
    for index in range(RARITY_WEIGHTS.size()):
        cumulative += RARITY_WEIGHTS[index]
        if rarity_roll <= cumulative:
            return item_type + "_" + RARITIES[index]
    return item_type + "_common"

func save_data() -> bool:
    var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if file == null:
        push_error("Cannot save equipment data: " + str(FileAccess.get_open_error()))
        return false
    file.store_string(JSON.stringify({"version": 1, "owned": owned.keys(), "loadouts": loadouts}))
    file.flush()
    file.close()
    return true

func load_data() -> void:
    owned.clear()
    loadouts = {"druid": {"weapon": "", "armor": ""}, "archer": {"weapon": "", "armor": ""}, "ice_witch": {"weapon": "", "armor": ""}, "wildheart": {"weapon": "", "armor": ""}}
    if not FileAccess.file_exists(SAVE_PATH):
        return
    var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
    if file == null:
        push_warning("Equipment save could not be read")
        return
    var parsed: Variant = JSON.parse_string(file.get_as_text())
    if not parsed is Dictionary or int(parsed.get("version", 0)) != 1:
        push_warning("Equipment save invalid; keeping a fresh inventory")
        return
    var items: Variant = parsed.get("owned", [])
    if items is Array:
        for item in items:
            if item is String and valid_id(item):
                owned[item] = true
    var saved: Variant = parsed.get("loadouts", {})
    if saved is Dictionary:
        for character in ["druid", "archer", "ice_witch", "wildheart"]:
            var entry: Variant = saved.get(character, {})
            if entry is Dictionary:
                for slot in ["weapon", "armor"]:
                    var item_id := str(entry.get(slot, ""))
                    if can_equip(character, slot, item_id):
                        loadouts[character][slot] = item_id
