extends RefCounted
## Elements, abilities, foes and rounds. Tune balance here.
## Every wizard has the same seven slots; an element fills six of them and everyone shares the shield.

const SLOT_NAMES := ["Primary", "Secondary", "Melee", "Movement", "Utility", "Ultimate", "Defensive"]
const PRIMARY := 0
const SECONDARY := 1
const MELEE := 2
const MOVEMENT := 3
const UTILITY := 4
const ULTIMATE := 5
const SHIELD := 6
const SLOTS := 7

const ELEMENTS := {
	"fire": {"name": "Ember", "color": Color(1.0, 0.5, 0.2), "tag": "Damage over time. Everything it touches keeps burning.",
		"kit": ["ember_dart", "fireball", "cinder_lash", "flame_dash", "smolder_aura", "pyre_nova", "scorch_shell"]},
	"grass": {"name": "Ambush", "color": Color(0.45, 0.85, 0.4), "tag": "Heavy hits from the leaves. Vanish, then strike.",
		"kit": ["scythe_flick", "crescent_cut", "raptor_strike", "pounce", "leaf_mimic", "death_spin", "raised_scythes"]},
	"beetle": {"name": "Charge", "color": Color(0.8, 0.55, 0.25), "tag": "Heavy and unstoppable. Horn, shell and a long charge.",
		"kit": ["dung_pellet", "dung_roller", "horn_toss", "rhino_charge", "wing_flare", "titan_slam", "hard_elytra"]},
	"spider": {"name": "Silk", "color": Color(0.82, 0.86, 0.95), "tag": "Webs that slow and bind, and a bite that drains.",
		"kit": ["silk_shot", "web_snare", "fang_bite", "web_swing", "web_trap", "silk_cocoon", "sticky_silk"]},
	"firefly": {"name": "Glow", "color": Color(0.85, 0.95, 0.35), "tag": "Heals you and your allies while it hurts the other side.",
		"kit": ["thorn_shot", "seed_bomb", "vine_whip", "vine_vault", "bloom", "overgrowth", "spore_cloak"]},
	"plasma": {"name": "Static", "color": Color(0.7, 0.55, 1.0), "tag": "Wild damage. A hit might tickle or might flatten.",
		"kit": ["arc_bolt", "plasma_orb", "static_slash", "phase_step", "ion_burst", "plasma_lance", "static_veil"]},
	"air": {"name": "Gale", "color": Color(0.45, 0.9, 0.95), "tag": "Little damage, big shoves. Light on bad ground, and quick to get back from over the edge.",
		"kit": ["needle_gust", "cyclone", "wing_buffet", "slipstream", "wing_storm", "tornado", "gust_veil"]},
	"wasp": {"name": "Venom", "color": Color(0.95, 0.78, 0.15), "tag": "Fast and fragile. Stings stack venom that eats a foe away.",
		"kit": ["stinger_dart", "venom_barb", "sting", "dive_strike", "toxic_cloud", "lethal_dose", "wing_blur"]},
	"crab": {"name": "Tide", "color": Color(0.3, 0.55, 1.0), "tag": "Grabs, holds and counters. Catches attacks and throws them back.",
		"kit": ["brine_spray", "clamp_throw", "crushing_pinch", "sidestep", "tide_pool", "tidal_surge", "raised_claws"]},
	"ant": {"name": "Swarm", "color": Color(0.85, 0.3, 0.22), "tag": "Many small helpers that run in, strike and are gone.",
		"kit": ["scout_ants", "marching_column", "pincer_snap", "scatter", "errand_ant", "the_swarm", "ant_ring"]},
	"earth": {"name": "Burrow", "color": Color(0.78, 0.62, 0.4), "tag": "Slow and tough. Hits like a landslide and will not be shoved around.",
		"kit": ["pebble_flick", "boulder_toss", "shell_bash", "roll", "harden", "quake", "curl_up"]},
}
const ELEMENT_ORDER := ["fire", "plasma", "grass", "air", "earth", "ant", "crab", "wasp", "firefly", "beetle", "spider"]

# lo/hi: damage range (a roll between them). burn: [damage per second, seconds].
# Distances are in game units; the arena is 345 from the middle to the lava.
const ABILITIES := {
	# ---- Rare: in no element's kit, won at the end of the Great Wilds (endgame.gd)
	"mantid_dance": {"slot": 2, "el": "grass", "name": "Orchid Dance", "kind": "melee", "cd": 1.4, "lo": 15.0, "hi": 17.0, "kb": 320.0, "range": 125.0, "execute": 1.5, "rare": true,
		"desc": "Rare. A wide, long cut that bites far harder into the badly hurt."},
	"thousand_march": {"slot": 3, "el": "earth", "name": "Thousand March", "kind": "dash", "cd": 7.0, "dist": 360.0, "steady": true, "ram": {"lo": 18.0, "hi": 18.0, "kb": 560.0}, "rare": true,
		"desc": "Rare. A very long charge that nothing stops."},
	"moonfall": {"slot": 5, "el": "firefly", "name": "Moonfall", "kind": "nova", "cd": 42.0, "lo": 34.0, "hi": 44.0, "kb": 720.0, "range": 330.0, "rare": true,
		"desc": "Rare. The false moon's light, brought down all round you."},
	"rot_lance": {"slot": 1, "el": "wasp", "name": "Warden's Lance", "kind": "shot", "cd": 5.0, "lo": 12.0, "hi": 12.0, "kb": 260.0, "speed": 520.0, "range": 600.0, "r": 13.0, "venom": 3, "pierce": true, "rare": true,
		"desc": "Rare. A long barb that passes through everything, leaving venom behind."},
	"crown_ward": {"slot": 6, "el": "beetle", "name": "Crown Ward", "kind": "shield", "cd": 14.0, "time": 3.5, "absorb": 40.0, "thorns": 14.0, "rare": true,
		"desc": "Rare. The Matriarch's own shell: a deep shield that cuts whoever strikes it."},
	# ---- Fire
	"ember_dart": {"slot": 0, "el": "fire", "name": "Ember Dart", "kind": "shot", "cd": 0.9, "lo": 4.0, "hi": 4.0, "kb": 160.0, "speed": 560.0, "range": 480.0, "r": 9.0, "burn": [2.7, 3.0],
		"desc": "A fast dart that sets the target alight."},
	"fireball": {"slot": 1, "el": "fire", "name": "Fireball", "kind": "shot", "cd": 5.0, "lo": 8.0, "hi": 8.0, "kb": 520.0, "speed": 400.0, "range": 520.0, "r": 15.0, "blast": 80.0, "burn": [3.6, 4.0],
		"desc": "Slow. Explodes on the first foe and ignites everyone in the blast."},
	"cinder_lash": {"slot": 2, "el": "fire", "name": "Cinder Lash", "kind": "melee", "cd": 1.4, "lo": 8.0, "hi": 8.0, "kb": 260.0, "range": 90.0, "burn": [2.7, 3.0],
		"desc": "A close sweep in front of you. Ignites."},
	"flame_dash": {"slot": 3, "el": "fire", "name": "Cinder Skitter", "kind": "dash", "cd": 6.0, "dist": 220.0, "trail": "fire",
		"desc": "Dash forward, leaving a trail of fire that burns anyone crossing it."},
	"smolder_aura": {"slot": 4, "el": "fire", "name": "Smolder Aura", "kind": "aura", "cd": 10.0, "time": 4.0, "range": 90.0, "burn": [4.5, 2.0],
		"desc": "A ring of flame follows you for four seconds and ignites anyone it touches."},
	"pyre_nova": {"slot": 5, "el": "fire", "name": "Pyre Nova", "kind": "nova", "cd": 45.0, "lo": 10.0, "hi": 10.0, "kb": 700.0, "range": 300.0, "burn": [5.4, 5.0],
		"desc": "A huge wave of fire out from you. Heavy shove and a long burn."},
	# ---- Grass
	"thorn_shot": {"slot": 0, "el": "firefly", "name": "Glow Mote", "kind": "shot", "cd": 1.0, "lo": 6.0, "hi": 6.0, "kb": 160.0, "speed": 520.0, "range": 460.0, "r": 9.0, "heal_self": 2.0,
		"desc": "A fast mote of light. Heals you a little when it lands."},
	"seed_bomb": {"slot": 1, "el": "firefly", "name": "Lantern Seed", "kind": "shot", "cd": 6.0, "lo": 12.0, "hi": 12.0, "kb": 200.0, "speed": 380.0, "range": 480.0, "r": 13.0, "seed": 70.0,
		"desc": "A slow glowing seed that leaves a patch: foes slow and scratch, allies heal."},
	"vine_whip": {"slot": 2, "el": "firefly", "name": "Glimmer Tap", "kind": "melee", "cd": 1.4, "lo": 9.0, "hi": 9.0, "kb": 200.0, "range": 110.0, "heal_self": 4.0,
		"desc": "A close tap of light. Heals you for each foe it hits."},
	"vine_vault": {"slot": 3, "el": "firefly", "name": "Lightstep", "kind": "dash", "cd": 6.0, "dist": 200.0, "heal_start": 5.0, "heal_range": 120.0,
		"desc": "Float forward. A burst of light heals allies where you started."},
	"bloom": {"slot": 4, "el": "firefly", "name": "Radiance", "kind": "pulse", "cd": 10.0, "lo": 6.0, "hi": 6.0, "kb": 120.0, "range": 170.0, "heal": 15.0,
		"desc": "A pulse around you. Heals you and allies, hurts foes."},
	"overgrowth": {"slot": 5, "el": "firefly", "name": "Daybreak", "kind": "field", "cd": 45.0, "time": 5.0, "range": 220.0, "dps": 6.0, "hps": 8.0,
		"desc": "For five seconds the light around you heals allies and slows foes."},
	# ---- Beetle (Charge): the bruiser. Big shoves, a long charge and a thick shell.
	"dung_pellet": {"slot": 0, "el": "beetle", "name": "Dung Pellet", "travel": "lob", "kind": "shot", "cd": 1.0, "lo": 7.0, "hi": 7.0, "kb": 256.0, "speed": 480.0, "range": 420.0, "r": 12.0,
		"desc": "A hard rolled pellet that hits with a heavy shove."},
	"dung_roller": {"slot": 1, "el": "beetle", "name": "Dung Roller", "travel": "roll", "kind": "shot", "cd": 7.0, "lo": 16.0, "hi": 16.0, "kb": 520.0, "speed": 250.0, "range": 480.0, "r": 30.0, "pierce": true,
		"desc": "A huge ball you roll slowly forward. It flattens everything in its way and shoves it far."},
	"horn_toss": {"slot": 2, "el": "beetle", "name": "Horn Toss", "kind": "melee", "cd": 1.5, "lo": 13.0, "hi": 13.0, "kb": 600.0, "range": 100.0,
		"desc": "Hook a foe on your horn and fling it away."},
	"rhino_charge": {"slot": 3, "el": "beetle", "name": "Rhino Charge", "kind": "dash", "cd": 7.0, "dist": 320.0, "steady": true, "ram": {"lo": 14.0, "hi": 14.0, "kb": 520.0},
		"desc": "A long charge head down. Nothing stops you, and every foe in the way is thrown aside."},
	"wing_flare": {"slot": 4, "el": "beetle", "name": "Wing-Case Flare", "kind": "pulse", "cd": 10.0, "lo": 4.0, "hi": 4.0, "kb": 600.0, "range": 190.0,
		"desc": "Fling your wing cases wide. A pulse that blows everything near you away."},
	"titan_slam": {"slot": 5, "el": "beetle", "name": "Titan Slam", "kind": "nova", "cd": 45.0, "lo": 22.0, "hi": 28.0, "kb": 760.0, "range": 280.0,
		"desc": "Rear up and crash down. A huge shockwave that hurts and hurls everything around you."},
	"hard_elytra": {"slot": 6, "el": "beetle", "name": "Hardened Elytra", "kind": "shield", "cd": 13.0, "time": 3.5, "absorb": 32.0, "thorns": 8.0,
		"desc": "Close your wing cases. A thick shell that soaks a great deal and jabs back."},
	# ---- Spider (Silk): binds and drains.
	"silk_shot": {"slot": 0, "el": "spider", "name": "Silk Shot", "kind": "shot", "cd": 1.0, "lo": 6.5, "hi": 6.5, "kb": 90.0, "speed": 560.0, "range": 460.0, "r": 8.0, "slow": 0.96,
		"desc": "A thread of silk. Whatever it hits is slowed for a moment."},
	"web_snare": {"slot": 1, "el": "spider", "name": "Web Snare", "kind": "shot", "cd": 7.0, "lo": 8.0, "hi": 8.0, "kb": 40.0, "speed": 420.0, "range": 480.0, "r": 18.0, "root": 1.68,
		"desc": "A sticky net that pins a foe in place for over a second."},
	"fang_bite": {"slot": 2, "el": "spider", "name": "Fang Bite", "kind": "melee", "cd": 1.3, "lo": 10.0, "hi": 10.0, "kb": 140.0, "range": 85.0, "heal_self": 6.0,
		"desc": "A quick bite that drains: you heal for each foe you bite."},
	"web_swing": {"slot": 3, "el": "spider", "name": "Web Swing", "kind": "dash", "cd": 6.0, "dist": 300.0, "haste": 1.0,
		"desc": "Fling a line and swing across the arena, then keep running faster for a moment."},
	"web_trap": {"slot": 4, "el": "spider", "name": "Web Trap", "kind": "web", "cd": 13.0, "time": 6.0, "range": 140.0, "r": 114.0,
		"desc": "Spin a web on the ground ahead. Foes caught in it are slowed to a crawl."},
	"silk_cocoon": {"slot": 5, "el": "spider", "name": "Silk Cocoon", "kind": "cocoon", "cd": 45.0, "range": 320.0, "lo": 12.0, "hi": 12.0, "kb": 60.0, "root": 2.64,
		"desc": "Wrap every foe near you in silk: they are bound in place for over two seconds."},
	"sticky_silk": {"slot": 6, "el": "spider", "name": "Sticky Silk", "kind": "shield", "cd": 12.0, "time": 3.0, "absorb": 20.0, "snare": 1.0,
		"desc": "A silk coat that soaks damage and pins whoever strikes you."},
	# ---- Mantis (Ambush): the heavy hitter; the healing moved to the firefly.
	"scythe_flick": {"slot": 0, "el": "grass", "name": "Scythe Flick", "kind": "shot", "cd": 1.0, "lo": 8.0, "hi": 8.0, "kb": 180.0, "speed": 640.0, "range": 380.0, "r": 9.0, "pierce": true,
		"desc": "A quick flick of the forelegs sends a blade of air through everything ahead."},
	"crescent_cut": {"slot": 1, "el": "grass", "name": "Crescent Cut", "kind": "shot", "cd": 6.0, "lo": 24.0, "hi": 24.0, "kb": 320.0, "speed": 480.0, "range": 340.0, "r": 46.0, "wave": true, "pierce": true,
		"desc": "A wide crescent that cuts clean through every foe in its path."},
	"raptor_strike": {"slot": 2, "el": "grass", "name": "Raptor Strike", "kind": "melee", "cd": 1.4, "lo": 15.0, "hi": 15.0, "kb": 220.0, "range": 105.0, "execute": 0.6,
		"desc": "A scythe strike that hits hard, and 60% harder against foes below two fifths of their health."},
	"pounce": {"slot": 3, "el": "grass", "name": "Pounce", "travel": "leap", "kind": "dash", "cd": 6.0, "dist": 260.0, "steady": true, "ram": {"lo": 12.0, "hi": 12.0, "kb": 380.0},
		"desc": "Spring at your prey. Nothing knocks you off course, and every foe you land on is struck."},
	"leaf_mimic": {"slot": 4, "el": "grass", "name": "Leaf Mimic", "kind": "cloak", "cd": 14.0, "time": 4.0,
		"desc": "Turn into a leaf: foes lose track of you. Your next attack out of hiding hits 60% harder."},
	"death_spin": {"slot": 5, "el": "grass", "name": "Death Spin", "kind": "nova", "cd": 45.0, "lo": 40.0, "hi": 55.0, "kb": 500.0, "range": 230.0,
		"desc": "Spin with both scythes out. Everything close to you is cut deep and thrown back."},
	"raised_scythes": {"slot": 6, "el": "grass", "name": "Raised Scythes", "kind": "shield", "cd": 14.0, "time": 3.0, "absorb": 20.0, "thorns": 18.0,
		"desc": "Hold your scythes up in prayer. They soak damage and cut whoever strikes you."},
	# ---- Plasma
	"arc_bolt": {"slot": 0, "el": "plasma", "name": "Arc Bolt", "kind": "shot", "cd": 0.7, "lo": 3.5, "hi": 14.0, "kb": 200.0, "speed": 900.0, "range": 520.0, "r": 8.0,
		"desc": "A very fast bolt. Damage swings wildly."},
	"plasma_orb": {"slot": 1, "el": "plasma", "name": "Plasma Orb", "kind": "shot", "cd": 5.0, "lo": 10.0, "hi": 40.0, "kb": 400.0, "speed": 380.0, "range": 520.0, "r": 14.0, "blast": 60.0,
		"desc": "A slow orb that bursts on the first foe. Damage swings wildly."},
	"static_slash": {"slot": 2, "el": "plasma", "name": "Static Slash", "kind": "melee", "cd": 1.2, "lo": 6.0, "hi": 24.0, "kb": 240.0, "range": 90.0,
		"desc": "A close slash. Damage swings wildly."},
	"phase_step": {"slot": 3, "el": "plasma", "name": "Phase Step", "kind": "teleport", "cd": 5.0, "dist": 200.0, "lo": 2.5, "hi": 10.0, "kb": 300.0, "range": 80.0,
		"desc": "Teleport forward. Foes where you land get zapped."},
	"ion_burst": {"slot": 4, "el": "plasma", "name": "Ion Burst", "kind": "pulse", "cd": 10.0, "lo": 3.75, "hi": 15.0, "kb": 350.0, "range": 150.0,
		"desc": "A ring of lightning around you. Damage swings wildly."},
	"plasma_lance": {"slot": 5, "el": "plasma", "name": "Plasma Lance", "kind": "beam", "cd": 45.0, "lo": 17.5, "hi": 70.0, "kb": 800.0, "range": 700.0, "r": 22.0,
		"desc": "A piercing beam. Damage swings wildly."},
	# ---- Air
	"needle_gust": {"slot": 0, "el": "air", "name": "Needle Gust", "kind": "shot", "cd": 0.64, "lo": 3.0, "hi": 3.0, "kb": 337.5, "speed": 700.0, "range": 470.0, "r": 9.0,
		"desc": "A quick puff that barely hurts and shoves well."},
	"cyclone": {"slot": 1, "el": "air", "name": "Cyclone", "kind": "shot", "cd": 4.4, "lo": 6.0, "hi": 6.0, "kb": 729.0, "speed": 360.0, "range": 500.0, "r": 15.0, "blast": 95.0,
		"desc": "A slow ball of wind that bursts wide and throws everyone back."},
	"wing_buffet": {"slot": 2, "el": "air", "name": "Wing Buffet", "kind": "melee", "cd": 1.12, "lo": 6.0, "hi": 6.0, "kb": 607.5, "range": 100.0,
		"desc": "A slap of the wings. A very hard shove up close."},
	"slipstream": {"slot": 3, "el": "air", "name": "Slipstream", "kind": "dash", "cd": 4.0, "dist": 250.0, "steady": true, "haste": 1.5,
		"desc": "A long dart that nothing can knock off course, then a burst of speed."},
	"wing_storm": {"slot": 4, "el": "air", "name": "Wing Storm", "kind": "pulse", "cd": 8.0, "lo": 4.0, "hi": 4.0, "kb": 702.0, "range": 150.0, "reflect": true,
		"desc": "A blast of wind all round you. Throws back foes and their shots."},
	"tornado": {"slot": 5, "el": "air", "name": "Tornado", "kind": "twister", "cd": 36.0, "time": 3.5, "speed": 120.0, "range": 115.0, "dps": 6.0, "lo": 12.0, "hi": 12.0, "kb": 1026.0,
		"desc": "A whirlwind that drifts ahead, drags foes in, then flings them out."},
	# ---- Earth
	"pebble_flick": {"slot": 0, "el": "earth", "name": "Pebble Flick", "kind": "shot", "cd": 1.0, "lo": 5.0, "hi": 5.0, "kb": 170.0, "speed": 560.0, "range": 440.0, "r": 10.0,
		"desc": "A flicked stone. Steady damage."},
	"boulder_toss": {"slot": 1, "el": "earth", "name": "Boulder Toss", "kind": "shot", "cd": 5.5, "lo": 14.0, "hi": 14.0, "kb": 420.0, "speed": 320.0, "range": 460.0, "r": 17.0, "blast": 70.0,
		"desc": "A slow boulder that breaks on the first foe and hurts all around it."},
	"shell_bash": {"slot": 2, "el": "earth", "name": "Shell Bash", "kind": "melee", "cd": 1.5, "lo": 11.0, "hi": 11.0, "kb": 380.0, "range": 85.0,
		"desc": "A heavy close blow. The hardest melee there is."},
	"roll": {"slot": 3, "el": "earth", "name": "Roll", "kind": "dash", "cd": 6.0, "dist": 240.0, "steady": true, "ram": {"lo": 6.0, "hi": 6.0, "kb": 460.0},
		"desc": "Curl up and roll. Nothing can stop you, and whoever you hit is knocked aside."},
	"harden": {"slot": 4, "el": "earth", "name": "Harden", "kind": "plate", "cd": 10.0, "time": 3.0, "range": 150.0, "taken": 0.5, "shove": 0.35,
		"desc": "Harden your shell for three seconds: half damage, and hardly any shoving."},
	"quake": {"slot": 5, "el": "earth", "name": "Burrow Burst", "kind": "quake", "cd": 45.0, "lo": 14.0, "hi": 14.0, "kb": 620.0, "range": 330.0, "r": 80.0,
		"desc": "The ground bursts in three rolling blows ahead of you, each one nearer the end of its warning."},
	# ---- Everyone
	# ---- Wasp (Venom): every sting stacks venom (up to 5, each stack hurts over time for 5 s).
	"stinger_dart": {"slot": 0, "el": "wasp", "name": "Stinger Dart", "travel": "flat", "kind": "shot", "cd": 0.9, "lo": 3.0, "hi": 3.0, "kb": 80.0, "speed": 600.0, "range": 460.0, "r": 7.0, "venom": 1,
		"desc": "A very fast dart. Each one adds a stack of venom."},
	"venom_barb": {"slot": 1, "el": "wasp", "name": "Venom Barb", "kind": "shot", "cd": 5.0, "lo": 5.0, "hi": 5.0, "kb": 200.0, "speed": 380.0, "range": 520.0, "r": 11.0, "venom": 3,
		"desc": "A slow barb that adds three stacks of venom at once."},
	"sting": {"slot": 2, "el": "wasp", "name": "Sting", "kind": "melee", "cd": 1.4, "lo": 8.0, "hi": 8.0, "kb": 150.0, "range": 80.0, "venom": 2, "per_stack": 2.0,
		"desc": "A stab that hits harder for every stack of venom already in the foe."},
	"dive_strike": {"slot": 3, "el": "wasp", "name": "Dive Strike", "kind": "dash", "cd": 6.0, "dist": 230.0, "steady": true, "ram": {"lo": 5.0, "hi": 5.0, "kb": 300.0, "venom": 2},
		"desc": "Dive through whoever is ahead. Nothing knocks you off course, and each foe hit is stung twice."},
	"toxic_cloud": {"slot": 4, "el": "wasp", "name": "Toxic Cloud", "travel": "settle", "kind": "cloud", "cd": 12.0, "time": 5.0, "range": 110.0, "r": 85.0,
		"desc": "A cloud that adds a stack of venom every moment to each foe standing in it."},
	"lethal_dose": {"slot": 5, "el": "wasp", "name": "Lethal Dose", "kind": "dose", "cd": 45.0, "range": 340.0, "lo": 10.0, "hi": 10.0, "kb": 120.0, "stacks": 5, "per_stack": 3.0,
		"desc": "Every foe near you is stung to the full five stacks of venom and takes a burst for each stack."},
	"wing_blur": {"slot": 6, "el": "wasp", "name": "Wing Blur", "kind": "dodge", "cd": 10.0, "time": 0.8,
		"desc": "Blur your wings for under a second. Nothing can touch you, and you slip away fast."},
	# ---- Crab (Tide): grabs, holds, strafes and counters.
	"brine_spray": {"slot": 0, "el": "crab", "name": "Brine Spray", "kind": "shot", "cd": 0.9, "lo": 3.0, "hi": 3.0, "kb": 100.0, "speed": 520.0, "range": 250.0, "r": 6.0, "fan": 3, "slow": 0.6,
		"desc": "A short fan of three droplets that slow whoever they hit. Best up close."},
	"clamp_throw": {"slot": 1, "el": "crab", "name": "Clamp Throw", "kind": "shot", "cd": 5.0, "lo": 6.0, "hi": 6.0, "kb": -650.0, "speed": 520.0, "range": 480.0, "r": 12.0,
		"desc": "Hurls a claw that clamps the first foe and drags it to you."},
	"crushing_pinch": {"slot": 2, "el": "crab", "name": "Crushing Pinch", "kind": "melee", "cd": 1.4, "lo": 11.0, "hi": 11.0, "kb": 120.0, "range": 85.0, "root": 0.8, "crack": true,
		"desc": "A heavy bite that roots the foe and cracks shields and ant rings."},
	"sidestep": {"slot": 3, "el": "crab", "name": "Sidestep", "kind": "dash", "cd": 5.0, "dist": 170.0, "side": true,
		"desc": "Scuttle sideways, left or right as you push. You keep facing the same way."},
	"tide_pool": {"slot": 4, "el": "crab", "name": "Tide Pool", "kind": "pool", "cd": 10.0, "time": 6.0, "range": 110.0, "r": 90.0,
		"desc": "A pool that slows foes standing in it and speeds you and your allies up."},
	"tidal_surge": {"slot": 5, "el": "crab", "name": "Tidal Surge", "travel": "wave", "kind": "shot", "cd": 45.0, "lo": 14.0, "hi": 14.0, "kb": 900.0, "speed": 400.0, "range": 620.0, "r": 70.0, "wave": true, "pierce": true,
		"desc": "A wide wave rolls ahead and sweeps every foe along with it."},
	"raised_claws": {"slot": 6, "el": "crab", "name": "Raised Claws", "kind": "counter", "cd": 10.0, "wind": 0.25, "window": 0.17, "hold": 1.2,
		"desc": "Raise your claws, then catch the next attack and throw it back. Catch it right as the claws come up and the recharge resets."},
	# ---- Ant. Most of its attacks are small ants that run (and curve) towards a foe and bite once.
	"scout_ants": {"slot": 0, "el": "ant", "name": "Scout Ants", "kind": "shot", "cd": 0.9, "lo": 2.7, "hi": 2.7, "kb": 90.0, "speed": 300.0, "range": 420.0, "r": 7.0, "ants": 2, "home": 2.4,
		"desc": "Sends two ants that run at the nearest foe and bite."},
	"marching_column": {"slot": 1, "el": "ant", "name": "Marching Column", "kind": "shot", "cd": 5.0, "lo": 3.15, "hi": 3.15, "kb": 150.0, "speed": 340.0, "range": 540.0, "r": 8.0, "ants": 6, "column": true, "home": 1.6,
		"desc": "Six ants in a line march ahead. Each one bites whoever it meets."},
	"pincer_snap": {"slot": 2, "el": "ant", "name": "Pincer Snap", "kind": "melee", "cd": 1.4, "lo": 9.0, "hi": 9.0, "kb": 200.0, "range": 85.0, "mark": 4.0,
		"desc": "A hard bite. The foe is marked: your ants chase it first and everything hurts it more."},
	"scatter": {"slot": 3, "el": "ant", "name": "Scatter", "kind": "dash", "cd": 6.0, "dist": 210.0, "leave": 3, "lo": 2.7, "hi": 2.7, "kb": 90.0, "speed": 300.0, "range": 360.0, "r": 7.0, "home": 3.0,
		"desc": "Skitter forward. Three ants spill out where you started and go for the nearest foe."},
	"the_swarm": {"slot": 5, "el": "ant", "name": "The Swarm", "kind": "swarm", "cd": 45.0, "time": 6.0, "lo": 2.25, "hi": 2.25, "kb": 110.0, "speed": 320.0, "range": 380.0, "r": 7.0, "home": 3.0,
		"desc": "For six seconds a flood of ants pours out of you and hunts everything nearby."},
	"ant_ring": {"slot": 6, "el": "ant", "name": "Ant Ring", "kind": "ringguard", "cd": 12.0, "time": 7.0, "count": 8, "ant_hp": 5.0,
		"desc": "A ring of ants circles you. Each soaks a few hits where it stands, leaving holes as they fall."},
	# Summons an ant dressed in the summoner's melee part. It walks to the nearest foe, uses that
	# melee once and burrows away; it cannot be hurt, only knocked about, and leaves after `time` s.
	"errand_ant": {"slot": 4, "el": "ant", "name": "Errand Ant", "kind": "errand", "cd": 9.0, "time": 6.0, "speed": 250.0, "range": 600.0,
		"desc": "Sends an ant wearing your melee claw to the nearest foe. It strikes once, then burrows away."},
	# ---- Defensive: each bug has its own. All are shields (`absorb` for `time` s) with one twist:
	# `thorns` hurts whoever strikes it, `heal` mends the caster, `push` shoves foes near it
	# ([range, shove]), `slow` is how long the caster is slowed by the weight of it.
	"scorch_shell": {"slot": 6, "el": "fire", "name": "Scorch Shell", "kind": "shield", "cd": 11.0, "time": 3.0, "absorb": 18.0, "thorns": 6.0,
		"desc": "A shell of flame that soaks damage and scorches anything that strikes it."},
	"spore_cloak": {"slot": 6, "el": "firefly", "name": "Glow Cloak", "kind": "shield", "cd": 12.0, "time": 3.0, "absorb": 14.0, "heal": 14.0,
		"desc": "A cloak of light that soaks damage and mends you as it forms."},
	"static_veil": {"slot": 6, "el": "plasma", "name": "Static Veil", "kind": "shield", "cd": 10.0, "time": 2.5, "absorb": 14.0, "thorns": 12.0,
		"desc": "A crackling veil. Soaks a little, but whoever hits it is zapped hard."},
	"gust_veil": {"slot": 6, "el": "air", "name": "Gust Veil", "kind": "shield", "cd": 8.0, "time": 2.5, "absorb": 12.0, "push": [150.0, 702.0],
		"desc": "A whirl of wind that throws nearby foes back, then shields you for a moment."},
	"curl_up": {"slot": 6, "el": "earth", "name": "Curl Up", "kind": "shield", "cd": 14.0, "time": 3.0, "absorb": 45.0, "slow": 3.0,
		"desc": "Curl into your shell and soak a huge amount of damage, but you walk slowly."},
	"ward": {"slot": 6, "el": "", "name": "Ward", "kind": "shield", "cd": 10.0, "time": 3.0, "absorb": 25.0,
		"desc": "A shield that soaks a good deal of damage and cannot be shoved, for three seconds."},
}

const WIZARD_HP := 100.0

# Bending. A shot or dash leaves bending one way (a bug holds left or right as it attacks, or
# neither) and keeps that bend for its whole flight. A bend of 1 turns 1.6 radians a second; each
# ability has a multiplier on that, in the spirit of MageQuit's curve multipliers. Standard shots
# are 1.5 (2.4 rad/s, as bending always was), dashes 2, and anything not named and not a shot or
# a dash does not bend. Retune these, not each ability.
const CURVE_BASE := 1.6
const CURVE := {
	"arc_bolt": 3.0,        # Static's quick bolt: the light, zippy one
	"plasma_orb": 1.0, "boulder_toss": 1.0, "dung_roller": 1.0, "crescent_cut": 1.0,
	"tidal_surge": 0.25,    # a wide wall of water barely turns
	"scout_ants": 0.0, "marching_column": 0.0,   # ants home on their own
	"rhino_charge": 1.0, "roll": 1.0, "pounce": 1.5,
}


static func curve_of(id: String) -> float:
	if CURVE.has(id):
		return CURVE[id]
	var ab: Dictionary = ABILITIES.get(id, {})
	match ab.get("kind", ""):
		"shot":
			return 1.5
		"dash":
			return 2.0
	return 0.0

# How clever computer wizards are (rivals, and your allies too): `tier` 0 is the old Normal and
# plays as the computer always has; 1 adds sense (who to hit, where to stand, when to heal and
# run) and 2 adds reading the field (bending shots round and along the terrain, shields, flanking).
# Damage and recharge are the same on every setting. `aim` is the rival's skill in a duel,
# `arena_aim` scales the arena rivals' own, `skill_bonus` is added to every wizard's skill.
const DIFFICULTY := [
	{"name": "Easy", "aim": 0.42, "arena_aim": 0.8, "tier": 0, "skill_bonus": 0.0},
	{"name": "Medium", "aim": 0.58, "arena_aim": 0.9, "tier": 1, "skill_bonus": 0.08},
	{"name": "Hard", "aim": 0.85, "arena_aim": 1.0, "tier": 2, "skill_bonus": 0.2},
]

# What each kind of bug is good at. A bug's stats are the average over its six swappable
# parts, so every part you take pulls you a little towards the bug it came from.
const BASE_SPEED := 175.0
const STATS := {
	"fire": {"hp": 90.0, "speed": 195.0, "damage": 1.0},    # moth: light and quick, burns do the work
	"plasma": {"hp": 90.0, "speed": 195.0, "damage": 1.0},   # cicada: wild damage
	"beetle": {"hp": 110.0, "speed": 160.0, "damage": 1.1},   # beetle: a bruiser
	"spider": {"hp": 95.0, "speed": 205.0, "damage": 1.0925},   # spider: quick, binds and drains
	"grass": {"hp": 90.0, "speed": 175.0, "damage": 1.07},   # mantis: hits hard
	"firefly": {"hp": 100.0, "speed": 190.0, "damage": 0.8},   # firefly: the healer hits lightly
	"air": {"hp": 95.0, "speed": 220.0, "damage": 1.02},    # dragonfly: fast and light
	"earth": {"hp": 130.0, "speed": 150.0, "damage": 1.0},    # pill bug: tough and slow
	"wasp": {"hp": 85.0, "speed": 215.0, "damage": 1.0},     # wasp: fast and fragile, venom does the rest
	"crab": {"hp": 115.0, "speed": 165.0, "damage": 1.05},   # crab: sturdy, hits hard up close
	"ant": {"hp": 80.0, "speed": 200.0, "damage": 0.9},      # ant: fast and fragile, its helpers do the work
}
const BUG_RADIUS := 20.0
## The bug that goes with each element, and the body part each ability slot owns.
const BUGS := {"fire": "Moth", "plasma": "Cicada", "grass": "Mantis", "air": "Dragonfly", "earth": "Pill Bug", "ant": "Ant", "crab": "Crab", "wasp": "Wasp", "firefly": "Firefly", "beetle": "Beetle", "spider": "Spider"}
const PART_NAMES := ["right claw", "back gland", "left claw", "legs", "abdomen", "head", "shell"]
const MAX_LEVEL_ARENA := 3
const MAX_LEVEL_ADVENTURE := 5
const STARTERS := ["beetle", "grass", "earth"]  # the bugs Adventure offers before any are unlocked
## What the team races for before each round: round 1 takes primary and movement, then one slot a
## round up to the ultimate, and the last rounds pick nothing.
const ARENA_PICKS := [[0, 3], [1], [2], [4], [6], [5], [], [], []]
## Experience for a kill, by foe kind ("wizard" for rival wizards).
const XP := {
	"bark_skitter":5, "sap_weevil":8, "spore_mite":5, "timber_borer":22, "thousandfoot":180,
	"leaf_nipper":4, "thorn_archer":7, "nectar_bee":4, "bark_stag":18,
	"coal_flea":4, "cinder_mortar":7, "bellows_beetle":4, "kiln_scarab":18,
	"flint_mite":4, "shale_slinger":7, "clay_mason":4, "boulder_weevil":18,
	"kite_skater":4, "gust_gnat":7, "tailwind_midge":4, "storm_horn":18,
	"spark_hopper":4, "arc_cicada":7, "relay_drone":4, "thunder_scarab":18,
	"thread_hunter":4, "net_caster":7, "silk_nurse":4, "loom_widow":18,
	"sand_flea":4, "foam_shrimp":7, "pearl_tender":4,
	"wick_skipper":4, "lantern_fly":7, "dew_mender":4, "bog_lantern":18,
	"spur_beetle":4, "flint_bomber":7, "horn_caller":4, "ram_stag":18,
	"jaw_ant":4, "resin_ant":7, "honey_ant":4, "gate_soldier":18,
	"thorn_mite":4, "barb_wasp":7, "balm_wasp":4, "crown_hornet":18,
	"widowqueen":120, "needlewing":12, "regent":120, "marshal":12, "ironhorn":120, "tumbler":12, "lure":13,"falsemoon":120, "fiddler":14,"hermit":9,"islander":120, "trapdoor":12, "seamstress":120, "matriarch": 300, "sappod": 0, "imp": 4, "spitter": 7, "brute": 18, "warden": 120, "wizard": 25, "mound": 24, "orchid": 120, "falseflower": 0, "emoth": 9, "cricket": 10, "lacewing": 8, "clicker": 10, "antlion": 120, "emperor": 120, "cicada": 120}
const TEAM_NAMES := ["You", "Wren", "Bram"]
const TEAM_COLORS := [Color(0.3, 0.6, 1.0), Color(0.35, 0.85, 0.45), Color(1.0, 0.75, 0.25)]
## The ultimate starts this many seconds from ready, so it is not available on the first frame.
const ULTIMATE_START := 15.0
## How fast the game plays. Every cooldown below is multiplied by its slot's number here, and
## every bug's walking speed by PACE_SPEED. Raise them for a slower, more deliberate fight.
## Set against the MageQuit wiki's medians: primary 3.5 s, secondary 11, melee 5, movement 11, utility 17, ultimate 35, defensive 22.
const PACE_COOLDOWN := {0: 3.9, 1: 2.0, 2: 3.5, 3: 1.8, 4: 1.7, 5: 0.8, 6: 2.2}
const PACE_SPEED := 0.9
## Slower attacks hit harder, and wild bugs strike less often, so a round still ends.
const PACE_DAMAGE := {0: 2.6, 2: 2.2}
const PACE_MONSTER := 1.7


## Seconds between pressing an ability and it going off. A bug is rooted while it casts anything but
## a movement ability; a stun breaks the cast and the ability is not spent. Gale casts at once.
## CAST_TIME is by slot and CAST_EXTRA adds to single abilities: both are balance knobs.
const CAST_TIME := {0: 0.15, 1: 0.35, 2: 0.2, 3: 0.1, 4: 0.25, 5: 0.6, 6: 0.1}
const CAST_EXTRA := {"errand_ant": 0.25, "ember_dart": 0.1, "scout_ants": 0.1, "raptor_strike": 0.1,
	"static_slash": 0.1, "arc_bolt": 0.15, "horn_toss": 0.1, "hard_elytra": 0.1}


static func cast_time(id: String) -> float:
	var ab: Dictionary = ABILITIES.get(id, {})
	if ab.is_empty() or ab.el == "air" or ab.el == "":
		return 0.0
	return CAST_TIME[ab.slot] + CAST_EXTRA.get(id, 0.0)


static func paced_cd(ab: Dictionary) -> float:
	return ab.cd * PACE_COOLDOWN.get(ab.slot, 1.0)

const FOES := {
	"bark_skitter": {"name":"Bark Skitter", "hp":26.0, "speed":158.0, "r":14.0, "resist":0.05},
	"sap_weevil": {"name":"Sap Weevil", "hp":40.0, "speed":104.0, "r":18.0, "resist":0.15},
	"spore_mite": {"name":"Spore Mite", "hp":28.0, "speed":115.0, "r":16.0, "resist":0.1},
	"timber_borer": {"name":"Timber Borer", "hp":104.0, "speed":76.0, "r":29.0, "resist":0.55},
	"thousandfoot": {"name":"Old Thousandfoot", "hp":640.0, "speed":96.0, "r":42.0, "resist":0.92},
	"leaf_nipper": {"name":"Leaf Nipper", "hp":20.0, "speed":150.0, "r":13.0, "resist":0.0},
	"thorn_archer": {"name":"Thorn Archer", "hp":31.0, "speed":103.0, "r":17.0, "resist":0.1},
	"nectar_bee": {"name":"Nectar Bee", "hp":20.0, "speed":119.0, "r":15.0, "resist":0.05},
	"bark_stag": {"name":"Bark Stag", "hp":78.0, "speed":77.0, "r":27.0, "resist":0.5},
	"coal_flea": {"name":"Coal Flea", "hp":20.0, "speed":154.0, "r":13.0, "resist":0.0},
	"cinder_mortar": {"name":"Cinder Mortar", "hp":31.0, "speed":107.0, "r":17.0, "resist":0.1},
	"bellows_beetle": {"name":"Bellows Beetle", "hp":20.0, "speed":123.0, "r":15.0, "resist":0.05},
	"kiln_scarab": {"name":"Kiln Scarab", "hp":78.0, "speed":81.0, "r":27.0, "resist":0.5},
	"flint_mite": {"name":"Flint Mite", "hp":20.0, "speed":144.0, "r":13.0, "resist":0.0},
	"shale_slinger": {"name":"Shale Slinger", "hp":31.0, "speed":97.0, "r":17.0, "resist":0.1},
	"clay_mason": {"name":"Clay Mason", "hp":20.0, "speed":113.0, "r":15.0, "resist":0.05},
	"boulder_weevil": {"name":"Boulder Weevil", "hp":78.0, "speed":71.0, "r":27.0, "resist":0.5},
	"kite_skater": {"name":"Kite Skater", "hp":20.0, "speed":164.0, "r":13.0, "resist":0.0},
	"gust_gnat": {"name":"Gust Gnat", "hp":31.0, "speed":117.0, "r":17.0, "resist":0.1},
	"tailwind_midge": {"name":"Tailwind Midge", "hp":20.0, "speed":133.0, "r":15.0, "resist":0.05},
	"storm_horn": {"name":"Storm Horn", "hp":78.0, "speed":91.0, "r":27.0, "resist":0.5},
	"spark_hopper": {"name":"Spark Hopper", "hp":20.0, "speed":156.0, "r":13.0, "resist":0.0},
	"arc_cicada": {"name":"Arc Cicada", "hp":31.0, "speed":109.0, "r":17.0, "resist":0.1},
	"relay_drone": {"name":"Relay Drone", "hp":20.0, "speed":125.0, "r":15.0, "resist":0.05},
	"thunder_scarab": {"name":"Thunder Scarab", "hp":78.0, "speed":83.0, "r":27.0, "resist":0.5},
	"thread_hunter": {"name":"Thread Hunter", "hp":20.0, "speed":150.0, "r":13.0, "resist":0.0},
	"net_caster": {"name":"Net Caster", "hp":31.0, "speed":103.0, "r":17.0, "resist":0.1},
	"silk_nurse": {"name":"Silk Nurse", "hp":20.0, "speed":119.0, "r":15.0, "resist":0.05},
	"loom_widow": {"name":"Loom Widow", "hp":78.0, "speed":77.0, "r":27.0, "resist":0.5},
	"sand_flea": {"name":"Sand Flea", "hp":20.0, "speed":155.0, "r":13.0, "resist":0.0},
	"foam_shrimp": {"name":"Foam Shrimp", "hp":31.0, "speed":108.0, "r":17.0, "resist":0.1},
	"pearl_tender": {"name":"Pearl Tender", "hp":20.0, "speed":124.0, "r":15.0, "resist":0.05},
	"wick_skipper": {"name":"Wick Skipper", "hp":20.0, "speed":151.0, "r":13.0, "resist":0.0},
	"lantern_fly": {"name":"Lantern Fly", "hp":31.0, "speed":104.0, "r":17.0, "resist":0.1},
	"dew_mender": {"name":"Dew Mender", "hp":20.0, "speed":120.0, "r":15.0, "resist":0.05},
	"bog_lantern": {"name":"Bog Lantern", "hp":78.0, "speed":78.0, "r":27.0, "resist":0.5},
	"spur_beetle": {"name":"Spur Beetle", "hp":20.0, "speed":158.0, "r":13.0, "resist":0.0},
	"flint_bomber": {"name":"Flint Bomber", "hp":31.0, "speed":111.0, "r":17.0, "resist":0.1},
	"horn_caller": {"name":"Horn Caller", "hp":20.0, "speed":127.0, "r":15.0, "resist":0.05},
	"ram_stag": {"name":"Ram Stag", "hp":78.0, "speed":85.0, "r":27.0, "resist":0.5},
	"jaw_ant": {"name":"Jaw Ant", "hp":20.0, "speed":153.0, "r":13.0, "resist":0.0},
	"resin_ant": {"name":"Resin Ant", "hp":31.0, "speed":106.0, "r":17.0, "resist":0.1},
	"honey_ant": {"name":"Honey Ant", "hp":20.0, "speed":122.0, "r":15.0, "resist":0.05},
	"gate_soldier": {"name":"Gate Soldier", "hp":78.0, "speed":80.0, "r":27.0, "resist":0.5},
	"thorn_mite": {"name":"Thorn Mite", "hp":20.0, "speed":159.0, "r":13.0, "resist":0.0},
	"barb_wasp": {"name":"Barb Wasp", "hp":31.0, "speed":112.0, "r":17.0, "resist":0.1},
	"balm_wasp": {"name":"Balm Wasp", "hp":20.0, "speed":128.0, "r":15.0, "resist":0.05},
	"crown_hornet": {"name":"Crown Hornet", "hp":78.0, "speed":86.0, "r":27.0, "resist":0.5},
	"imp": {"name": "Cinder Tick", "hp": 20.0, "speed": 145.0, "r": 13.0, "resist": 0.0},
	"spitter": {"name": "Bile Bug", "hp": 32.0, "speed": 95.0, "r": 17.0, "resist": 0.1},
	"brute": {"name": "Slag Stag", "hp": 80.0, "speed": 72.0, "r": 27.0, "resist": 0.5},
	"mound": {"name": "Swarm Mound", "hp": 75.0, "speed": 0.0, "r": 40.0, "resist": 1.0},
	"egg": {"name": "Egg", "hp": 110.0, "speed": 0.0, "r": 30.0, "resist": 1.0},
	"dummy": {"name": "Training Dummy", "hp": 300.0, "speed": 0.0, "r": 22.0, "resist": 0.0},
	"warden": {"name": "Magma Scorpion", "hp": 460.0, "speed": 58.0, "r": 46.0, "resist": 0.85},
	"orchid": {"name": "Orchid Mantis", "hp": 460.0, "speed": 95.0, "r": 36.0, "resist": 0.9},
	"emoth": {"name": "Ember Moth", "hp": 26.0, "speed": 120.0, "r": 15.0, "resist": 0.0},
	"cricket": {"name": "Mole Cricket", "hp": 44.0, "speed": 85.0, "r": 19.0, "resist": 0.25},
	"lacewing": {"name": "Gale Lacewing", "hp": 24.0, "speed": 125.0, "r": 15.0, "resist": 0.0},
	"clicker": {"name": "Click Beetle", "hp": 40.0, "speed": 78.0, "r": 18.0, "resist": 0.2},
	"antlion": {"name": "The Antlion", "hp": 460.0, "speed": 85.0, "r": 42.0, "resist": 0.9},
	"lure":{"name":"Lantern Lure","hp":42.0,"speed":120.0,"r":23.0,"resist":0.25},
	"tumbler":{"name":"Tumbler","hp":40.0,"speed":135.0,"r":21.0,"resist":0.18},
	"ironhorn":{"name":"Ironhorn the Unbroken","hp":435.0,"speed":134.0,"r":51.0,"resist":0.88},
	"marshal":{"name":"Ant Marshal","hp":28.0,"speed":164.0,"r":21.0,"resist":0.18},
	"regent":{"name":"The Amber Regent","hp":375.0,"speed":134.0,"r":51.0,"resist":0.88},
	"needlewing":{"name":"Needlewing","hp":25.0,"speed":188.0,"r":21.0,"resist":0.18},
	"widowqueen":{"name":"The Briar Queen","hp":360.0,"speed":134.0,"r":51.0,"resist":0.88},
	"falsemoon":{"name":"The False Moon","hp":380.0,"speed":142.0,"r":51.0,"resist":0.88},
	"fiddler":{"name":"Fiddler Crab","hp":49.0,"speed":98.0,"r":25.0,"resist":0.5},
	"hermit":{"name":"Hermit Crab","hp":32.0,"speed":128.0,"r":21.0,"resist":0.36},
	"islander":{"name":"The Island That Walks","hp":435.0,"speed":96.0,"r":92.0,"resist":0.96},
	"trapdoor": {"name":"Trapdoor Spider","hp":46.0,"speed":132.0,"r":22.0,"resist":0.35},
	"seamstress": {"name":"Grand Seamstress","hp":390.0,"speed":112.0,"r":46.0,"resist":0.92},
	"emperor": {"name": "Emperor Dragonfly", "hp": 420.0, "speed": 120.0, "r": 38.0, "resist": 0.85},
	"cicada": {"name": "Thunder Cicada", "hp": 290.0, "speed": 80.0, "r": 40.0, "resist": 0.9},
	"matriarch": {"name": "The Hollow Matriarch", "hp": 620.0, "speed": 92.0, "r": 62.0, "resist": 0.92},
	"sappod": {"name": "Sap Pod", "hp": 55.0, "speed": 0.0, "r": 30.0, "resist": 1.0},
	"falseflower": {"name": "False Flower", "hp": 1.0, "speed": 0.0, "r": 36.0, "resist": 1.0},
}

# "rivals": computer wizards. "level": how hard they hit. "skill": 0..1 aim and reactions.
const ROUNDS := [
	{"name": "Tick Scramble", "foes": {"imp": 6}},
	{"name": "First Rivals", "rivals": 2, "level": 1, "skill": 0.25},
	{"name": "Ash and Embers", "foes": {"imp": 6, "spitter": 3}},
	{"name": "The Trio", "rivals": 3, "level": 1, "skill": 0.45},
	{"name": "Magma Scorpion", "foes": {"warden": 1, "imp": 4}, "boss": true},
	{"name": "Heavy Footsteps", "foes": {"brute": 3, "spitter": 3}},
	{"name": "Old Grudges", "rivals": 3, "level": 2, "skill": 0.65},
	{"name": "The Swarm", "foes": {"imp": 10, "brute": 2, "spitter": 3}},
	{"name": "The Ember Queen", "rivals": 2, "level": 2, "skill": 0.75, "archmage": true, "boss": true},
]


const POOL_SIZE := 3  # how many elements a run, duel or adventure is played with


## The elements for a new game: drawn at random, listed in the usual order.
static func draw_pool(rng: RandomNumberGenerator) -> Array:
	var left: Array = ELEMENT_ORDER.duplicate()
	while left.size() > POOL_SIZE:
		left.remove_at(rng.randi() % left.size())
	return left


static func pool_names(pool: Array) -> String:
	return ", ".join(pool.map(func(el): return ELEMENTS[el].name))


## The seven ability ids of an element, in slot order.
static func kit(element: String) -> Array:
	return ELEMENTS[element].kit.duplicate()


static func element_color(element: String) -> Color:
	return ELEMENTS[element].color


## How much harder your side hits as the run goes on.
static func power_for_round(round_index: int) -> float:
	return 1.0 + 0.035 * round_index


## The versions of one slot, one for each element given (all of them by default).
static func versions(slot: int, pool: Array = ELEMENT_ORDER) -> Array:
	var out: Array = []
	for el in pool:
		out.append(ELEMENTS[el].kit[slot])
	return out


## Damage and healing multiplier for an ability level (level 1 is 1.0).
static func level_mult(level: int) -> float:
	return 1.0 + 0.2 * (maxi(level, 1) - 1)


## Recharge multiplier for an ability level.
static func cd_mult(level: int) -> float:
	return 1.0 - 0.06 * (maxi(level, 1) - 1)
