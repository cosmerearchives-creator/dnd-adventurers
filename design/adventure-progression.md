# Adventure progression (overhaul under way)

Status: **the opening and the first large world, the Bloom, are built** (2026-12-18, branch `adventure-progression`). Its sites are drawn at random each run and the new points of interest are in. The Bloom's landmark, the Hungry Garden, is in (2026-12-19). Its boss, the Orchid Mantis, is in too. The cocoons and the other worlds are still to come. Rules live in `game/run.gd`.

## Decided
- 2026-12-18: Adventure is **single player**. No ally bugs; you play one bug alone. (Arena keeps its allies.)
- 2026-12-18: **Beetle, Mantis and Pill Bug** are available from the start (the owner said "probably"); you choose one for the run. This replaces the earlier idea of only the Beetle. Spider and Dragonfly are unlocked later.
- 2026-12-18: You begin with **only your starting ability** (taken to be your bug's primary); everything else is gained during the Adventure.
  - Since 2026-12-19 (version 1.8.1) the Beetle and the Mantis have new kits: Dung Pellet (a heavy shove) and Scythe Flick (goes through foes, no healing). None of the three starters heals by its own abilities now. The two notes below are about the old kits.
  - Balance note, worked out from `data.gd` and not playtested: Ember Dart alone, if every shot lands, is about 5.5 damage a second (10.4 + 9 burn every 3.5 s). That is about a third of a full level 1 Beetle kit, so about a ninth of the old team of three. A Cinder Tick (20 HP) just survives one dart, a Slag Stag takes 5 and the Magma Scorpion 24.
  - The other two, worked out the same way with their damage stat: Thorn Shot (Mantis) about 5.0 a second and heals 2 a hit; Pebble Flick (Pill Bug) about 3.3 a second, the slowest opening, with 130 HP to make up for it.
- 2026-12-18: The opening is **slow on purpose**: a training ground where you learn one ability. Do not speed up Ember Dart or soften the Cinder Ticks to hurry it.
- 2026-12-18: A run is about **one hour** of content.
- 2026-12-18: The kind of world to aim for is Ravenswatch's: open areas to explore, with **points of interest that spawn at random**. **No timer.** (A reference for structure only; names, art, enemies and layouts stay our own.)
- 2026-12-18: **Every run starts fresh**, won or lost. No power carries over.
- 2026-12-18: The other starting bugs are **unlocked by things you do elsewhere in the game**. Which deeds unlock which bug is not decided.
- 2026-12-18: Each level offers **a pick of one from three**, but **not shown as cards**: it must be something that fits a game about bugs. See molting, next.
- 2026-12-18: Levelling up is **molting**. When XP fills, your shell cracks and glows; you keep fighting and molt when you choose. The game pauses and zooms in on your curled-up bug, three parts of its body swell and glow, and you pick which one grows (each ability slot already owns a body part). You burst out with that part visibly changed and leave your husk on the ground. Must work by tap, keyboard and controller.
- 2026-12-18: New parts **attach right away**. (Molting used to grow only what you have; since 2026-12-19 it can grow any part, see "Molting, reworked".)
- 2026-12-18: Beating a rival bug does not always give that bug's part. Its own kind is **more likely**, but any kind can drop. Only a part of **its own kind** has a chance to come **upgraded** instead of base (beat a Spider: perhaps an upgraded Spider part).
- 2026-12-18: Picking a part **locks that slot for the rest of the run**. Only **special events** let you change a part. What those events are is not decided.
- 2026-12-18: Each bug will get **its own defensive ability** in place of the shared Ward. Designing them is **outside this topic** (another chat). For Adventure it means the defensive slot is a real pick like the others: six picks after the starting ability. Until those abilities exist, the Ward stands in.
- 2026-12-18: Beating a rival offers **three parts; you pick one**. They can be of **any bug type you have unlocked**. Adventure has no limit of three types per run (`Data.draw_pool` stays for Arena and Duel).
- 2026-12-18: **Limited second chances.** When you would die, you burst out of your shell: the husk drops and you crawl out with half your health. You start a run with one spare shell and can find another as a rare reward. With none left, the run ends.
- 2026-12-18: The first two region bosses each give a **cocoon**: after the fight you spin one and choose one of three **twists**, each changing how an ability you own works.
- 2026-12-18: **Large open worlds replace the linked square areas.** A run goes through **three worlds, one per stage**, each a single large map you explore freely. Places like today's square areas become **points of interest** inside it. This replaces the earlier screen-by-screen layout.
- 2026-12-18: The ideal is **a world for each bug type** (Ember, Static, Bloom, Gale, Burrow). Five worlds exist and a run visits three: the Bloom, then two drawn at random (confirmed 2026-12-19).
- 2026-12-18: **Molting was too quick** (three molts in the lower area). The Low Meadow and the Warren together now give one.

- 2026-12-18: The owner is **happy with the Bloom**: its size and layout are the base. The same is planned for each bug type.

- 2026-12-18: Merged with the creatures work. Each bug's **own defensive** is now a part like any other: rivals drop it, it can come upgraded, and the Molting Stone can change it. The Ward no longer turns up.

### Molting, reworked (decided 2026-12-19)
The aim: **focus and define a build**. This replaces the ability levels molting used to give (+20% damage, -6% recharge, 5 levels at most) and the 12% health for a grown shell.
- About **18 molts a run, six a world**. No single small area should give several.
- Each molt offers **three random parts of the seven**, all as likely. "This is meant to be a roguelike experience": nothing is guaranteed, and closing the screen changes nothing. Rerolls are **earned and rare**.
- The **first molt in a part gives 18%, every later one 5%**, added up (legs 8% and 2%). The **third** brings a trait. **No highest level.** Caps: ultimate recharge 90%, shell 70%.

| Part | Grows | Trait at the third molt |
|---|---|---|
| Head | ultimate recharge | a second charge |
| Shell | less damage taken | small hits do nothing |
| Right claw | knockback | every 10 s the next attack shoves double |
| Left claw | melee slows foes, and everything that impairs lasts longer | impairing a foe already impaired cripples it: 25% more damage until that ends |
| Legs | walking speed | control wears off in half the time |
| Abdomen | hits bleed, and damage over time lasts longer | different kinds of wound on one foe feed each other |
| Back gland | all damage | the first hit on an unhurt foe does double |

- The **head is offered from the first molt**, ultimate or not ("risk vs reward"). Ultimates are held back until **the second world, which always offers one**.
- Foes and bosses are **hurt when thrown against rocks and walls**, so knockback is worth having where there are no pits.
- Rivals give abilities; an upgraded part is the only way one ability gets stronger by itself.
- The shape of a run: **build** your body (first world), **strengthen** it (second), **make it strange** (third). Agreed as a direction, not built: once you are full, second-world rivals offer one of three of your own parts to strengthen instead of 40 XP, favouring the beaten rival's kind; third-world rivals offer twists (needs more than today's ten).

How it was built (`game/growth.gd` holds every number), chosen while building and easy to change:
- The first molt costs 45 XP, every later one 110, 135 or 140 by world (`Run.need`). Clearing everything gives about seven a world, a thorough visit five to six (measured over 20 layouts).
- The reroll is **royal jelly**: one in ten Old Husks holds one, and the Trader Snail gives two for its usual price. It offers three parts not in the last three.
- The left claw's slow lasts 4.2 s before growth, so that a second melee blow can cripple. It slows bosses, which shrug off roots; a root from a grown left claw slows a boss for half as long. Staying in one web or pool does not count as impairing twice.
- A bleeding wound is 10% of the blow each second for 3 s. At the third molt, hitting a bleeding foe also gives it a stack of venom, so there are two kinds to feed each other with any kit: 25% more for each further kind.
- A small hit is one under 4% of your full health. Being thrown against something does 2% of the shove, 40 at most.
- The second ultimate charge fills only while the first is ready.
- Errand Ants carry their sender's growth. Parts stop getting bigger on screen after five molts.

To watch when people play it:
- **It may be too easy** (the owner's concern; to be dealt with when the time comes). The computer as a Beetle, now with five molts at the Orchid Mantis and eleven at a second boss, won 7 of 8 against the Orchid Mantis, 8 of 8 against the Emperor, 6 of 8 against the Antlion, 5 of 8 against the Cicada and 4 of 8 against the Scorpion. With three and six old molts it was 6 of 6, 5 of 6, 3 of 6, 3 of 9 and 3 of 6. Few runs, and it picks its growth at random, which a person will not.
- Whether molting feels too quick.
- A build without the back gland against third-world foes, who have 1.8 times the health.
- A second charge may skip a boss's stages. If so, give bosses more health rather than take the trait away.
- The left claw can keep a boss slowed almost all the time.

## Suggested, not decided
- World size: 7200 x 4800 to start, 16 of today's areas. Crossing it takes about 45 s on foot (an area is about 11 s). About 20 minutes a world.
- Each world: a fixed start, a boss lair, one landmark of its own, and about 12 sites of which each run fills 8 or 9 at random from a pool. Small wandering camps between them. The map uncovers as you explore.
- The boss lair opens after a few major points of interest, in any order, instead of after two keys.
- The first world of a run is always gentle, whichever it is: foes scale with the stage, not the world.
- Points of interest for any world: Rival's Nest (rival, three parts), Old Husk (a giant shed shell; a little XP or a rare spare shell, sometimes something living in it), Nectar Well (heals once), Sealed Egg (defend it through waves, then it hatches a reward), Molting Stone (swap one locked part: a special event), Wandering Trader Snail (give health for a part or growth), Burrow (a hazard course with guards, like the Warren), Swarm Mound (keeps making Ticks until broken).
- One landmark per world: Bloom, a carnivorous flower garden; Ember, a lava flow that rises and falls; Static, a storm pylon field to switch on in order; Gale, wind bridges between floating rocks; Burrow, the Warren.
- Build order for this: (1) one large world that scrolls, with routes, minimap and saving, using today's areas as its sites; (2) random sites and the new points of interest; (3) a boss and the passage to a second world; (4) the remaining worlds.
- What has to change: `world.gd` `HALF`, doors and area keys; the route grid in `maps.gd` (`extent` 27 x 17 cells, rebuilt over every feature) must be built in pieces; drawing and foes far from the player must be skipped; the minimap and saved progress go from areas to sites.
- Odds to start from: half the drops match the bug you beat, the other half are split evenly between the other unlocked kinds; a matching part is upgraded one time in four.
- Upgraded parts arrive at level 2 instead of 1.
- Drops are only for slots that are still empty. Once every slot is full, rivals give growth instead of parts.
- You can leave a part where it fell and come back for it.
- Call levels "instars" (the stages between molts).
- Twists belong to the type of ability, not to each ability, so about a dozen cover most. Ranged: split, pierce or bounce. Melee: all the way round, or twice. Movement: two uses in a row, or leaves something behind. Area: pulls in, or goes off again. The bug's look changes too.
- Three regions after a short training ground. The final boss ends the run, so its reward is a lasting one (such as unlocking a bug), not a twist.
- Build order: (1) a playable opening: choose one of three bugs, alone, primary only, empty slots, small camps in the Crossroads and Low Meadow, rivals that offer three parts, molting, the spare shell, the end of a run; (2) random points of interest; (3) regions, bosses and cocoons; (4) unlocks and special events.

## Built so far
- `game/run.gd`: the run itself (fresh start, drops, molting, spare shell, saving). `game/molt.gd`: the molt screen. `game/partpicker.gd`: the choice of three parts.
- **The Bloom** (`game/world.gd`): 7200 x 4800, 17 sites. Always in the same place: Crossroads, Low Meadow, the Hungry Garden, the Warren's burrow, the den. Drawn each run: five of eight big sites (Whisper Woods, Old Tree Glade, Long Ledge, Stone Ring, Windy Downs, Bramble Hollow, Sealed Egg, Swarm Mound) and, for the small places, three Rival's Nests, Dew Pond and three of Nectar Well, Old Husk, Trader Snail and Molting Stone. Small camps and scenery differ too. Walking round every site without a fight takes about four and a half minutes.
- Every big site but Whisper Woods gives a petal, and so does the Warren; three petals open the den. At least six can be won in every run. The den is the Orchid Bower.
- **The Hungry Garden** (2026-12-19, `game/garden.gd`), the Bloom's landmark, always in the middle of the map. Three plants that eat anyone. Flytrap: shuts 0.68 s after you step on it (the Pill Bug just walks across; a Tick on your heels does not) or 0.32 s after a foe does, bites a foe for 24 (a Tick's whole health) or you for 14%, and holds it. Sundew: slows, and catches shots that fly in from outside. Pitcher: a slippery rim; foes shoved in are gone, you are spat out 15% poorer. Wild bugs walk onto traps and sundews without a thought, but only a shove gets them into a pitcher. Three foes eaten (or finished off while a trap holds them) open the great flower: three parts and a petal. With no foes left near it, its scent draws two Ticks at a time, worth no XP, so you cannot be shut out.
- **Nectar Well**: heals you fully, once. **Old Husk**: 15% a spare shell, 40% four Ticks burst out, 10% royal jelly, 35% 25 XP. **Swarm Mound**: sends out a Tick every 5.5 s, 4 at most, worth no XP; break it. **Sealed Egg**: touch it, then guard it through three waves; it gives parts and a petal. If it breaks it is lost; if you go away you can start again.
- **Trader Snail**: one trade, for a lasting 10% of your full health: three parts to choose from, a molt, or two helpings of royal jelly. (Lasting, because health alone is free at a spring.) **Molting Stone**: changes one part, your first ability included, into another unlocked bug's; it stays upgraded if it was.
- The webs round the start are gone: you may go anywhere from the beginning.
- The map uncovers as you explore; major sites and the den show on it from the start.
- Foes give up a chase 900 from home. Camps you leave far behind rest and heal.
- Hiding (the Mantis's Leaf Mimic, 2026-12-19): sleeping foes do not wake for a leaf until it is within 95, and foes that were after you go and search where they last saw you (`Actor.seen`, `Brain.search_spot`). Leaves on the ground hide you from waking foes the same way, but do not stop sleepers from waking.
- Static Flats, Broken Circuit and Cinder Pass are kept in `SITES` for later worlds and are not in the game at the moment.
- Saved in `Game.data.adventure` with `v: 6`. Runs from before the new molting are not continued.

Chosen while building, easy to change:
- Every slot full: a rival is worth 40 XP instead.
- Molting heals 20% and needs no waking foe within 520. The part choices do not change if you back out.
- Two old ability point chests (Static Flats, the Warren) now hold a choice of parts; the one in Cinder Pass holds a spare shell.
- Health is saved, so leaving and coming back does not heal you.

The Burrow Warren (2026-12-18, the owner found it far too easy for its reward): the entrance is calm so you can always leave; eleven holes on alternating sides of the winds must be steered between, and each fall costs 18% health and sends you underground; a Slag Stag and two Bile Bugs guard the chest, which stays shut until they are dead. `--warrentest` proves the slowest bug can get through and measures how hard it is.

Known gaps:
- Computer-steered bugs very rarely (2 walks in about 1000) get stuck beside the Long Ledge's east ramp. Not yet traced.
- The camps beyond the Low Meadow were sized for one bug by judgement only; nobody has played them through yet.
- Computer-played Low Meadow (`--openingtest`, 12 runs each, never stopping to heal): in the large world Beetle clears it 12 times, Mantis 11, Pill Bug 8. A Mantis thorn does 19.5 to a Tick's 20 health.
- With the 1.8.1 kits, fewer runs: Beetle 9 of 10, Mantis 14 of 16, Pill Bug 13 of 22. The Pill Bug is still the hardest start.

The Orchid Mantis (built 2026-12-19, `game/orchid.gd`), the Bloom's boss, in the Orchid Bower (area `den`). Beating her ends the run for now. The Magma Scorpion's den is kept in `World.SCORPION_DEN` for the Ember world.
1. Hiding: one flower among five, hers swaying against the wind. Strike hers and she reels for 2.6 s (blows land 1.5 times as hard); strike a false one and she answers with petals from where she is; come within 112 and she strikes. After being found she makes two attacks, then hides again.
2. From 65% health: marked lunges, fans and rings of petals. The flytraps open, and a lunge over one holds her 3.2 s (again 1.5 times); that trap then rests 9 s. The two sundews catch petals.
3. From 25%: three lunges in a row, and the false flowers sprout again and bite.
- You can walk out of the bower mid-fight (she is then fresh when you return), but her blows cannot throw you out.
- 460 health. The computer, with five parts, three molts and a spare shell, won 14 of 24, in about 100 s. It guesses at flowers, which a person need not, and it does not try to use the traps.

The cocoon (built 2026-12-19, `game/cocoon.gd`, `game/twist.gd`). It stands in the bower once she falls. It offers three twists, for different abilities where you own enough; the choice is saved at once, heals you fully and takes you to the next world. You can walk away and come back, but not go back to the Bloom afterwards: parts left on the ground there are lost.
- Shots: Splitting (two side shots at half strength), Bouncing (on to a second foe, 0.7), Returning (comes back, 0.6). Melee: Sweeping (all the way round), Twofold (a second blow, 0.6). Movement: Doubled (a second use within 2.5 s), Bursting (the place you left goes off). Bursts round you: Gathering (reaches 1.35 times as far and drags foes in), Echoing (again after 0.8 s, 0.6). Defensives: Rupturing (bursts when it ends or breaks).
- Abilities that fit no type (Leaf Mimic, Web Trap, Burrow Burst and so on) are not offered.
- A twisted part is wound in silk with coloured beads. The Molting Stone keeps a twist only if the new ability is of the same type.

The Cinderlands (world `ember`, first simple version, built with the cocoon): the Bloom's shape the other way round, starting at the Ashen Gate, with the Lava Tide fixed in the middle, its own four big sites (Cinder Pass, the Vent Field, the Broken Bridge, the Ash Drift) and two of the Bloom's in every run, lava pools and vents. Three embers open the Scorpion's Den in the north-west; beating the Magma Scorpion ends the run. Foes have 1.4 times the health and do 1.2 times the damage (`Run.FOE_HEALTH`, `FOE_DAMAGE`). With five parts, six molts and a twist the computer beat the Scorpion 11 times in 12.

Built 2026-12-19, the Lava Tide and the Ember Moth:
- The Lava Tide (`tide.gd`, the Cinderlands' landmark): a wide basin that floods every 40 s. 4 s of trembling ground, 3 s for the lava to spread from the middle to the rim, 8 s full, 3 s to drain, then 22 s dry. Twelve stones round the rim light one by one as the next tide nears. Three raised islands with ramps stay dry; the lower half of each ramp floods. The chest is at the lowest point and gives an ember and a spare shell once its three camps are beaten. The camps sleep above the lava, so it does not do your fighting for you, but foes lured into the basin burn.
- The Ember Moth (foe `emoth`, only in the Cinderlands): keeps its distance, over lava and pits if it likes, then swoops over where you were and leaves a trail of dust that burns after half a second. Being close when it swoops is your chance to hit it. 26 health before the world's scaling, quick and frail.

Built 2026-12-19, the Cinderlands' own sites. All are major (an ember each) and in every run:
- The Vent Field: 24 vents in six columns that erupt one column a second, west to east, every 7 s. Walk behind the wave and you cross unburnt; the ground between four vents never burns. Two Moths hover over the chest in the middle, so you fight them inside the field. Gives experience.
- The Broken Bridge: an island in a lava river too wide to wade. The south bridge is three slabs, each of which cracks when stepped on, sinks after 0.9 s and is back 4 s later: keep walking. The north bridge has lost its middle and costs some health, or a dash. Bile Bugs spit from the island. Gives a part.
- The Ash Drift: looks deserted. Four Ticks lie buried round the chest and eight more in three of the six other drifts, different ones each run. Twitching feelers give them away; come within 125 and they burst out together. Ash slows everyone but Ticks. Gives experience.

Built 2026-12-19, the rest of the worlds. A run is now three worlds long: the Bloom, then two of the Cinderlands, the Hollows, the Windshelf and the Humming Yard, drawn by the run's seed (`Run.draw_worlds`). The owner confirmed the random draw on 2026-12-19. Foes have 1.4 and then 1.8 times their health, and hit 1.2 and 1.35 times as hard. The first two bosses leave cocoons; beating the third wins.

Every boss has an opening, when blows land 1.5 times as hard, and changes at about 65% and 30% health:
- The Magma Scorpion (Cinderlands, `scorpion.gd`): her tail stabs a marked spot. If it misses, it sticks for 2.8 s. Later she stabs two and three times running and only the last sticks, and the ground splits from her claws. Her den floods from the edges at each change.
- The Antlion (Hollows, `antlion.gd`): dives, hunts you as a ripple, bursts up under you. Near a stone pillar it falls on her and dazes her. Then a funnel that drags you in, and at the end a falling roof.
- The Emperor Dragonfly (Windshelf, `emperor.gd`): dashes along marked lines and blows a gale towards the drop; stand behind a stone. Each bout ends with it landing to rest.
- The Thunder Cicada (Humming Yard, `cicada.gd`): lit pylons feed it and blows barely count. Touch every lit pylon and it falls silent for 6 s. Two pylons, then three, then four joined by lightning. Its song is a ring with one gap.

The Hollows (Burrow; world `hollows`, geodes). Landmark: the Breathing Hall, whose raised middle has no ramp: stand on a stone and be lifted. Not the Warren, which already belongs to the Bloom. Also the Falling Roof (stones fall where you are, on your foes too), the Splitting Floor (strips open in turn) and Boulder Run. Foe: the Mole Cricket, out of reach while it digs.
The Windshelf (Gale; `windshelf`, feathers). Landmark: the Wind Bridges, which carry you over the drop and stop now and then. Also the Narrow Way, the Updrafts and Whirlwind Court. Foe: the Gale Lacewing, whose gust hurts little and throws far. Falls cost health here; they do not kill as on the Arena's sky maps.
The Humming Yard (Static; `yard`, sparks). Landmark: the Pylon Choir, four pylons to touch in the order they flash. Also Static Flats, Broken Circuit and the Coil Garden. Foe: the Click Beetle, which leaps and stuns.
Each shares the Bloom's smaller sites and draws three of its big ones.

The computer, as a Beetle with five parts, wins 6 of 6 against the Orchid Mantis, 5 of 6 against the Emperor, 3 of 6 against the Scorpion and against the Antlion, and 3 of 9 against the Cicada, where it is slow to reach the pylons. No person has played these yet.

Still to come:
- Beating the Scorpion for the first time unlocks the Moth as a starting bug. Not built yet.


## Questions to settle
- What unlocks the other eight bugs (Moth, Cicada, Spider, Dragonfly, Firefly, Ant, Crab, Wasp)?
- Besides the Molting Stone, which special events can change a locked part?
- Should the Pill Bug's opening be eased?

## Constraints
- Tests: `--headless -- --adventuretest` must keep passing; update it with any change to saved data.
- The molt and part screens are also used by controllers: every choice needs controller focus.
- Pace numbers live in `Data.PACE_*`; retune there, not per ability.
