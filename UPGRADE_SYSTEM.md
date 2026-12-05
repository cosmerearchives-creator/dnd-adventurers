# DnD Adventurers — finalized passive/active system

At most **five distinct passive upgrade lines** and **five distinct character-specific active lines** can be chosen per arena run. Upgrading an already selected line does not use an additional slot. After choosing five different passives, other passives disappear; the chosen ones may still advance. Each passive has five ranks with cumulative progress 10%, 25%, 45%, 70%, 100% of its maximum effect; rank V grants mastery.

| Passive | Rank V numeric | Rank V mastery |
|---|---|---|
| Attack Power | +50% damage | 50% chance to deal double damage |
| Movement Speed | +100% | Ignore enemy unit collision |
| Dodge Chance | +25% | 50% chance to heal for damage of dodged attack (after armor) |
| Critical Chance | +30% | Every fifth damaging hit is guaranteed critical |
| Critical Damage | +100 percentage points of critical multiplier (1.5× baseline to 2.5×) | Execute non-elite enemies left at/below 10% HP by crit |
| Maximum Health | +50% | Regenerate 1 HP/second |
| Armor | +20% reduction | Negate one hit per ten seconds |
| Experience Gain | +50% XP | 25% chance of an extra upgrade selection when leveling |
| Life Steal | 10% actual damage | Restore 2% of maximum HP on each kill |
| Area of Effect | +50% relevant areas | 25% chance of damage shockwave on kill |

Wizard and Archer now each have ten active abilities with five ranks per ability. Rank V is final. Only five distinct class actives and five distinct universal passives may be selected per run. Ice Witch retains four and Wildheart retains two legacy actives pending separate class planning. Ice damage procs are batched every 0.1s instead of every render frame. Area shockwave effects cannot cause additional mastery shockwaves. The run leveling system now follows official D&D XP thresholds and uncapped progression.


## Future feature — Character Hints (approved 2026-12-05)

Add a character-specific Hints section in a future update. Do not implement UI yet. Record suggested builds and synergy hints as each class is designed. Exact placement and presentation remain undecided.

### Wizard
- "Oil goes boom"

### Archer
| Build | Five recommended active abilities |
|---|---|
| Thornmaster | Ensnaring Strike, Hail of Thorns, Cordon of Arrows, Flame Arrows, Conjure Volley |
| Storm Archer | Lightning Arrow, Ensnaring Strike, Flame Arrows, Conjure Volley, Swift Quiver |
| Master Hunter | Hunter's Mark, Zephyr Strike, Swift Quiver, Lightning Arrow, Flame Arrows |
| Army Slayer | Conjure Barrage, Conjure Volley, Hail of Thorns, Hunter's Mark, Swift Quiver |

Other characters: hints TBD during class planning.

## v0.3.30 — three-minute arena and D&D progression (implemented)

- Arena survival duration: **180 seconds**. The first 120 seconds ramp smoothly from 35% to 100% of the previous normal one-minute spawn frequency. The final minute uses the original spawn rate by arena floor, with the original **3× rush during the final 15 seconds**. A spawn event remains two enemies. Skeletons can join after 90 seconds.
- Soul-fragment survival tiers: 1 at 60 seconds, 2 at 120 seconds, 3 at 180 seconds; completed rounds award 3 and unlock the next floor.
- Per-enemy XP gems carry a Challenge Rating, use a CR-specific color and award 2014/2024 D&D CR XP: CR ¼ = 50; CR 1 = 200. Green CR ¼ and purple CR 1 gems are live; other CRs have assigned colors and XP tables.
- Official cumulative level XP thresholds through level 20 (355,000 XP), then uncapped progression with each successive required increment increasing by 5,000 XP beyond level 20. A character's unspent XP carries over between level-ups.
- Every level: roll the class hit die and add current CON modifier; restore full health. Ability score improvement: +2 points at levels divisible by 5, except +4 at levels divisible by 20, free distribution and no score cap. Proficiency starts at +2 and increases every four levels indefinitely. After ten selected upgrade lines reach rank V, regular upgrade selections stop, but character-level improvements continue.
- Wizard: STR 8 / DEX 14 / CON 16 / INT 17 / WIS 12 / CHA 10, starting HP 9, AC 12. Archer: STR 10 / DEX 17 / CON 14 / INT 8 / WIS 16 / CHA 12, starting HP 12, AC 13. Both basic attacks have 0.5-second cooldowns, add their respective attack modifier and gain an additional damage die at each proficiency increase. Longbow 150-foot normal reach and 600-foot projectile maximum travel (straight, without homing). Wizard Chromatic Orb V occasionally chooses a non-fire damage type, with its oil synergy retained.
- Archer's ten Ranger-based active abilities, rank I–V and custom masteries are available: Ensnaring Strike, Hail of Thorns, Hunter's Mark, Zephyr Strike, Cordon of Arrows, Lightning Arrow, Conjure Barrage, Flame Arrows, Conjure Volley, Swift Quiver. They auto-cast according to spell-level cooldowns, interact through basic arrows and implement several rank-V cross-ability effects. **Art is currently temporary programmatic VFX**; dedicated models/animations remain future work.
- Ironhide Valkyrie: **CR 1, 200 XP, HP 33, AC 14, 25-foot base movement**, STR 14 / DEX 11 / CON 13 / INT 1 / WIS 3 / CHA 1. Ranged rock attack +4 to hit, **1d10+4 bludgeoning**, 50% piercing/slashing resistance, 200% bludgeoning damage received; other types deal normal damage. No additional Animated Armor immunities or multiattack are inferred.
- D&D baseline: combat uses AC for attack rolls. Damage type multipliers apply after hit resolution. Some real-time attack animations, cooldowns and spell masteries are deliberate top-down arcade adaptations. Ice Witch/Wildheart remain on their earlier class progressions pending separate review.
