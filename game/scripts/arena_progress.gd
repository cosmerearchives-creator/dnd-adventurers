extends Node
# Account-wide arena progression, separate from the v1 equipment save.
const SAVE_PATH := "user://arena_progress_v1.json"
const MAX_FLOOR := 3
const MAX_SOUL_LEVEL := 4
const BONUS_PER_RUN_LEVEL := 0.001 # 0.1% per in-run character level.
const SOUL_UNLOCKS := ["health", "armor", "physical", "magic"]

var fragments := 0
var soul_level := 0
var highest_unlocked_floor := 1
var selected_floor := 1
var ice_witch_unlocked := false
var wildheart_unlocked := false

func _ready() -> void:
    load_data()

func fragments_for_seconds(seconds: float) -> int:
    # Three-minute survival tiers, with the full reward on a completed round.
    if seconds >= 180.0:
        return 3
    if seconds >= 120.0:
        return 2
    if seconds >= 60.0:
        return 1
    return 0

func level_cost() -> int:
    return 10 + soul_level * 5

func soul_bonus(kind: String, run_level: int) -> float:
    var unlock_index := SOUL_UNLOCKS.find(kind)
    if unlock_index < 0 or soul_level <= unlock_index:
        return 0.0
    return BONUS_PER_RUN_LEVEL * float(maxi(1, run_level))

func can_choose_floor(floor: int) -> bool:
    return floor >= 1 and floor <= MAX_FLOOR and floor <= highest_unlocked_floor

func choose_floor(floor: int) -> bool:
    if not can_choose_floor(floor):
        return false
    var before := selected_floor
    selected_floor = floor
    if not save_data():
        selected_floor = before
        return false
    return true

func purchase_soul_level() -> bool:
    if soul_level >= MAX_SOUL_LEVEL or fragments < level_cost():
        return false
    var old_level := soul_level
    var old_fragments := fragments
    fragments -= level_cost()
    soul_level += 1
    if not save_data():
        soul_level = old_level
        fragments = old_fragments
        return false
    return true

func award_run(seconds: float, cleared: bool, floor: int) -> int:
    # Called once per result screen. A 180-second clear always yields all 3.
    var earned := fragments_for_seconds(seconds)
    if cleared:
        earned = 3
    var previous_fragments := fragments
    var previous_unlock := highest_unlocked_floor
    fragments += earned
    if cleared and can_choose_floor(floor):
        highest_unlocked_floor = mini(MAX_FLOOR, maxi(highest_unlocked_floor, floor + 1))
    if not save_data():
        fragments = previous_fragments
        highest_unlocked_floor = previous_unlock
        return -1
    return earned

func unlock_ice_witch() -> bool:
    # Persist the first defeated run before the reward scene is presented.
    if ice_witch_unlocked:
        return false
    ice_witch_unlocked = true
    if not save_data():
        ice_witch_unlocked = false
        return false
    return true

func unlock_wildheart() -> bool:
    # Unlock criterion is intentionally not assigned yet. Called by a future achievement.
    if wildheart_unlocked:
        return false
    wildheart_unlocked = true
    if not save_data():
        wildheart_unlocked = false
        return false
    return true

func save_data() -> bool:
    var data := {
        "version": 1,
        "fragments": fragments,
        "soul_level": soul_level,
        "highest_unlocked_floor": highest_unlocked_floor,
        "selected_floor": selected_floor,
        "ice_witch_unlocked": ice_witch_unlocked,
        "wildheart_unlocked": wildheart_unlocked
    }
    var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if file == null:
        push_error("Could not save arena progression: " + str(FileAccess.get_open_error()))
        return false
    file.store_string(JSON.stringify(data))
    file.flush()
    file.close()
    return true

func load_data() -> void:
    fragments = 0
    soul_level = 0
    highest_unlocked_floor = 1
    selected_floor = 1
    ice_witch_unlocked = false
    wildheart_unlocked = false
    if not FileAccess.file_exists(SAVE_PATH):
        return
    var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
    if file == null:
        push_warning("Arena progression could not be read")
        return
    var data: Variant = JSON.parse_string(file.get_as_text())
    if not data is Dictionary or int(data.get("version", 0)) != 1:
        push_warning("Arena progression invalid; keeping defaults")
        return
    fragments = maxi(0, int(data.get("fragments", 0)))
    soul_level = clampi(int(data.get("soul_level", 0)), 0, MAX_SOUL_LEVEL)
    highest_unlocked_floor = clampi(int(data.get("highest_unlocked_floor", 1)), 1, MAX_FLOOR)
    selected_floor = clampi(int(data.get("selected_floor", 1)), 1, highest_unlocked_floor)
    ice_witch_unlocked = bool(data.get("ice_witch_unlocked", false))
    wildheart_unlocked = bool(data.get("wildheart_unlocked", false))
