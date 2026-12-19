# Adventure progression (overhaul planned, not started)

Status: **idea stage.** The owner wants to overhaul how Adventure progression works, but has not said how yet. This note records how it works today and the questions to settle first. Fill in the "Goals" section before changing code.

## How it works today
- Kills give XP (`Data` table by foe kind; rival wizards count as "wizard"). Needed XP per level is `Data.xp_to_next(level) = 30 + 20 * level`.
- Each level gives **one ability point**; the Magma Scorpion gives 2.
- Points are spent in the pause menu (`arena._adventure_menu`, `arena._spend`) to raise one of the six ability slots. Max ability level is `Data.MAX_LEVEL_ADVENTURE` = 5.
- A level above 1 gives +20% damage/healing and -6% recharge per level.
- Kits are fixed at the start of the run (the three-element draft). There is no way to change an ability during an Adventure.
- Saved in `Game.data.adventure`: `kits`, `levels`, `level`, `xp`, `points`, `pool`, `bases`, `world`.
- The pause menu shows a description and demonstration of the highlighted ability (`abilitydemo.gd`).

## Goals (to be filled in by the owner)
- What should feel different? (pace of power growth, choice, reward for exploring, ...)
- 

## Questions to settle
- Should progress come from more than kills (chests, camps cleared, areas found, the Burrow Warren)?
- Should points go to more than "+1 level on an ability" (new abilities, stat boosts, bug parts, passives)?
- Should you be able to swap or add abilities during the run, for example from chests or bosses?
- Do allies level up and get choices too, or follow the player?
- Should there be more than one boss, and does the Warren or other areas hold rewards?
- Does the saved format need to change, and what happens to existing saves (`Game.data.adventure`)?

## Constraints
- Tests: `--headless -- --adventuretest` must keep passing; update it with any change to saved data.
- The level-up menu is also used by controllers: every choice needs controller focus.
- Pace numbers live in `Data.PACE_*`; retune there, not per ability.
