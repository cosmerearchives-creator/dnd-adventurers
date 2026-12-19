# New creatures and per-bug defensive abilities

Branch: `creatures` (worktree `D:\Cinder Circle-creatures`, cut from `cinder-circle`). Status: defensives and the new pick order are built (not released); creatures still to do.

## Decided
- **Arena pick order (owner):** round 1 picks primary and movement; then one pick per round in the order secondary, melee, utility, defensive, ultimate (rounds 2-6); rounds 7-9 pick nothing. This means the arena no longer levels up repeat picks (max 3).
- Duel keeps its own draft and the shared Ward for now.
- Each bug gets its **own defensive ability**, and the defensive slot (slot 6) is **part of the draft pick**, like the other six slots. Today slot 6 is the shared Ward, fixed in every kit and never drafted.

## Open (not yet answered)
- New creatures: wild monsters, playable bugs, or both? Candidates already drawn on the title screen: ant, wasp, crab.
- The Adventure chat (`adventure-progression` branch) knows about this change and is building with it in mind. It edits the same files (`data.gd`, `bugs.gd`, `actor.gd`, `arena.gd`, `main.gd`), so keep this branch small; merge order still to be agreed when releasing.

## What exists already
- `Data.SLOTS = 7`; slot 6 is "Defensive"; `ELEMENTS[el].kit[6] = "ward"` for every element; one Ward ability (`kind: shield`, absorb 25, 3 s, cd 10).
- Controls, HUD bar, practice range row and the `shield` handling in `arena.gd` already treat slot 6 as a real slot.

## What has to change for a drafted defensive slot
1. **Data:** five new abilities (one per element) in slot 6; the Ward becomes just a fallback; `kit[6]` points at each element's own.
2. **Draft loops:** code assumes the draftable slots are `0..SLOTS-2` (`Data.SLOTS - 1` in `main.gd` x3, `arena.gd` x2, `hud.gd`). Change to include slot 6 where it is drafted, keep the HUD layout right.
3. **Arena order:** `Data.ARENA_PICKS = [0,1,2,3,4,5,0,1,2]` (nine rounds). Proposal: `[0,1,2,3,4,5,6,0,1]`, dropping the last melee repeat; or pick the defensive earlier, after the movement pick. To decide.
4. **Adventure and Duel:** `draft_order` is `[0..5]` in adventure, and the duel has its own two-per-round draft; add slot 6 to both. Adventure kits/levels arrays are already seven long.
5. **Parts:** each slot owns a bug part, and the defensive has none. Version 1: no part (effect only). Later: a shell/wing-case part for all five bugs in `bugs.gd`.
6. **Computer players:** `brain.gd` must know when to use each defensive.
7. **Demos:** `abilitydemo.gd` handles `shield` and `plate`; any new `kind` needs a case, or reuse the existing kinds with new fields so no art is needed.
8. **Tests:** drafttest, autotest, dueltest, adventuretest, spelltest, plus a check that every defensive can be cast and costs/cools down.

## Starting ideas for the five defensives (to tune)
- Beetle / Ember: a flame shell that absorbs a little and burns whoever hits you.
- Spider / Static: a static field that zaps attackers and drains a little of their next shot.
- Mantis / Bloom: a spore cloud that heals you and slows nearby foes.
- Dragonfly / Gale: a gust step, a quick sideways dodge that shoves nearby foes.
- Pill Bug / Burrow: curl up, immune and heavy but unable to move or attack for a moment (distinct from Harden, the utility).

## Creatures (waiting on answers)
- Wild monsters live in `Data.FOES` and are drawn in `bugs.gd` `draw_monster`; keys are unchanged from earlier theme names.
- A playable bug is a `PARTS` entry in `bugs.gd` with the same six parts, an element in `Data.ELEMENTS`, a `Data.BUGS` name and `Data.STATS`. That also means a sixth element, a draw pool change and its own kit of seven abilities.

## Ant (playable creature, in progress)
Identity: swarm tactics, many small helpers. Code key `ant`, shown as "Swarm" (name not final). Kept out of `Data.ELEMENT_ORDER` so it cannot be drawn into a run yet.

**Utility: Errand Ant (built, `errand_ant`, kind `errand`).** Summons an ant that is all ant except the claw: the claw is the summoner's melee part (a Mantis melee gives a Mantis claw). It walks to the nearest foe, uses the summoner's melee once (summoner's damage and level), then burrows away. Decided with the owner:
- Heals from the melee (Tendril Lash) go to the summoner.
- Count grows with ability level: 1, 2 at level 3, 3 at level 5 (placeholder, to revisit with the Adventure progression chat).
- If it reaches nothing it burrows away when its time (6 s) runs out. Cooldown is lower than other utilities (cd 7).
- The ant's own melee is not special.
- Foes cannot kill it, only knock it back, which eats its time. Area attacks and shoves do not damage it; it ignores pits and does not count for win/lose or the HUD.
- Code: `Arena._errand`, `Arena.burrow`, `Brain._errand`, `Bugs.errand_parts`, art case `errand`, demo case in `abilitydemo.gd`; `--headless -- --errandtest` checks it.

Still to do for the ant: the other six abilities (primary, secondary, melee, movement, defensive, ultimate), ant stats balance, adding it to the draw pool, and its picker/bug drawing as a player bug.

## Idea for the Adventure progression chat (from the owner)
A build around a high-damage ultimate: a modifier that raises the ultimate's damage but also its cooldown ("glass cannon ultimate"). Raised Claws' boss-counter cap is the damage of your ultimate, so this build also raises what a crab can throw back.

## Crab (built on `creatures`)
Element Tide (key `crab`). Identity: control and counter. Kit and rules are in AGENTS.md. Decisions from the owner for Raised Claws: one catch per cast; perfect window as proposed (0.17 s after a 0.25 s windup); everything can be negated, but strong boss attacks only hurt back on a perfect counter, capped at the catcher's ultimate damage.
Not done: the wasp; balance for all of ant and crab; Duel does not draft defensives yet; no phone performance check for The Swarm.

## Wasp (built on `creatures`)
Element Venom (key `wasp`), bug Wasp: focused on poison and stacking damage (owner's brief). Stacking venom is the one idea behind the whole kit; see AGENTS.md. Not done: balance, Duel defensives.
