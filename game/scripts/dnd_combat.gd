extends RefCounted
## 2024 D&D combat-stat baseline. The in-game Wizard retains the legacy `druid` ID.
const WIZARD_ABILITIES := {"str": 8, "dex": 14, "con": 16, "int": 17, "wis": 12, "cha": 10}
const WIZARD_HIT_DIE := 6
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
