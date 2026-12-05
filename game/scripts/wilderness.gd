extends Node2D
## Playable, asset-free wilderness combat prototype.
## All gameplay is in world coordinates. Art can later be replaced with directional
## Blender-rendered sprite atlases without changing movement or combat rules.

const WizardSpells = preload("res://scripts/wizard_spells.gd")
const ArcherSpells = preload("res://scripts/archer_spells.gd")
const DndCombat = preload("res://scripts/dnd_combat.gd")
const WORLD_RADIUS := 2200.0
const PLAYER_SPEED := 245.0
const ATTACK_RANGE := 750.0 # 150 ft at five world units per foot
const FIREBOLT_SPEED := 680.0
const ARCHER_RANGE := 750.0 # Longbow normal range 150 ft
const ARROW_SPEED := 1000.0
const ARROW_DISTANCE := 3000.0 # Longbow maximum range 600 ft
const RICOCHET_RANGE := 200.0
const ATTACK_COOLDOWN := 0.50
const TOUCH_RADIUS := 105.0
const MAX_ENEMIES := 85
const ARENA_DURATION := 180.0
const FINAL_MINUTE_START := 120.0
const FINAL_RUSH_START := 165.0
const IRONHIDE_ROCK_SPEED := 360.0
const IRONHIDE_ROCK_RANGE := 250.0
const ICE_BASE_DPS := 45.0
const ICE_SLOW_MULTIPLIER := 0.60
const ICE_BASE_WIDTH := 60.0
const ICE_BASE_LIFETIME := 2.0
const ICE_FROSTBITE_DPS := 12.0
const ICE_SHATTER_DAMAGE := 50.0
const ICE_SHATTER_RADIUS := 90.0
const ICE_SPIKE_DAMAGE := 60.0
const ICE_SPIKE_BASE_COOLDOWN := 3.0
const ICE_MAX_TRAIL_NODES := 150
const IRONHIDE_ATTACK_COOLDOWN := 2.6
const IRONHIDE_MAX_ACTIVE := 3
const WILDHEART_THROW_COOLDOWN := 1.45 # Slower than Wizard/Archer (0.55s).
const WILDHEART_ROCK_SPEED := 550.0
const WILDHEART_ATTACK_RANGE := 355.0
const WILDHEART_ROCK_TRAVEL := 500.0
const WILDHEART_DIRECT_DAMAGE := 45.0
const WILDHEART_SPLASH_DAMAGE := 16.0
const WILDHEART_SPLASH_RADIUS := 70.0
const IRONHIDE_SPAWN_CHANCE := 0.16
const IRONHIDE_FINAL_SPAWN_CHANCE := 0.04
# XP gems are colored by the defeated creature's D&D Challenge Rating.
# Use a stable palette for the common low CRs, then distinct hues for higher CRs.
const CR_XP := {"0": 10, "1/8": 25, "1/4": 50, "1/2": 100, "1": 200,
    "2": 450, "3": 700, "4": 1100, "5": 1800, "6": 2300,
    "7": 2900, "8": 3900, "9": 5000, "10": 5900, "11": 7200,
    "12": 8400, "13": 10000, "14": 11500, "15": 13000, "16": 15000,
    "17": 18000, "18": 20000, "19": 22000, "20": 25000,
    "21": 33000, "22": 41000, "23": 50000, "24": 62000,
    "25": 75000, "26": 90000, "27": 105000, "28": 120000,
    "29": 135000, "30": 155000}
const CR_GEM_COLORS := {"0": Color("#a9bbc8"), "1/8": Color("#63e5e7"),
    "1/4": Color("#58cb76"), "1/2": Color("#4e91ff"),
    "1": Color("#b57bff"), "2": Color("#ffbf54"),
    "3": Color("#ff6b74"), "4": Color("#e9e65c"),
    "5": Color("#f68cf0")}

func _gem_color(cr: String) -> Color:
    if CR_GEM_COLORS.has(cr):
        return CR_GEM_COLORS[cr]
    var numeric_cr := float(cr)
    return Color.from_hsv(fposmod(numeric_cr * 0.173, 1.0), 0.77, 1.0)

const ENEMY_TYPES := {
    "wolf": {"cr": "1/4", "speed": 130.0, "hp": 11.0, "ac": 12, "attack_bonus": 4, "damage_dice": 1, "damage_sides": 6, "damage_bonus": 2, "attacks": 1, "radius": 14.0},
    "goblin": {"cr": "1/4", "speed": 88.0, "hp": 10.0, "ac": 15, "attack_bonus": 4, "damage_dice": 1, "damage_sides": 6, "damage_bonus": 2, "attacks": 2, "radius": 17.0},
    "skeleton": {"cr": "1/4", "speed": 72.0, "hp": 13.0, "ac": 13, "attack_bonus": 4, "damage_dice": 1, "damage_sides": 6, "damage_bonus": 2, "attacks": 1, "radius": 18.0},
    "ironhide": {"cr": "1", "speed": 21.0, "hp": 33.0, "ac": 14, "attack_bonus": 4, "damage_dice": 1, "damage_sides": 10, "damage_bonus": 4, "radius": 26.0, "physical_resistance": 0.50, "bludgeoning_vulnerability": 2.0, "str": 14, "dex": 11, "con": 13, "int": 1, "wis": 3, "cha": 1}
}

var player_pos := Vector2.ZERO
var player_hp := EquipmentStore.STARTING_HEALTH
var player_max_hp := EquipmentStore.STARTING_HEALTH
var player_level := 1
var player_xp := 0
var xp_needed := 300
var base_hit_points := 0
var level_hit_points := 0
var ability_scores: Dictionary = {}
var pending_asi_points := 0
var asi_panel: PanelContainer
var asi_points_label: Label
var player_damage := EquipmentStore.BASE_DAMAGE
var move_bonus := 0.0
var attack_speed_bonus := 0.0
var dodge_chance := 0.0
var passive_ranks: Dictionary = {}
var active_ranks: Dictionary = {}
var damage_hit_counter := 0
var xp_fraction := 0.0
var armor_mastery_cooldown := 0.0
var ice_dot_accumulator := 0.0
var bolt_size_bonus := 0.0
var extra_fireball := false
var split_count := 0
var explosion_level := 0
var piercing_level := 0
var ricochet_level := 0
var heavy_arrow_bonus := 0.0
var extra_arrow := false
var wizard_cooldowns: Dictionary = {}
var wizard_effects: Array[Dictionary] = []
var wizard_projectiles: Array[Dictionary] = []
var wizard_oil: Array[Dictionary] = []
var wizard_immolations: Array[Dictionary] = []
var wizard_shield_time := 0.0
var wizard_phoenix_used := false
var wizard_preview_mode := false
var wizard_preview_saved: Dictionary = {}
var wizard_preview_button: Button
var selected_character := ""
var archer_cooldowns: Dictionary = {}
var archer_visuals: Array[Dictionary] = []
var archer_traps: Array[Dictionary] = []
var archer_pending_bursts: Array[Dictionary] = []
var archer_volleys: Array[Dictionary] = []
var archer_ensnare_primed := 0
var archer_hail_primed := 0
var archer_zephyr_primed := 0
var archer_zephyr_speed_until := -1.0
var archer_swift_until := -1.0
var archer_flame_ammo := 0
var archer_cordon_group := 0
var wildheart_frames: Dictionary = {}
var wildheart_rocks: Array[Dictionary] = []
var wildheart_blasts: Array[Dictionary] = []
var wildheart_throw_target: Dictionary = {}
var wildheart_release_timer := -1.0
var wildheart_attack_duration := WILDHEART_THROW_COOLDOWN
var wildheart_rock_bonus := 0.0
var wildheart_splash_level := 0
var ice_cold_level := 0
var slice_of_ice_level := 0
var permanent_ice_level := 0
var stalagmice_level := 0
var ice_trail: Array[Dictionary] = []
var ice_spikes: Array[Dictionary] = []
var ice_shatters: Array[Dictionary] = []
var ice_spike_cooldown := 0.0
var ice_witch_frames: Dictionary = {}
var unlock_scene_phase := 0 # 0 none, 1 approaching, 2 dialogue, 3 notification.
var unlock_guest_pos := Vector2.ZERO
var unlock_guest_clock := 0.0
var unlock_dialogue_panel: PanelContainer
var unlock_dialogue_label: Label
var unlock_dialogue_button: Button
var leave_button: Button
var arena_floor := 1
var earned_soul_fragments := -1
var arrows: Array[Dictionary] = []
var pending_arrows: Array[Dictionary] = []
var arrow_release_timer := 0.0
var explosions: Array[Dictionary] = []
var leveling := false
var pending_levels := 0
var level_panel: PanelContainer
var upgrade_list: VBoxContainer
var upgrade_counter_label: Label
# Five distinct passive lines and five distinct active lines can be selected per run.
# Ranks within a chosen line do NOT consume an additional selection slot.
const MAX_PASSIVE_LINES := 5
const MAX_ACTIVE_LINES := 5
const PASSIVE_ORDER := ["attack_power", "move_speed", "dodge", "crit_chance", "crit_damage", "max_health", "armor", "experience", "life_steal", "area"]
const PASSIVE_CURVE := [0.0, 0.10, 0.25, 0.45, 0.70, 1.0]
const PASSIVE_MAX := {
    "attack_power": 0.50, "move_speed": 1.0, "dodge": 0.25,
    "crit_chance": 0.30, "crit_damage": 1.0, "max_health": 0.50,
    "armor": 0.20, "experience": 0.50, "life_steal": 0.10, "area": 0.50
}
const PASSIVE_NAMES := {
    "attack_power": "Attack Power", "move_speed": "Movement Speed",
    "dodge": "Dodge Chance", "crit_chance": "Critical Chance",
    "crit_damage": "Critical Damage", "max_health": "Maximum Health",
    "armor": "Armor", "experience": "Experience Gain",
    "life_steal": "Life Steal", "area": "Area of Effect"
}
const PASSIVE_MASTERY := {
    "attack_power": "50% chance to deal double damage",
    "move_speed": "Ignore enemy collision",
    "dodge": "50% chance to heal damage dodged",
    "crit_chance": "Every fifth hit is a critical",
    "crit_damage": "Critical hits execute weak non-bosses",
    "max_health": "Regenerate 1 HP per second",
    "armor": "Block one hit every 10 seconds",
    "experience": "25% chance for extra level-up choice",
    "life_steal": "Restore 2% max HP on kill",
    "area": "25% chance of damaging kill shockwave"
}
const ACTIVE_POOLS := {
    "druid": WizardSpells.IDS,
    "archer": ArcherSpells.IDS,
    "ice_witch": ["ice_cold", "slice_of_ice", "permanent_ice", "stalagmice"],
    "wildheart": ["rock_power", "rock_splash"]
}
const ACTIVE_MAX_RANKS := {
    "chromatic_orb": 5, "scorching_ray": 5, "flaming_sphere": 5,
    "aganazzars_scorcher": 5, "fireball": 5, "minute_meteors": 5,
    "wall_of_fire": 5, "fire_shield": 5, "immolation": 5, "meteor_swarm": 5,
    "ensnaring_strike": 5, "hail_of_thorns": 5, "hunters_mark": 5,
    "zephyr_strike": 5, "cordon_of_arrows": 5, "lightning_arrow": 5,
    "conjure_barrage": 5, "flame_arrows": 5, "conjure_volley": 5, "swift_quiver": 5,
    "attack_speed": 8, "multishot": 1, "split": 5, "hitbox": 7,
    "explosion": 5, "piercing": 5, "ricochet": 5, "heavy": 7,
    "ice_cold": 3, "slice_of_ice": 5, "permanent_ice": 5,
    "stalagmice": 5, "rock_power": 5, "rock_splash": 5
}
var enemies: Array[Dictionary] = []
var damage_popups: Array[Dictionary] = []
var impacts: Array[Dictionary] = []
var corpses: Array[Dictionary] = []
var pickups: Array[Dictionary] = []
var equipment_drops: Array[Dictionary] = []
var run_loot: Array[String] = []
var duplicate_count := 0
var pickup_notices: Array[Dictionary] = []
var firebolts: Array[Dictionary] = []
var enemy_rocks: Array[Dictionary] = []
var firebolt_texture: Texture2D = null
var facing := Vector2.RIGHT
var movement_facing := Vector2.RIGHT
var casting_target: Dictionary = {}
var cast_timer := 0.0
var trees: Array[Vector2] = []
var stones: Array[Vector2] = []
var elapsed := 0.0
var spawn_timer := 0.0
var attack_timer := 0.0
var hit_timer := 0.0
var attack_flash := 0.0
var game_over := false
var victory := false
var touch_index := -1
var touch_origin := Vector2.ZERO
var touch_vector := Vector2.ZERO
var rng := RandomNumberGenerator.new()
var druid_frames: Dictionary = {}
var archer_frames: Dictionary = {}
var enemy_frames: Dictionary = {}
var walk_clock := 0.0
var druid_state := "idle"
var walking := false
var aim_direction := Vector2.RIGHT
var camera: Camera2D
var hud: CanvasLayer
var status_label: Label
var hint_label: Label
var result_panel: PanelContainer
var result_title: Label
var loot_result: Label

func _ready() -> void:
    rng.seed = 20261122
    for i in range(260):
        trees.append(Vector2(rng.randf_range(-WORLD_RADIUS, WORLD_RADIUS), rng.randf_range(-WORLD_RADIUS, WORLD_RADIUS)))
    for i in range(130):
        stones.append(Vector2(rng.randf_range(-WORLD_RADIUS, WORLD_RADIUS), rng.randf_range(-WORLD_RADIUS, WORLD_RADIUS)))
    # Clear the initial spawn area.
    trees = trees.filter(func(p: Vector2) -> bool: return p.length() > 240.0)
    stones = stones.filter(func(p: Vector2) -> bool: return p.length() > 170.0)
    camera = Camera2D.new()
    camera.position_smoothing_enabled = true
    camera.position_smoothing_speed = 7.0
    add_child(camera)
    camera.make_current()
    hud = CanvasLayer.new()
    add_child(hud)
    status_label = Label.new()
    status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    status_label.position = Vector2(22, 18)
    status_label.add_theme_font_size_override("font_size", 24)
    hud.add_child(status_label)
    hint_label = Label.new()
    hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hint_label.position = Vector2(22, 64)
    hint_label.add_theme_font_size_override("font_size", 17)
    hint_label.text = "Drag to move. Wizard spells cast automatically."
    hud.add_child(hint_label)
    if ResourceLoader.exists("res://assets/firebolt.png"):
        firebolt_texture = load("res://assets/firebolt.png") as Texture2D
    leave_button = Button.new()
    leave_button.text = "PREPARATION"
    hud.add_child(leave_button)
    leave_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
    leave_button.offset_left = -194
    leave_button.offset_top = -84
    leave_button.offset_right = -14
    leave_button.offset_bottom = -14
    leave_button.pressed.connect(_return_to_landing)
    _create_result_popup()
    _create_level_menu()
    _create_asi_menu()
    _create_ice_witch_unlock_popup()
    arena_floor = ArenaProgress.selected_floor
    selected_character = CharacterChoice.selected_character
    if selected_character.is_empty():
        selected_character = "druid"
    if selected_character == "wildheart":
        if ArenaProgress.wildheart_unlocked:
            _load_wildheart_frames()
        else:
            selected_character = "druid"
    if selected_character == "ice_witch":
        if ArenaProgress.ice_witch_unlocked:
            _load_ice_witch_frames(true)
        else:
            selected_character = "druid"
    if selected_character == "archer":
        _load_archer_frames()
    elif selected_character == "druid":
        _load_druid_frames()
    if selected_character == "druid":
        _create_wizard_preview_button()
    base_hit_points = DndCombat.class_starting_hp(selected_character) if selected_character in ["archer", "druid"] else int(EquipmentStore.STARTING_HEALTH)
    ability_scores = DndCombat.starting_abilities(selected_character)
    _create_ground_cache()
    _load_enemy_frames()
    _apply_equipment_loadout()
    _set_character_hint()
    _update_hud()

func _load_druid_frames() -> void:
    for direction in range(8):
        for animation in ["idle", "walk", "cast", "hit"]:
            var count := 8 if animation == "walk" else (2 if animation == "cast" else 1)
            for frame in range(count):
                var path := "res://assets/druid/%s_%d_%d.png" % [animation, direction, frame]
                if ResourceLoader.exists(path):
                    druid_frames["%s_%d_%d" % [animation, direction, frame]] = load(path)

func _load_archer_frames() -> void:
    for direction in range(8):
        for animation in ["idle", "walk", "shoot", "hit"]:
            var count := 8 if animation == "walk" else (2 if animation == "shoot" else 1)
            for frame in range(count):
                var path := "res://assets/archer/%s_%d_%d.png" % [animation, direction, frame]
                if ResourceLoader.exists(path):
                    archer_frames["%s_%d_%d" % [animation, direction, frame]] = load(path)

func _load_wildheart_frames() -> void:
    for direction in range(8):
        for animation in ["idle", "walk", "throw", "hit"]:
            var count := 8 if animation in ["walk", "throw"] else 1
            for frame in range(count):
                var key := "%s_%d_%d" % [animation, direction, frame]
                var path := "res://assets/wildheart/%s.png" % key
                if ResourceLoader.exists(path):
                    wildheart_frames[key] = load(path)

func _load_ice_witch_frames(full: bool = false) -> void:
    var directions: Array = range(8) if full else [_enemy_direction(Vector2.LEFT)]
    for direction in directions:
        for animation in ["idle", "skate", "hit"]:
            if not full and animation == "hit":
                continue
            var count := 8 if animation == "skate" else 1
            for frame in range(count):
                var key := "%s_%d_%d" % [animation, direction, frame]
                if ice_witch_frames.has(key):
                    continue
                var path := "res://assets/ice_witch/%s.png" % key
                if ResourceLoader.exists(path):
                    ice_witch_frames[key] = load(path)

func _load_enemy_frames() -> void:
    var kinds := ["wolf", "goblin", "skeleton"]
    if arena_floor >= 3:
        kinds.append("ironhide")
    for kind in kinds:
        for direction in range(8):
            for frame in range(12):
                var key := "%s_%d_%d" % [kind, direction, frame]
                if frame >= 4:
                    var action := "attack" if frame < 8 else ("hit" if frame == 8 else "death")
                    var index := frame - (4 if frame < 8 else (8 if frame == 8 else 9))
                    key = "%s_%s_%d_%d" % [kind, action, direction, index]
                var path := "res://assets/enemies/%s.png" % key
                if ResourceLoader.exists(path):
                    enemy_frames[key] = load(path)

# Blender faces -Y toward the camera at frame zero (screen down).
# Positive Blender Z rotation turns toward screen right, opposite screen angles.
func _enemy_direction(offset: Vector2) -> int:
    return int(round(fposmod(PI / 2.0 - offset.angle(), TAU) / (TAU / 8.0))) % 8

func _draw_enemy_sprite(enemy: Dictionary) -> bool:
    var kind: String = enemy["kind"]
    var pos: Vector2 = enemy["pos"]
    var direction_vector: Vector2 = player_pos - pos
    var direction := _enemy_direction(direction_vector)
    var frame := int(float(enemy.get("walk_clock", 0.0)) * (9.0 if kind == "wolf" else 6.0)) % 4
    var key := "%s_%d_%d" % [kind, direction, frame]
    if enemy.get("dead", false):
        direction = int(enemy["death_direction"])
        key = "%s_death_%d_%d" % [kind, direction, mini(2, int(float(enemy["age"]) * 8.0))]
    elif float(enemy.get("attack_age", -1.0)) >= 0.0:
        direction = int(enemy["attack_direction"])
        var age := float(enemy["attack_age"])
        frame = 0 if age < 0.35 else (1 if age < 0.48 else (2 if age < 0.65 else 3))
        key = "%s_attack_%d_%d" % [kind, direction, frame]
    elif float(enemy.get("hurt", 0.0)) > 0.0:
        key = "%s_hit_%d_0" % [kind, direction]
    if not enemy_frames.has(key):
        return false
    var texture: Texture2D = enemy_frames[key]
    var size := (Vector2(112, 140) if kind == "ironhide" else
        (Vector2(84, 105) if kind == "wolf" else Vector2(80, 100)))
    draw_texture_rect(texture, Rect2(pos - Vector2(size.x * 0.5, size.y * 0.85), size), false)
    return true

func _draw_character() -> bool:
    var frames: Dictionary = (wildheart_frames if selected_character == "wildheart" else
        (ice_witch_frames if selected_character == "ice_witch" else
        (archer_frames if selected_character == "archer" else druid_frames)))
    if frames.is_empty():
        return false
    var direction := _enemy_direction(facing)
    var frame := 0
    if druid_state == "walk" or druid_state == "skate":
        frame = int(walk_clock * 12.0) % 8
    elif druid_state == "cast" and selected_character == "wildheart":
        frame = mini(7, int(8.0 * (1.0 - cast_timer / maxf(0.01, wildheart_attack_duration))))
    elif druid_state == "cast":
        var half_cast := 0.14 * (1.0 - attack_speed_bonus) if selected_character == "archer" else 0.14
        frame = 0 if cast_timer > half_cast else 1
    var animation := ("throw" if selected_character == "wildheart" and druid_state == "cast" else
        ("shoot" if selected_character == "archer" and druid_state == "cast" else druid_state))
    var key := "%s_%d_%d" % [animation, direction, frame]
    if not frames.has(key):
        return false
    var texture: Texture2D = frames[key]
    var size := Vector2(100, 137)
    draw_texture_rect(texture, Rect2(player_pos - Vector2(size.x / 2.0, size.y * 0.90), size), false)
    return true

func _create_result_popup() -> void:
    var overlay := CenterContainer.new()
    overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud.add_child(overlay)
    result_panel = PanelContainer.new()
    result_panel.custom_minimum_size = Vector2(520, 540)
    overlay.add_child(result_panel)
    var content := VBoxContainer.new()
    content.add_theme_constant_override("separation", 22)
    result_panel.add_child(content)
    result_title = Label.new()
    result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    result_title.add_theme_font_size_override("font_size", 38)
    content.add_child(result_title)
    loot_result = Label.new()
    loot_result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    loot_result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    loot_result.add_theme_font_size_override("font_size", 20)
    content.add_child(loot_result)
    var restart := Button.new()
    restart.text = "RETRY ARENA"
    restart.custom_minimum_size = Vector2(470, 96)
    restart.add_theme_font_size_override("font_size", 28)
    restart.pressed.connect(func() -> void: get_tree().reload_current_scene())
    content.add_child(restart)
    var choose_again := Button.new()
    choose_again.text = "BACK TO PREPARATION"
    choose_again.custom_minimum_size = Vector2(470, 82)
    choose_again.add_theme_font_size_override("font_size", 25)
    choose_again.pressed.connect(_return_to_landing)
    content.add_child(choose_again)
    result_panel.hide()

func _return_to_landing() -> void:
    if unlock_scene_phase != 0:
        return
    # Cash out the earned survival tier even when leaving voluntarily.
    # The result-screen guard prevents duplicate rewards.
    if earned_soul_fragments < 0:
        earned_soul_fragments = ArenaProgress.award_run(elapsed, false, arena_floor)
    get_tree().change_scene_to_file("res://scenes/landing.tscn")

func _apply_equipment_loadout() -> void:
    _refresh_soul_scaling()

func _refresh_soul_scaling() -> void:
    # Soul bonuses are earned permanently, but multiply the CURRENT run character level.
    var old_max := player_max_hp
    var base_health := float(base_hit_points + level_hit_points)
    player_max_hp = base_health * (1.0 + ArenaProgress.soul_bonus("health", player_level)) * (1.0 + _passive_bonus("max_health"))
    player_hp = minf(player_max_hp, player_hp + maxf(0.0, player_max_hp - old_max))
    var power_kind := "physical" if selected_character in ["archer", "wildheart"] else "magic"
    var base_damage := WILDHEART_DIRECT_DAMAGE if selected_character == "wildheart" else EquipmentStore.starting_damage(selected_character)
    var weapon_bonus := 1.0 + EquipmentStore.bonus(EquipmentStore.equipped("wildheart", "weapon")) if selected_character == "wildheart" else 1.0
    player_damage = base_damage * weapon_bonus * (1.0 + ArenaProgress.soul_bonus(power_kind, player_level)) * (1.0 + wildheart_rock_bonus if selected_character == "wildheart" else 1.0)

# First two minutes ease from a training pace to the old baseline.
# The last minute matches the original 60-second round, including its final rush.
func _spawn_rate_multiplier(seconds: float, floor: int) -> float:
    var original_baseline := 1.5 if floor >= 2 else 1.0
    if seconds >= FINAL_RUSH_START:
        return 3.0
    if seconds >= FINAL_MINUTE_START:
        return original_baseline
    return lerpf(original_baseline * 0.35, original_baseline, clampf(seconds / FINAL_MINUTE_START, 0.0, 1.0))

func _spawn_batch_size(seconds: float) -> int:
    # Exactly two enemies per spawn event, as in the original one-minute round.
    # Spawn frequency, not batch size, provides the smooth difficulty ramp.
    return 2

func _set_character_hint() -> void:
    if selected_character == "wildheart":
        hint_label.text = "Wildheart gathers and throws heavy rocks with a small blast."
    elif selected_character == "ice_witch":
        hint_label.text = "Skate to leave damaging ice. No automatic attacks."
    else:
        hint_label.text = "Drag to move. Arrows fire automatically." if selected_character == "archer" else "Drag to move. Wizard spells cast automatically."

func _menu_style(fill: Color, outline: Color, thickness: int) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = fill
    style.border_color = outline
    style.set_border_width_all(thickness)
    style.set_corner_radius_all(18)
    style.content_margin_left = 14
    style.content_margin_right = 14
    style.content_margin_top = 14
    style.content_margin_bottom = 14
    return style

func _upgrade_color(id: String) -> Color:
    if _is_passive(id):
        return Color("#8dccbd")
    if id in WizardSpells.IDS:
        return Color("#ff9952")
    if id in ArcherSpells.IDS:
        return Color("#77bdec")
    match id:
        "attack_speed": return Color("#d67af1")
        "move_speed": return Color("#83df55")
        "dodge": return Color("#77d5ef")
        "multishot": return Color("#ffb359")
        "split": return Color("#f2d05c")
        "hitbox": return Color("#77b9f2")
        "explosion": return Color("#ff7859")
        "piercing": return Color("#c8bf75")
        "ricochet": return Color("#8dd9c5")
        "heavy": return Color("#dca46f")
        "ice_cold": return Color("#79caec")
        "slice_of_ice": return Color("#99dff9")
        "permanent_ice": return Color("#6ac8ff")
        "stalagmice": return Color("#b8a8ff")
        "rock_power": return Color("#ca9878")
        "rock_splash": return Color("#b4a58e")
    return Color("#e9b970")

func _create_level_menu() -> void:
    var overlay := CenterContainer.new()
    overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud.add_child(overlay)
    level_panel = PanelContainer.new()
    level_panel.custom_minimum_size = Vector2(610, 690)
    level_panel.add_theme_stylebox_override("panel", _menu_style(Color("#2a2328"), Color("#e9b970"), 4))
    overlay.add_child(level_panel)
    var layout := VBoxContainer.new()
    layout.add_theme_constant_override("separation", 16)
    level_panel.add_child(layout)
    for text_value in ["✦  ✧  ✦", "LEVEL UP!", "Choose 1 Upgrade"]:
        var label := Label.new()
        label.text = text_value
        label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        label.add_theme_color_override("font_color", Color("#f8d39a"))
        label.add_theme_font_size_override("font_size", 48 if text_value == "LEVEL UP!" else 26)
        layout.add_child(label)
    layout.add_child(HSeparator.new())
    upgrade_counter_label = Label.new()
    upgrade_counter_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    upgrade_counter_label.add_theme_font_size_override("font_size", 21)
    layout.add_child(upgrade_counter_label)
    upgrade_list = VBoxContainer.new()
    upgrade_list.add_theme_constant_override("separation", 17)
    layout.add_child(upgrade_list)
    level_panel.hide()

func _create_asi_menu() -> void:
    var overlay := CenterContainer.new()
    overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud.add_child(overlay)
    asi_panel = PanelContainer.new()
    asi_panel.custom_minimum_size = Vector2(480, 460)
    asi_panel.add_theme_stylebox_override("panel", _menu_style(Color("#2a2328"), Color("#a4d4ff"), 4))
    overlay.add_child(asi_panel)
    var column := VBoxContainer.new()
    asi_panel.add_child(column)
    var heading := Label.new()
    heading.text = "ABILITY SCORE IMPROVEMENT"
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size", 29)
    column.add_child(heading)
    asi_points_label = Label.new()
    asi_points_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    column.add_child(asi_points_label)
    var grid := GridContainer.new()
    grid.columns = 3
    column.add_child(grid)
    for stat in ["str", "dex", "con", "int", "wis", "cha"]:
        var button := Button.new()
        button.custom_minimum_size = Vector2(145, 80)
        button.pressed.connect(_spend_asi.bind(stat))
        button.set_meta("stat", stat)
        grid.add_child(button)
    asi_panel.hide()

func _show_asi_menu() -> void:
    if pending_asi_points <= 0:
        return
    leveling = true
    level_panel.hide()
    asi_panel.show()
    asi_points_label.text = "Points remaining: %d" % pending_asi_points
    for button in asi_panel.find_children("*", "Button", true, false):
        var stat: String = str(button.get_meta("stat", ""))
        if not stat.is_empty():
            button.text = "%s  %d  (+1)" % [stat.to_upper(), int(ability_scores.get(stat, 10))]

func _spend_asi(stat: String) -> void:
    if pending_asi_points <= 0:
        return
    var old_score := int(ability_scores.get(stat, 10))
    ability_scores[stat] = old_score + 1
    pending_asi_points -= 1
    if stat == "con":
        var improvement := DndCombat.modifier(old_score + 1) - DndCombat.modifier(old_score)
        base_hit_points += improvement
        level_hit_points += improvement * (player_level - 1)
    _refresh_soul_scaling()
    player_hp = player_max_hp
    if pending_asi_points > 0:
        _show_asi_menu()
    else:
        asi_panel.hide()
        if pending_levels > 0:
            _show_level_menu()
        else:
            leveling = false

func _passive_rank(id: String) -> int:
    return int(passive_ranks.get(id, 0))

func _passive_bonus(id: String) -> float:
    return float(PASSIVE_MAX.get(id, 0.0)) * PASSIVE_CURVE[_passive_rank(id)]

func _is_passive(id: String) -> bool:
    return id in PASSIVE_ORDER

func _available_upgrade_ids() -> Array[String]:
    var pool: Array[String] = []
    for id in PASSIVE_ORDER:
        if _passive_rank(id) >= 5:
            continue
        if not passive_ranks.has(id) and passive_ranks.size() >= MAX_PASSIVE_LINES:
            continue
        pool.append(id)
    for id in ACTIVE_POOLS.get(selected_character, []):
        if int(active_ranks.get(id, 0)) >= int(ACTIVE_MAX_RANKS.get(id, 5)):
            continue
        if not active_ranks.has(id) and active_ranks.size() >= MAX_ACTIVE_LINES:
            continue
        pool.append(id)
    return pool

func _upgrade_label(id: String) -> String:
    if _is_passive(id):
        var level := _passive_rank(id) + 1
        var bonus: float = float(PASSIVE_MAX[id]) * float(PASSIVE_CURVE[level]) * 100.0
        var name: String = PASSIVE_NAMES[id]
        if level == 5:
            return "%s V  +%.1f%%\nMASTERY: %s" % [name, bonus, PASSIVE_MASTERY[id]]
        return "%s %d/5  +%.1f%% total" % [name, level, bonus]
    if id in WizardSpells.IDS:
        return WizardSpells.rank_label(id, int(active_ranks.get(id, 0)) + 1)
    if id in ArcherSpells.IDS:
        return ArcherSpells.rank_label(id, int(active_ranks.get(id, 0)) + 1)
    match id:
        "attack_speed": return "Swift Shot  +2.5% (max 20%)"
        "multishot": return "Twin Shot  +1 arrow (once)" if selected_character == "archer" else "Twin Flame  +1 fireball (once)"
        "split": return "Ember Seeds  +1 random split (max 5)"
        "hitbox": return "Growing Flame  +5% size (max 35%)"
        "explosion": return "Wildfire  larger blast radius"
        "piercing": return "Piercing Shot  +1 enemy pierced (max 5)"
        "ricochet": return "Ricochet Shot  +1 bounce (max 5)"
        "heavy": return "Heavy Arrows  +5% damage (max 35%)"
        "ice_cold":
            if ice_cold_level == 0: return "Ice Cold I  Slow persists 2 seconds"
            if ice_cold_level == 1: return "Ice Cold II  Extra 12 DPS frostbite"
            return "Ice Cold III  Deaths shatter in ice blast"
        "slice_of_ice": return "Slice of Ice  +15 trail width (max 5)"
        "permanent_ice": return "Permanent Ice  +0.5s trail (max 5)"
        "rock_power": return "Stonebreaker  +10% blunt damage (max 50%)"
        "rock_splash": return "Aftershock  +10 blast radius (max 5)"
        "stalagmice":
            var next_level := stalagmice_level + 1
            return "StalagmICE %d  Spikes 60 dmg, CD %.2fs" % [next_level, 3.0 * (1.0 - 0.15 * float(next_level - 1))]
    return id

func _show_level_menu() -> void:
    leveling = true
    touch_index = -1
    touch_vector = Vector2.ZERO
    for child in upgrade_list.get_children():
        child.queue_free()
    upgrade_counter_label.text = "PASSIVES %d/5     ACTIVES %d/5" % [passive_ranks.size(), active_ranks.size()]
    var pool := _available_upgrade_ids()
    if pool.is_empty():
        leveling = false
        pending_levels = 0
        level_panel.hide()
        return
    pool.shuffle()
    for i in range(mini(3, pool.size())):
        var id: String = pool[i]
        var choice := Button.new()
        choice.text = ("PASSIVE\n" if _is_passive(id) else "ACTIVE\n") + _upgrade_label(id).replace("  ", "\n")
        choice.custom_minimum_size = Vector2(550, 135)
        choice.add_theme_font_size_override("font_size", 24)
        choice.add_theme_color_override("font_color", Color("#fff1dc"))
        choice.add_theme_stylebox_override("normal", _menu_style(Color("#322c2c"), _upgrade_color(id), 4))
        choice.add_theme_stylebox_override("hover", _menu_style(Color("#4b3734"), _upgrade_color(id), 5))
        choice.add_theme_stylebox_override("pressed", _menu_style(Color("#59453d"), _upgrade_color(id), 5))
        choice.pressed.connect(_choose_upgrade.bind(id))
        upgrade_list.add_child(choice)
    level_panel.show()

func _choose_upgrade(id: String) -> void:
    if not _available_upgrade_ids().has(id):
        return
    if _is_passive(id):
        passive_ranks[id] = _passive_rank(id) + 1
        if id == "max_health":
            _refresh_soul_scaling()
    else:
        active_ranks[id] = int(active_ranks.get(id, 0)) + 1
        if id in WizardSpells.IDS:
            wizard_cooldowns[id] = 0.0
        if id in ArcherSpells.IDS:
            archer_cooldowns[id] = 0.0
        match id:
            "attack_speed": attack_speed_bonus = minf(0.20, attack_speed_bonus + 0.025)
            "multishot":
                if selected_character == "archer":
                    extra_arrow = true
                else:
                    extra_fireball = true
            "split": split_count = mini(5, split_count + 1)
            "hitbox": bolt_size_bonus = minf(0.35, bolt_size_bonus + 0.05)
            "explosion": explosion_level = mini(5, explosion_level + 1)
            "piercing": piercing_level = mini(5, piercing_level + 1)
            "ricochet": ricochet_level = mini(5, ricochet_level + 1)
            "heavy": heavy_arrow_bonus = minf(0.35, heavy_arrow_bonus + 0.05)
            "ice_cold": ice_cold_level = mini(3, ice_cold_level + 1)
            "slice_of_ice": slice_of_ice_level = mini(5, slice_of_ice_level + 1)
            "permanent_ice": permanent_ice_level = mini(5, permanent_ice_level + 1)
            "stalagmice": stalagmice_level = mini(5, stalagmice_level + 1)
            "rock_power":
                wildheart_rock_bonus = minf(0.50, wildheart_rock_bonus + 0.10)
                _refresh_soul_scaling()
            "rock_splash": wildheart_splash_level = mini(5, wildheart_splash_level + 1)
    level_panel.hide()
    pending_levels = maxi(0, pending_levels - 1)
    if pending_asi_points > 0:
        _show_asi_menu()
    elif pending_levels > 0:
        _show_level_menu()
    else:
        leveling = false

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch and not event.pressed and event.index == touch_index:
        touch_index = -1
        touch_vector = Vector2.ZERO

func _unhandled_input(event: InputEvent) -> void:
    if unlock_scene_phase != 0:
        return
    if event.is_action_pressed("ui_cancel"):
        _return_to_landing()
        return
    if game_over or leveling:
        return
    if event is InputEventScreenTouch:
        if event.pressed and touch_index == -1 and event.position.x < get_viewport_rect().size.x * 0.55:
            touch_index = event.index
            touch_origin = event.position
            touch_vector = Vector2.ZERO
    elif event is InputEventScreenDrag and event.index == touch_index:
        touch_vector = (event.position - touch_origin).limit_length(TOUCH_RADIUS) / TOUCH_RADIUS

func _process(delta: float) -> void:
    if unlock_scene_phase != 0:
        _update_ice_witch_unlock_scene(delta)
        queue_redraw()
        return
    if game_over or leveling:
        queue_redraw()
        return
    elapsed += delta
    if elapsed >= ARENA_DURATION:
        elapsed = ARENA_DURATION
        game_over = true
        victory = true
        _show_result()
        _update_hud()
        return
    var movement := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
    if touch_vector.length() > 0.08:
        movement = touch_vector
    walking = movement.length() > 0.1
    if walking:
        walk_clock += delta
    else:
        walk_clock = 0.0
    var prior_position := player_pos
    var move_speed := PLAYER_SPEED * (1.0 + _passive_bonus("move_speed"))
    if selected_character == "archer" and archer_zephyr_speed_until > elapsed:
        move_speed += WizardSpells.radius(30.0)
    player_pos += movement.limit_length(1.0) * move_speed * delta
    if movement.length() > 0.1:
        movement_facing = movement.normalized()
    player_pos = player_pos.clamp(Vector2.ONE * -WORLD_RADIUS, Vector2.ONE * WORLD_RADIUS)
    _resolve_player_collision()
    camera.position = player_pos
    if selected_character == "ice_witch" and walking:
        _lay_ice_between(prior_position, player_pos)
    if selected_character == "ice_witch":
        _update_ice_trails(delta)
    armor_mastery_cooldown = maxf(0.0, armor_mastery_cooldown - delta)
    if _passive_rank("max_health") == 5:
        player_hp = minf(player_max_hp, player_hp + delta)
    attack_timer -= delta
    hit_timer -= delta
    attack_flash = maxf(0.0, attack_flash - delta)
    cast_timer = maxf(0.0, cast_timer - delta)
    if selected_character == "wildheart" and wildheart_release_timer >= 0.0:
        wildheart_release_timer -= delta
        if wildheart_release_timer < 0.0:
            _launch_wildheart_rock()
    if arrow_release_timer > 0.0:
        arrow_release_timer = maxf(0.0, arrow_release_timer - delta)
        if arrow_release_timer <= 0.0:
            _release_pending_arrows()
    spawn_timer -= delta
    if spawn_timer <= 0.0 and enemies.size() < MAX_ENEMIES:
        var wave := int(elapsed / 60.0) + 1
        for i in range(mini(_spawn_batch_size(elapsed), MAX_ENEMIES - enemies.size())):
            _spawn_enemy(wave)
        # Reuse the original round's base cadence during the final minute.
        var old_round_seconds := maxf(0.0, elapsed - FINAL_MINUTE_START)
        spawn_timer = maxf(0.25, 2.0 - old_round_seconds / 420.0) / _spawn_rate_multiplier(elapsed, arena_floor)
    _update_enemies(delta)
    _resolve_player_collision()
    camera.position = player_pos
    if game_over:
        return
    _update_enemy_rocks(delta)
    if game_over:
        return
    _separate_enemies()
    _update_feedback(delta)
    _update_pickup_notices(delta)
    _update_firebolts(delta)
    if selected_character == "druid":
        _update_wizard_spells(delta)
    _update_arrows(delta)
    _update_wildheart_rocks(delta)
    _update_explosions(delta)
    if selected_character == "archer":
        _update_archer_abilities(delta)
    _auto_attack()
    if cast_timer > 0.0:
        if not casting_target.is_empty() and enemies.has(casting_target):
            var target_offset: Vector2 = casting_target["pos"] - player_pos
            if target_offset.length_squared() > 0.001:
                aim_direction = target_offset.normalized()
        facing = aim_direction
        druid_state = "cast"
    else:
        if walking:
            facing = movement_facing
        druid_state = "hit" if hit_timer > 0.0 else (("skate" if selected_character == "ice_witch" else "walk") if walking else "idle")
    _collect_pickups()
    _collect_equipment_drops()
    _update_hud()
    queue_redraw()

func _ironhide_spawn_chance(seconds: float) -> float:
    # Harder armored enemies remain rare even during the final 3x spawn rush.
    return (IRONHIDE_FINAL_SPAWN_CHANCE if seconds >= FINAL_RUSH_START else IRONHIDE_SPAWN_CHANCE) if arena_floor >= 3 else 0.0

func _living_ironhide_count() -> int:
    var active := 0
    for enemy in enemies:
        if enemy["kind"] == "ironhide":
            active += 1
    return active

func _spawn_enemy(wave: int) -> void:
    var angle := rng.randf_range(0.0, TAU)
    var pos := player_pos + Vector2.RIGHT.rotated(angle) * rng.randf_range(500.0, 720.0)
    pos = pos.clamp(Vector2.ONE * -WORLD_RADIUS, Vector2.ONE * WORLD_RADIUS)
    var kind := "wolf"
    var roll := rng.randf()
    if arena_floor >= 3 and roll < _ironhide_spawn_chance(elapsed) and _living_ironhide_count() < IRONHIDE_MAX_ACTIVE:
        kind = "ironhide"
    elif elapsed >= 90.0 and roll < 0.25:
        kind = "skeleton"
    elif roll < 0.60:
        kind = "goblin"
    var stats: Dictionary = ENEMY_TYPES[kind]
    enemies.append({"pos": pos, "kind": kind, "hp": stats["hp"], "attack": 0.0, "walk_clock": rng.randf_range(0.0, 1.0), "rock_cooldown": 0.0})

func _resolve_player_collision() -> void:
    if _passive_rank("move_speed") == 5 or (
            selected_character == "archer" and _archer_rank("zephyr_strike") == 5
            and archer_zephyr_speed_until > elapsed):
        return
    # The mastery makes enemy unit bodies passable; before mastery they block overlap.
    for enemy in enemies:
        var offset: Vector2 = player_pos - Vector2(enemy["pos"])
        var minimum := 20.0 + float(ENEMY_TYPES[enemy["kind"]]["radius"])
        if offset.length_squared() < minimum * minimum:
            var direction := offset.normalized() if offset.length_squared() > 0.01 else Vector2.RIGHT
            player_pos = Vector2(enemy["pos"]) + direction * minimum

func _attack_bonus(stat: String) -> int:
    return DndCombat.proficiency(player_level) + DndCombat.modifier(int(ability_scores.get(stat, 10)))

func _player_armor_class() -> int:
    # Non-Wizard classes still use legacy combat tuning until their D&D builds are agreed.
    if selected_character == "druid":
        return 10 + DndCombat.modifier(int(ability_scores.get("dex", 14)))
    if selected_character == "archer":
        return 13
    return 10

func _enemy_has_pack_tactics(attacker: Dictionary) -> bool:
    for ally in enemies:
        if ally != attacker and Vector2(ally["pos"]).distance_to(attacker["pos"]) <= WizardSpells.radius(5.0):
            return true
    return false

func _enemy_melee_hit(attacker: Dictionary, stats: Dictionary) -> bool:
    if selected_character != "druid" or not stats.has("attack_bonus"):
        return true # Preserve legacy characters and non-D&D enemy placeholders.
    var pack_advantage: bool = str(attacker["kind"]) == "wolf" and _enemy_has_pack_tactics(attacker)
    return DndCombat.attack_hits(rng, int(stats.get("attack_bonus", 0)), _player_armor_class(), pack_advantage)

func _armor_protection() -> float:
    return clampf(EquipmentStore.bonus(EquipmentStore.equipped(selected_character, "armor")) +
        ArenaProgress.soul_bonus("armor", player_level) + _passive_bonus("armor"), 0.0, 0.90)

func _take_player_hit(raw_damage: float) -> void:
    var actual := raw_damage * (1.0 - _armor_protection())
    if rng.randf() < maxf(_passive_bonus("dodge"), dodge_chance):
        if _passive_rank("dodge") == 5 and rng.randf() < 0.50:
            player_hp = minf(player_max_hp, player_hp + actual)
        return
    if _passive_rank("armor") == 5 and armor_mastery_cooldown <= 0.0:
        armor_mastery_cooldown = 10.0
        return
    if selected_character == "druid" and wizard_shield_time > 0.0 and raw_damage > 0.0:
        for foe in enemies.duplicate():
            if enemies.has(foe) and player_pos.distance_to(foe["pos"]) <= WizardSpells.radius(5.0 if int(active_ranks.get("fire_shield", 0)) <= 1 else (10.0 if int(active_ranks.get("fire_shield", 0)) <= 3 else 15.0)):
                _damage_enemy(foe, float(WizardSpells.dice(2 if int(active_ranks.get("fire_shield", 0)) <= 2 else (3 if int(active_ranks.get("fire_shield", 0)) <= 4 else 4), 8, rng)), "fire")
    if actual >= player_hp and wizard_shield_time > 0.0 and int(active_ranks.get("fire_shield", 0)) >= 5 and not wizard_phoenix_used:
        wizard_phoenix_used = true
        player_hp = 1.0
        _wizard_blast(player_pos, 20.0, WizardSpells.dice(8, 6, rng), "phoenix")
        return
    player_hp = maxf(0.0, player_hp - actual)
    hit_timer = 0.2
    if player_hp <= 0.0:
        game_over = true
        _show_result()

func _update_enemies(delta: float) -> void:
    for i in range(corpses.size() - 1, -1, -1):
        corpses[i]["age"] = float(corpses[i]["age"]) + delta
        if float(corpses[i]["age"]) > 0.85:
            corpses.remove_at(i)
    for enemy in enemies:
        var kind: String = enemy["kind"]
        var stats: Dictionary = ENEMY_TYPES[kind]
        var offset: Vector2 = player_pos - enemy["pos"]
        var distance := offset.length()
        enemy["hurt"] = maxf(0.0, float(enemy.get("hurt", 0.0)) - delta)
        if kind == "ironhide":
            enemy["rock_cooldown"] = maxf(0.0, float(enemy.get("rock_cooldown", 0.0)) - delta)
        var age := float(enemy.get("attack_age", -1.0))
        if age >= 0.0:
            var next_age := age + delta
            if kind == "ironhide" and age < 0.48 and next_age >= 0.48:
                _summon_ironhide_rock(enemy)
            elif kind != "ironhide" and age < 0.35 and next_age >= 0.35:
                var aim: Vector2 = enemy["attack_aim"]
                if distance <= 52.0 and offset.normalized().dot(aim) >= 0.5:
                    for strike in range(int(stats.get("attacks", 1))):
                        if not _enemy_melee_hit(enemy, stats):
                            continue
                        var damage := float(DndCombat.roll_dice(rng, int(stats["damage_dice"]), int(stats["damage_sides"]), int(stats["damage_bonus"]))) if stats.has("damage_dice") else float(stats["damage"])
                        _take_player_hit(damage)
                        if game_over:
                            return
            enemy["attack_age"] = -1.0 if next_age >= 1.0 else next_age
            continue
        if kind == "ironhide":
            if distance <= IRONHIDE_ROCK_RANGE and float(enemy["rock_cooldown"]) <= 0.0:
                enemy["attack_age"] = 0.0
                enemy["attack_aim"] = offset.normalized() if distance > 0.01 else Vector2.DOWN
                enemy["attack_direction"] = _enemy_direction(offset)
                enemy["rock_cooldown"] = IRONHIDE_ATTACK_COOLDOWN
            elif distance > 190.0 and float(enemy.get("thorn_until", 0.0)) <= elapsed:
                enemy["pos"] += offset.normalized() * minf(distance - 190.0, float(stats["speed"]) * (ICE_SLOW_MULTIPLIER if bool(enemy.get("ice_slow", false)) else 1.0) * delta)
                enemy["walk_clock"] = float(enemy["walk_clock"]) + delta
            continue
        if distance > 40.0 and float(enemy.get("thorn_until", 0.0)) <= elapsed:
            enemy["pos"] += offset.normalized() * minf(distance - 40.0, float(stats["speed"]) * (ICE_SLOW_MULTIPLIER if bool(enemy.get("ice_slow", false)) else 1.0) * delta)
            enemy["walk_clock"] = float(enemy["walk_clock"]) + delta
        else:
            enemy["attack_age"] = 0.0
            enemy["attack_aim"] = offset.normalized() if distance > 0.01 else Vector2.DOWN
            enemy["attack_direction"] = _enemy_direction(offset)

func _summon_ironhide_rock(enemy: Dictionary) -> void:
    # Summon on the planted-foot frame of Step_in_High_Kick, then fire along
    # the snapshot aim. Players can sidestep; projectiles do not home.
    var direction: Vector2 = enemy.get("attack_aim", Vector2.DOWN)
    if direction.length_squared() < 0.001:
        direction = Vector2.DOWN
    direction = direction.normalized()
    var origin: Vector2 = enemy["pos"] + direction * 32.0
    var stats: Dictionary = ENEMY_TYPES["ironhide"]
    enemy_rocks.append({"pos": origin, "direction": direction, "life": 2.0,
        "damage": float(DndCombat.roll_dice(rng, int(stats["damage_dice"]), int(stats["damage_sides"]), int(stats["damage_bonus"]))),
        "attack_bonus": int(stats["attack_bonus"])})
    impacts.append({"pos": origin, "age": 0.0, "duration": 0.32, "rock": true})


func _update_enemy_rocks(delta: float) -> void:
    for i in range(enemy_rocks.size() - 1, -1, -1):
        var rock: Dictionary = enemy_rocks[i]
        var previous: Vector2 = rock["pos"]
        var direction: Vector2 = rock["direction"]
        var next_pos := previous + direction * IRONHIDE_ROCK_SPEED * delta
        rock["pos"] = next_pos
        rock["life"] = float(rock["life"]) - delta
        var segment := next_pos - previous
        var t := clampf((player_pos - previous).dot(segment) / maxf(segment.length_squared(), 0.001), 0.0, 1.0)
        if player_pos.distance_to(previous + segment * t) <= 38.0:
            enemy_rocks.remove_at(i)
            impacts.append({"pos": player_pos, "age": 0.0, "duration": 0.35, "rock": true})
            if DndCombat.attack_hits(rng, int(rock.get("attack_bonus", 4)), _player_armor_class()):
                _take_player_hit(float(rock["damage"]))
            if game_over:
                return
        elif float(rock["life"]) <= 0.0:
            enemy_rocks.remove_at(i)


func _separate_enemies() -> void:
    for pass_index in range(3):
        var buckets: Dictionary = {}
        for i in range(enemies.size()):
            var p: Vector2 = enemies[i]["pos"]
            var cell := Vector2i(floori(p.x / 48.0), floori(p.y / 48.0))
            if not buckets.has(cell):
                buckets[cell] = []
            buckets[cell].append(i)
        for i in range(enemies.size()):
            var a: Dictionary = enemies[i]
            var p: Vector2 = a["pos"]
            var cell := Vector2i(floori(p.x / 48.0), floori(p.y / 48.0))
            for x in range(-1, 2):
                for y in range(-1, 2):
                    for j in buckets.get(cell + Vector2i(x,y), []):
                        if j <= i:
                            continue
                        var b: Dictionary = enemies[j]
                        var offset: Vector2 = b["pos"] - a["pos"]
                        var spacing := float(ENEMY_TYPES[a["kind"]]["radius"]) + float(ENEMY_TYPES[b["kind"]]["radius"])
                        if offset.length_squared() >= spacing * spacing:
                            continue
                        var distance := offset.length()
                        var axis := offset / distance if distance > 0.001 else Vector2.RIGHT.rotated(float(i + j))
                        var push := axis * (spacing - distance) * 0.5
                        a["pos"] = (a["pos"] - push).clamp(Vector2.ONE * -WORLD_RADIUS, Vector2.ONE * WORLD_RADIUS)
                        b["pos"] = (b["pos"] + push).clamp(Vector2.ONE * -WORLD_RADIUS, Vector2.ONE * WORLD_RADIUS)

func _update_feedback(delta: float) -> void:
    for collection in [damage_popups, impacts]:
        for i in range(collection.size() - 1, -1, -1):
            collection[i]["age"] = float(collection[i]["age"]) + delta
            if float(collection[i]["age"]) >= float(collection[i]["duration"]):
                collection.remove_at(i)

func _auto_attack() -> void:
    if attack_timer > 0.0 or selected_character == "ice_witch":
        return
    if selected_character == "wildheart":
        _auto_throw_wildheart()
        return
    if selected_character == "archer":
        _auto_shoot()
        return
    var nearest := -1
    var best := ATTACK_RANGE
    for i in range(enemies.size()):
        var distance: float = player_pos.distance_to(enemies[i]["pos"])
        if distance < best:
            nearest = i
            best = distance
    if nearest < 0:
        return
    attack_timer = ATTACK_COOLDOWN
    cast_timer = 0.28
    attack_flash = 0.20
    var direction: Vector2 = (enemies[nearest]["pos"] - player_pos).normalized()
    aim_direction = direction
    casting_target = enemies[nearest]
    _spawn_bolt(_casting_origin(direction), enemies[nearest], false)
    if extra_fireball:
        var second := -1
        var second_best := ATTACK_RANGE
        for i in range(enemies.size()):
            if i == nearest: continue
            var distance: float = player_pos.distance_to(enemies[i]["pos"])
            if distance < second_best:
                second = i
                second_best = distance
        _spawn_bolt(_casting_origin(direction), enemies[second] if second >= 0 else enemies[nearest], false)

# Sprite feet sit at player_pos; upper torso is about 45 px above the feet.
# Launch bolts from the raised casting hand rather than the collision origin.
func _casting_origin(direction: Vector2) -> Vector2:
    return player_pos + Vector2(0.0, -45.0) + direction * 24.0

func _auto_throw_wildheart() -> void:
    var nearest := -1
    var best := WILDHEART_ATTACK_RANGE
    for i in range(enemies.size()):
        var distance: float = player_pos.distance_to(enemies[i]["pos"])
        if distance < best:
            best = distance
            nearest = i
    if nearest < 0:
        return
    wildheart_attack_duration = WILDHEART_THROW_COOLDOWN
    attack_timer = wildheart_attack_duration
    cast_timer = wildheart_attack_duration
    wildheart_release_timer = wildheart_attack_duration * 0.42
    wildheart_throw_target = enemies[nearest]
    var direction: Vector2 = (enemies[nearest]["pos"] - player_pos).normalized()
    aim_direction = direction
    facing = direction
    casting_target = enemies[nearest]

func _launch_wildheart_rock() -> void:
    var direction := aim_direction
    if not wildheart_throw_target.is_empty() and enemies.has(wildheart_throw_target):
        var offset: Vector2 = wildheart_throw_target["pos"] - player_pos
        if offset.length_squared() > 1.0:
            direction = offset.normalized()
    if direction.length_squared() < 0.01:
        direction = Vector2.RIGHT
    wildheart_rocks.append({
        "pos": player_pos + Vector2(0, -35) + direction * 21,
        "direction": direction,
        "remaining": WILDHEART_ROCK_TRAVEL,
        "life": 1.10
    })
    if wildheart_rocks.size() > 16:
        wildheart_rocks.pop_front()
    wildheart_throw_target = {}

func _wildheart_splash_radius() -> float:
    return (WILDHEART_SPLASH_RADIUS + 10.0 * float(wildheart_splash_level)) * (1.0 + _passive_bonus("area"))

func _wildheart_rock_impact(position: Vector2, primary: Dictionary = {}) -> void:
    var radius := _wildheart_splash_radius()
    wildheart_blasts.append({"pos": position, "radius": radius, "age": 0.0, "duration": 0.42})
    if wildheart_blasts.size() > 20:
        wildheart_blasts.pop_front()
    if not primary.is_empty() and enemies.has(primary):
        _damage_enemy(primary, player_damage, "blunt")
    for enemy in enemies.duplicate():
        if enemy == primary or not enemies.has(enemy):
            continue
        if Vector2(enemy["pos"]).distance_to(position) <= radius:
            _damage_enemy(enemy, player_damage * WILDHEART_SPLASH_DAMAGE / WILDHEART_DIRECT_DAMAGE, "blunt")

func _update_wildheart_rocks(delta: float) -> void:
    for i in range(wildheart_blasts.size() - 1, -1, -1):
        var blast: Dictionary = wildheart_blasts[i]
        blast["age"] = float(blast["age"]) + delta
        if float(blast["age"]) >= float(blast["duration"]):
            wildheart_blasts.remove_at(i)
    for i in range(wildheart_rocks.size() - 1, -1, -1):
        var rock: Dictionary = wildheart_rocks[i]
        var previous: Vector2 = rock["pos"]
        var direction: Vector2 = rock["direction"]
        var advance := minf(float(rock["remaining"]), WILDHEART_ROCK_SPEED * delta)
        var segment := direction * advance
        rock["pos"] = previous + segment
        rock["remaining"] = float(rock["remaining"]) - advance
        rock["life"] = float(rock["life"]) - delta
        var hit: Dictionary = {}
        var best_t := 2.0
        for enemy in enemies:
            var center: Vector2 = enemy["pos"]
            var t := clampf((center - previous).dot(segment) / maxf(segment.length_squared(), 0.001), 0.0, 1.0)
            var radius: float = float(ENEMY_TYPES[enemy["kind"]]["radius"]) + 13.0
            if t < best_t and center.distance_to(previous + segment * t) <= radius:
                best_t = t
                hit = enemy
        if not hit.is_empty():
            _wildheart_rock_impact(previous + segment * best_t, hit)
            wildheart_rocks.remove_at(i)
        elif float(rock["remaining"]) <= 0.01 or float(rock["life"]) <= 0.0:
            _wildheart_rock_impact(rock["pos"])
            wildheart_rocks.remove_at(i)


func _auto_shoot() -> void:
    var nearest := -1
    var best := ARCHER_RANGE
    for i in range(enemies.size()):
        var distance: float = player_pos.distance_to(enemies[i]["pos"])
        if distance < best:
            nearest = i
            best = distance
    if nearest < 0:
        return
    attack_timer = ATTACK_COOLDOWN * (1.0 - attack_speed_bonus)
    cast_timer = 0.28 * (1.0 - attack_speed_bonus)
    arrow_release_timer = 0.14 * (1.0 - attack_speed_bonus)
    pending_arrows.clear()
    var direction: Vector2 = (enemies[nearest]["pos"] - player_pos).normalized()
    aim_direction = direction
    casting_target = enemies[nearest]
    pending_arrows.append(enemies[nearest])
    if extra_arrow:
        var second := -1
        var second_best := ARCHER_RANGE
        for i in range(enemies.size()):
            if i == nearest:
                continue
            var distance: float = player_pos.distance_to(enemies[i]["pos"])
            if distance < second_best:
                second = i
                second_best = distance
        pending_arrows.append(enemies[second] if second >= 0 else enemies[nearest])

func _release_pending_arrows() -> void:
    for target in pending_arrows:
        if not enemies.has(target):
            continue
        var direction: Vector2 = (target["pos"] - player_pos).normalized()
        var special := _archer_prepare_shot(target) if selected_character == "archer" else {}
        _spawn_arrow(_casting_origin(direction), target["pos"], special)
        if selected_character == "archer":
            _archer_swift_extras(target)
    pending_arrows.clear()

func _spawn_arrow(origin: Vector2, destination: Vector2, modifiers: Dictionary = {}) -> void:
    arrows.append({
        "pos": origin,
        "direction": (destination - origin).normalized(),
        "remaining": ARROW_DISTANCE,
        "pierces_left": piercing_level,
        "ricochets_left": ricochet_level,
        "hit_enemies": [],
        "damage_scale": 1.0,
        "special": modifiers
    })

# Select the first physical collision, not the first element in the enemy array.
func _first_arrow_hit(origin: Vector2, direction: Vector2, distance: float, ignored: Array) -> Dictionary:
    var chosen: Dictionary = {}
    var closest := distance + 1.0
    for enemy in enemies:
        if ignored.has(enemy):
            continue
        var displacement: Vector2 = enemy["pos"] - origin
        var along := displacement.dot(direction)
        var radius: float = float(ENEMY_TYPES[enemy["kind"]]["radius"]) + 5.0 * (1.0 + _passive_bonus("area"))
        var perpendicular_sq := displacement.length_squared() - along * along
        if perpendicular_sq > radius * radius:
            continue
        var entry := maxf(0.0, along - sqrt(maxf(0.0, radius * radius - perpendicular_sq)))
        if along + radius < 0.0 or entry > distance:
            continue
        if entry < closest:
            closest = entry
            chosen = enemy
    if chosen.is_empty():
        return {}
    return {"enemy": chosen, "distance": closest}

func _ricochet_target(origin: Vector2, ignored: Array) -> Dictionary:
    var closest := RICOCHET_RANGE
    var chosen: Dictionary = {}
    for enemy in enemies:
        if ignored.has(enemy):
            continue
        var distance: float = origin.distance_to(enemy["pos"])
        if distance < closest:
            closest = distance
            chosen = enemy
    return chosen

func _update_arrows(delta: float) -> void:
    for i in range(arrows.size() - 1, -1, -1):
        var arrow: Dictionary = arrows[i]
        var distance := minf(ARROW_SPEED * delta, float(arrow["remaining"]))
        var alive := true
        var collision_count := 0
        while distance > 0.001 and alive and collision_count < 16:
            collision_count += 1
            var direction: Vector2 = arrow["direction"]
            var start: Vector2 = arrow["pos"]
            var hit := _first_arrow_hit(start, direction, distance, arrow["hit_enemies"])
            if hit.is_empty():
                arrow["pos"] = start + direction * distance
                arrow["remaining"] = float(arrow["remaining"]) - distance
                distance = 0.0
                break
            var traversed: float = hit["distance"]
            var target: Dictionary = hit["enemy"]
            arrow["pos"] = start + direction * traversed
            arrow["remaining"] = float(arrow["remaining"]) - traversed
            distance -= traversed
            arrow["hit_enemies"].append(target)
            impacts.append({"pos": arrow["pos"], "age": 0.0, "duration": 0.24, "arrow": true})
            var special: Dictionary = arrow.get("special", {})
            var attack_hit := DndCombat.attack_hits(rng, _attack_bonus("dex"),
                int(ENEMY_TYPES[target["kind"]].get("ac", 10)),
                bool(special.get("advantage", false)))
            if int(special.get("lightning", 0)) > 0:
                _archer_hit_effects(target, arrow["pos"], special, attack_hit)
            elif attack_hit:
                var basic_damage := float(DndCombat.roll_dice(rng,
                    DndCombat.dice_for_basic_attack(player_level), 8,
                    DndCombat.modifier(int(ability_scores.get("dex", 17)))))
                var bow_bonus := 1.0 + EquipmentStore.bonus(EquipmentStore.equipped("archer", "weapon"))
                _damage_enemy(target, basic_damage * bow_bonus * (1.0 + heavy_arrow_bonus) *
                    float(arrow["damage_scale"]) * float(special.get("scale", 1.0)), "piercing")
                _archer_hit_effects(target, arrow["pos"], special, true)
            if int(arrow["pierces_left"]) > 0:
                arrow["pierces_left"] = int(arrow["pierces_left"]) - 1
                var nudge := minf(0.25, distance)
                arrow["pos"] = arrow["pos"] + direction * nudge
                arrow["remaining"] = float(arrow["remaining"]) - nudge
                distance -= nudge
            elif int(arrow["ricochets_left"]) > 0:
                var next_target := _ricochet_target(arrow["pos"], arrow["hit_enemies"])
                if next_target.is_empty():
                    alive = false
                else:
                    arrow["ricochets_left"] = int(arrow["ricochets_left"]) - 1
                    arrow["direction"] = (next_target["pos"] - arrow["pos"]).normalized()
                    arrow["remaining"] = ARROW_DISTANCE
                    arrow["pierces_left"] = 0
                    arrow["damage_scale"] = 0.65
                    # Redirect on the next frame, so every bounce has a distinct flight.
                    distance = 0.0
            else:
                alive = false
        if not alive or float(arrow["remaining"]) <= 0.001:
            arrows.remove_at(i)

func _spawn_bolt(origin: Vector2, target: Dictionary, is_child: bool) -> void:
    var direction: Vector2 = (target["pos"] - origin).normalized()
    firebolts.append({"pos": origin, "target": target, "direction": direction, "life": 1.5, "child": is_child, "random": false})

func _spawn_split_bolt(origin: Vector2, source_enemy: Dictionary) -> void:
    var angle := rng.randf_range(0.0, TAU)
    var direction := Vector2.RIGHT.rotated(angle)
    firebolts.append({"pos": origin, "target": {}, "direction": direction, "life": 0.85, "child": true, "random": true, "excluded_enemy": source_enemy})

func _damage_enemy(target: Dictionary, damage: float, damage_type: String = "magic", procs: bool = true) -> void:
    if not enemies.has(target) or damage <= 0.0:
        return
    damage *= 1.0 + _passive_bonus("attack_power")
    # Ironhide resists arrows and blades, but not Wildheart's blunt rock.
    if damage_type in ["piercing", "slashing", "physical"]:
        damage *= 1.0 - float(ENEMY_TYPES[target["kind"]].get("physical_resistance", 0.0))
    elif damage_type in ["bludgeoning", "blunt"]:
        damage *= float(ENEMY_TYPES[target["kind"]].get("bludgeoning_vulnerability", 1.0))
    var critical := false
    if procs:
        damage_hit_counter += 1
        critical = (damage_hit_counter % 5 == 0 and _passive_rank("crit_chance") == 5) or rng.randf() < _passive_bonus("crit_chance")
        if critical:
            damage *= 1.5 + _passive_bonus("crit_damage")
        if _passive_rank("attack_power") == 5 and rng.randf() < 0.50:
            damage *= 2.0
    var hp_before := maxf(0.0, float(target["hp"]))
    var remaining := hp_before - damage
    if critical and _passive_rank("crit_damage") == 5 and str(target["kind"]) != "ironhide":
        if remaining <= float(ENEMY_TYPES[target["kind"]]["hp"]) * 0.10:
            remaining = 0.0
    target["hp"] = remaining
    target["hurt"] = 0.15
    damage_popups.append({"pos": target["pos"], "amount": damage, "age": 0.0, "duration": 0.75, "critical": critical})
    if procs and _passive_rank("life_steal") > 0:
        player_hp = minf(player_max_hp, player_hp + minf(damage, hp_before) * _passive_bonus("life_steal"))
    if remaining <= 0.0:
        if selected_character == "ice_witch" and damage_type in ["ice", "frostbite", "ice_spike"] and ice_cold_level >= 3 and not bool(target.get("shattered", false)):
            target["shattered"] = true
            _ice_shatter(target["pos"], target)
        var corpse := target.duplicate()
        corpse["dead"] = true
        corpse["age"] = 0.0
        var offset: Vector2 = player_pos - target["pos"]
        corpse["death_direction"] = _enemy_direction(offset)
        corpses.append(corpse)
        var cr: String = str(ENEMY_TYPES[target["kind"]].get("cr", "1/4"))
        if selected_character == "archer":
            _archer_on_kill(target)
        pickups.append({"pos": target["pos"], "cr": cr,
            "xp": int(CR_XP.get(cr, 50))})
        _roll_equipment_drop(target["pos"])
        enemies.erase(target)
        if procs and _passive_rank("life_steal") == 5:
            player_hp = minf(player_max_hp, player_hp + player_max_hp * 0.02)
        if procs and _passive_rank("area") == 5 and rng.randf() < 0.25:
            var origin: Vector2 = target["pos"]
            var radius := 90.0 * (1.0 + _passive_bonus("area"))
            explosions.append({"pos": origin, "radius": radius, "age": 0.0, "duration": 0.38})
            if explosions.size() > 40:
                explosions.pop_front()
            for other in enemies.duplicate():
                if enemies.has(other) and Vector2(other["pos"]).distance_to(origin) <= radius:
                    _damage_enemy(other, player_damage * 0.35, "shockwave", false)

func _roll_equipment_drop(position: Vector2) -> void:
    if rng.randf() < 0.05:
        var inventory: Node = get_node("/root/EquipmentStore")
        equipment_drops.append({"pos": position, "id": inventory.random_drop(rng)})

func _collect_equipment_drops() -> void:
    var inventory: Node = get_node("/root/EquipmentStore")
    for i in range(equipment_drops.size() - 1, -1, -1):
        var drop: Dictionary = equipment_drops[i]
        if player_pos.distance_to(drop["pos"]) >= 44.0:
            continue
        equipment_drops.remove_at(i)
        var item_id: String = drop["id"]
        var added: bool = inventory.acquire(item_id)
        if added:
            run_loot.append(item_id)
        else:
            duplicate_count += 1
        pickup_notices.append({
            "text": inventory.item_name(item_id) + ("  ADDED TO INVENTORY" if added else "  ALREADY OWNED"),
            "color": inventory.rarity_color(item_id), "remaining": 3.2
        })

func _update_pickup_notices(delta: float) -> void:
    for i in range(pickup_notices.size() - 1, -1, -1):
        pickup_notices[i]["remaining"] = float(pickup_notices[i]["remaining"]) - delta
        if float(pickup_notices[i]["remaining"]) <= 0.0:
            pickup_notices.remove_at(i)

func _impact_bolt(bolt: Dictionary, target: Dictionary) -> void:
    var point: Vector2 = bolt["pos"]
    impacts.append({"pos": point, "age": 0.0, "duration": 0.28})
    # Fire Bolt is a ranged spell attack (+5 for the starting Wizard).
    var attack_hit := DndCombat.attack_hits(rng, _attack_bonus("int"), int(ENEMY_TYPES[target["kind"]].get("ac", 10)))
    if not attack_hit:
        return
    var basic_damage := float(DndCombat.roll_dice(rng, DndCombat.dice_for_basic_attack(player_level), 10, DndCombat.modifier(int(ability_scores.get("int", 17)))))
    var staff_bonus := 1.0 + EquipmentStore.bonus(EquipmentStore.equipped("druid", "weapon"))
    _damage_enemy(target, basic_damage * staff_bonus * (0.65 if bolt["child"] else 1.0), "fire")
    _ignite_oil_at(point)
    if explosion_level > 0:
        var radius := (65.0 + 25.0 * float(explosion_level)) * (1.0 + _passive_bonus("area"))
        explosions.append({"pos": point, "radius": radius, "age": 0.0, "duration": 0.38})
        for enemy in enemies.duplicate():
            if bolt.has("excluded_enemy") and enemy == bolt["excluded_enemy"]:
                continue
            if point.distance_to(enemy["pos"]) <= radius:
                _damage_enemy(enemy, player_damage * 0.65)
    # Every primary bolt produces its splits, even if there are no other targets.
    # Split children fly straight in random directions and do not recursively split.
    if split_count > 0 and not bolt["child"]:
        for i in range(split_count):
            _spawn_split_bolt(point, target)

func _update_firebolts(delta: float) -> void:
    for i in range(firebolts.size() - 1, -1, -1):
        var bolt: Dictionary = firebolts[i]
        bolt["life"] = float(bolt["life"]) - delta
        if float(bolt["life"]) <= 0.0:
            firebolts.remove_at(i)
            continue
        var direction: Vector2 = bolt["direction"]
        if not bolt["random"]:
            var target: Dictionary = bolt["target"]
            if not enemies.has(target):
                firebolts.remove_at(i)
                continue
            direction = (target["pos"] - bolt["pos"]).normalized()
            bolt["direction"] = direction
        var previous: Vector2 = bolt["pos"]
        bolt["pos"] = previous + direction * FIREBOLT_SPEED * delta
        var hit_radius := 10.0 * (1.0 + bolt_size_bonus) * (1.0 + _passive_bonus("area"))
        var hit: Dictionary = {}
        for enemy in enemies:
            if bolt.has("excluded_enemy") and enemy == bolt["excluded_enemy"]:
                continue
            var enemy_radius: float = float(ENEMY_TYPES[enemy["kind"]]["radius"])
            var center: Vector2 = enemy["pos"]
            var segment: Vector2 = bolt["pos"] - previous
            var t := clampf((center - previous).dot(segment) / maxf(segment.length_squared(), 0.001), 0.0, 1.0)
            if center.distance_to(previous + segment * t) <= hit_radius + enemy_radius:
                hit = enemy
                break
        if not hit.is_empty():
            _impact_bolt(bolt, hit)
            firebolts.remove_at(i)

func _update_explosions(delta: float) -> void:
    for i in range(explosions.size() - 1, -1, -1):
        explosions[i]["age"] = float(explosions[i]["age"]) + delta
        if float(explosions[i]["age"]) >= float(explosions[i]["duration"]):
            explosions.remove_at(i)

func _gain_experience(amount: int) -> void:
    xp_fraction += float(amount) * (1.0 + _passive_bonus("experience"))
    var earned := floori(xp_fraction)
    xp_fraction -= float(earned)
    player_xp += earned
    while player_xp >= xp_needed:
        player_xp -= xp_needed
        player_level += 1
        xp_needed = DndCombat.xp_for_next_level(player_level)
        var hit_die := DndCombat.hit_die_for_character(selected_character)
        level_hit_points += DndCombat.roll_dice(rng, 1, hit_die, DndCombat.modifier(int(ability_scores.get("con", 10))))
        level_hit_points = maxi(0, level_hit_points)
        if player_level % 5 == 0:
            pending_asi_points += 4 if player_level % 20 == 0 else 2
        _refresh_soul_scaling()
        player_hp = player_max_hp
        if not _available_upgrade_ids().is_empty():
            pending_levels += 1
            if _passive_rank("experience") == 5 and rng.randf() < 0.25:
                pending_levels += 1
    if pending_asi_points > 0:
        _show_asi_menu()
    elif pending_levels > 0 and not leveling:
        _show_level_menu()

func _collect_pickups() -> void:
    for i in range(pickups.size() - 1, -1, -1):
        var gem: Dictionary = pickups[i]
        if player_pos.distance_to(Vector2(gem["pos"])) < 44.0:
            pickups.remove_at(i)
            _gain_experience(int(gem["xp"]))

func _update_hud() -> void:
    var wave := int(elapsed / 60.0) + 1
    if selected_character == "druid":
        status_label.text = "HP %d/%d   AC %d   LV %d   XP %d/%d   ARENA %d   %02d:%02d" % [
            int(player_hp), int(player_max_hp), _player_armor_class(), player_level, player_xp, xp_needed,
            arena_floor, int(elapsed) / 60, int(elapsed) % 60
        ]
    else:
        status_label.text = "HP %d/%d   LV %d   XP %d/%d   ARENA %d   %02d:%02d" % [
            int(player_hp), int(player_max_hp), player_level, player_xp, xp_needed,
            arena_floor, int(elapsed) / 60, int(elapsed) % 60
        ]
    if game_over:
        hint_label.text = "Choose Retry Arena or return to preparation."

func _show_result() -> void:
    if not victory and unlock_scene_phase == 0 and not ArenaProgress.ice_witch_unlocked:
        if ArenaProgress.unlock_ice_witch():
            _begin_ice_witch_unlock_scene()
            return
    if unlock_scene_phase != 0:
        return
    result_title.text = "ARENA FLOOR %d CLEARED!" % arena_floor if victory else "ARENA RUN ENDED"
    if earned_soul_fragments < 0:
        earned_soul_fragments = ArenaProgress.award_run(elapsed, victory, arena_floor)
    var inventory: Node = get_node("/root/EquipmentStore")
    var names: Array[String] = []
    for item_id in run_loot:
        names.append(inventory.item_name(item_id))
    loot_result.text = "Floor %d · Time: %02d:%02d · Character Level %d\nSOUL FRAGMENTS: +%s (total %d)\nNEW EQUIPMENT: %d · DUPLICATES: %d\n%s" % [
        arena_floor, int(elapsed) / 60, int(elapsed) % 60, player_level,
        str(earned_soul_fragments) if earned_soul_fragments >= 0 else "SAVE ERROR",
        ArenaProgress.fragments, run_loot.size(), duplicate_count,
        ", ".join(names) if not names.is_empty() else "No new equipment collected"]
    result_panel.show()

func _ice_trail_width() -> float:
    return (ICE_BASE_WIDTH + 15.0 * float(slice_of_ice_level)) * (1.0 + _passive_bonus("area"))

func _ice_trail_lifetime() -> float:
    return ICE_BASE_LIFETIME + 0.5 * float(permanent_ice_level)

func _stalagmice_cooldown() -> float:
    if stalagmice_level <= 0:
        return INF
    return ICE_SPIKE_BASE_COOLDOWN * (1.0 - 0.15 * float(stalagmice_level - 1))

func _ice_damage_per_second() -> float:
    var weapon: String = EquipmentStore.equipped("ice_witch", "weapon")
    return ICE_BASE_DPS * (1.0 + EquipmentStore.bonus(weapon)) * (1.0 + ArenaProgress.soul_bonus("magic", player_level))

func _lay_ice_between(previous: Vector2, current: Vector2) -> void:
    # Spaced circles cover the whole path without producing one node per pixel.
    var distance := previous.distance_to(current)
    var steps := maxi(1, ceili(distance / 18.0))
    for i in range(steps + 1):
        var point := previous.lerp(current, float(i) / float(steps))
        if not ice_trail.is_empty():
            var last: Vector2 = ice_trail.back()["pos"]
            if last.distance_squared_to(point) < 14.0 * 14.0:
                continue
        ice_trail.append({"pos": point, "age": 0.0, "duration": _ice_trail_lifetime(), "spike_used": false})
        if ice_trail.size() > ICE_MAX_TRAIL_NODES:
            ice_trail.pop_front()

func _update_ice_trails(delta: float) -> void:
    for i in range(ice_trail.size() - 1, -1, -1):
        var patch: Dictionary = ice_trail[i]
        patch["age"] = float(patch["age"]) + delta
        if float(patch["age"]) >= float(patch["duration"]):
            ice_trail.remove_at(i)
    for collection in [ice_spikes, ice_shatters]:
        for i in range(collection.size() - 1, -1, -1):
            collection[i]["age"] = float(collection[i]["age"]) + delta
            if float(collection[i]["age"]) >= float(collection[i]["duration"]):
                collection.remove_at(i)
    ice_spike_cooldown = maxf(0.0, ice_spike_cooldown - delta)
    var radius := _ice_trail_width() * 0.5
    ice_dot_accumulator += delta
    var dot_time := 0.0
    if ice_dot_accumulator >= 0.10:
        dot_time = floorf(ice_dot_accumulator / 0.10) * 0.10
        ice_dot_accumulator -= dot_time
    # Limit random damage procs to ten DOT ticks per second, not every render frame.
    # One slow/DOT application per enemy, regardless of overlapping ice circles.
    for enemy in enemies.duplicate():
        if not enemies.has(enemy):
            continue
        var on_ice := false
        var center: Vector2 = enemy["pos"]
        var enemy_radius := float(ENEMY_TYPES[enemy["kind"]]["radius"]) * 0.35
        var hit_radius_sq := pow(radius + enemy_radius, 2.0)
        for patch in ice_trail:
            if center.distance_squared_to(patch["pos"]) <= hit_radius_sq:
                on_ice = true
                break
        enemy["ice_chill_timer"] = maxf(0.0, float(enemy.get("ice_chill_timer", 0.0)) - delta)
        enemy["frostbite_timer"] = maxf(0.0, float(enemy.get("frostbite_timer", 0.0)) - delta)
        if on_ice:
            if ice_cold_level >= 1:
                enemy["ice_chill_timer"] = 2.0
            if ice_cold_level >= 2:
                enemy["frostbite_timer"] = 2.0
        enemy["ice_slow"] = on_ice or float(enemy["ice_chill_timer"]) > 0.0
        if on_ice and dot_time > 0.0:
            _damage_enemy(enemy, _ice_damage_per_second() * dot_time, "ice")
        if enemies.has(enemy) and float(enemy["frostbite_timer"]) > 0.0 and dot_time > 0.0:
            _damage_enemy(enemy, ICE_FROSTBITE_DPS * (1.0 + ArenaProgress.soul_bonus("magic", player_level)) * dot_time, "frostbite")
    if stalagmice_level <= 0 or ice_spike_cooldown > 0.0:
        return
    # Each ice patch can erupt at most once, at least 1 second after forming.
    var candidate: Dictionary = {}
    for patch in ice_trail:
        if float(patch["age"]) < 1.0 or bool(patch["spike_used"]):
            continue
        if candidate.is_empty():
            candidate = patch
        for enemy in enemies:
            if Vector2(enemy["pos"]).distance_squared_to(patch["pos"]) <= pow(radius + 15.0, 2.0):
                candidate = patch
                break
        if candidate == patch and not enemies.is_empty():
            var close := false
            for enemy in enemies:
                if Vector2(enemy["pos"]).distance_squared_to(patch["pos"]) <= pow(radius + 15.0, 2.0):
                    close = true
                    break
            if close:
                break
    if candidate.is_empty():
        return
    candidate["spike_used"] = true
    ice_spike_cooldown = _stalagmice_cooldown()
    var origin: Vector2 = candidate["pos"]
    ice_spikes.append({"pos": origin, "age": 0.0, "duration": 0.75})
    for enemy in enemies.duplicate():
        if enemies.has(enemy) and Vector2(enemy["pos"]).distance_to(origin) <= radius + 15.0:
            _damage_enemy(enemy, ICE_SPIKE_DAMAGE * (1.0 + ArenaProgress.soul_bonus("magic", player_level)), "ice_spike")

func _ice_shatter(point: Vector2, source_enemy: Dictionary) -> void:
    ice_shatters.append({"pos": point, "age": 0.0, "duration": 0.55})
    for enemy in enemies.duplicate():
        if enemy != source_enemy and enemies.has(enemy) and Vector2(enemy["pos"]).distance_to(point) <= ICE_SHATTER_RADIUS:
            _damage_enemy(enemy, ICE_SHATTER_DAMAGE * (1.0 + ArenaProgress.soul_bonus("magic", player_level)), "ice_burst")

func _draw_ice_effects(area: Rect2) -> void:
    var radius := _ice_trail_width() * 0.5
    for patch in ice_trail:
        var pos: Vector2 = patch["pos"]
        if not area.grow(radius).has_point(pos):
            continue
        var alpha := clampf(1.0 - float(patch["age"]) / float(patch["duration"]), 0.0, 1.0)
        draw_circle(pos, radius, Color(0.29, 0.73, 0.99, 0.14 * alpha))
        draw_arc(pos, radius * 0.88, 0.0, TAU, 18, Color(0.60, 0.93, 1.0, 0.28 * alpha), 1.2)
    for spike in ice_spikes:
        var pos: Vector2 = spike["pos"]
        if not area.has_point(pos):
            continue
        var t := clampf(float(spike["age"]) / float(spike["duration"]), 0.0, 1.0)
        var height := 39.0 * (1.0 - 0.8 * t)
        var color := Color(0.62, 0.89, 1.0, 1.0 - t)
        draw_colored_polygon(PackedVector2Array([pos + Vector2(-18, 9), pos + Vector2(-5, -height),
            pos + Vector2(2, 4), pos + Vector2(12, -height * 0.75), pos + Vector2(20, 10)]), color)
    for shatter in ice_shatters:
        var pos: Vector2 = shatter["pos"]
        if not area.grow(ICE_SHATTER_RADIUS).has_point(pos):
            continue
        var t := clampf(float(shatter["age"]) / float(shatter["duration"]), 0.0, 1.0)
        draw_circle(pos, ICE_SHATTER_RADIUS * t, Color(0.49, 0.82, 1.0, 0.16 * (1.0 - t)))
        draw_arc(pos, ICE_SHATTER_RADIUS * t, 0.0, TAU, 30, Color(0.7, 0.95, 1.0, 1.0 - t), 4.0)

func _create_ice_witch_unlock_popup() -> void:
    var overlay := CenterContainer.new()
    overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud.add_child(overlay)
    unlock_dialogue_panel = PanelContainer.new()
    unlock_dialogue_panel.custom_minimum_size = Vector2(590, 290)
    unlock_dialogue_panel.add_theme_stylebox_override("panel", _menu_style(Color("#211f30"), Color("#91d7ff"), 4))
    overlay.add_child(unlock_dialogue_panel)
    var layout := VBoxContainer.new()
    layout.add_theme_constant_override("separation", 20)
    unlock_dialogue_panel.add_child(layout)
    var heading := Label.new()
    heading.text = "ICE WITCH"
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size", 32)
    heading.add_theme_color_override("font_color", Color("#a0e4ff"))
    layout.add_child(heading)
    unlock_dialogue_label = Label.new()
    unlock_dialogue_label.text = "I see you're struggling. Let me show you how to reach your potential."
    unlock_dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    unlock_dialogue_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    unlock_dialogue_label.add_theme_font_size_override("font_size", 24)
    unlock_dialogue_label.add_theme_color_override("font_color", Color("#f6e5e9"))
    layout.add_child(unlock_dialogue_label)
    unlock_dialogue_button = Button.new()
    unlock_dialogue_button.text = "CONTINUE"
    unlock_dialogue_button.custom_minimum_size = Vector2(500, 75)
    unlock_dialogue_button.add_theme_font_size_override("font_size", 26)
    unlock_dialogue_button.pressed.connect(_advance_ice_witch_unlock_dialogue)
    layout.add_child(unlock_dialogue_button)
    unlock_dialogue_panel.hide()

func _begin_ice_witch_unlock_scene() -> void:
    # Bank the reward at death, even if the app closes mid-introduction.
    if earned_soul_fragments < 0:
        earned_soul_fragments = ArenaProgress.award_run(elapsed, false, arena_floor)
    unlock_scene_phase = 1
    unlock_guest_clock = 0.0
    unlock_guest_pos = player_pos + Vector2(430, 0)
    _load_ice_witch_frames(false)
    enemies.clear()
    corpses.clear()
    enemy_rocks.clear()
    wildheart_rocks.clear()
    wildheart_blasts.clear()
    arrows.clear()
    pending_arrows.clear()
    firebolts.clear()
    explosions.clear()
    wizard_projectiles.clear()
    wizard_effects.clear()
    wizard_immolations.clear()
    wizard_oil.clear()
    ice_trail.clear()
    ice_spikes.clear()
    leave_button.hide()
    unlock_dialogue_panel.hide()

func _update_ice_witch_unlock_scene(delta: float) -> void:
    if unlock_scene_phase != 1:
        return
    unlock_guest_clock += delta
    var destination := player_pos + Vector2(110, 0)
    unlock_guest_pos = unlock_guest_pos.move_toward(destination, 265.0 * delta)
    if unlock_guest_pos.distance_to(destination) <= 2.0:
        unlock_scene_phase = 2
        unlock_dialogue_label.text = "I see you're struggling. Let me show you how to reach your potential."
        unlock_dialogue_button.text = "CONTINUE"
        unlock_dialogue_panel.show()

func _advance_ice_witch_unlock_dialogue() -> void:
    if unlock_scene_phase == 2:
        unlock_scene_phase = 3
        unlock_dialogue_label.text = "You have unlocked the Ice Witch"
        unlock_dialogue_button.text = "VIEW RESULTS"
    elif unlock_scene_phase == 3:
        unlock_scene_phase = 0
        unlock_dialogue_panel.hide()
        leave_button.show()
        _show_result()

func _draw_ice_witch_visitor() -> void:
    var direction := _enemy_direction(Vector2.LEFT)
    var animation := "skate" if unlock_scene_phase == 1 else "idle"
    var frame := int(unlock_guest_clock * 10.0) % 8 if unlock_scene_phase == 1 else 0
    var key := "%s_%d_%d" % [animation, direction, frame]
    if ice_witch_frames.has(key):
        var texture: Texture2D = ice_witch_frames[key]
        var size := Vector2(113, 152)
        draw_texture_rect(texture, Rect2(unlock_guest_pos - Vector2(size.x * 0.5, size.y * 0.9), size), false)
    else:
        draw_circle(unlock_guest_pos, 24.0, Color("#a2e5ff"))


func _draw() -> void:
    var visible := get_viewport_rect().size / camera.zoom
    var area := Rect2(camera.get_screen_center_position() - visible * 0.5, visible).grow(100.0)

    if selected_character == "archer":
        _draw_archer_visuals(area)
    for gem in pickups:
        var pickup: Vector2 = gem["pos"]
        if area.has_point(pickup):
            var gem_color := _gem_color(str(gem["cr"]))
            var bob := Vector2(0, sin(elapsed * 4.0 + pickup.x) * 3.0)
            draw_circle(pickup, 12.0, Color(gem_color.r, gem_color.g, gem_color.b, 0.18))
            draw_colored_polygon(PackedVector2Array([pickup + bob + Vector2(0,-10), pickup + bob + Vector2(6,0), pickup + bob + Vector2(0,8), pickup + bob + Vector2(-6,0)]), gem_color)
    var inventory: Node = get_node("/root/EquipmentStore")
    for drop in equipment_drops:
        var p: Vector2 = drop["pos"]
        if not area.has_point(p):
            continue
        var item_id: String = drop["id"]
        var color: Color = inventory.rarity_color(item_id)
        var bob := Vector2(0.0, sin(elapsed * 4.0 + p.x) * 3.0)
        draw_circle(p, 18.0, Color(color.r, color.g, color.b, 0.19))
        if item_id.begins_with("armor_"):
            draw_colored_polygon(PackedVector2Array([p + bob + Vector2(-11,-10), p + bob + Vector2(11,-10), p + bob + Vector2(8,8), p + bob + Vector2(0,14), p + bob + Vector2(-8,8)]), color)
            draw_line(p + bob + Vector2(-5,-5), p + bob + Vector2(5,-5), Color("#29252c"), 3.0)
        else:
            draw_line(p + bob + Vector2(-11,10), p + bob + Vector2(11,-10), color, 5.0)
            draw_line(p + bob + Vector2(-10,-10), p + bob + Vector2(10,10), Color("#e3d6b7"), 2.0)
    var notice_index := 0
    for notice in pickup_notices:
        draw_string(ThemeDB.fallback_font, camera.get_screen_center_position() - visible * 0.5 + Vector2(35, 150 + notice_index * 30),
            str(notice["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, notice["color"])
        notice_index += 1
    if selected_character == "ice_witch" or unlock_scene_phase != 0:
        _draw_ice_effects(area)
    if selected_character == "druid":
        _draw_wizard_effects(area)
    var actors: Array[Dictionary] = []
    actors.append({"pos": player_pos, "player": true})
    if unlock_scene_phase != 0:
        actors.append({"pos": unlock_guest_pos, "ice_visitor": true})
    for tree in trees:
        if area.grow(150.0).has_point(tree):
            actors.append({"pos": tree, "tree": true})
    for corpse in corpses:
        if area.has_point(corpse["pos"]):
            actors.append(corpse)
    for enemy in enemies:
        if area.has_point(enemy["pos"]):
            actors.append(enemy)
    actors.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["pos"].y < b["pos"].y)
    for actor in actors:
        if actor.get("tree", false):
            _draw_forest_tree(actor["pos"])
        elif actor.get("player", false):
            _draw_player_actor()
        elif actor.get("ice_visitor", false):
            _draw_ice_witch_visitor()
        elif actor.get("dead", false):
            _draw_enemy_sprite(actor)
        else:
            _draw_living_enemy(actor)
    if selected_character == "wildheart" and cast_timer > 0.0 and wildheart_release_timer >= 0.0:
        # Rock rises from the ground to the throwing hand during the supplied pickup clip.
        var pickup_progress := 1.0 - cast_timer / maxf(0.01, wildheart_attack_duration)
        var stone_pos := player_pos + Vector2(0, 8).lerp(Vector2(0, -51) + aim_direction * 23.0,
            clampf(pickup_progress / 0.50, 0.0, 1.0))
        _draw_rock(stone_pos)
    for enemy in enemies:
        if not area.has_point(enemy["pos"]):
            continue
        var ratio := clampf(float(enemy["hp"]) / float(ENEMY_TYPES[enemy["kind"]]["hp"]), 0.0, 1.0)
        if ratio < 1.0:
            var bar: Vector2 = enemy["pos"] - Vector2(19, 83)
            draw_rect(Rect2(bar, Vector2(38, 5)), Color("#302422"))
            draw_rect(Rect2(bar, Vector2(38 * ratio, 5)), Color("#e26b50"))
    for effect in impacts:
        if not area.has_point(effect["pos"]):
            continue
        var t := float(effect["age"]) / float(effect["duration"])
        var p: Vector2 = effect["pos"]
        for k in range(8):
            var d := Vector2.RIGHT.rotated(k * TAU / 8.0)
            var flash_color := Color(0.79, 0.86, 0.70, 1-t) if effect.get("arrow", false) else Color(1, 0.65, 0.2, 1-t)
            draw_line(p + d * 8, p + d * (12 + 30 * t), flash_color, 3)
    for popup in damage_popups:
        if not area.has_point(popup["pos"]):
            continue
        var t := float(popup["age"]) / float(popup["duration"])
        var p: Vector2 = popup["pos"] - Vector2(12, 60 + 38 * t)
        draw_string(ThemeDB.fallback_font, p, str(roundi(float(popup["amount"]))) + ("!" if bool(popup.get("critical", false)) else ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 0.55 if bool(popup.get("critical", false)) else 0.9, 0.25 if bool(popup.get("critical", false)) else 0.65, 1-t))
    if cast_timer > 0.0 and selected_character == "druid":
        var hand := _casting_origin(aim_direction)
        draw_circle(hand, 12.0 + 4.0 * sin(elapsed * 30.0), Color("#ffb32b", 0.60))
        draw_circle(hand, 6.0, Color("#fff2a1"))
    for blast in explosions:
        var progress: float = float(blast["age"]) / float(blast["duration"])
        var radius: float = float(blast["radius"]) * (0.2 + 0.8 * progress)
        var alpha := 1.0 - progress
        draw_circle(blast["pos"], radius, Color(1.0, 0.27, 0.05, alpha * 0.28))
        draw_arc(blast["pos"], radius, 0.0, TAU, 40, Color(1.0, 0.76, 0.2, alpha), 10.0)
        draw_circle(blast["pos"], radius * 0.45, Color(1.0, 0.85, 0.28, alpha * 0.32))
    for bolt in firebolts:
        var bolt_radius := 10.0 * (1.0 + bolt_size_bonus) * (1.0 + _passive_bonus("area"))
        var p: Vector2 = bolt["pos"]
        var d: Vector2 = bolt["direction"]
        if firebolt_texture != null:
            var size := Vector2.ONE * bolt_radius * 6.0
            draw_set_transform(p, d.angle() + PI / 2.0)
            draw_texture_rect(firebolt_texture, Rect2(-size * 0.5, size), false)
            draw_set_transform(Vector2.ZERO)
            continue
        draw_line(p - d * 34.0, p, Color("#ff5722", 0.45), bolt_radius * 1.6)
        draw_line(p - d * 19.0, p, Color("#ffb331", 0.85), bolt_radius * 0.9)
        draw_circle(p, bolt_radius, Color("#ff7a19"))
        draw_circle(p, bolt_radius * 0.5, Color("#fff3a4"))
    for rock in enemy_rocks:
        var rock_pos: Vector2 = rock["pos"]
        if not area.has_point(rock_pos):
            continue
        var direction: Vector2 = rock["direction"]
        draw_line(rock_pos - direction * 32.0, rock_pos, Color("#888477", 0.42), 7.0)
        _draw_rock(rock_pos)
        draw_arc(rock_pos, 22.0, 0, TAU, 12, Color("#cabda0", 0.7), 2.5)
    for blast in wildheart_blasts:
        var life: float = float(blast["age"]) / float(blast["duration"])
        var position: Vector2 = blast["pos"]
        var radius: float = float(blast["radius"]) * (0.2 + 0.8 * life)
        draw_circle(position, radius, Color(0.57, 0.49, 0.38, 0.22 * (1.0 - life)))
        draw_arc(position, radius, 0.0, TAU, 24, Color(0.84, 0.74, 0.62, 0.85 * (1.0 - life)), 5.0)
    for rock in wildheart_rocks:
        var pos: Vector2 = rock["pos"]
        if not area.has_point(pos):
            continue
        var direction: Vector2 = rock["direction"]
        draw_line(pos - direction * 23.0, pos, Color(0.50, 0.38, 0.27, 0.50), 9.0)
        _draw_rock(pos)
    for arrow in arrows:
        if not area.has_point(arrow["pos"]):
            continue
        var p: Vector2 = arrow["pos"]
        var direction: Vector2 = arrow["direction"]
        var side := Vector2(-direction.y, direction.x)
        draw_line(p - direction * 24.0, p + direction * 10.0, Color("#b68e59"), 3.6, true)
        draw_colored_polygon(PackedVector2Array([p + direction * 15.0, p + direction * 5.0 + side * 5.0, p + direction * 5.0 - side * 5.0]), Color("#bcc5bb"))
        draw_line(p - direction * 24.0, p - direction * 15.0 + side * 6.0, Color("#e7d5af"), 3.0)
        draw_line(p - direction * 24.0, p - direction * 15.0 - side * 6.0, Color("#e7d5af"), 3.0)
    if touch_index >= 0:
        var base := touch_origin + camera.get_screen_center_position() - get_viewport_rect().size / 2.0
        draw_circle(base, TOUCH_RADIUS, Color(1, 1, 1, 0.15))
        draw_circle(base + touch_vector * TOUCH_RADIUS, 35.0, Color(1, 1, 1, 0.4))

func _draw_player_actor() -> void:
    if not _draw_character():
        draw_circle(player_pos + Vector2(4, 12), 24.0, Color(0, 0, 0, 0.28))
        var cloak := PackedVector2Array([player_pos + Vector2(-18, -14), player_pos + Vector2(18, -14), player_pos + Vector2(25, 24), player_pos + Vector2(-25, 24)])
        draw_colored_polygon(cloak, Color("#344e36"))
        var tunic := PackedVector2Array([player_pos + Vector2(-15, -13), player_pos + Vector2(15, -13), player_pos + Vector2(9, 4), player_pos + Vector2(20, 18), player_pos + Vector2(-20, 18), player_pos + Vector2(-9, 4)])
        draw_colored_polygon(tunic, Color("#65814c"))
        draw_circle(player_pos + Vector2(-11, -17), 12.0, Color("#865239"))
        draw_circle(player_pos + Vector2(11, -17), 12.0, Color("#865239"))
        draw_circle(player_pos + Vector2(0, -17), 14.0, Color("#b87d51"))
        draw_circle(player_pos + Vector2(0, -14), 10.0, Color("#edc4a5"))

func _draw_living_enemy(enemy: Dictionary) -> void:
    var pos: Vector2 = enemy["pos"]
    var kind: String = enemy["kind"]
    var color := Color("#bbd4c4")
    if kind == "goblin":
        color = Color("#a8ba52")
    elif kind == "wolf":
        color = Color("#9c8571")
    elif kind == "ironhide":
        color = Color("#a3a5a0")
    draw_circle(pos + Vector2(4, 7), 19.0, Color(0.0, 0.0, 0.0, 0.24))
    if not _draw_enemy_sprite(enemy):
        draw_circle(pos, float(ENEMY_TYPES[kind]["radius"]), color)
        draw_circle(pos + Vector2(0, -5), 4.0, Color("#252922"))

func _draw_rock(p: Vector2) -> void:
    var scale_factor := 0.7 + fposmod(absf(sin(p.x * 0.31 + p.y)), 1.0)
    draw_set_transform(p, 0.0, Vector2.ONE * scale_factor)
    draw_circle(Vector2(5, 5), 16, Color(0.08, 0.14, 0.08, 0.25))
    draw_colored_polygon(PackedVector2Array([Vector2(-17,4),Vector2(-12,-10),Vector2(2,-15),Vector2(15,-7),Vector2(18,5),Vector2(5,11)]), Color("#777d70"))
    draw_colored_polygon(PackedVector2Array([Vector2(-12,-10),Vector2(2,-15),Vector2(15,-7),Vector2(0,0),Vector2(-17,4)]), Color("#a2a394"))
    draw_set_transform(Vector2.ZERO)

func _draw_forest_tree(p: Vector2) -> void:
    var f := absf(sin(p.x * 0.17 + p.y * 0.29))
    var size_factor := 0.75 + f * 0.85
    draw_set_transform(p, 0.0, Vector2.ONE * size_factor)
    draw_circle(Vector2(12, 8), 35, Color(0.05, 0.12, 0.06, 0.28))
    if f < 0.18:
        for i in range(5):
            var q := Vector2(i * 12 - 24, -absf(sin(i * 2.1)) * 12)
            draw_circle(q, 15, Color("#294c2c"))
            draw_circle(q - Vector2(3, 5), 11, Color("#52723b"))
    else:
        draw_colored_polygon(PackedVector2Array([Vector2(-10,3),Vector2(-5,-70),Vector2(6,-70),Vector2(11,3)]), Color("#63472e"))
        draw_line(Vector2(-3,-3), Vector2(-2,-60), Color("#98704a"), 3)
        if f > 0.65:
            for i in range(3):
                var y := -25.0 - i * 22.0
                var w := 40.0 - i * 8.0
                draw_colored_polygon(PackedVector2Array([Vector2(-w,y),Vector2(0,y-58),Vector2(w,y),Vector2(0,y+9)]), Color("#234e35").lightened(i * 0.07))
                draw_colored_polygon(PackedVector2Array([Vector2(-w,y),Vector2(0,y-58),Vector2(0,y+9)]), Color("#426b40").lightened(i * 0.05))
        else:
            for i in range(7):
                var q := Vector2(cos(i * 2.4) * 26, -65 + sin(i * 2.4) * 21)
                draw_circle(q, 25, Color("#234c2e"))
                draw_circle(q - Vector2(5, 7), 20, Color("#3d6938").lightened(i * 0.025))
    draw_set_transform(Vector2.ZERO)

func _create_ground_cache() -> void:
    # CanvasItem draw commands are retained until queue_redraw is called.
    # Separate static chunks from the dynamic combat canvas.
    for cx in range(-5, 5):
        for cy in range(-5, 5):
            var chunk := Node2D.new()
            chunk.z_index = -2
            add_child(chunk)
            chunk.position = Vector2(cx, cy) * 512.0
            var area := Rect2(Vector2.ZERO, Vector2(512, 512))
            chunk.draw.connect(_draw_ground_chunk.bind(chunk, area))
    var rocks := Node2D.new()
    rocks.z_index = -1
    add_child(rocks)
    rocks.draw.connect(_draw_static_rocks.bind(rocks))

func _draw_ground_chunk(chunk: Node2D, area: Rect2) -> void:
    chunk.draw_rect(area, Color("#426a3d"))
    for x in range(floori(area.position.x / 64.0), ceili(area.end.x / 64.0)):
        for y in range(floori(area.position.y / 64.0), ceili(area.end.y / 64.0)):
            var h := absf(sin((x + chunk.position.x / 64.0) * 127.1 + (y + chunk.position.y / 64.0) * 311.7) * 43758.5453)
            var f := fposmod(h, 1.0)
            var p := Vector2(x * 64.0 + f * 57.0, y * 64.0 + fposmod(h * 17.3, 1.0) * 57.0)
            chunk.draw_circle(p, 14.0 + f * 26.0, Color(0.19, 0.32, 0.16, 0.12))
            for k in range(3):
                var q := p + Vector2(k * 4 - 4, 0)
                chunk.draw_line(q, q + Vector2(k * 3 - 3, -5 - f * 8), Color("#72904b"), 1.5)
            if f > 0.88:
                chunk.draw_circle(p + Vector2(12, 8), 2.0, Color("#d0b477"))

func _draw_static_rocks(node: Node2D) -> void:
    for p in stones:
        var scale_factor := 0.7 + fposmod(absf(sin(p.x * 0.31 + p.y)), 1.0)
        node.draw_set_transform(p, 0.0, Vector2.ONE * scale_factor)
        node.draw_circle(Vector2(5, 5), 16, Color(0.08, 0.14, 0.08, 0.25))
        node.draw_colored_polygon(PackedVector2Array([Vector2(-17,4),Vector2(-12,-10),Vector2(2,-15),Vector2(15,-7),Vector2(18,5),Vector2(5,11)]), Color("#777d70"))
        node.draw_colored_polygon(PackedVector2Array([Vector2(-12,-10),Vector2(2,-15),Vector2(15,-7),Vector2(0,0),Vector2(-17,4)]), Color("#a2a394"))
    node.draw_set_transform(Vector2.ZERO)

# Wizard spell runtime. World units use a visual conversion of 5 pixels per foot.
func _wizard_rank(id: String) -> int:
    return int(active_ranks.get(id, 0))

func _wizard_target(exclude: Array = [], source: Vector2 = player_pos) -> Dictionary:
    var best := 750.0
    var candidate: Dictionary = {}
    for foe in enemies:
        if exclude.has(foe):
            continue
        var distance: float = source.distance_to(foe["pos"])
        if distance < best:
            best = distance
            candidate = foe
    return candidate

func _wizard_roll(count: int, sides: int) -> int:
    return WizardSpells.dice(count, sides, rng)

func _wizard_blast(point: Vector2, feet: float, damage: float, kind: String = "fire", excluded: Array = []) -> void:
    var radius: float = WizardSpells.radius(feet) * (1.0 + _passive_bonus("area"))
    wizard_effects.append({"kind": kind, "pos": point, "radius": radius, "age": 0.0, "duration": 0.45})
    for foe in enemies.duplicate():
        if enemies.has(foe) and not excluded.has(foe) and Vector2(foe["pos"]).distance_to(point) <= radius:
            _damage_enemy(foe, damage, "bludgeoning" if kind == "meteor_rock" else "fire")
    if kind != "oil":
        _ignite_oil_at(point, radius)

func _ignite_oil_at(point: Vector2, radius: float = 22.0) -> void:
    var to_ignite: Array[Dictionary] = []
    for pool in wizard_oil:
        if Vector2(pool["pos"]).distance_to(point) <= radius + WizardSpells.radius(5.0):
            to_ignite.append(pool)
    for pool in to_ignite:
        if wizard_oil.has(pool):
            wizard_oil.erase(pool)
            _wizard_blast(pool["pos"], 20.0, _wizard_roll(8, 6), "oil")

func _wizard_cast(id: String) -> void:
    var rank := _wizard_rank(id)
    if rank < 1:
        return
    var target := _wizard_target()
    if target.is_empty() and id != "fire_shield":
        return
    var destination: Vector2 = target["pos"] if not target.is_empty() else player_pos + aim_direction * 140.0
    var direction: Vector2 = (destination - player_pos).normalized()
    if direction.length_squared() < 0.01:
        direction = Vector2.RIGHT
    match id:
        "chromatic_orb":
            var oily := rank == 5 and rng.randf() < 0.25
            var orb_type := "fire"
            if rank == 5 and not oily and rng.randf() < 0.20:
                var other_types := ["cold", "lightning", "acid", "thunder", "poison"]
                orb_type = other_types[rng.randi_range(0, other_types.size() - 1)]
            wizard_projectiles.append({"kind": "orb", "pos": _casting_origin(direction), "target": target, "direction": direction, "speed": 600.0, "life": 2.0, "rank": rank, "oil": oily, "seen": [], "damage_type": orb_type})
        "scorching_ray":
            for i in range(rank + 2):
                var foe := _wizard_target() if target.is_empty() else target
                if not foe.is_empty():
                    var aim: Vector2 = (foe["pos"] - _casting_origin(direction)).normalized()
                    wizard_projectiles.append({"kind": "ray", "pos": _casting_origin(aim), "target": foe, "direction": aim, "speed": 1100.0, "life": 1.0, "rank": rank, "ray_number": i, "ray_cast": elapsed})
        "flaming_sphere":
            wizard_effects.append({"kind": "sphere", "pos": player_pos + direction * 70.0, "age": 0.0, "duration": 2.0, "tick": 0.0, "rank": rank, "last": destination})
        "aganazzars_scorcher":
            var angles: Array[float] = [0.0]
            if rank == 5:
                angles = [0.0, PI * 0.5, -PI * 0.5, PI * 0.75, -PI * 0.75]
            var already: Array = []
            for j in range(angles.size()):
                var ray_dir: Vector2 = direction.rotated(angles[j])
                var endpoint := player_pos + ray_dir * WizardSpells.radius(30.0)
                wizard_effects.append({"kind": "line", "from": player_pos, "pos": endpoint, "age": 0.0, "duration": 0.35, "radius": 14.0})
                for foe in enemies.duplicate():
                    if not enemies.has(foe) or already.has(foe):
                        continue
                    var delta_pos: Vector2 = Vector2(foe["pos"]) - player_pos
                    var travel: float = clampf(delta_pos.dot(ray_dir), 0.0, WizardSpells.radius(30.0))
                    if Vector2(foe["pos"]).distance_to(player_pos + ray_dir * travel) <= WizardSpells.radius(2.5):
                        already.append(foe)
                        _damage_enemy(foe, float(_wizard_roll(rank + 2, 8)) * (1.0 if j == 0 else 0.5), "fire")
                _ignite_oil_at(player_pos + ray_dir * WizardSpells.radius(15.0), WizardSpells.radius(15.0))
        "fireball":
            wizard_projectiles.append({"kind": "fireball", "pos": _casting_origin(direction), "target": target, "direction": direction, "speed": 510.0, "life": 2.0, "rank": rank})
        "minute_meteors":
            for i in range(4 + rank * 2):
                wizard_effects.append({"kind": "meteor_orbit", "pos": player_pos, "age": 0.0, "duration": 20.0, "launch": 0.5 * floorf(float(i) / 2.0), "index": i, "rank": rank})
        "wall_of_fire":
            var start := player_pos + direction * WizardSpells.radius(9.0)
            var lateral := Vector2(-direction.y, direction.x)
            wizard_effects.append({"kind": "wall", "pos": start, "from": start - lateral * WizardSpells.radius(30.0), "to": start + lateral * WizardSpells.radius(30.0), "age": 0.0, "duration": 4.0, "tick": 0.0, "rank": rank})
            if rank == 5:
                wizard_effects.append({"kind": "ring", "pos": player_pos, "radius": WizardSpells.radius(10.0), "age": 0.0, "duration": 4.0, "tick": 0.0, "rank": rank})
        "fire_shield":
            wizard_shield_time = 4.0
            wizard_effects.append({"kind": "shield", "pos": player_pos, "age": 0.0, "duration": 4.0, "rank": rank})
        "immolation":
            var victim := _wizard_target()
            if not victim.is_empty():
                _damage_enemy(victim, float(_wizard_roll(8 if rank == 1 else (9 if rank <= 3 else 10), 6)), "fire")
                if enemies.has(victim):
                    wizard_immolations.append({"target": victim, "remaining": 5.0, "tick": 0.0, "rank": rank})
        "meteor_swarm":
            var choices: Array = []
            for i in range(mini(rank, 4)):
                var foe := _wizard_target(choices)
                if not foe.is_empty():
                    choices.append(foe)
                var point: Vector2 = foe["pos"] if not foe.is_empty() else player_pos + Vector2.RIGHT.rotated(i * TAU / 4.0) * 230.0
                wizard_effects.append({"kind": "meteor_fall", "pos": point, "age": 0.0, "duration": 0.7 + i * 0.16, "rank": rank, "cast": elapsed, "hit": false})

func _wizard_projectile_impact(projectile: Dictionary, point: Vector2, foe: Dictionary = {}) -> void:
    var rank: int = int(projectile["rank"])
    match str(projectile["kind"]):
        "orb":
            if bool(projectile["oil"]):
                wizard_oil.append({"pos": point, "remaining": 10.0})
            else:
                var result: Dictionary = WizardSpells.orb_roll(rank, rng)
                var orb_damage_type := str(projectile.get("damage_type", "fire"))
                if not foe.is_empty() and enemies.has(foe):
                    _damage_enemy(foe, float(result["damage"]), orb_damage_type)
                if orb_damage_type == "fire":
                    _ignite_oil_at(point)
                var seen: Array = projectile["seen"]
                if not foe.is_empty():
                    seen.append(foe)
                if bool(result["leap"]) and seen.size() <= rank:
                    var next := _wizard_target(seen, point)
                    if not next.is_empty():
                        var aim := (Vector2(next["pos"]) - point).normalized()
                        wizard_projectiles.append({"kind": "orb", "pos": point, "target": next, "direction": aim, "speed": 600.0, "life": 2.0, "rank": rank, "oil": false, "seen": seen, "damage_type": projectile.get("damage_type", "fire")})
            wizard_effects.append({"kind": "spark", "pos": point, "age": 0.0, "duration": 0.3, "radius": 23.0})
        "ray":
            if not foe.is_empty() and enemies.has(foe):
                var dice: int = _wizard_roll(2, 6)
                var bonus: int = _wizard_roll(int(projectile["ray_number"]), 6) if rank == 5 else 0
                _damage_enemy(foe, float(dice + bonus), "fire")
            _ignite_oil_at(point)
            wizard_effects.append({"kind": "spark", "pos": point, "age": 0.0, "duration": 0.22, "radius": 15.0})
        "meteor_small":
            _wizard_blast(point, 5.0, float(_wizard_roll(2, 6)))
        "fireball":
            var damage: int = _wizard_roll(rank + 7, 6)
            _wizard_blast(point, 20.0, damage)
            if rank == 5:
                wizard_effects.append({"kind": "ember", "pos": point, "age": 0.0, "duration": 1.0, "damage": float(damage) * 0.5})

func _update_wizard_spells(delta: float) -> void:
    for id in WizardSpells.IDS:
        if _wizard_rank(id) <= 0:
            continue
        var cooldown := maxf(0.0, float(wizard_cooldowns.get(id, 0.0)) - delta)
        if cooldown <= 0.0 and (not enemies.is_empty() or id == "fire_shield"):
            _wizard_cast(id)
            cooldown = float(WizardSpells.LEVELS[id])
        wizard_cooldowns[id] = cooldown
    wizard_shield_time = maxf(0.0, wizard_shield_time - delta)
    _update_wizard_projectiles(delta)
    _update_wizard_effects(delta)
    _update_wizard_immolations(delta)
    for i in range(wizard_oil.size() - 1, -1, -1):
        wizard_oil[i]["remaining"] = float(wizard_oil[i]["remaining"]) - delta
        if float(wizard_oil[i]["remaining"]) <= 0.0:
            wizard_oil.remove_at(i)

func _update_wizard_projectiles(delta: float) -> void:
    var expired: Array[Dictionary] = []
    for p in wizard_projectiles.duplicate():
        if not wizard_projectiles.has(p):
            continue
        p["life"] = float(p["life"]) - delta
        var point: Vector2 = p["pos"]
        var target: Dictionary = p["target"]
        var aim: Vector2 = p["direction"]
        if not target.is_empty() and enemies.has(target):
            aim = (Vector2(target["pos"]) - point).normalized()
        var next_point := point + aim * float(p["speed"]) * delta
        p["pos"] = next_point
        p["direction"] = aim
        var hit: Dictionary = {}
        for foe in enemies:
            if p.has("seen") and p["seen"].has(foe):
                continue
            var segment := next_point - point
            var travel: float = clampf((Vector2(foe["pos"]) - point).dot(segment) / maxf(segment.length_squared(), 0.01), 0.0, 1.0)
            if Vector2(foe["pos"]).distance_to(point + segment * travel) <= float(ENEMY_TYPES[foe["kind"]]["radius"]) + 12.0:
                hit = foe
                break
        if not hit.is_empty() or float(p["life"]) <= 0.0:
            _wizard_projectile_impact(p, hit["pos"] if not hit.is_empty() else next_point, hit)
            expired.append(p)
    for p in expired:
        wizard_projectiles.erase(p)

func _wizard_distance_to_line(point: Vector2, start: Vector2, finish: Vector2) -> float:
    var segment := finish - start
    var t := clampf((point - start).dot(segment) / maxf(segment.length_squared(), 0.01), 0.0, 1.0)
    return point.distance_to(start + segment * t)

func _update_wizard_effects(delta: float) -> void:
    for effect in wizard_effects.duplicate():
        if not wizard_effects.has(effect):
            continue
        effect["age"] = float(effect["age"]) + delta
        var kind: String = effect["kind"]
        var point: Vector2 = effect["pos"]
        var rank: int = int(effect.get("rank", 1))
        if kind == "sphere":
            var foe := _wizard_target([], point)
            var previous: Vector2 = effect["pos"]
            if not foe.is_empty():
                effect["pos"] = previous.move_toward(foe["pos"], 115.0 * delta)
            point = effect["pos"]
            effect["tick"] = float(effect["tick"]) - delta
            if float(effect["tick"]) <= 0.0:
                effect["tick"] = 1.0
                for enemy in enemies.duplicate():
                    if enemies.has(enemy) and Vector2(enemy["pos"]).distance_to(point) <= WizardSpells.radius(7.5):
                        _damage_enemy(enemy, float(_wizard_roll(rank + 1, 6)), "fire")
                _ignite_oil_at(point)
            if rank == 5 and previous.distance_to(point) > 1.0:
                wizard_effects.append({"kind": "trail", "pos": previous, "age": 0.0, "duration": 3.0, "tick": 0.0})
        elif kind == "trail":
            effect["tick"] = float(effect["tick"]) - delta
            if float(effect["tick"]) <= 0.0:
                effect["tick"] = 1.0
                for enemy in enemies.duplicate():
                    if enemies.has(enemy) and Vector2(enemy["pos"]).distance_to(point) <= WizardSpells.radius(3.0):
                        _damage_enemy(enemy, float(_wizard_roll(2, 6)), "fire")
                _ignite_oil_at(point)
        elif kind == "wall" or kind == "ring":
            effect["tick"] = float(effect["tick"]) - delta
            if float(effect["tick"]) <= 0.0:
                effect["tick"] = 1.0
                for enemy in enemies.duplicate():
                    if not enemies.has(enemy):
                        continue
                    var distance := Vector2(enemy["pos"]).distance_to(point)
                    var inside := false
                    if kind == "wall":
                        inside = _wizard_distance_to_line(enemy["pos"], effect["from"], effect["to"]) <= WizardSpells.radius(10.0)
                    else:
                        inside = absf(distance - float(effect["radius"])) <= WizardSpells.radius(10.0)
                    if inside:
                        _damage_enemy(enemy, float(_wizard_roll(rank + 4, 8)) * (0.5 if kind == "ring" else 1.0), "fire")
                _ignite_oil_at(point, WizardSpells.radius(40.0) if kind == "wall" else WizardSpells.radius(20.0))
        elif kind == "meteor_orbit":
            var index: int = int(effect["index"])
            var angle := elapsed * 3.0 + index * 2.399
            point = player_pos + Vector2.RIGHT.rotated(angle) * (44.0 + 9.0 * float(index % 3))
            effect["pos"] = point
            var collide: Dictionary = {}
            if rank == 5:
                for enemy in enemies:
                    if Vector2(enemy["pos"]).distance_to(point) <= WizardSpells.radius(5.0):
                        collide = enemy
                        break
            if not collide.is_empty():
                _wizard_blast(point, 5.0, float(_wizard_roll(2, 6)))
                wizard_effects.erase(effect)
                continue
            if float(effect["age"]) >= float(effect["launch"]):
                var foe := _wizard_target([], point)
                if not foe.is_empty():
                    var aim := (Vector2(foe["pos"]) - point).normalized()
                    wizard_projectiles.append({"kind": "meteor_small", "pos": point, "target": foe, "direction": aim, "speed": 750.0, "life": 1.8, "rank": rank})
                    wizard_effects.erase(effect)
                    continue
        elif kind == "ember":
            if float(effect["age"]) >= float(effect["duration"]):
                _wizard_blast(point, 10.0, float(effect["damage"]))
        elif kind == "meteor_fall":
            if float(effect["age"]) >= float(effect["duration"]) and not bool(effect["hit"]):
                effect["hit"] = true
                var meteor_fire := _wizard_roll(20, 6)
                var meteor_blunt := _wizard_roll(20, 6)
                var meteor_key: float = float(effect["cast"])
                for foe in enemies.duplicate():
                    if enemies.has(foe) and Vector2(foe["pos"]).distance_to(point) <= WizardSpells.radius(40.0):
                        if float(foe.get("last_meteor_cast", -999.0)) == meteor_key:
                            continue
                        foe["last_meteor_cast"] = meteor_key
                        _damage_enemy(foe, float(meteor_fire), "fire")
                        if enemies.has(foe):
                            _damage_enemy(foe, float(meteor_blunt), "bludgeoning")
                wizard_effects.append({"kind": "meteor_impact", "pos": point, "age": 0.0, "duration": 0.7, "radius": WizardSpells.radius(40.0)})
                _ignite_oil_at(point, WizardSpells.radius(40.0))
                if rank == 5:
                    wizard_effects.append({"kind": "crater", "pos": point, "age": 0.0, "duration": 5.0, "tick": 0.0, "radius": WizardSpells.radius(20.0)})
        elif kind == "crater":
            effect["tick"] = float(effect["tick"]) - delta
            if float(effect["tick"]) <= 0.0:
                effect["tick"] = 1.0
                for enemy in enemies.duplicate():
                    if enemies.has(enemy) and Vector2(enemy["pos"]).distance_to(point) <= float(effect["radius"]):
                        if float(enemy.get("last_crater_tick", -99.0)) >= floorf(elapsed):
                            continue
                        enemy["last_crater_tick"] = floorf(elapsed)
                        _damage_enemy(enemy, float(_wizard_roll(4, 6)), "fire")
                _ignite_oil_at(point, float(effect["radius"]))
        elif kind == "shield":
            effect["pos"] = player_pos
        if wizard_effects.has(effect) and float(effect["age"]) >= float(effect["duration"]):
            wizard_effects.erase(effect)

func _update_wizard_immolations(delta: float) -> void:
    for burning in wizard_immolations.duplicate():
        if not wizard_immolations.has(burning):
            continue
        var target: Dictionary = burning["target"]
        if not enemies.has(target):
            if int(burning["rank"]) == 5:
                var spread := 0
                for foe in enemies:
                    if spread >= 3:
                        break
                    if not _wizard_has_immolation(foe) and Vector2(foe["pos"]).distance_to(Vector2(target["pos"])) <= WizardSpells.radius(10.0):
                        wizard_immolations.append({"target": foe, "remaining": float(burning["remaining"]), "tick": 0.0, "rank": 5})
                        spread += 1
            wizard_immolations.erase(burning)
            continue
        burning["remaining"] = float(burning["remaining"]) - delta
        burning["tick"] = float(burning["tick"]) - delta
        if float(burning["tick"]) <= 0.0:
            burning["tick"] = 1.0
            var dice: int = 4 if int(burning["rank"]) <= 2 else (5 if int(burning["rank"]) <= 4 else 6)
            _damage_enemy(target, float(_wizard_roll(dice, 6)), "fire")
            _ignite_oil_at(target["pos"])
        if float(burning["remaining"]) <= 0.0:
            wizard_immolations.erase(burning)

func _wizard_has_immolation(target: Dictionary) -> bool:
    for effect in wizard_immolations:
        if effect["target"] == target:
            return true
    return false

func _create_wizard_preview_button() -> void:
    wizard_preview_button = Button.new()
    wizard_preview_button.text = "PREVIEW ALL SPELLS: OFF"
    wizard_preview_button.custom_minimum_size = Vector2(270, 60)
    hud.add_child(wizard_preview_button)
    wizard_preview_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
    wizard_preview_button.offset_left = -285
    wizard_preview_button.offset_right = -15
    wizard_preview_button.offset_top = 20
    wizard_preview_button.offset_bottom = 80
    wizard_preview_button.pressed.connect(_toggle_wizard_preview)

func _toggle_wizard_preview() -> void:
    wizard_preview_mode = not wizard_preview_mode
    wizard_preview_button.text = "PREVIEW ALL SPELLS: ON" if wizard_preview_mode else "PREVIEW ALL SPELLS: OFF"
    if wizard_preview_mode:
        wizard_preview_saved = active_ranks.duplicate()
        for id in WizardSpells.IDS:
            active_ranks[id] = 5
            wizard_cooldowns[id] = 0.0
    else:
        active_ranks = wizard_preview_saved.duplicate()
        wizard_preview_saved.clear()
        wizard_cooldowns.clear()
        wizard_projectiles.clear()
        wizard_effects.clear()
        wizard_oil.clear()
        wizard_immolations.clear()
        wizard_shield_time = 0.0

func _draw_wizard_effects(area: Rect2) -> void:
    for pool in wizard_oil:
        var point: Vector2 = pool["pos"]
        if area.has_point(point):
            draw_circle(point, WizardSpells.radius(5.0), Color("#26212a", 0.7))
            draw_arc(point, WizardSpells.radius(5.0), 0.0, TAU, 24, Color("#b0a477"), 3.0)
    for effect in wizard_effects:
        var point: Vector2 = effect["pos"]
        var kind: String = effect["kind"]
        var progress: float = clampf(float(effect["age"]) / maxf(float(effect["duration"]), 0.01), 0.0, 1.0)
        var bright := Color(1.0, 0.44, 0.08, 0.8 * (1.0 - progress * 0.7))
        if kind == "wall" or kind == "line":
            var from_point: Vector2 = effect["from"]
            var to_point: Vector2 = effect["to"] if effect.has("to") else point
            draw_line(from_point, to_point, Color("#ff5c1a", 0.55), 25.0)
            draw_line(from_point, to_point, Color("#ffd456", 0.75), 7.0)
        elif kind == "ring":
            draw_arc(point, float(effect["radius"]), 0, TAU, 64, Color("#ffb73e", 0.85), 14.0)
            draw_arc(point, float(effect["radius"]) * 0.85, 0, TAU, 64, Color("#ee3b18", 0.55), 7.0)
        elif kind == "shield":
            draw_arc(point, 38.0 + 3.0 * sin(elapsed * 9.0), 0, TAU, 36, Color("#ffb94d", 0.8), 6.0)
        elif kind == "meteor_fall":
            draw_arc(point, WizardSpells.radius(40.0) * progress, 0, TAU, 48, Color("#ff6433", 0.65), 6.0)
            draw_circle(point - Vector2(70, 220) * (1.0 - progress), 20.0 + 12.0 * progress, Color("#ff9e35"))
        elif kind == "crater":
            draw_circle(point, float(effect["radius"]), Color("#c34620", 0.24 * (1.0 - progress)))
            draw_arc(point, float(effect["radius"]), 0, TAU, 40, Color("#ff9e38", 0.55), 6.0)
        else:
            var radius: float = float(effect.get("radius", 24.0))
            if kind == "sphere":
                radius = 25.0
            if kind == "meteor_orbit":
                radius = 9.0
            if kind == "trail":
                radius = 19.0
            if kind == "ember":
                radius = 10.0
            if kind == "meteor_impact":
                radius *= progress
            draw_circle(point, radius, bright)
            draw_circle(point, radius * 0.55, Color("#ffe3a0", 0.55 * (1.0 - progress)))
    for projectile in wizard_projectiles:
        var point: Vector2 = projectile["pos"]
        if not area.has_point(point):
            continue
        var kind: String = projectile["kind"]
        var direction: Vector2 = projectile["direction"]
        var color := Color("#ff9c2e")
        var size := 15.0
        if kind == "orb":
            color = Color("#3e2d49") if bool(projectile["oil"]) else Color("#ee6e26")
            match str(projectile.get("damage_type", "fire")):
                "cold": color = Color("#8edbff")
                "lightning": color = Color("#ffe26e")
                "acid": color = Color("#b2f879")
                "thunder": color = Color("#d2b6ff")
                "poison": color = Color("#9a77c9")
            size = 18.0
        elif kind == "ray":
            color = Color("#fff0a3")
            size = 5.0
        elif kind == "fireball":
            size = 24.0
        elif kind == "meteor_small":
            size = 10.0
        draw_line(point - direction * (size * 2.8), point, Color(color, 0.45), size * 1.3)
        draw_circle(point, size, color)
        draw_circle(point - direction * 3.0, size * 0.45, Color("#fff6c3"))


# Archer's Ranger-derived ability effects. Only active on selected_character == "archer".
func _archer_rank(id: String) -> int:
    return int(active_ranks.get(id, 0))

func _archer_roll(dice: int, sides: int) -> float:
    return float(DndCombat.roll_dice(rng, dice, sides))

func _archer_save(enemy: Dictionary, stat: String) -> bool:
    var score: int = int(ENEMY_TYPES[str(enemy["kind"])].get(stat, 10))
    return rng.randi_range(1, 20) + DndCombat.modifier(score) >= 8 + _attack_bonus("wis")

func _archer_nearest(exclude: Array = [], origin: Vector2 = Vector2.INF, radius: float = ARCHER_RANGE) -> Dictionary:
    var point := player_pos if origin == Vector2.INF else origin
    var target: Dictionary = {}
    var best := radius
    for enemy in enemies:
        if exclude.has(enemy):
            continue
        var distance: float = point.distance_to(Vector2(enemy["pos"]))
        if distance < best:
            target = enemy
            best = distance
    return target

func _archer_burn(enemy: Dictionary) -> void:
    if enemies.has(enemy):
        var already_burning := float(enemy.get("burn_until", 0.0)) > elapsed
        enemy["burn_until"] = elapsed + 3.0
        if not already_burning:
            enemy["burn_next"] = elapsed + 1.0

func _archer_ensnare(enemy: Dictionary, rank: int) -> void:
    if not enemies.has(enemy) or _archer_save(enemy, "str"):
        return
    enemy["thorn_until"] = elapsed + 3.0
    enemy["thorn_rank"] = rank
    enemy["thorn_next"] = elapsed + 1.0

func _archer_burst(point: Vector2, radius: float, dice: int, sides: int,
        damage_type: String, half_scale: float = 1.0, saved_half: bool = true) -> void:
    var damage := _archer_roll(dice, sides) * half_scale
    archer_visuals.append({"pos": point, "radius": radius, "age": 0.0, "duration": 0.35, "kind": damage_type})
    for enemy in enemies.duplicate():
        if not enemies.has(enemy) or Vector2(enemy["pos"]).distance_to(point) > radius:
            continue
        if _archer_save(enemy, "dex"):
            if not saved_half:
                continue
            _damage_enemy(enemy, damage * 0.5, damage_type)
        else:
            _damage_enemy(enemy, damage, damage_type)

func _archer_on_kill(target: Dictionary) -> void:
    var old_pos: Vector2 = target["pos"]
    if float(target.get("thorn_until", 0.0)) > elapsed and _archer_rank("ensnaring_strike") == 5:
        var count := 0
        for enemy in enemies.duplicate():
            if enemy == target or count >= 3:
                break
            if Vector2(enemy["pos"]).distance_to(old_pos) <= WizardSpells.radius(10.0):
                _archer_ensnare(enemy, 5)
                count += 1
    if float(target.get("marked_until", 0.0)) > elapsed and _archer_rank("hunters_mark") > 0:
        var new_target := _archer_nearest([target], old_pos, ARCHER_RANGE)
        if not new_target.is_empty():
            new_target["marked_until"] = elapsed + _archer_mark_duration()
            if _archer_rank("hunters_mark") == 5:
                var direction: Vector2 = (Vector2(new_target["pos"]) - old_pos).normalized()
                var carried: Dictionary = _archer_prepare_shot(new_target)
                carried["transferred_mark"] = true
                _spawn_arrow(old_pos, new_target["pos"], carried)

func _archer_mark_duration() -> float:
    var rank := _archer_rank("hunters_mark")
    return float(24 if rank == 5 else (12 if rank >= 3 else 6))

func _archer_prepare_shot(target: Dictionary) -> Dictionary:
    var special: Dictionary = {}
    if archer_ensnare_primed > 0:
        special["ensnare"] = archer_ensnare_primed
        archer_ensnare_primed = 0
    if archer_hail_primed > 0:
        special["hail"] = archer_hail_primed
        archer_hail_primed = 0
    if archer_flame_ammo > 0:
        special["flame"] = _archer_rank("flame_arrows")
        archer_flame_ammo -= 1
    if archer_zephyr_primed > 0:
        special["zephyr"] = archer_zephyr_primed
        special["advantage"] = true
        archer_zephyr_primed = 0
    return special

func _archer_swift_extras(primary: Dictionary) -> void:
    if elapsed >= archer_swift_until:
        return
    var available: Array = [primary]
    for i in range(_archer_rank("swift_quiver") + 1):
        var target := _archer_nearest(available)
        if target.is_empty():
            break
        available.append(target)
        var special: Dictionary = {"scale": 0.5, "swift_extra": true}
        if _archer_rank("swift_quiver") == 5 and rng.randf() < 0.25:
            var possible: Array[String] = []
            for id in ["ensnaring_strike", "hail_of_thorns", "hunters_mark",
                       "zephyr_strike", "lightning_arrow", "flame_arrows"]:
                if _archer_rank(id) > 0:
                    possible.append(id)
            if not possible.is_empty():
                special["wild_effect"] = possible[rng.randi_range(0, possible.size() - 1)]
        _spawn_arrow(_casting_origin((Vector2(target["pos"]) - player_pos).normalized()),
            target["pos"], special)

func _archer_hit_effects(target: Dictionary, point: Vector2, special: Dictionary, hit: bool) -> void:
    var scale := float(special.get("scale", 1.0))
    var lightning := int(special.get("lightning", 0))
    if lightning > 0:
        var lightning_hit := _archer_roll(3 + lightning, 8)
        if enemies.has(target):
            _damage_enemy(target, lightning_hit * (1.0 if hit else 0.5), "lightning")
        _archer_burst(point, WizardSpells.radius(10.0), 1 + lightning, 8, "lightning")
        if lightning == 5:
            var chained := 0
            var nearby := enemies.duplicate()
            nearby.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
                var first_a := 0 if float(a.get("thorn_until", 0.0)) > elapsed else 1
                var first_b := 0 if float(b.get("thorn_until", 0.0)) > elapsed else 1
                return first_a < first_b if first_a != first_b else Vector2(a["pos"]).distance_to(point) < Vector2(b["pos"]).distance_to(point))
            for foe in nearby:
                if foe == target or not enemies.has(foe) or Vector2(foe["pos"]).distance_to(point) > WizardSpells.radius(30.0):
                    continue
                var arc_scale := 1.0 if float(foe.get("thorn_until", 0.0)) > elapsed and _archer_rank("ensnaring_strike") == 5 else 0.5
                _damage_enemy(foe, lightning_hit * arc_scale, "lightning")
                if _archer_rank("flame_arrows") == 5:
                    _archer_burn(foe)
                chained += 1
                if chained >= 3:
                    break
        return
    if not hit:
        return
    if enemies.has(target) and float(target.get("marked_until", 0.0)) > elapsed:
        _damage_enemy(target, _archer_roll(_archer_rank("hunters_mark"), 6) * scale, "force")
    if int(special.get("ensnare", 0)) > 0:
        _archer_ensnare(target, int(special["ensnare"]))
    if int(special.get("hail", 0)) > 0:
        var rank := int(special["hail"])
        _archer_burst(point, WizardSpells.radius(5.0), rank, 10, "piercing")
        if rank == 5 and _archer_rank("ensnaring_strike") == 5:
            for foe in enemies.duplicate():
                if Vector2(foe["pos"]).distance_to(point) <= WizardSpells.radius(5.0):
                    _archer_ensnare(foe, 5)
        if rank == 5:
            archer_pending_bursts.append({"pos": point, "remaining": 1.0,
                "radius": WizardSpells.radius(5.0), "dice": rank, "sides": 10, "scale": 0.5})
        if _archer_rank("flame_arrows") == 5:
            _archer_burn(target)
    if int(special.get("flame", 0)) > 0:
        _damage_enemy(target, _archer_roll(int(special["flame"]), 6) * scale, "fire")
        if int(special["flame"]) == 5:
            _archer_burn(target)
    if int(special.get("zephyr", 0)) > 0:
        _damage_enemy(target, _archer_roll(int(special["zephyr"]), 8) * scale, "force")
    if special.has("wild_effect"):
        match str(special["wild_effect"]):
            "ensnaring_strike": _archer_ensnare(target, _archer_rank("ensnaring_strike"))
            "hail_of_thorns": _archer_burst(point, WizardSpells.radius(5.0), _archer_rank("hail_of_thorns"), 10, "piercing", 0.5)
            "hunters_mark": target["marked_until"] = elapsed + _archer_mark_duration()
            "zephyr_strike": _damage_enemy(target, _archer_roll(_archer_rank("zephyr_strike"), 8) * 0.5, "force")
            "lightning_arrow": _damage_enemy(target, _archer_roll(3 + _archer_rank("lightning_arrow"), 8) * 0.5, "lightning")
            "flame_arrows": _damage_enemy(target, _archer_roll(_archer_rank("flame_arrows"), 6) * 0.5, "fire")

func _archer_conjure_barrage(rank: int, primary: Dictionary) -> void:
    var look: Vector2 = (Vector2(primary["pos"]) - player_pos).normalized()
    var radius := WizardSpells.radius(60.0)
    var damage := _archer_roll(3 + 2 * rank, 8)
    archer_visuals.append({"pos": player_pos, "radius": radius, "age": 0.0, "duration": 0.5, "kind": "force"})
    for enemy in enemies.duplicate():
        if not enemies.has(enemy):
            continue
        var offset: Vector2 = enemy["pos"] - player_pos
        if offset.length() > radius or offset.length_squared() < 0.001:
            continue
        var forward := offset.normalized().dot(look) >= 0.5
        if not forward and rank < 5:
            continue
        var scale := 1.0 if forward or (rank == 5 and float(enemy.get("marked_until", 0.0)) > elapsed) else 0.5
        _damage_enemy(enemy, damage * scale * (0.5 if _archer_save(enemy, "dex") else 1.0), "force")

func _archer_conjure_volley(point: Vector2, rank: int, pulse: int) -> void:
    var damage := _archer_roll(6 + 2 * rank, 8)
    var radius := WizardSpells.radius(40.0)
    archer_visuals.append({"pos": point, "radius": radius, "age": 0.0, "duration": 0.45, "kind": "piercing"})
    for enemy in enemies.duplicate():
        if not enemies.has(enemy) or Vector2(enemy["pos"]).distance_to(point) > radius:
            continue
        var scale := 1.0 if pulse == 0 or (rank == 5 and float(enemy.get("marked_until", 0.0)) > elapsed) else 0.5
        _damage_enemy(enemy, damage * scale * (0.5 if _archer_save(enemy, "dex") else 1.0), "piercing")
        if enemies.has(enemy) and _archer_rank("ensnaring_strike") == 5:
            _archer_ensnare(enemy, 5)
        if enemies.has(enemy) and _archer_rank("flame_arrows") == 5:
            _archer_burn(enemy)
    if rank == 5 and _archer_rank("lightning_arrow") == 5:
        _archer_burst(point, WizardSpells.radius(10.0), 2, 8, "lightning", 0.5)

func _archer_cordon(rank: int, point: Vector2) -> void:
    var count := 2 + 2 * rank
    for i in range(count):
        archer_traps.append({"pos": point + Vector2.RIGHT.rotated(i * TAU / float(count)) * 60.0,
            "remaining": 10.0, "used": false, "rank": rank, "group": archer_cordon_group})
    archer_cordon_group += 1
    # Several cordons can coexist; cap old depleted traps to bound memory.
    if archer_traps.size() > 120:
        archer_traps = archer_traps.slice(archer_traps.size() - 120)

func _archer_cast(id: String, rank: int, target: Dictionary) -> void:
    match id:
        "ensnaring_strike": archer_ensnare_primed = rank
        "hail_of_thorns": archer_hail_primed = rank
        "hunters_mark": target["marked_until"] = elapsed + _archer_mark_duration()
        "zephyr_strike":
            archer_zephyr_primed = rank
            archer_zephyr_speed_until = elapsed + 1.0
            if rank == 5:
                var ignored: Array = [target]
                for i in range(2):
                    var extra := _archer_nearest(ignored)
                    if extra.is_empty():
                        break
                    ignored.append(extra)
                    _spawn_arrow(_casting_origin((Vector2(extra["pos"]) - player_pos).normalized()),
                        extra["pos"], {"scale": 0.5, "zephyr": rank})
        "cordon_of_arrows": _archer_cordon(rank, target["pos"])
        "lightning_arrow":
            _spawn_arrow(_casting_origin((Vector2(target["pos"]) - player_pos).normalized()),
                target["pos"], {"lightning": rank})
        "conjure_barrage": _archer_conjure_barrage(rank, target)
        "flame_arrows": archer_flame_ammo += 10 + rank * 2
        "conjure_volley":
            _archer_conjure_volley(target["pos"], rank, 0)
            if rank == 5:
                archer_volleys.append({"pos": target["pos"], "rank": rank, "delay": 1.0, "pulse": 1})
        "swift_quiver": archer_swift_until = elapsed + 3.0

func _update_archer_abilities(delta: float) -> void:
    for enemy in enemies.duplicate():
        if not enemies.has(enemy):
            continue
        if float(enemy.get("thorn_until", 0.0)) > elapsed and float(enemy.get("thorn_next", 0.0)) <= elapsed:
            enemy["thorn_next"] = elapsed + 1.0
            var thorn_damage := _archer_roll(int(enemy.get("thorn_rank", 1)), 6)
            _damage_enemy(enemy, thorn_damage, "piercing")
            if enemies.has(enemy) and _archer_rank("flame_arrows") == 5:
                _damage_enemy(enemy, thorn_damage, "fire")
        if enemies.has(enemy) and float(enemy.get("burn_until", 0.0)) > elapsed and float(enemy.get("burn_next", 0.0)) <= elapsed:
            enemy["burn_next"] = elapsed + 1.0
            _damage_enemy(enemy, _archer_roll(1, 6), "fire")
    for effect in archer_visuals.duplicate():
        effect["age"] = float(effect["age"]) + delta
        if float(effect["age"]) >= float(effect["duration"]):
            archer_visuals.erase(effect)
    for burst in archer_pending_bursts.duplicate():
        burst["remaining"] = float(burst["remaining"]) - delta
        if float(burst["remaining"]) <= 0.0:
            _archer_burst(burst["pos"], float(burst["radius"]), int(burst["dice"]),
                int(burst["sides"]), "piercing", float(burst["scale"]))
            archer_pending_bursts.erase(burst)
    for volley in archer_volleys.duplicate():
        volley["delay"] = float(volley["delay"]) - delta
        if float(volley["delay"]) <= 0.0:
            _archer_conjure_volley(volley["pos"], int(volley["rank"]), int(volley["pulse"]))
            volley["pulse"] = int(volley["pulse"]) + 1
            volley["delay"] = 1.0
            if int(volley["pulse"]) > 2:
                archer_volleys.erase(volley)
    for trap in archer_traps.duplicate():
        trap["remaining"] = float(trap["remaining"]) - delta
        if float(trap["remaining"]) <= 0.0:
            archer_traps.erase(trap)
            continue
        var target := _archer_nearest([], trap["pos"], WizardSpells.radius(30.0))
        if target.is_empty():
            continue
        if not _archer_save(target, "dex"):
            _damage_enemy(target, _archer_roll(1, 6), "piercing")
        var group := int(trap["group"])
        var rank := int(trap["rank"])
        archer_traps.erase(trap)
        if rank == 5:
            var last := true
            for other in archer_traps:
                if int(other["group"]) == group:
                    last = false
                    break
            if last:
                _archer_burst(trap["pos"], WizardSpells.radius(10.0), 4, 6, "piercing")
                if _archer_rank("hail_of_thorns") == 5:
                    _archer_burst(trap["pos"], WizardSpells.radius(5.0), 5, 10, "piercing")
    var target := _archer_nearest()
    for id in ArcherSpells.IDS:
        var rank := _archer_rank(id)
        if rank <= 0:
            continue
        archer_cooldowns[id] = maxf(0.0, float(archer_cooldowns.get(id, 0.0)) - delta)
        if target.is_empty() or float(archer_cooldowns[id]) > 0.0:
            continue
        if id == "ensnaring_strike" and archer_ensnare_primed > 0:
            continue
        if id == "hail_of_thorns" and archer_hail_primed > 0:
            continue
        if id == "hunters_mark" and float(target.get("marked_until", 0.0)) > elapsed:
            target = _archer_nearest([target])
            if target.is_empty():
                continue
        _archer_cast(id, rank, target)
        archer_cooldowns[id] = float(ArcherSpells.LEVELS[id])
        target = _archer_nearest()

func _draw_archer_visuals(area: Rect2) -> void:
    for enemy in enemies:
        var pos: Vector2 = enemy["pos"]
        if not area.has_point(pos):
            continue
        if float(enemy.get("marked_until", 0.0)) > elapsed:
            draw_arc(pos, 32.0, 0, TAU, 32, Color("#ffd55b", 0.85), 3.0)
        if float(enemy.get("thorn_until", 0.0)) > elapsed:
            draw_arc(pos, 25.0, 0, TAU, 24, Color("#4fe48b", 0.85), 4.0)
        if float(enemy.get("burn_until", 0.0)) > elapsed:
            draw_circle(pos + Vector2(0,-18), 9.0, Color("#ff7444", 0.5))
    for trap in archer_traps:
        var pos: Vector2 = trap["pos"]
        if area.has_point(pos):
            draw_colored_polygon(PackedVector2Array([pos+Vector2(0,-10), pos+Vector2(5,4),
                pos+Vector2(-5,4)]), Color("#a8f5a9"))
    for effect in archer_visuals:
        var pos: Vector2 = effect["pos"]
        if not area.has_point(pos):
            continue
        var color := Color("#ffcb66")
        if effect["kind"] == "lightning":
            color = Color("#6bc7ff")
        elif effect["kind"] == "force":
            color = Color("#ba8aff")
        elif effect["kind"] == "piercing":
            color = Color("#a5f5a5")
        var strength := 1.0 - float(effect["age"]) / float(effect["duration"])
        draw_arc(pos, float(effect["radius"]) * (1.0 - strength * 0.25), 0, TAU,
            36, Color(color, 0.6 * strength), 5.0)
