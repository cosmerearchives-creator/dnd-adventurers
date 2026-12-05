extends RefCounted
## 2024 D&D combat-stat baseline. The in-game Wizard retains the legacy `druid` ID.
const WIZARD_ABILITIES := {"str": 8, "dex": 14, "con": 16, "int": 17, "wis": 12, "cha": 10}
const WIZARD_HIT_DIE := 6
const ARCHER_ABILITIES := {"str": 10, "dex": 17, "con": 14, "int": 8, "wis": 16, "cha": 12}
const ARCHER_HIT_DIE := 10
# Official character-level XP thresholds, levels 1 through 20.
const LEVEL_XP := [0, 300, 900, 2700, 6500, 14000, 23000, 34000, 48000,
    64000, 85000, 100000, 120000, 140000, 165000, 195000, 225000,
    265000, 305000, 355000]

static func total_xp_for_level(level: int) -> int:
    if level <= 1:
        return 0
    if level <= 20:
        return LEVEL_XP[level - 1]
    var beyond := level - 20
    return 355000 + beyond * 50000 + 2500 * beyond * (beyond + 1)

static func xp_for_next_level(level: int) -> int:
    return total_xp_for_level(level + 1) - total_xp_for_level(level)

static func proficiency(level: int) -> int:
    return 2 + maxi(0, floori(float(level - 1) / 4.0))

static func dice_for_basic_attack(level: int) -> int:
    # Custom scaling: +1 die each time proficiency bonus increases.
    return proficiency(level) - 1

static func hit_die_for_character(character: String) -> int:
    return ARCHER_HIT_DIE if character == "archer" else WIZARD_HIT_DIE

static func starting_abilities(character: String) -> Dictionary:
    return (ARCHER_ABILITIES if character == "archer" else WIZARD_ABILITIES).duplicate()

static func class_starting_hp(character: String) -> int:
    var a := starting_abilities(character)
    return hit_die_for_character(character) + modifier(int(a["con"]))
const PROFICIENCY_BONUS := 2

static func modifier(score: int) -> int:
    return floori((float(score) - 10.0) / 2.0)

static func wizard_hp() -> int:
    return WIZARD_HIT_DIE + modifier(int(WIZARD_ABILITIES["con"]))

static func wizard_ac() -> int:
    return 10 + modifier(int(WIZARD_ABILITIES["dex"]))

static func wizard_spell_attack() -> int:
    return PROFICIENCY_BONUS + modifier(int(WIZARD_ABILITIES["int"]))

static func wizard_spell_dc() -> int:
    return 8 + wizard_spell_attack()

static func roll_dice(rng: RandomNumberGenerator, count: int, sides: int, bonus: int = 0) -> int:
    var result := bonus
    for i in range(count):
        result += rng.randi_range(1, sides)
    return result

static func attack_hits(rng: RandomNumberGenerator, attack_bonus: int, armor_class: int, advantage: bool = false) -> bool:
    var die := rng.randi_range(1, 20)
    if advantage:
        die = maxi(die, rng.randi_range(1, 20))
    return die == 20 or (die != 1 and die + attack_bonus >= armor_class)
