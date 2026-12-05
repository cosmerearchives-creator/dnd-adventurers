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

Attack speed is Archer-only, not Wizard's or universal. Existing class actives remain: Wizard 4, Archer 5, Ice Witch 4, Wildheart 2. The five-active limit is a ceiling; fewer existing class lines are not automatically invented. Ice damage procs are batched every 0.1s instead of every render frame. Area shockwave effects cannot cause additional mastery shockwaves. No permanent progression, equipment saves, or Wildheart unlock rules are changed.
