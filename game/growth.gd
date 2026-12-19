extends RefCounted
## What molting does. Each of the seven body parts has one growth, with no highest level: the first
## molt in a part counts FIRST, every later one STEP, and at TRAIT molts the part gains something new.
## The counts live in adv.body and Actor.grown, by part; they are empty outside Adventure, so nothing
## here touches the other modes. Change the numbers here, not where they are used.

const PARTS := ["gun", "can", "melee", "leg", "pack", "head", "shell"]  # in slot order
const FIRST := 0.18
const STEP := 0.05
const LEG_FIRST := 0.08
const LEG_STEP := 0.02
const TRAIT := 3
const CAP := {"head": 0.9, "shell": 0.7}

const SMALL_HIT := 0.04     # a grown shell ignores blows below this share of full health
const FORCE_EVERY := 10.0   # how often the right claw hits twice as far
const FORCE_OPEN := 0.3     # everything one attack strikes is thrown, not just the first
const CLAW_SLOW := 4.2      # how long a left claw's blow slows for, before growth
const CRIPPLE := 1.25
const BLEED := 0.1          # the share of a blow that bleeds away each second
const BLEED_TIME := 3.0
const VENOM_TIME := 5.0
const MIX := 0.25           # what each further kind of wound adds to all of them
const SLAM := 0.02          # damage for how hard a foe is thrown against something
const SLAM_MOST := 40.0

const INFO := {
	"gun": ["Knockback", "+", "double shove every 10 s"],
	"can": ["Damage", "+", "double the first blow"],
	"melee": ["Melee slows, lasting", "+", "impair twice to cripple"],
	"leg": ["Walking speed", "+", "control wears off in half"],
	"pack": ["Hits bleed, lasting", "+", "wounds feed each other"],
	"head": ["Ultimate recharge", "-", "a second charge"],
	"shell": ["Damage taken", "-", "small hits do nothing"],
}
const MORE := {
	"gun": "Every 10 seconds, your next blow shoves twice as far.",
	"can": "Your first blow against an unhurt foe does double damage.",
	"melee": "Impair a foe that is already impaired and it is crippled: it takes a quarter more damage until that ends.",
	"leg": "Slows, roots and stuns wear off you in half the time.",
	"pack": "Hit a bleeding foe and the wound festers into venom. Each kind of wound on a foe makes the others hurt a quarter more.",
	"head": "Your ultimate holds a second charge.",
	"shell": "Blows under a twenty-fifth of your full health do nothing.",
}


## How much `n` molts in a part give, as a share.
static func share(part: String, n: int) -> float:
	if n <= 0:
		return 0.0
	var out: float = LEG_FIRST + LEG_STEP * (n - 1) if part == "leg" else FIRST + STEP * (n - 1)
	return minf(out, CAP.get(part, 99.0))


static func full(part: String, n: int) -> bool:
	return CAP.has(part) and share(part, n) >= CAP[part] - 0.001


## Who an attack is down to: an errand ant fights for the bug that sent it.
static func doer(a):
	return a.owner if a != null and a.kind == "errand" else a


static func count(a, part: String) -> int:
	var who = doer(a)
	return int(who.grown.get(part, 0)) if who != null else 0


static func of(a, part: String) -> float:
	return share(part, count(a, part))


static func has_trait(a, part: String) -> bool:
	return count(a, part) >= TRAIT


static func percent(part: String, n: int) -> String:
	return "%s%d%%" % [INFO[part][1], roundi(share(part, n) * 100.0)]


## What the next molt in a part gives, in two short lines (three cards must fit side by side).
static func gain(part: String, n: int) -> String:
	var line: String = "%s %s" % [INFO[part][0], percent(part, n + 1)]
	if n > 0:
		line = "%s %s to %s" % [INFO[part][0], percent(part, n).trim_suffix("%"), percent(part, n + 1)]
	if n + 1 < TRAIT:
		return "%s\nMolt %d: %s" % [line, TRAIT, INFO[part][2]]
	return "%s\n%s%s" % [line, "NEW: " if n + 1 == TRAIT else "", INFO[part][2]]


# ---------------------------------------------------------------- the player's blows

## A blow is about to land on `o`: returns [damage, shove] as the attacker's growth changes them.
static func blow(arena, o, dmg: float, kb: Vector2, from) -> Array:
	var who = doer(from)
	if who == null or who.grown.is_empty() or o.team == who.team:
		return [dmg, kb]
	if has_trait(who, "can") and dmg > 0.0 and o.hp >= o.max_hp - 0.01:
		dmg *= 2.0
		arena._ring(o.pos, o.radius + 20.0, Color(1.0, 0.95, 0.7))
	# Only a shove away from the bug: one that drags a foe in must not fling it past.
	if kb.length() > 60.0 and kb.dot(o.pos - from.pos) >= 0.0:
		kb *= 1.0 + of(who, "gun")
		if has_trait(who, "gun"):
			if who.force_t <= 0.0:
				who.force_t = FORCE_EVERY
				who.force_open = FORCE_OPEN
				arena._ring(o.pos, o.radius + 34.0, Color(1.0, 0.7, 0.3))
				arena.shake = maxf(arena.shake, 7.0)
			if who.force_open > 0.0:
				kb *= 2.0
	return [dmg, kb]


## A blow has landed for `dmg`: it bleeds, and festers if it was bleeding already.
static func wound(arena, o, dmg: float, from) -> void:
	var who = doer(from)
	if who == null or count(who, "pack") <= 0 or o.team == who.team or not o.alive or dmg < 0.5:
		return
	if has_trait(who, "pack"):
		o.festers = true
		if o.bleed_t > 0.0:
			arena.envenom(o, 1.0, who)
	o.bleed_dps = maxf(o.bleed_dps if o.bleed_t > 0.0 else 0.0, dmg * BLEED)
	o.bleed_t = maxf(o.bleed_t, BLEED_TIME * (1.0 + of(who, "pack")))


## How much harder every wound on a foe hurts for the others on it.
static func mix(a) -> float:
	if not a.festers:
		return 1.0
	var kinds := int(a.burn_t > 0.0) + int(a.venom_t > 0.0 and a.venom > 0.0) + int(a.bleed_t > 0.0)
	return 1.0 + MIX * maxi(0, kinds - 1)


## How much longer this bug's lasting harm goes on for.
static func linger(a) -> float:
	return 1.0 + of(a, "pack")


# ---------------------------------------------------------------- the ultimate's second charge

## Only fills while the first charge is ready: one at a time.
static func charge(arena, a, delta: float) -> void:
	var slot: int = arena.Data.ULTIMATE
	if not has_trait(a, "head") or a.spells[slot] == "" or a.spare:
		return
	if a.spare_t < 0.0:
		a.spare_t = arena.recharge(a, slot)
	if a.cds[slot] <= 0.0:
		a.spare_t -= delta
		if a.spare_t <= 0.0:
			a.spare = true
			arena._ring(a.pos, a.radius + 24.0, Color(1.0, 0.9, 0.4))


## How long the ultimate must wait after being used.
static func spend(arena, a, whole: float) -> float:
	if not has_trait(a, "head"):
		return whole
	if a.spare:
		a.spare = false
		a.spare_t = whole
		return 0.6
	var left: float = whole if a.spare_t < 0.0 else minf(a.spare_t, whole)
	a.spare_t = whole
	return maxf(left, 0.6)
