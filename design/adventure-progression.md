# Adventure progression (overhaul planned, not started)

Status: **being decided, nothing built yet.** This note records what has been decided, how it works today and the questions still open.

## Decided
- 2026-12-18: Adventure is **single player**. No ally bugs; you play one bug alone. (Arena keeps its allies.)
- 2026-12-18: **Beetle, Mantis and Pill Bug** are available from the start (the owner said "probably"); you choose one for the run. This replaces the earlier idea of only the Beetle. Spider and Dragonfly are unlocked later.
- 2026-12-18: You begin with **only your starting ability** (taken to be your bug's primary); everything else is gained during the Adventure.
  - Balance note, worked out from `data.gd` and not playtested: Ember Dart alone, if every shot lands, is about 5.5 damage a second (10.4 + 9 burn every 3.5 s). That is about a third of a full level 1 Beetle kit, so about a ninth of the old team of three. A Cinder Tick (20 HP) just survives one dart, a Slag Stag takes 5 and the Magma Scorpion 24.
  - The other two, worked out the same way with their damage stat: Thorn Shot (Mantis) about 5.0 a second and heals 2 a hit; Pebble Flick (Pill Bug) about 3.3 a second, the slowest opening, with 130 HP to make up for it.
- 2026-12-18: The opening is **slow on purpose**: a training ground where you learn one ability. Do not speed up Ember Dart or soften the Cinder Ticks to hurry it.
- 2026-12-18: A run is about **one hour** of content.
- 2026-12-18: The kind of world to aim for is Ravenswatch's: open areas to explore, with **points of interest that spawn at random**. **No timer.** (A reference for structure only; names, art, enemies and layouts stay our own.)
- 2026-12-18: **Every run starts fresh**, won or lost. No power carries over.
- 2026-12-18: The other starting bugs are **unlocked by things you do elsewhere in the game**. Which deeds unlock which bug is not decided.
- 2026-12-18: Each level offers **a pick of one from three**, but **not shown as cards**: it must be something that fits a game about bugs. See molting, next.
- 2026-12-18: Levelling up is **molting**. When XP fills, your shell cracks and glows; you keep fighting and molt when you choose. The game pauses and zooms in on your curled-up bug, three parts of its body swell and glow, and you pick which one grows (each ability slot already owns a body part). You burst out with that part visibly changed and leave your husk on the ground. Must work by tap, keyboard and controller.
- 2026-12-18: New parts **attach right away**; molting only grows what you have.
- 2026-12-18: Beating a rival bug does not always give that bug's part. Its own kind is **more likely**, but any kind can drop. Only a part of **its own kind** has a chance to come **upgraded** instead of base (beat a Spider: perhaps an upgraded Spider part).
- 2026-12-18: Picking a part **locks that slot for the rest of the run**. Only **special events** let you change a part. What those events are is not decided.
- 2026-12-18: Each bug will get **its own defensive ability** in place of the shared Ward. Designing them is **outside this topic** (another chat). For Adventure it means the defensive slot is a real pick like the others: six picks after the starting ability. Until those abilities exist, the Ward stands in.
- 2026-12-18: Beating a rival offers **three parts; you pick one**. They can be of **any bug type you have unlocked**. Adventure has no limit of three types per run (`Data.draw_pool` stays for Arena and Duel).
- 2026-12-18: **Limited second chances.** When you would die, you burst out of your shell: the husk drops and you crawl out with half your health. You start a run with one spare shell and can find another as a rare reward. With none left, the run ends.
- 2026-12-18: The first two region bosses each give a **cocoon**: after the fight you spin one and choose one of three **twists**, each changing how an ability you own works.

## Suggested, not decided
- Odds to start from: half the drops match the bug you beat, the other half are split evenly between the other unlocked kinds; a matching part is upgraded one time in four.
- Upgraded parts arrive at level 2 instead of 1.
- Drops are only for slots that are still empty. Once every slot is full, rivals give growth instead of parts.
- You can leave a part where it fell and come back for it.
- Call levels "instars" (the stages between molts).
- Twists belong to the type of ability, not to each ability, so about a dozen cover most. Ranged: split, pierce or bounce. Melee: all the way round, or twice. Movement: two uses in a row, or leaves something behind. Area: pulls in, or goes off again. The bug's look changes too.
- Three regions after a short training ground. The final boss ends the run, so its reward is a lasting one (such as unlocking a bug), not a twist.
- Build order: (1) a playable opening: choose one of three bugs, alone, primary only, empty slots, small camps in the Crossroads and Low Meadow, rivals that offer three parts, molting, the spare shell, the end of a run; (2) random points of interest; (3) regions, bosses and cocoons; (4) unlocks and special events.
- About 10 to 12 molts in an hour, enough to max two or three abilities but not all.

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
- How do you get the rest of your abilities: found in the world, chosen on level up, or both?
- Do you stay a Beetle and change part by part, or also unlock whole other bugs?
- How big should the first camps be for one bug with one ability, given that the opening should stay slow?
- What unlocks the Spider and the Dragonfly?
- Which points of interest are there, and how many does each run get?
- Should there be more than one boss, and does the Warren or other areas hold rewards?
- Does the saved format need to change, and what happens to existing saves (`Game.data.adventure`)?

## Constraints
- Tests: `--headless -- --adventuretest` must keep passing; update it with any change to saved data.
- The level-up menu is also used by controllers: every choice needs controller focus.
- Pace numbers live in `Data.PACE_*`; retune there, not per ability.
