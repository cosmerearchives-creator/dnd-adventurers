# Bending and the three computer tiers (2.0)

## Bending
- An attack bends one way, fixed when it starts: the bug holds left (counterclockwise) or right
  (clockwise) as it attacks, or neither. There is one strength and no steering after the shot has left.
  `Actor.curve_in` is -1, 0 or 1; the arena reads it when the attack is made (`Arena.bend_of`).
- Every shot and dash has a curve multiplier, as in MageQuit's spell pages. `Data.CURVE_BASE` is 1.6
  rad/s; `Data.curve_of(id)` is the multiplier: 1.5 for a standard shot (the old 2.4 rad/s), 2 for a
  dash, 0 for everything else (melee, novas, shields, ants that home on their own). Overrides live in
  `Data.CURVE` (Static's Arc Bolt 3, heavy rolling shots 1, Tidal Surge 0.25, Rhino Charge 1).
- MageQuit's own numbers, for reference when retuning (from each spell's wiki page): standard shots
  1.5; Flame Leap and North Pull 3; Somer Assault, Wormhole, Tow Vine and Jet Stream 2; Fissure 2.5;
  Bull Rush, Boomerang, Pet Rock 1; Chain Lightning 0.6; Tsunami 0.25; Spark 10 (an outlier).
- PC: hold Z (left) or C (right) as you attack. Controller: hold a trigger past half. Phone: two round
  bend buttons above Movement; tap one to switch that bend on, tap again for straight. An optional
  setting on the title screen (phones only), "Tilt to bend", bends by tilting the phone about 15 degrees
  either way. The tilt code is untested on a real phone.
- Controllers still only write `move`, `curve_in` and `casts`, so a network controller can send a bend.

## The three tiers (`Data.DIFFICULTY`, setting `Game.data.ai`, default Medium)
Allies and rivals both use the setting, in every mode including Adventure. Bosses with their own
behaviour (Orchid Mantis, Scorpion and so on) ignore it. Damage and recharge are the same on every
tier: the tiers differ only in how well the computer plays.
- **Easy** (tier 0): the computer as it was in 1.9 on Normal. No bending.
- **Medium** (tier 1): aimed at an average player, Zelda-style. It adds: choosing the foe worth hitting
  (near, hurt, already someone's target), standing where its kit works (hitters close in, shooters keep
  their gun's reach), retreating to a heal flower, spring or fruit when hurt, using the movement dash
  to run when hurt or to close on a foe. No bending.
- **Hard** (tier 2): meant to be a real challenge for a thinking player, without extra health or damage.
  Everything in Medium, plus: bending shots (it walks each candidate bend forward through the map the
  way the arena will fly it, `Brain.plan_bend` and `Brain._fly`: walls, rocks, high ground, gales that
  turn a shot and may turn it back on the shooter, friends in the way), not shooting a foe who is
  shielded, and circling to the side of the foe its friend is not on.
- Not built: tracking the player's cooldowns, baiting counters and dodge abilities, pushing foes
  into hazards on purpose. These are the next steps for Hard.

## Checks
- `--headless --fixed-fps 30 -- --curvetest`: the multipliers, a fixed turn, dashes bend, and that
  Hard plans a bend round a rock and counts a gale.
- `--headless --fixed-fps 30 -- --ladder 30 --pair=1,2`: mirror-kit duels between two tiers (0 Easy,
  1 Medium, 2 Hard). `--off=curve,shield,flank,target,stand,heal,dash` switches parts of the AI off to see what each is
  worth. Run several at once; the results are noisy under 30 duels each.
