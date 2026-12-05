extends RefCounted
## Ranger-inspired ten-ability archer system. Auto-casts with D&D-like saves and damage.
const IDS := ["ensnaring_strike", "hail_of_thorns", "hunters_mark", "zephyr_strike",
    "cordon_of_arrows", "lightning_arrow", "conjure_barrage", "flame_arrows",
    "conjure_volley", "swift_quiver"]
const NAMES := {
    "ensnaring_strike": "Ensnaring Strike",
    "hail_of_thorns": "Hail of Thorns",
    "hunters_mark": "Hunter's Mark",
    "zephyr_strike": "Zephyr Strike",
    "cordon_of_arrows": "Cordon of Arrows",
    "lightning_arrow": "Lightning Arrow",
    "conjure_barrage": "Conjure Barrage",
    "flame_arrows": "Flame Arrows",
    "conjure_volley": "Conjure Volley",
    "swift_quiver": "Swift Quiver"
}
const LEVELS := {
    "ensnaring_strike": 1, "hail_of_thorns": 1, "hunters_mark": 1,
    "zephyr_strike": 1, "cordon_of_arrows": 2, "lightning_arrow": 3,
    "conjure_barrage": 3, "flame_arrows": 3, "conjure_volley": 5, "swift_quiver": 5
}
const MASTERIES := {
    "ensnaring_strike": "Spreading Thorns", "hail_of_thorns": "Echo Burst",
    "hunters_mark": "Relentless Hunter", "zephyr_strike": "Ghoststep",
    "cordon_of_arrows": "Final Detonation", "lightning_arrow": "Chain Storm",
    "conjure_barrage": "Cyclone Barrage", "flame_arrows": "Lingering Flames",
    "conjure_volley": "Triple Volley", "swift_quiver": "Wild Magic Volley"
}
static func rank_label(id: String, rank: int) -> String:
    var desc := ""
    match id:
        "ensnaring_strike": desc = "%dd6 piercing/second, restrained" % rank
        "hail_of_thorns": desc = "%dd10, 5-ft burst" % rank
        "hunters_mark": desc = "+%dd6 force vs marked" % rank
        "zephyr_strike": desc = "+%dd8 force, brief speed boost" % rank
        "cordon_of_arrows": desc = "%d arrows, 1d6 each" % (2 + 2 * rank)
        "lightning_arrow": desc = "%dd8 hit, %dd8 area" % [3 + rank, 1 + rank]
        "conjure_barrage": desc = "%dd8 in 60-ft cone" % (3 + 2 * rank)
        "flame_arrows": desc = "%d flaming arrows, +%dd6" % [10 + 2 * rank, rank]
        "conjure_volley": desc = "%dd8 over 40-ft area" % (6 + 2 * rank)
        "swift_quiver": desc = "%d extra half-damage arrows" % (rank + 1)
    return "%s %d/5  %s  CD %ds%s" % [
        NAMES[id], rank, desc, LEVELS[id],
        "  MASTERY: " + MASTERIES[id] if rank == 5 else ""]
