extends RefCounted
## Wizard's data-driven spell roster. The Node2D renderer owns no 3D resources.
const IDS := ["chromatic_orb", "scorching_ray", "flaming_sphere", "aganazzars_scorcher", "fireball", "minute_meteors", "wall_of_fire", "fire_shield", "immolation", "meteor_swarm"]
const NAMES := {
    "chromatic_orb": "Chromatic Orb", "scorching_ray": "Scorching Ray",
    "flaming_sphere": "Flaming Sphere", "aganazzars_scorcher": "Aganazzar's Scorcher",
    "fireball": "Fireball", "minute_meteors": "Melf's Minute Meteors",
    "wall_of_fire": "Wall of Fire", "fire_shield": "Fire Shield",
    "immolation": "Immolation", "meteor_swarm": "Meteor Swarm"
}
const LEVELS := {
    "chromatic_orb": 1, "scorching_ray": 2, "flaming_sphere": 2,
    "aganazzars_scorcher": 2, "fireball": 3, "minute_meteors": 3,
    "wall_of_fire": 4, "fire_shield": 4, "immolation": 5, "meteor_swarm": 9
}
const MASTERIES := {
    "chromatic_orb": "Volatile Oil", "scorching_ray": "Solar Convergence",
    "flaming_sphere": "Rolling Inferno", "aganazzars_scorcher": "Crossfire",
    "fireball": "Delayed Detonation", "minute_meteors": "Orbital Defense",
    "wall_of_fire": "Ring of Inferno", "fire_shield": "Phoenix Guard",
    "immolation": "Contagious Flame", "meteor_swarm": "Extinction"
}
const FEET := 5.0 # World coordinates: 5 px per D&D foot (visual prototype).
static func radius(feet: float) -> float:
    return feet * FEET
static func dice(count: int, sides: int, rng: RandomNumberGenerator) -> int:
    var total := 0
    for i in range(count):
        total += rng.randi_range(1, sides)
    return total
static func orb_roll(rank: int, rng: RandomNumberGenerator) -> Dictionary:
    var total := 0
    var seen: Dictionary = {}
    var pair := false
    for i in range(2 + rank):
        var die := rng.randi_range(1, 8)
        total += die
        if seen.has(die):
            pair = true
        seen[die] = true
    return {"damage": total, "leap": pair}
static func rank_label(id: String, rank: int) -> String:
    var title: String = NAMES.get(id, id)
    var detail := ""
    match id:
        "chromatic_orb":
            detail = "%dd8 damage, %d potential leaps" % [rank + 2, rank]
        "scorching_ray":
            detail = "%d rays of 2d6" % [rank + 2]
        "flaming_sphere":
            detail = "%dd6 fire per tick" % [rank + 1]
        "aganazzars_scorcher":
            detail = "%dd8 fire in a 30 ft line" % [rank + 2]
        "fireball":
            detail = "%dd6 in 20 ft radius" % [rank + 7]
        "minute_meteors":
            detail = "%d meteors of 2d6" % [4 + 2 * rank]
        "wall_of_fire":
            detail = "%dd8 fire on contact" % [rank + 4]
        "fire_shield":
            detail = "%dd8 retaliation" % [2 if rank <= 2 else (3 if rank <= 4 else 4)]
        "immolation":
            detail = "%dd6 initial, %dd6 burn" % [8 if rank == 1 else (9 if rank <= 3 else 10), 4 if rank <= 2 else (5 if rank <= 4 else 6)]
        "meteor_swarm":
            detail = "%d meteors, 20d6 fire + 20d6 blunt" % [mini(rank, 4)]
    return "%s %d/5  %s  CD %ds%s" % [title, rank, detail, LEVELS[id], "  MASTERY: " + MASTERIES[id] if rank == 5 else ""]
