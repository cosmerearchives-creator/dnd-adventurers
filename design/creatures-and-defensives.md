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
