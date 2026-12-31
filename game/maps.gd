extends RefCounted
## The arena maps: five per theme. A layout is a list of features; this file also runs them
## (burning, traps, hiding, healing, the fruit tree) and draws them.
##
## To change a map, edit it in LAYOUTS. Positions are from the middle of the screen, which
## shows about x -640..640 and y -360..360.
##   shape   the floor: the union of these pieces. The theme sets the surroundings:
##           there, the edge and every hole are death pits.
##             ["oct", x, y, width, height, corner cut]   ["ell", x, y, rx, ry]
##             ["poly", x1, y1, x2, y2, ...]
##   spawns  [where your team starts, where the enemy starts]
##   ways    points computer players walk through to get round gaps
##   pool   p, r                   lava you burn in
##   river  a, b, w                a lava channel, w is half its width
##   vent   p, r, period, phase    warns, then erupts
##   arm    angle, spin            a bar of fire sweeping round the middle
##   stun   p                      a plate that paralyzes, then recharges
##   node   p                      a random effect, then recharges
##   gate   p, q                   step in one, come out the other
##   bumper p, r                   solid; flings you away
##   arc    a, b, period, phase    two coils that zap whatever is between them
##   leaves p, r                   hides whoever is under it
##   bloom  p                      a flower that heals once, then regrows
##   spring p, r                   heals while you stand in it
##   gale   box, dir               a one-way wind: carries bugs along it, and takes over shots
##   tree   p, r, canopy           solid trunk; hit it and it drops healing fruit
##   rock   p, r                   a boulder: blocks walking and attacks
##   shift  box, period, phase, up, d   ground that moves: for `up` seconds (after a warning) it
##                                 rises a level (d 1, whoever stands on it is lifted) or opens
##                                 into a pit (d -1, whoever stands on it falls)
##   flytrap, sundew, pitcher p, r the garden's plants (garden.gd)
##   cobweb p, r                   a web on the ground: whoever walks into it is stuck (silk.gd)
##   weaver rx, ry                 the giant spider walking round outside a silk map
##   wall   a, b                   a wall (a log in the grove); with period, phase and up it
##                                 rises out of the floor for `up` seconds, then sinks

const Ground = preload("res://ground.gd")
const Garden = preload("res://garden.gd")
const Tide = preload("res://tide.gd")
const Cinders = preload("res://cinders.gd")
const Works = preload("res://works.gd")
const Silk = preload("res://silk.gd")

const Charge = preload("res://charge.gd")

const Glow = preload("res://glow.gd")
var glow: Glow

const Colony = preload("res://colony.gd")
var colony: Colony

const Shore = preload("res://shore.gd")
var shore: Shore
const Nest = preload("res://nest.gd")
var nest: Nest

const Depths = preload("res://depths.gd")
var weave: Depths
const Reach = preload("res://reach.gd")
var coast: Reach
const Trails = preload("res://trails.gd")
var trails: Trails
const Fen = preload("res://fen.gd")
var fen: Fen
const THEMES := {
	"stampede":{"name":"The Thunder Plains","floor":Color("68412e"),"lines":Color("794f35")},
	"colony":{"name":"The Amber Colony","floor":Color("483124"),"lines":Color("573d28")},
	"thorn":{"name":"The Thorn Canopy","floor":Color("36264d"),"lines":Color("45335f")},
	"fen":{"name":"Midnight Fen","floor":Color("20334c"),"lines":Color("284360")},
	"reach":{"name":"Saltwater Reach","floor":Color("e6be83"),"lines":Color("dab078")},
	"woodland": {"name": "Ancient Woodland", "floor": Color("34432a"), "lines": Color("283420")},
	"depths":{"name":"Silken Depths","floor":Color("302e49"),"lines":Color("403b58")},
	"venom": {"name":"Venom", "floor":Color("856145"), "lines":Color("533c39")},
	"tide": {"name": "Tide", "floor": Color("bc9367"), "lines": Color("a27d5b")},
	"swarm": {"name": "Swarm", "floor": Color("674437"), "lines": Color("54362e")},
	"glow": {"name": "Glow", "floor": Color("203c53"), "lines": Color("284b61")},
	"charge": {"name": "Charge", "floor": Color("655039"), "lines": Color("513e2c")},
	"lava": {"name": "Ember", "floor": Color(0.34, 0.26, 0.27), "lines": Color(0.26, 0.19, 0.21)},
	"trap": {"name": "Static", "floor": Color(0.25, 0.27, 0.36), "lines": Color(0.19, 0.2, 0.29)},
	"grove": {"name": "Grove", "floor": Color(0.27, 0.34, 0.22), "lines": Color(0.21, 0.27, 0.17)},
	"meadow": {"name": "Meadow", "floor": Color(0.36, 0.42, 0.25), "lines": Color(0.29, 0.34, 0.19)},
	"garden": {"name": "Garden", "floor": Color(0.38, 0.27, 0.27), "lines": Color(0.3, 0.2, 0.21)},
	"earth": {"name": "Burrow", "floor": Color(0.42, 0.33, 0.25), "lines": Color(0.33, 0.25, 0.18)},
	"sky": {"name": "Sky", "floor": Color(0.38, 0.43, 0.52), "lines": Color(0.31, 0.36, 0.45)},
	"silk": {"name": "Silk", "floor": Color(0.3, 0.29, 0.38), "lines": Color(0.24, 0.23, 0.32)},
}
const THEME_ORDER := ["lava", "trap", "grove", "sky", "earth", "silk", "charge", "glow", "swarm", "tide", "venom"]
const GALE_PUSH := 340.0  # faster than any bug walks, so a gale only goes one way

const LAVA_DPS := 18.0
const VENT_WARN := 1.1
const VENT_LIVE := 0.9
const ARC_WARN := 0.8
const ARC_LIVE := 0.6
const WALL_HALF := 13.0
const WALL_WARN := 0.9
const SHIFT_WARN := 1.0   # ground shakes this long before it moves
const STUN_TIME := 1.1
const STUN_GUARD := 2.0   # after a stun nothing can stun you again this long
const HEAR := 95.0        # a hidden bug is still noticed this close

static var LAYOUTS := [
	# ------------------------------------------------ height
	{"id": "mesa", "theme": "lava", "name": "The Mesa", "hint": "Hold the high ground: attacks reach down, never up.",
		"shape": [["oct", 0, 0, 1100, 640, 120]],
		"spawns": [Vector2(-430, 0), Vector2(430, 0)], "f": [
		{"t": "high", "box": Rect2(-180, -140, 360, 280), "h": 1},
		{"t": "ramp", "box": Rect2(-320, -65, 140, 130), "up": Vector2(1, 0), "h": 1},
		{"t": "ramp", "box": Rect2(180, -65, 140, 130), "up": Vector2(-1, 0), "h": 1},
		{"t": "pool", "p": Vector2(-300, -220), "r": 55.0}, {"t": "pool", "p": Vector2(300, 220), "r": 55.0},
		{"t": "pool", "p": Vector2(300, -220), "r": 55.0}, {"t": "pool", "p": Vector2(-300, 220), "r": 55.0},
]},
	{"id": "sinkholes", "theme": "trap", "name": "Sinkholes", "hint": "Knock them in. Do not follow.",
		"shape": [["oct", 0, 0, 1100, 640, 150]],
		"spawns": [Vector2(-430, 0), Vector2(430, 0)], "f": [
		{"t": "pit", "box": Rect2(-240, -230, 160, 150)}, {"t": "pit", "box": Rect2(80, 80, 160, 150)},
		{"t": "pit", "box": Rect2(80, -230, 160, 150)}, {"t": "pit", "box": Rect2(-240, 80, 160, 150)},
		{"t": "bumper", "p": Vector2(0, -175), "r": 30.0}, {"t": "bumper", "p": Vector2(0, 175), "r": 30.0},
		{"t": "stun", "p": Vector2(0, 0)},
]},
	{"id": "terraces", "theme": "grove", "name": "Terraces", "hint": "Climb the ramps, drop off the edge, mind the hole.",
		"shape": [["oct", 0, 0, 1100, 640, 100]],
		"spawns": [Vector2(-430, 80), Vector2(430, 80)], "f": [
		{"t": "high", "box": Rect2(-330, -330, 660, 210), "h": 1},
		{"t": "ramp", "box": Rect2(-300, -120, 140, 130), "up": Vector2(0, -1), "h": 1},
		{"t": "ramp", "box": Rect2(160, -120, 140, 130), "up": Vector2(0, -1), "h": 1},
		{"t": "pit", "box": Rect2(-100, 120, 200, 110)},
		{"t": "leaves", "p": Vector2(0, -225), "r": 70.0}, {"t": "leaves", "p": Vector2(-420, 170), "r": 60.0},
		{"t": "leaves", "p": Vector2(420, 170), "r": 60.0}, {"t": "bloom", "p": Vector2(-180, -230)}, {"t": "bloom", "p": Vector2(180, -230)},
]},
	# ------------------------------------------------ shifting ground
	{"id": "seesaw", "theme": "earth", "name": "Seesaw", "hint": "Each half of the floor rises in turn. Stand on it and you go up with it.",
		"shape": [["oct", 0, 0, 1100, 640, 120]],
		"spawns": [Vector2(-440, 0), Vector2(440, 0)], "f": [
		{"t": "shift", "box": Rect2(-300, -210, 240, 420), "period": 8.0, "phase": 4.0, "up": 3.0, "d": 1},
		{"t": "shift", "box": Rect2(60, -210, 240, 420), "period": 8.0, "phase": 0.0, "up": 3.0, "d": 1},
		{"t": "rock", "p": Vector2(0, -150), "r": 30.0}, {"t": "rock", "p": Vector2(0, 150), "r": 30.0},
		{"t": "rock", "p": Vector2(-420, -190), "r": 26.0}, {"t": "rock", "p": Vector2(420, 190), "r": 26.0},
]},
	{"id": "heave", "theme": "earth", "name": "Heaving Ground", "hint": "Blocks of floor heave up one after another. The gaps stay level.",
		"shape": [["oct", 0, 0, 1100, 640, 120]],
		"spawns": [Vector2(-440, 0), Vector2(440, 0)], "f": [
		{"t": "shift", "box": Rect2(-330, -150, 120, 120), "period": 8.0, "phase": 0.0, "up": 2.6, "d": 1},
		{"t": "shift", "box": Rect2(-150, -150, 120, 120), "period": 8.0, "phase": 2.0, "up": 2.6, "d": 1},
		{"t": "shift", "box": Rect2(30, -150, 120, 120), "period": 8.0, "phase": 4.0, "up": 2.6, "d": 1},
		{"t": "shift", "box": Rect2(210, -150, 120, 120), "period": 8.0, "phase": 6.0, "up": 2.6, "d": 1},
		{"t": "shift", "box": Rect2(-330, 30, 120, 120), "period": 8.0, "phase": 6.0, "up": 2.6, "d": 1},
		{"t": "shift", "box": Rect2(-150, 30, 120, 120), "period": 8.0, "phase": 4.0, "up": 2.6, "d": 1},
		{"t": "shift", "box": Rect2(30, 30, 120, 120), "period": 8.0, "phase": 2.0, "up": 2.6, "d": 1},
		{"t": "shift", "box": Rect2(210, 30, 120, 120), "period": 8.0, "phase": 0.0, "up": 2.6, "d": 1},
]},
	{"id": "breathing", "theme": "earth", "name": "The Breathing Pit", "hint": "The floor cracks, then opens. Stand clear, or shove someone in.",
		"shape": [["oct", 0, 0, 1100, 640, 150]],
		"spawns": [Vector2(-440, 0), Vector2(440, 0)], "f": [
		{"t": "shift", "box": Rect2(-120, -90, 240, 180), "period": 7.0, "phase": 0.0, "up": 2.6, "d": -1},
		{"t": "shift", "box": Rect2(-300, -180, 110, 110), "period": 7.0, "phase": 3.5, "up": 2.2, "d": -1},
		{"t": "shift", "box": Rect2(190, 70, 110, 110), "period": 7.0, "phase": 3.5, "up": 2.2, "d": -1},
		{"t": "shift", "box": Rect2(190, -180, 110, 110), "period": 7.0, "phase": 5.5, "up": 2.2, "d": -1},
		{"t": "shift", "box": Rect2(-300, 70, 110, 110), "period": 7.0, "phase": 5.5, "up": 2.2, "d": -1},
		{"t": "rock", "p": Vector2(0, -190), "r": 28.0}, {"t": "rock", "p": Vector2(0, 190), "r": 28.0},
]},
	{"id": "quakestrips", "theme": "earth", "name": "Quake Strips", "hint": "Ridges roll across the floor like a wave. Use the lanes between.",
		"shape": [["oct", 0, 0, 1100, 640, 120]],
		"spawns": [Vector2(-470, 0), Vector2(470, 0)], "f": [
		{"t": "shift", "box": Rect2(-380, -205, 760, 80), "period": 8.0, "phase": 0.0, "up": 2.4, "d": 1},
		{"t": "shift", "box": Rect2(-380, -40, 760, 80), "period": 8.0, "phase": 2.7, "up": 2.4, "d": 1},
		{"t": "shift", "box": Rect2(-380, 125, 760, 80), "period": 8.0, "phase": 5.4, "up": 2.4, "d": 1},
]},
	{"id": "cavein", "theme": "earth", "name": "Cave-In", "hint": "A raised heart and four sinkholes, taking turns.",
		"shape": [["oct", 0, 0, 1100, 640, 130]],
		"spawns": [Vector2(-440, 0), Vector2(440, 0)], "f": [
		{"t": "shift", "box": Rect2(-100, -100, 200, 200), "period": 9.0, "phase": 0.0, "up": 3.2, "d": 1},
		{"t": "shift", "box": Rect2(-300, -190, 120, 100), "period": 9.0, "phase": 5.0, "up": 2.2, "d": -1},
		{"t": "shift", "box": Rect2(180, 90, 120, 100), "period": 9.0, "phase": 5.0, "up": 2.2, "d": -1},
		{"t": "shift", "box": Rect2(180, -190, 120, 100), "period": 9.0, "phase": 7.0, "up": 2.2, "d": -1},
		{"t": "shift", "box": Rect2(-300, 90, 120, 100), "period": 9.0, "phase": 7.0, "up": 2.2, "d": -1},
		{"t": "rock", "p": Vector2(-400, 0), "r": 24.0}, {"t": "rock", "p": Vector2(400, 0), "r": 24.0},
]},
	{"id": "fourrooms", "theme": "earth", "name": "Four Rooms", "hint": "Walls rise and split the floor in four. You may be shut in with a foe, or all alone.",
		"shape": [["oct", 0, 0, 1100, 640, 120]],
		"spawns": [Vector2(-440, -120), Vector2(440, 120)], "f": [
		{"t": "wall", "a": Vector2(-545, 0), "b": Vector2(545, 0), "period": 14.0, "phase": 6.0, "up": 5.0},
		{"t": "wall", "a": Vector2(0, -315), "b": Vector2(0, 315), "period": 14.0, "phase": 6.0, "up": 5.0},
		{"t": "rock", "p": Vector2(-270, -150), "r": 28.0}, {"t": "rock", "p": Vector2(270, 150), "r": 28.0},
		{"t": "rock", "p": Vector2(270, -150), "r": 28.0}, {"t": "rock", "p": Vector2(-270, 150), "r": 28.0},
]},
	# Venom
	{"id": "palace", "theme": "venom", "name": "The Paper Palace", "hint": "Break a paper cell to open a shortcut. Its guard will chase the closest bug.",
		"shape": [["oct",0,0,1060,606,96]], "spawns": [Vector2(-398,0),Vector2(398,0)],
		"f": [{"t":"rock", "p":Vector2(0,-144), "r":36.0}, {"t":"rock", "p":Vector2(0,-72), "r":36.0}, {"t":"rock", "p":Vector2(0,0), "r":36.0}, {"t":"rock", "p":Vector2(0,72), "r":36.0}, {"t":"rock", "p":Vector2(0,144), "r":36.0}]},
	{"id": "bitter", "theme": "venom", "name": "Bitter Bloom", "hint": "Dodge the swelling blooms. Strike one to spray venom away from you.",
		"shape": [["ell",0,0,548,316]], "spawns": [Vector2(-398,0),Vector2(398,0)],
		"f": []},
	{"id": "gallery", "theme": "venom", "name": "The Stinger Gallery", "hint": "Bait the striped sights, then sidestep. Stingers pierce every bug in a line.",
		"shape": [["oct",0,0,1090,544,50]], "spawns": [Vector2(-398,0),Vector2(398,0)],
		"f": []},
	{"id": "orchard", "theme": "venom", "name": "Toxic Orchard", "hint": "Shoot down fruit. Gold nectar heals, violet fruit spills venom.",
		"shape": [["oct",0,0,1050,624,146]], "spawns": [Vector2(-398,0),Vector2(398,0)],
		"f": []},
	{"id": "intruder", "theme": "venom", "name": "The Intruder", "hint": "Marked by the scout? Hide behind a rock until the hunters lose your trail.",
		"shape": [["oct",0,0,1080,610,100]], "spawns": [Vector2(-398,0),Vector2(398,0)],
		"f": [{"t":"rock", "p":Vector2(-180,-104), "r":48.0}, {"t":"rock", "p":Vector2(-180,104), "r":48.0}, {"t":"rock", "p":Vector2(180,-104), "r":48.0}, {"t":"rock", "p":Vector2(180,104), "r":48.0}]},
	{"id": "disturb", "theme": "venom", "name": "Do Not Disturb", "hint": "Heavy hits and blasts wake the nest. Ease off to calm it or dodge the angry swarm.",
		"shape": [["oct",0,0,1090,628,163]], "spawns": [Vector2(-398,0),Vector2(398,0)],
		"f": []},
	# Tide
	{"id": "breakers", "theme": "tide", "name": "Breaker Bay", "hint": "Waves sweep in from alternating shores. Shelter behind a rock or brace with a shield.",
		"shape": [["oct", 0, 0, 1072, 600, 95]], "spawns": [Vector2(-398, 0), Vector2(398, 0)],
		"f": [{"t": "rock", "p": Vector2(-210,-102), "r": 44.0}, {"t": "rock", "p": Vector2(210,102), "r": 44.0},
			{"t": "rock", "p": Vector2(-35,150), "r": 31.0}, {"t": "rock", "p": Vector2(35,-150), "r": 31.0}]},
	{"id": "drains", "theme": "tide", "name": "Twin Drains", "hint": "Swim across the current to escape. The whirlpool's eye spits you out of the other pool.",
		"shape": [["ell", -247, 0, 297, 295], ["ell", 247, 0, 297, 295], ["oct", 0, 0, 320, 420, 65]],
		"spawns": [Vector2(-422, 0), Vector2(422, 0)], "f": []},
	{"id": "pearls", "theme": "tide", "name": "Pearl Exchange", "hint": "Open clams catch shots. A glowing pearl fires the shot back toward its owner. Dodge!",
		"shape": [["ell", 0, 0, 538, 315]], "spawns": [Vector2(-406, 0), Vector2(406, 0)],
		"f": [{"t": "rock", "p": Vector2(-240,110), "r": 32.0}, {"t": "rock", "p": Vector2(240,-110), "r": 32.0}]},
	{"id": "shellrush", "theme": "tide", "name": "Shell Rush", "hint": "Dash into a striped shell to wear it. The next bug you run into gets knocked away.",
		"shape": [["oct", 0, 0, 1090, 620, 145]], "spawns": [Vector2(-406, 0), Vector2(406, 0)],
		"f": [{"t": "rock", "p": Vector2(0,-128), "r": 38.0}, {"t": "rock", "p": Vector2(0,128), "r": 38.0}]},
	{"id": "sandbars", "theme": "tide", "name": "Shifting Sands", "hint": "Foam gathers before a sandbar sinks. Change crossings or dash over the deep water.",
		"shape": [["oct", -321, 0, 438, 606, 68], ["oct", 321, 0, 438, 606, 68], ["oct", 0, 0, 272, 468, 0]],
		"spawns": [Vector2(-390, 0), Vector2(390, 0)], "ways": [Vector2(0,-156),Vector2(0,156)],
		"f": [{"t": "shift", "box": Rect2(-102,-234,204,156), "d": -1, "period": 9.0, "phase": 7.0, "up": 3.9},
			{"t": "shift", "box": Rect2(-102,-78,204,156), "d": -1, "period": 9.0, "phase": 4.0, "up": 3.9},
			{"t": "shift", "box": Rect2(-102,78,204,156), "d": -1, "period": 9.0, "phase": 1.0, "up": 3.9}]},
	{"id": "kinggrip", "theme": "tide", "name": "The King's Grip", "hint": "Dodge the claw's closing shadow. Attack the claw to escape or rescue a friend before the throw.",
		"shape": [["oct", 0, 50, 1070, 486, 110]], "spawns": [Vector2(-398, 48), Vector2(398, 48)], "f": []},
	# Swarm
	{"id": "harvest", "theme": "swarm", "name": "The Harvest Trail", "hint": "Hit a carrier to drop its cargo. Collect leaves for speed, seeds for armor or berries for healing.",
		"shape": [["oct", 0, 0, 1090, 610, 110]], "spawns": [Vector2(-395, 0), Vector2(395, 0)],
		"f": [{"t": "rock", "p": Vector2(-183, -94), "r": 32.0},
			{"t": "rock", "p": Vector2(183, 94), "r": 32.0}]},
	{"id": "excavation", "theme": "swarm", "name": "The Excavation", "hint": "Workers raise dirt walls and dig passages. Enter an open tunnel to cross the chamber.",
		"shape": [["oct", 0, 0, 1080, 622, 78]], "spawns": [Vector2(-395, 0), Vector2(395, 0)],
		"f": [{"t": "wall", "a": Vector2(-230, -95), "b": Vector2(-230, 222), "period": 7.5, "phase": 0, "up": 3.6},
			{"t": "wall", "a": Vector2(0, -222), "b": Vector2(0, 95), "period": 7.5, "phase": 2.5, "up": 3.6},
			{"t": "wall", "a": Vector2(230, -95), "b": Vector2(230, 222), "period": 7.5, "phase": 5, "up": 3.6}]},
	{"id": "antbridges", "theme": "swarm", "name": "Living Bridges", "hint": "More weight makes ants scatter sooner. Leave a shaking bridge before it breaks!",
		"shape": [["oct", 0, 0, 1080, 610, 78]], "spawns": [Vector2(-395, 0), Vector2(395, 0)],
		"f": [{"t": "pit", "box": Rect2(-126, -133, 252, 80)},
			{"t": "pit", "box": Rect2(-126, 53, 252, 80)},
			{"t": "shift", "box": Rect2(-126, -240, 252, 107), "d": -1, "bridge": 0, "period": 8.0, "phase": 5.0, "up": 2.6},
			{"t": "shift", "box": Rect2(-126, -53, 252, 106), "d": -1, "bridge": 1, "period": 8.0, "phase": 5.0, "up": 2.6},
			{"t": "shift", "box": Rect2(-126, 133, 252, 107), "d": -1, "bridge": 2, "period": 8.0, "phase": 5.0, "up": 2.6},
			{"t": "pit", "box": Rect2(-126, -320, 252, 80)},
			{"t": "pit", "box": Rect2(-126, 240, 252, 80)}]},
	{"id": "nursery", "theme": "swarm", "name": "The Nursery", "hint": "Shots and hard impacts break eggs. Soldiers hunt the bug that broke one. Strike them to escape.",
		"shape": [["ell", 0, 0, 536, 307]], "spawns": [Vector2(-395, 0), Vector2(395, 0)],
		"f": []},
	{"id": "scent", "theme": "swarm", "name": "Pheromone Panic", "hint": "The scent pods attract biting ants. Touch another bug to pass the mark or outrun it.",
		"shape": [["oct", 0, 0, 1090, 622, 133]], "spawns": [Vector2(-395, 0), Vector2(395, 0)],
		"f": [{"t": "rock", "p": Vector2(-161, 0), "r": 41.0},
			{"t": "rock", "p": Vector2(161, 0), "r": 41.0}]},
	{"id": "queenhall", "theme": "swarm", "name": "The Queen's Chamber", "hint": "Protect eggs and the queen. Kill purple raiders or bring food to the queen for favor. Red guards attack.",
		"shape": [["oct", 0, 0, 1110, 636, 103]], "spawns": [Vector2(-395, 0), Vector2(395, 0)],
		"f": [{"t": "wall", "a": Vector2(-103, -216), "b": Vector2(-103, -80), "period": 16.0, "phase": 12.0, "up": 3.1},
			{"t": "wall", "a": Vector2(103, -216), "b": Vector2(103, -80), "period": 16.0, "phase": 12.0, "up": 3.1},
			{"t": "shift", "box": Rect2(-135, 12, 270, 72), "d": -1, "period": 16.0, "phase": 4.0, "up": 2.7},
			{"t": "shift", "box": Rect2(-135, 148, 270, 91), "d": -1, "period": 16.0, "phase": 4.0, "up": 2.7}]},
	# Glow
	{"id": "lantern", "theme": "glow", "name": "Lantern Grove", "hint": "Share the mushroom light to heal. Give dim caps time to recharge.",
		"shape": [["oct", 0, 0, 1080, 620, 140]], "spawns": [Vector2(-386, 0), Vector2(386, 0)],
		"f": [{"t": "rock", "p": Vector2(0, -143), "r": 32.0}, {"t": "rock", "p": Vector2(0, 143), "r": 32.0}]},
	{"id": "lightsout", "theme": "glow", "name": "Lights Out", "hint": "Stand still in the dark to disappear. Moving, attacking or taking damage reveals you.",
		"shape": [["ell", 0, 0, 545, 316]], "spawns": [Vector2(-386, 0), Vector2(386, 0)],
		"f": [{"t": "rock", "p": Vector2(-190, -110), "r": 32.0}, {"t": "rock", "p": Vector2(190, 110), "r": 32.0}, {"t": "rock", "p": Vector2(-190, 110), "r": 32.0}, {"t": "rock", "p": Vector2(190, -110), "r": 32.0}]},
	{"id": "chasing", "theme": "glow", "name": "Chasing Starlight", "hint": "Follow the migrating fireflies. Their glow heals both sides.",
		"shape": [["ell", -263, 0, 273, 290], ["ell", 263, 0, 273, 290], ["oct", 0, 0, 425, 442, 82]], "spawns": [Vector2(-386, 0), Vector2(386, 0)],
		"f": []},
	{"id": "afterglow", "theme": "glow", "name": "The Afterglow", "hint": "Your team leaves blue light. Crossing a rival’s pink trail burns.",
		"shape": [["oct", 0, 0, 1090, 630, 89]], "spawns": [Vector2(-386, 0), Vector2(386, 0)],
		"f": [{"t": "rock", "p": Vector2(-235, 0), "r": 32.0}, {"t": "rock", "p": Vector2(235, 0), "r": 32.0}, {"t": "rock", "p": Vector2(0, 155), "r": 32.0}, {"t": "rock", "p": Vector2(0, -155), "r": 32.0}]},
	{"id": "moonflower", "theme": "glow", "name": "Moonflower Hollow", "hint": "Open flowers heal. Get out when the petals turn pink or they will hold you.",
		"shape": [["ell", 0, 0, 540, 315]], "spawns": [Vector2(-386, 0), Vector2(386, 0)],
		"f": []},
	{"id": "constellation", "theme": "glow", "name": "The Living Constellation", "hint": "Green heals. Pink beams hurt. Hit fireflies to break links. Leave the center during Eclipse.",
		"shape": [["poly", -538, 0, -504, -120, -397, -212, -227, -287, -60, -316, -10, -208, 40, -318, 236, -284, 400, -209, 502, -112, 536, 0, 492, 132, 368, 239, 198, 300, 0, 320, -191, 301, -369, 240, -495, 128]], "spawns": [Vector2(-386, 0), Vector2(386, 0)],
		"f": []},
	# Charge
	{"id": "stampede", "theme": "charge", "name": "Stampede", "hint": "Watch the dust. A herd of horned beetles is coming through!",
		"shape": [["oct", 0, 0, 1080, 620, 100]], "spawns": [Vector2(-410, 0), Vector2(410, 0)], "f": [
		{"t": "herd", "p": Vector2(0, -160), "dir": 1, "period": 8.4, "phase": 7.0},
		{"t": "herd", "p": Vector2.ZERO, "dir": -1, "period": 8.4, "phase": 4.2},
		{"t": "herd", "p": Vector2(0, 160), "dir": 1, "period": 8.4, "phase": 1.4},
]},
	{"id": "ricochet", "theme": "charge", "name": "Ricochet", "hint": "Angled shell plates bounce shots and amplify knockback. Bank a shot around cover.",
		"shape": [["oct", 0, 0, 1080, 630, 130]], "spawns": [Vector2(-420, 0), Vector2(420, 0)], "f": [
		{"t": "wall", "rail": true, "a": Vector2(270, 80), "b": Vector2(125, 215)},
		{"t": "wall", "rail": true, "a": Vector2(270, -80), "b": Vector2(125, -215)},
		{"t": "wall", "rail": true, "a": Vector2(-270, 80), "b": Vector2(-125, 215)},
		{"t": "wall", "rail": true, "a": Vector2(-270, -80), "b": Vector2(-125, -215)},
		{"t": "rock", "p": Vector2.ZERO, "r": 44.0},
]},
	{"id": "splinter", "theme": "charge", "name": "Splinterwood", "hint": "Three shots break a log. Dash through one or slam a rival into it to smash it instantly.",
		"shape": [["oct", 0, 0, 1080, 620, 75]], "spawns": [Vector2(-425, 0), Vector2(425, 0)], "f": [
		{"t": "wall", "wood": 3, "a": Vector2(-215, -208), "b": Vector2(-215, -72)},
		{"t": "wall", "wood": 3, "a": Vector2(-215, -55), "b": Vector2(-215, 80)},
		{"t": "wall", "wood": 3, "a": Vector2(0, -200), "b": Vector2(0, -85)},
		{"t": "wall", "wood": 3, "a": Vector2(0, 85), "b": Vector2(0, 200)},
		{"t": "wall", "wood": 3, "a": Vector2(215, -80), "b": Vector2(215, 55)},
		{"t": "wall", "wood": 3, "a": Vector2(215, 72), "b": Vector2(215, 208)},
]},
	{"id": "boulders", "theme": "charge", "name": "Boulder Run", "hint": "Shoot or dash into a rolling stone to send it toward a rival. Watch the rebound!",
		"shape": [["oct", 0, 0, 1060, 610, 85]], "spawns": [Vector2(-425, 0), Vector2(425, 0)], "f": [
		{"t": "ball", "p": Vector2(-140, -135), "v": Vector2(195, 73), "r": 33.0},
		{"t": "ball", "p": Vector2(140, 135), "v": Vector2(-195, -73), "r": 33.0},
]},
	{"id": "gauntlet", "theme": "charge", "name": "The Gauntlet", "hint": "Pass between the stone jaws while they are apart. A closing pair will crush you.",
		"shape": [["oct", 0, 0, 1100, 610, 65]], "spawns": [Vector2(-440, 0), Vector2(440, 0)], "f": [
		{"t": "press", "p": Vector2(-235, 0), "period": 5.4, "phase": 0},
		{"t": "press", "p": Vector2(0, 0), "period": 5.4, "phase": 1.8},
		{"t": "press", "p": Vector2(235, 0), "period": 5.4, "phase": 3.6},
]},
	{"id": "titan", "theme": "charge", "name": "The Titan's Back", "hint": "Brace when the Titan bucks. Its wing cases split down the gold seam. Dash across or run around the ends.",
		"shape": [["ell", 0, 0, 482, 273]], "spawns": [Vector2(-355, 0), Vector2(355, 0)], "min_radius": 305.0, "f": [
		{"t": "shift", "box": Rect2(-273, -44, 546, 88), "d": -1, "period": 10.0, "phase": 5.0, "up": 2.8},
]},
	# ------------------------------------------------ wind
	{"id": "crosswinds", "theme": "sky", "name": "Crosswinds", "hint": "Fall and you are gone. The wind takes you, and your shots.",
		"shape": [["oct", 0, 0, 1100, 640, 120]],
		"spawns": [Vector2(-430, 0), Vector2(430, 0)], "f": [
		{"t": "gale", "box": Rect2(-420, -235, 840, 105), "dir": Vector2(1, 0)},
		{"t": "gale", "box": Rect2(-420, 130, 840, 105), "dir": Vector2(-1, 0)},
		{"t": "rock", "p": Vector2(0, 0), "r": 40.0},
		{"t": "rock", "p": Vector2(-240, 0), "r": 24.0}, {"t": "rock", "p": Vector2(240, 0), "r": 24.0},
]},
	{"id": "carousel", "theme": "sky", "name": "The Carousel", "hint": "The wind goes round a death pit. Ride it, or dash across.",
		"shape": [["oct", 0, 0, 1100, 640, 150]],
		"spawns": [Vector2(-430, 0), Vector2(430, 0)], "f": [
		{"t": "pit", "box": Rect2(-80, -55, 160, 110)},
		{"t": "gale", "box": Rect2(-270, -235, 440, 105), "dir": Vector2(1, 0)},
		{"t": "gale", "box": Rect2(170, -235, 105, 365), "dir": Vector2(0, 1)},
		{"t": "gale", "box": Rect2(-165, 130, 440, 105), "dir": Vector2(-1, 0)},
		{"t": "gale", "box": Rect2(-270, -130, 105, 365), "dir": Vector2(0, -1)},
]},
	{"id": "windway", "theme": "sky", "name": "One Way Over", "hint": "Each bridge only goes one way. The drop is death.",
		"shape": [["oct", -340, 0, 420, 620, 100], ["oct", 340, 0, 420, 620, 100], ["oct", 0, -175, 300, 130, 0], ["oct", 0, 175, 300, 130, 0]],
		"spawns": [Vector2(-390, 0), Vector2(380, 0)], "ways": [Vector2(-190, -175), Vector2(190, -175), Vector2(-190, 175), Vector2(190, 175)], "f": [
		{"t": "gale", "box": Rect2(-160, -250, 320, 150), "dir": Vector2(1, 0)},
		{"t": "gale", "box": Rect2(-160, 100, 320, 150), "dir": Vector2(-1, 0)},
		{"t": "rock", "p": Vector2(-330, 0), "r": 30.0}, {"t": "rock", "p": Vector2(330, 0), "r": 30.0},
]},
	{"id": "bellows", "theme": "sky", "name": "The Bellows", "hint": "Two gusts meet at the flower. Slip out above or below before the shots arrive.",
		"shape": [["ell", 0, 0, 305, 310], ["oct", 0, 0, 1090, 370, 80]],
		"spawns": [Vector2(-435, 0), Vector2(435, 0)], "f": [
		{"t": "gale", "box": Rect2(-335, -62, 265, 124), "dir": Vector2.RIGHT},
		{"t": "gale", "box": Rect2(70, -62, 265, 124), "dir": Vector2.LEFT},
		{"t": "bloom", "p": Vector2.ZERO},
		{"t": "rock", "p": Vector2(0, -157), "r": 33.0}, {"t": "rock", "p": Vector2(0, 157), "r": 33.0},
]},
	{"id": "switchback", "theme": "sky", "name": "Switchback", "hint": "Catch a sideways gust to change lanes. Step off early to fire down the gap.",
		"shape": [["oct", 0, 0, 1080, 600, 95]],
		"spawns": [Vector2(-425, 0), Vector2(425, 0)], "ways": [Vector2(0, -190), Vector2(0, 190)], "f": [
		{"t": "pit", "box": Rect2(-105, -95, 210, 190)},
		{"t": "gale", "box": Rect2(-300, -165, 115, 325), "dir": Vector2.DOWN},
		{"t": "gale", "box": Rect2(185, -160, 115, 325), "dir": Vector2.UP},
		{"t": "rock", "p": Vector2(-115, -232), "r": 29.0}, {"t": "rock", "p": Vector2(115, 232), "r": 29.0},
]},
	{"id": "dandelion", "theme": "sky", "name": "The Dandelion Clock", "hint": "Shots orbit clockwise. When the flower glows gold, get beyond the seeds or brace for the burst!",
		"shape": [["ell", 0, 0, 338, 323], ["ell", -350, 0, 192, 202], ["ell", 350, 0, 192, 202]],
		"spawns": [Vector2(-415, 0), Vector2(415, 0)], "f": [
		{"t": "bloom", "p": Vector2.ZERO},
]},
	# ------------------------------------------------ silk: the edge is a wall of webs, and so are some patches of floor
	{"id": "wheel", "theme": "silk", "name": "The Spinning Wheel", "hint": "A ring of webs round the hub. Touch a web and you are stuck for half a second.",
		"shape": [["oct", 0, 0, 1040, 620, 150]],
		"spawns": [Vector2(-370, 0), Vector2(370, 0)], "f": [
		{"t": "cobweb", "p": Vector2(190, 0), "r": 42.0}, {"t": "cobweb", "p": Vector2(95, 165), "r": 42.0},
		{"t": "cobweb", "p": Vector2(-95, 165), "r": 42.0}, {"t": "cobweb", "p": Vector2(-190, 0), "r": 42.0},
		{"t": "cobweb", "p": Vector2(-95, -165), "r": 42.0}, {"t": "cobweb", "p": Vector2(95, -165), "r": 42.0},
		{"t": "rock", "p": Vector2(0, 0), "r": 28.0},
		{"t": "bloom", "p": Vector2(0, -75)}, {"t": "bloom", "p": Vector2(0, 75)},
]},
	{"id": "funnel", "theme": "silk", "name": "Funnel Web", "hint": "Hold the high ground in the funnel. Webs guard the low ground.",
		"shape": [["ell", 0, 0, 520, 305]],
		"spawns": [Vector2(-390, 0), Vector2(390, 0)], "f": [
		{"t": "high", "box": Rect2(-130, -90, 260, 180), "h": 1},
		{"t": "ramp", "box": Rect2(-270, -50, 140, 100), "up": Vector2(1, 0), "h": 1},
		{"t": "ramp", "box": Rect2(130, -50, 140, 100), "up": Vector2(-1, 0), "h": 1},
		{"t": "cobweb", "p": Vector2(0, -205), "r": 48.0}, {"t": "cobweb", "p": Vector2(0, 205), "r": 48.0},
		{"t": "cobweb", "p": Vector2(-250, -140), "r": 38.0}, {"t": "cobweb", "p": Vector2(250, 140), "r": 38.0},
]},
	{"id": "gossamer", "theme": "silk", "name": "Gossamer Bridge", "hint": "Two lobes joined by a narrow web-hung bridge. Go through the gap.",
		"shape": [["ell", -300, 0, 230, 290], ["ell", 300, 0, 230, 290], ["oct", 0, 0, 260, 200, 0]],
		"spawns": [Vector2(-330, 0), Vector2(330, 0)], "ways": [Vector2(0, 0)], "f": [
		{"t": "cobweb", "p": Vector2(0, -75), "r": 42.0}, {"t": "cobweb", "p": Vector2(0, 75), "r": 42.0},
		{"t": "rock", "p": Vector2(-300, -130), "r": 28.0}, {"t": "rock", "p": Vector2(300, 130), "r": 28.0},
		{"t": "bloom", "p": Vector2(-390, -150)}, {"t": "bloom", "p": Vector2(390, 150)},
]},
	{"id": "larder", "theme": "silk", "name": "The Larder", "hint": "Webs everywhere. Knock them into a web and they are stuck.",
		"shape": [["oct", 0, 0, 1000, 600, 120]],
		"spawns": [Vector2(-370, 0), Vector2(370, 0)], "f": [
		{"t": "cobweb", "p": Vector2(-200, -150), "r": 44.0}, {"t": "cobweb", "p": Vector2(200, 150), "r": 44.0},
		{"t": "cobweb", "p": Vector2(-200, 150), "r": 44.0}, {"t": "cobweb", "p": Vector2(200, -150), "r": 44.0},
		{"t": "cobweb", "p": Vector2(0, 0), "r": 50.0},
		{"t": "cobweb", "p": Vector2(0, -230), "r": 36.0}, {"t": "cobweb", "p": Vector2(0, 230), "r": 36.0},
		{"t": "spring", "p": Vector2(-330, -170), "r": 40.0}, {"t": "spring", "p": Vector2(330, 170), "r": 40.0},
]},
	{"id": "loom", "theme": "silk", "name": "The Loom", "hint": "Weave between the staggered webs or take the long way around the stones.",
		"shape": [["oct", 0, 0, 1080, 630, 115]],
		"spawns": [Vector2(-430, 0), Vector2(430, 0)], "f": [
		{"t": "cobweb", "p": Vector2(-205, -155), "r": 52.0}, {"t": "cobweb", "p": Vector2(-205, 50), "r": 52.0},
		{"t": "cobweb", "p": Vector2(0, -105), "r": 48.0}, {"t": "cobweb", "p": Vector2(0, 105), "r": 48.0},
		{"t": "cobweb", "p": Vector2(205, -50), "r": 52.0}, {"t": "cobweb", "p": Vector2(205, 155), "r": 52.0},
		{"t": "rock", "p": Vector2(-205, 200), "r": 34.0}, {"t": "rock", "p": Vector2(205, -200), "r": 34.0},
]},
	{"id": "weaver", "theme": "silk", "name": "The Weaver's Web", "hint": "A giant spider walks outside. Touch any web and it spits at you: break free, or walk away before it lands. Two of a side carried off loses.",
		"shape": [["oct", 0, 0, 820, 480, 100]],
		"spawns": [Vector2(-290, 0), Vector2(290, 0)], "f": [
		{"t": "cobweb", "p": Vector2(-120, -100), "r": 40.0}, {"t": "cobweb", "p": Vector2(120, 100), "r": 40.0},
		{"t": "cobweb", "p": Vector2(-120, 100), "r": 40.0}, {"t": "cobweb", "p": Vector2(120, -100), "r": 40.0},
		{"t": "cobweb", "p": Vector2(0, 0), "r": 44.0},
		{"t": "cobweb", "p": Vector2(0, -170), "r": 34.0}, {"t": "cobweb", "p": Vector2(0, 170), "r": 34.0},
		{"t": "weaver", "p": Vector2(0, 345), "r": 60.0, "rx": 580.0, "ry": 345.0},
]},
	# ------------------------------------------------ lava
	{"id": "pools", "theme": "lava", "name": "Ember Pools", "hint": "Pools of lava burn whoever stands in them.",
		"shape": [["oct", 0, 0, 1040, 620, 190]],
		"spawns": [Vector2(-370, 0), Vector2(350, 0)], "f": [
		{"t": "pool", "p": Vector2(0, -190), "r": 75.0},
		{"t": "pool", "p": Vector2(0, 190), "r": 75.0},
		{"t": "pool", "p": Vector2(0, 0), "r": 55.0},
		{"t": "pool", "p": Vector2(-200, -145), "r": 42.0},
		{"t": "pool", "p": Vector2(200, 145), "r": 42.0},
		{"t": "pool", "p": Vector2(265, -170), "r": 45.0},
		{"t": "pool", "p": Vector2(-265, 170), "r": 45.0},
		{"t": "rock", "p": Vector2(-135, -40), "r": 26.0},
		{"t": "rock", "p": Vector2(135, 40), "r": 26.0},
]},
	{"id": "crucible", "theme": "lava", "backdrop": "lava", "name": "The Crucible", "hint": "A diamond round a lake of fire. The points are a long fall.", "min_radius": 230.0,
		"shape": [["poly", -560, 0, 0, -325, 560, 0, 0, 325]],
		"spawns": [Vector2(-370, 0), Vector2(360, 0)], "f": [
		{"t": "pool", "p": Vector2(0, 0), "r": 112.0},
		{"t": "rock", "p": Vector2(-200, -95), "r": 28.0},
		{"t": "rock", "p": Vector2(200, -95), "r": 28.0},
		{"t": "rock", "p": Vector2(-200, 95), "r": 28.0},
		{"t": "rock", "p": Vector2(200, 95), "r": 28.0},
]},
	{"id": "rivers", "theme": "lava", "backdrop": "lava", "name": "Rivers of Fire", "hint": "Cross at the gaps, or burn.",
		"shape": [["oct", 0, 0, 1100, 320, 0], ["oct", 0, 0, 500, 650, 0]],
		"spawns": [Vector2(-390, 0), Vector2(390, 0)], "ways": [Vector2(-90, -138), Vector2(90, -138), Vector2(-90, 138), Vector2(90, 138)], "f": [
		{"t": "river", "a": Vector2(0, -325), "b": Vector2(0, -215), "w": 28.0},
		{"t": "river", "a": Vector2(0, -60), "b": Vector2(0, 60), "w": 28.0},
		{"t": "river", "a": Vector2(0, 215), "b": Vector2(0, 325), "w": 28.0},
		{"t": "river", "a": Vector2(-550, 0), "b": Vector2(-480, 0), "w": 24.0},
		{"t": "river", "a": Vector2(480, 0), "b": Vector2(550, 0), "w": 24.0},
		{"t": "wall", "a": Vector2(-130, -120), "b": Vector2(-130, -40)},
		{"t": "wall", "a": Vector2(130, 40), "b": Vector2(130, 120)},
]},
	{"id": "vents", "theme": "lava", "name": "Vent Field", "hint": "Glowing vents are about to erupt.",
		"shape": [["oct", 0, 0, 1100, 610, 70]],
		"spawns": [Vector2(-430, 0), Vector2(420, 0)], "f": [
		{"t": "vent", "p": Vector2(0, 0), "r": 80.0, "period": 4.0, "phase": 0.0},
		{"t": "vent", "p": Vector2(-160, -175), "r": 70.0, "period": 4.0, "phase": 1.3},
		{"t": "vent", "p": Vector2(160, 175), "r": 70.0, "period": 4.0, "phase": 1.3},
		{"t": "vent", "p": Vector2(160, -175), "r": 70.0, "period": 4.0, "phase": 2.6},
		{"t": "vent", "p": Vector2(-160, 175), "r": 70.0, "period": 4.0, "phase": 2.6},
		{"t": "vent", "p": Vector2(-290, 0), "r": 56.0, "period": 5.0, "phase": 3.5},
		{"t": "vent", "p": Vector2(290, 0), "r": 56.0, "period": 5.0, "phase": 3.5},
		{"t": "vent", "p": Vector2(-400, -190), "r": 60.0, "period": 5.0, "phase": 1.0},
		{"t": "vent", "p": Vector2(400, 190), "r": 60.0, "period": 5.0, "phase": 1.0},
		{"t": "rock", "p": Vector2(-125, 0), "r": 24.0},
		{"t": "rock", "p": Vector2(125, 0), "r": 24.0},
]},
	{"id": "furnace", "theme": "lava", "backdrop": "lava", "name": "The Turning Furnace", "hint": "Arms of fire sweep the floor. The far corners are safe, for now.",
		"shape": [["poly", -560, 0, -300, -325, 300, -325, 560, 0, 300, 325, -300, 325]],
		"spawns": [Vector2(-420, 0), Vector2(420, 0)], "f": [
		{"t": "arm", "angle": PI / 2.0, "spin": 0.5, "len": 335.0},
		{"t": "arm", "angle": -PI / 2.0, "spin": 0.5, "len": 335.0},
		{"t": "pool", "p": Vector2(0, 0), "r": 46.0},
		{"t": "rock", "p": Vector2(-250, -180), "r": 30.0},
		{"t": "rock", "p": Vector2(250, 180), "r": 30.0},
]},
	# ------------------------------------------------ traps
	{"id": "static", "theme": "trap", "name": "Static Floor", "hint": "Yellow plates paralyze whatever steps on them.",
		"shape": [["oct", 0, 0, 1120, 430, 70]],
		"spawns": [Vector2(-430, 0), Vector2(420, 0)], "f": [
		{"t": "stun", "p": Vector2(0, 0)},
		{"t": "stun", "p": Vector2(0, -150)},
		{"t": "stun", "p": Vector2(0, 150)},
		{"t": "stun", "p": Vector2(-110, -65)},
		{"t": "stun", "p": Vector2(110, 65)},
		{"t": "stun", "p": Vector2(-260, 100)},
		{"t": "stun", "p": Vector2(260, -100)},
		{"t": "stun", "p": Vector2(-110, 150)},
		{"t": "stun", "p": Vector2(110, -150)},
		{"t": "wall", "a": Vector2(-55, -85), "b": Vector2(55, -85), "period": 6.0, "phase": 0.0, "up": 2.6},
		{"t": "wall", "a": Vector2(-55, 85), "b": Vector2(55, 85), "period": 6.0, "phase": 0.0, "up": 2.6},
		{"t": "wall", "a": Vector2(-185, -60), "b": Vector2(-185, 60), "period": 6.0, "phase": 3.0, "up": 2.6},
		{"t": "wall", "a": Vector2(185, -60), "b": Vector2(185, 60), "period": 6.0, "phase": 3.0, "up": 2.6},
]},
	{"id": "wild", "theme": "trap", "name": "Wild Circuit", "hint": "Two yards and a crossing. Every node does something different.",
		"shape": [["oct", -340, 0, 400, 640, 80], ["oct", 340, 0, 400, 640, 80], ["oct", 0, 0, 360, 270, 0]],
		"spawns": [Vector2(-390, 0), Vector2(370, 0)], "ways": [Vector2(-150, 0), Vector2(0, 0), Vector2(150, 0)], "f": [
		{"t": "node", "p": Vector2(0, 0)},
		{"t": "node", "p": Vector2(-330, -200)},
		{"t": "node", "p": Vector2(330, 200)},
		{"t": "node", "p": Vector2(-330, 200)},
		{"t": "node", "p": Vector2(330, -200)},
		{"t": "node", "p": Vector2(-195, 0)},
		{"t": "node", "p": Vector2(195, 0)},
		{"t": "wall", "a": Vector2(-80, -135), "b": Vector2(-80, -30), "period": 6.0, "phase": 0.0, "up": 2.6},
		{"t": "wall", "a": Vector2(80, 30), "b": Vector2(80, 135), "period": 6.0, "phase": 3.0, "up": 2.6},
		{"t": "wall", "a": Vector2(-410, -90), "b": Vector2(-270, -90), "period": 6.0, "phase": 1.5, "up": 2.6},
		{"t": "wall", "a": Vector2(270, 90), "b": Vector2(410, 90), "period": 6.0, "phase": 4.5, "up": 2.6},
]},
	{"id": "gates", "theme": "trap", "name": "Blink Gates", "hint": "Two islands. Take the bridge, or a gate.",
		"shape": [["oct", -340, 0, 420, 630, 100], ["oct", 340, 0, 420, 630, 100], ["oct", 0, 0, 300, 130, 0]],
		"spawns": [Vector2(-390, 0), Vector2(370, 0)], "ways": [Vector2(-170, 0), Vector2(0, 0), Vector2(170, 0)], "f": [
		{"t": "gate", "p": Vector2(-240, -220), "q": Vector2(240, 220)},
		{"t": "gate", "p": Vector2(240, -220), "q": Vector2(-240, 220)},
		{"t": "stun", "p": Vector2(0, 0)},
		{"t": "wall", "a": Vector2(-75, -55), "b": Vector2(-75, 55), "period": 6.0, "phase": 0.0, "up": 2.6},
		{"t": "wall", "a": Vector2(75, -55), "b": Vector2(75, 55), "period": 6.0, "phase": 3.0, "up": 2.6},
		{"t": "wall", "a": Vector2(-390, -110), "b": Vector2(-270, -110), "period": 6.0, "phase": 1.5, "up": 2.6},
		{"t": "wall", "a": Vector2(270, 110), "b": Vector2(390, 110), "period": 6.0, "phase": 4.5, "up": 2.6},
]},
	{"id": "repulsor", "theme": "trap", "name": "The Repulsor", "hint": "A pinball table. The orbs fling anything that touches them.",
		"shape": [["poly", -330, -320, 330, -320, 560, 320, -560, 320]],
		"spawns": [Vector2(-360, 60), Vector2(350, 40)], "f": [
		{"t": "bumper", "p": Vector2(0, 0), "r": 48.0},
		{"t": "bumper", "p": Vector2(-20, -200), "r": 30.0},
		{"t": "bumper", "p": Vector2(20, 200), "r": 30.0},
		{"t": "bumper", "p": Vector2(-255, -215), "r": 26.0},
		{"t": "bumper", "p": Vector2(255, -215), "r": 26.0},
		{"t": "bumper", "p": Vector2(-340, 215), "r": 32.0},
		{"t": "bumper", "p": Vector2(340, 215), "r": 32.0},
		{"t": "node", "p": Vector2(0, -110)},
		{"t": "node", "p": Vector2(0, 110)},
		{"t": "wall", "a": Vector2(-160, -40), "b": Vector2(-160, 40), "period": 5.0, "phase": 0.0, "up": 2.2},
		{"t": "wall", "a": Vector2(160, -40), "b": Vector2(160, 40), "period": 5.0, "phase": 2.5, "up": 2.2},
]},
	{"id": "tesla", "theme": "trap", "name": "Tesla Ring", "hint": "The coils spark before they zap. Get out of the line.",
		"shape": [["poly", 0, -330, 500, -185, 500, 185, 0, 330, -500, 185, -500, -185]],
		"spawns": [Vector2(-390, 0), Vector2(380, 0)], "f": [
		{"t": "arc", "a": Vector2(0, -270), "b": Vector2(-270, -150), "period": 4.5, "phase": 0.0},
		{"t": "arc", "a": Vector2(270, -150), "b": Vector2(270, 150), "period": 4.5, "phase": 0.0},
		{"t": "arc", "a": Vector2(0, 270), "b": Vector2(-270, 150), "period": 4.5, "phase": 0.0},
		{"t": "arc", "a": Vector2(0, -270), "b": Vector2(0, 270), "period": 4.5, "phase": 1.5},
		{"t": "arc", "a": Vector2(-270, -150), "b": Vector2(270, 150), "period": 4.5, "phase": 3.0},
		{"t": "arc", "a": Vector2(-270, 150), "b": Vector2(270, -150), "period": 4.5, "phase": 3.0},
		{"t": "wall", "a": Vector2(-140, -45), "b": Vector2(-140, 45), "period": 6.0, "phase": 1.0, "up": 2.6},
		{"t": "wall", "a": Vector2(140, -45), "b": Vector2(140, 45), "period": 6.0, "phase": 4.0, "up": 2.6},
]},
	# ------------------------------------------------ grove
	{"id": "litter", "theme": "grove", "name": "Leaf Litter", "hint": "Under the leaves, nobody can see you.",
		"shape": [["poly", -510, -90, -410, -270, -150, -300, 60, -235, 300, -320, 510, -180, 540, 90, 390, 290, 130, 250, -120, 320, -430, 260, -550, 80]],
		"spawns": [Vector2(-390, 0), Vector2(380, -30)], "f": [
		{"t": "leaves", "p": Vector2(0, 0), "r": 80.0},
		{"t": "leaves", "p": Vector2(-110, -205), "r": 72.0},
		{"t": "leaves", "p": Vector2(120, 195), "r": 72.0},
		{"t": "leaves", "p": Vector2(260, -150), "r": 66.0},
		{"t": "leaves", "p": Vector2(-260, 140), "r": 66.0},
		{"t": "leaves", "p": Vector2(-390, -150), "r": 56.0},
		{"t": "leaves", "p": Vector2(400, 140), "r": 56.0},
		{"t": "bloom", "p": Vector2(0, -135)},
		{"t": "bloom", "p": Vector2(0, 135)},
		{"t": "wall", "a": Vector2(-160, -80), "b": Vector2(-90, -130)},
		{"t": "wall", "a": Vector2(90, 130), "b": Vector2(160, 80)},
]},
	{"id": "grass", "theme": "grove", "name": "Tall Grass", "hint": "Cross the open ground between the green bands.",
		"shape": [["oct", 0, 0, 1120, 610, 150]],
		"spawns": [Vector2(-440, 0), Vector2(430, 0)], "f": [
		{"t": "leaves", "p": Vector2(-200, -200), "r": 62.0},
		{"t": "leaves", "p": Vector2(-110, -200), "r": 62.0},
		{"t": "leaves", "p": Vector2(-20, -200), "r": 62.0},
		{"t": "leaves", "p": Vector2(70, -200), "r": 62.0},
		{"t": "leaves", "p": Vector2(160, -200), "r": 62.0},
		{"t": "leaves", "p": Vector2(-135, 0), "r": 58.0},
		{"t": "leaves", "p": Vector2(-45, 0), "r": 58.0},
		{"t": "leaves", "p": Vector2(45, 0), "r": 58.0},
		{"t": "leaves", "p": Vector2(135, 0), "r": 58.0},
		{"t": "leaves", "p": Vector2(-160, 200), "r": 62.0},
		{"t": "leaves", "p": Vector2(-70, 200), "r": 62.0},
		{"t": "leaves", "p": Vector2(20, 200), "r": 62.0},
		{"t": "leaves", "p": Vector2(110, 200), "r": 62.0},
		{"t": "leaves", "p": Vector2(200, 200), "r": 62.0},
		{"t": "bloom", "p": Vector2(0, -100)},
		{"t": "bloom", "p": Vector2(0, 100)},
		{"t": "rock", "p": Vector2(-285, -105), "r": 24.0},
		{"t": "rock", "p": Vector2(285, 105), "r": 24.0},
]},
	{"id": "blooms", "theme": "grove", "name": "Bloom Garden", "hint": "Four flower beds. Flowers heal you, then need time to regrow.",
		"shape": [["ell", -270, -135, 240, 188], ["ell", 270, -135, 240, 188], ["ell", -270, 135, 240, 188], ["ell", 270, 135, 240, 188], ["oct", 0, 0, 460, 340, 0]],
		"spawns": [Vector2(-380, 0), Vector2(370, 0)], "ways": [Vector2(-270, -135), Vector2(270, -135), Vector2(-270, 135), Vector2(270, 135), Vector2(0, 0)], "f": [
		{"t": "bloom", "p": Vector2(0, 0)},
		{"t": "bloom", "p": Vector2(0, -125)},
		{"t": "bloom", "p": Vector2(0, 125)},
		{"t": "bloom", "p": Vector2(-320, -180)},
		{"t": "bloom", "p": Vector2(320, 180)},
		{"t": "bloom", "p": Vector2(320, -180)},
		{"t": "bloom", "p": Vector2(-320, 180)},
		{"t": "leaves", "p": Vector2(-200, -170), "r": 58.0},
		{"t": "leaves", "p": Vector2(200, 170), "r": 58.0},
		{"t": "leaves", "p": Vector2(200, -170), "r": 58.0},
		{"t": "leaves", "p": Vector2(-200, 170), "r": 58.0},
		{"t": "wall", "a": Vector2(-95, -65), "b": Vector2(-95, 65)},
		{"t": "wall", "a": Vector2(95, -65), "b": Vector2(95, 65)},
]},
	{"id": "oldtree", "theme": "grove", "name": "The Old Tree", "hint": "Hit the tree and it drops a healing fruit.",
		"shape": [["oct", 0, 0, 580, 640, 180], ["oct", 0, 0, 1120, 260, 70]],
		"spawns": [Vector2(-430, 0), Vector2(420, 0)], "f": [
		{"t": "tree", "p": Vector2(0, 0), "r": 52.0, "canopy": 128.0},
		{"t": "leaves", "p": Vector2(-90, -240), "r": 52.0},
		{"t": "leaves", "p": Vector2(90, 240), "r": 52.0},
		{"t": "leaves", "p": Vector2(-340, -50), "r": 55.0},
		{"t": "leaves", "p": Vector2(340, 50), "r": 55.0},
		{"t": "rock", "p": Vector2(-170, -160), "r": 24.0},
		{"t": "rock", "p": Vector2(170, 160), "r": 24.0},
		{"t": "wall", "a": Vector2(20, -200), "b": Vector2(100, -200)},
		{"t": "wall", "a": Vector2(-100, 200), "b": Vector2(-20, 200)},
]},
	{"id": "thicket", "theme": "grove", "name": "Deep Thicket", "hint": "A winding hollow, nearly all cover. A spring heals in the middle.",
		"shape": [["oct", -340, -70, 440, 500, 90], ["oct", 0, 0, 320, 340, 0], ["oct", 340, 70, 440, 500, 90]],
		"spawns": [Vector2(-400, -90), Vector2(390, 90)], "ways": [Vector2(-170, 0), Vector2(0, 0), Vector2(170, 0)], "f": [
		{"t": "spring", "p": Vector2(0, 0), "r": 56.0},
		{"t": "leaves", "p": Vector2(0, -120), "r": 66.0},
		{"t": "leaves", "p": Vector2(0, 120), "r": 66.0},
		{"t": "leaves", "p": Vector2(-130, -55), "r": 62.0},
		{"t": "leaves", "p": Vector2(130, 55), "r": 62.0},
		{"t": "leaves", "p": Vector2(-300, -220), "r": 66.0},
		{"t": "leaves", "p": Vector2(-380, 60), "r": 66.0},
		{"t": "leaves", "p": Vector2(-250, -70), "r": 62.0},
		{"t": "leaves", "p": Vector2(300, 220), "r": 66.0},
		{"t": "leaves", "p": Vector2(380, -60), "r": 66.0},
		{"t": "leaves", "p": Vector2(250, 70), "r": 62.0},
		{"t": "wall", "a": Vector2(-200, 30), "b": Vector2(-200, 110)},
		{"t": "wall", "a": Vector2(200, -110), "b": Vector2(200, -30)},
		{"t": "rock", "p": Vector2(-440, -200), "r": 22.0},
		{"t": "rock", "p": Vector2(440, 200), "r": 22.0},
]},
]

var id := ""
var title := ""
var hint := ""
var theme := ""
var backdrop := ""  # Optional setting independent of combat theme.
var min_radius := 140.0
var shapes: Array = []   # polygons making up the floor; empty means a plain circle
var spawns: Array = []
var ways: Array = []
var radius := 345.0      # the arena's current size: 345 is full, less while it shrinks
var hills := false       # ground that gives cover and bends how abilities travel (terrain.gd)
var features: Array = []
var taken := [0, 0]         # silk: wizards the weaver has carried off, by team
var everything: Array = []  # a large world's features; `features` is then only what is near the player
var centre := Vector2i.ZERO  # the cell the route grid lies round; it follows the player in a large world
var known := {}  # 16 by 16 route pages near this player
var scouted := 0  # how far through the cells round the player that has got
var fruits: Array = []  # {"pos", "t"}
var time := 0.0
var fruit_wait := 0.0
var grid: AStarGrid2D = null  # for finding a way round things
var grid_time := 0.0
var static_radius := -1.0  # the floor size the fixed part of the grid was made for
var static_shut := PackedByteArray()  # per cell: blocked by something that never moves
var dyn_cells: Array = []  # cells that fire, vents and rising walls can reach
var has_moving := false
var _tall := -1
var _fixed_only := false  # height without moving ground, for the route grid's fixed part
var cell := 24.0
var extent := Vector2i(27, 17)  # the route grid reaches this many cells each way
var windy: Array = []  # route cells in a gale: [cell, wind direction]


const NEAR := Vector2(1400, 1100)  # how far round the player a large world's features are awake
const FOLLOW_STEP := 6             # cells you walk before that is worked out again


# Each square of scenery is also a ground tile. Index the seeded descriptors
# once, but only activate the union of the party's windows. Indices preserve
# generation order, including features spanning more than one chunk.
const CHUNK := Vector2(900, 800)
var chunk_features := {}
var chunk_camps := {}
var active_chunks := {}
var nearby_camps: Array = []
var anchors: Array = []
var routes := {}


static func chunk_at(p: Vector2) -> Vector2i:
	return Vector2i((p / CHUNK).floor())


static func chunks_in(box: Rect2) -> Array:
	var lo := chunk_at(box.position)
	var hi := chunk_at(box.end)
	var result := []
	for x in range(lo.x, hi.x + 1):
		for y in range(lo.y, hi.y + 1):
			result.append(Vector2i(x,y))
	return result


func index_camps(camps: Array) -> void:
	for i in camps.size():
		var key := chunk_at(Vector2(camps[i][0], camps[i][1]))
		if not chunk_camps.has(key):
			chunk_camps[key] = []
		chunk_camps[key].append(i)


func follow(p: Vector2) -> void:
	follow_many([p])


func follow_many(points: Array) -> void:
	if everything.is_empty() or points.is_empty():
		return
	if squares.is_empty():
		_sort_into_squares()
	var changed := points.size() != anchors.size()
	anchors.resize(points.size())
	for i in points.size():
		var at := Vector2i((points[i] / cell).round())
		var gap: Vector2i = (at - anchors[i]).abs() if anchors[i] != null else Vector2i.ZERO
		if anchors[i] == null or maxi(gap.x, gap.y) >= FOLLOW_STEP:
			anchors[i] = at
			changed = true
	if changed:
		var boxes := []
		var ids := {}
		active_chunks.clear()
		nearby_camps.clear()
		for at in anchors:
			var box := Rect2(Vector2(at) * cell - NEAR, NEAR * 2)
			boxes.append(box)
			for key in chunks_in(box):
				if active_chunks.has(key):
					continue
				active_chunks[key] = true
				nearby_camps.append_array(chunk_camps.get(key, []))
				for n in chunk_features.get(key, []):
					ids[n] = true
		nearby_camps.sort()
		var ordered := ids.keys()
		ordered.sort()
		features = []
		for n in ordered:
			for box in boxes:
				if _seen(everything[n], box):
					features.append(everything[n])
					break
		_recenter(anchors[0])
		for key in routes.keys():
			if not key in anchors:
				routes.erase(key)
	_scout()


func _recenter(at: Vector2i) -> void:
	if centre != at or _tall < 0:
		centre = at
		grid = null
		_tall = 1
		scouted = 0
		var keep := Rect2i(at - extent, extent * 2 + Vector2i.ONE).grow(16)
		for page in known.keys():
			if not keep.has_point(page * 16):
				known.erase(page)


# A distant friend needs a separate AStar grid. Share feature references, never
# copy a world per friend. Build only on the first route request in that window.
func _route_for(p: Vector2):
	var nearest := centre
	var pos := p / cell
	for at in anchors:
		if pos.distance_squared_to(Vector2(at)) < pos.distance_squared_to(Vector2(nearest)):
			nearest = at
	if nearest == centre:
		return self
	if not routes.has(nearest):
		var other = get_script().new()
		other.id = id
		other.theme = theme
		other.shapes = shapes
		other.everything = everything
		other.squares = squares
		other.cell = cell
		other.extent = extent
		other._recenter(nearest)
		routes[nearest] = other
	var route = routes[nearest]
	route.features = features
	route.time = time
	route.radius = radius
	return route


const SQUARE := 256.0
const NOTHING: Array = []

var squares := {}  # a large world's features by the square they can be felt in


## The features that could matter at `p`. In a large world that is a handful, looked up.
func here(p: Vector2) -> Array:
	if everything.is_empty():
		return features
	return squares.get(Vector2i((p / SQUARE).floor()), NOTHING)


func _sort_into_squares() -> void:
	for index in everything.size():
		var f: Dictionary = everything[index]
		var box: Rect2
		if f.has("box"):
			box = f.box
		elif f.has("a"):
			box = Rect2(f.a, Vector2.ZERO).expand(f.b).grow(f.get("w", WALL_HALF))
		else:
			box = Rect2(f.p, Vector2.ZERO).expand(f.get("q", f.p)).grow(maxf(f.get("r", 40.0), f.get("canopy", 0.0)))
		box = box.grow(80.0)  # the most any check looks beyond a feature's own edge
		for key in chunks_in(box):
			if not chunk_features.has(key):
				chunk_features[key] = []
			chunk_features[key].append(index)
		var lo := Vector2i((box.position / SQUARE).floor())
		var hi := Vector2i((box.end / SQUARE).floor())
		for x in range(lo.x, hi.x + 1):
			for y in range(lo.y, hi.y + 1):
				var at := Vector2i(x, y)
				if not squares.has(at):
					squares[at] = []
				squares[at].append(f)


## Works out a few route cells a frame, so that new ground never costs a long one.
func _scout() -> void:
	var tall := extent.y * 2 + 1
	var todo := 24
	while scouted < (extent.x * 2 + 1) * tall and todo > 0:
		var c := centre - extent + Vector2i(scouted / tall, scouted % tall)
		scouted += 1
		if _cached_cell(c) == 0:
			_look(c)
			todo -= 1


func _cached_cell(c: Vector2i) -> int:
	var page := Vector2i(c.x >> 4, c.y >> 4)
	if not known.has(page):
		return 0
	return known[page][(c.x & 15) * 16 + (c.y & 15)]


func _look(c: Vector2i) -> bool:
	var state := _cached_cell(c)
	if state == 0:
		var page := Vector2i(c.x >> 4, c.y >> 4)
		if not known.has(page):
			var cells := PackedByteArray()
			cells.resize(256)
			known[page] = cells
		var was_fixed := _fixed_only
		_fixed_only = true
		state = 2 if _shut(Vector2(c) * cell) else 1
		_fixed_only = was_fixed
		known[page][(c.x & 15) * 16 + (c.y & 15)] = state
	return state == 2


## An empty id is the plain platform.
static func make(map_id: String):
	var m = load("res://maps.gd").new()
	for layout in LAYOUTS:
		if layout.id != map_id:
			continue
		m.id = layout.id
		m.title = layout.name
		m.hint = layout.hint
		m.theme = layout.theme
		if layout.theme == "venom":
			m.nest = Nest.new()
		if layout.theme == "tide":
			m.shore = Shore.new()
		if layout.theme == "swarm":
			m.colony = Colony.new()
		if layout.theme == "glow":
			m.glow = Glow.new()
		m.backdrop = layout.get("backdrop", "")
		m.min_radius = layout.get("min_radius", 185.0)
		m.spawns = layout.spawns
		m.ways = layout.get("ways", [])
		for piece in layout.shape:
			m.shapes.append(_piece(piece))
		for f in layout.f:
			var copy: Dictionary = f.duplicate()
			copy.wait = 0.0
			m.features.append(copy)
	return m


static func ids() -> Array:
	return LAYOUTS.map(func(l): return l.id)


## The maps for a run of `count` rounds: the themes take turns and no map repeats.
static func run_order(count: int) -> Array:
	var themes: Array = THEME_ORDER.duplicate()
	themes.shuffle()
	var piles := {}
	for t in themes:
		piles[t] = LAYOUTS.filter(func(l): return l.theme == t).map(func(l): return l.id)
		piles[t].shuffle()
	var out: Array = []
	for i in count:
		var pile: Array = piles[themes[i % themes.size()]]
		out.append(pile[int(i / float(themes.size())) % pile.size()])
	return out


# ---------------------------------------------------------------- the floor

static func _piece(s: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	match s[0]:
		"poly":
			for i in range(1, s.size(), 2):
				out.append(Vector2(s[i], s[i + 1]))
		"ell":
			for i in 28:
				out.append(Vector2(s[1], s[2]) + Vector2(cos(TAU * i / 28.0) * s[3], sin(TAU * i / 28.0) * s[4]))
		"oct":
			var c := Vector2(s[1], s[2])
			var w: float = s[3] / 2.0
			var h: float = s[4] / 2.0
			var k: float = s[5]
			var corners := [Vector2(-w + k, -h), Vector2(w - k, -h), Vector2(w, -h + k), Vector2(w, h - k),
				Vector2(w - k, h), Vector2(-w + k, h), Vector2(-w, h - k), Vector2(-w, -h + k)]
			if k <= 0.0:
				corners = [Vector2(-w, -h), Vector2(w, -h), Vector2(w, h), Vector2(-w, h)]
			for p in corners:
				out.append(c + p)
	return out


## The floor shrinks towards the middle as a fight drags on.
func on_floor(p: Vector2) -> bool:
	if shapes.is_empty():
		return p.length() <= radius
	var q: Vector2 = p * (345.0 / radius)
	for shape in shapes:
		if Geometry2D.is_point_in_polygon(q, shape):
			return true
	return false


## Where a bug ends up when a wall stops it: along the wall if it can, else where it was.
func wall_stop(before: Vector2, to: Vector2) -> Vector2:
	for spot in [Vector2(to.x, before.y), Vector2(before.x, to.y), before]:
		if on_floor(spot):
			return spot
	return nearest_floor(to)  # the walls closed in on it


## The closest footing to somewhere over the lava.
func nearest_floor(p: Vector2) -> Vector2:
	if on_floor(p):
		return p
	for i in range(1, 28):
		for k in 16:
			var d := Vector2.from_angle(TAU * k / 16.0)
			if on_floor(p + d * i * 24.0):
				return p + d * (i * 24.0 + 16.0)
	return Vector2.ZERO


## Which way to lean to get away from an edge within `margin`; zero when there is none.
func edge_push(p: Vector2, margin: float) -> Vector2:
	var push := Vector2.ZERO
	for k in 8:
		var d := Vector2.from_angle(TAU * k / 8.0)
		if not on_floor(p + d * margin):
			push -= d
	return push.normalized()


## Can you walk straight from one point to the other without burning?
func walkable(from: Vector2, to: Vector2) -> bool:
	var count := int(from.distance_to(to) / 28.0)
	for i in range(1, count + 1):
		var p: Vector2 = from.lerp(to, float(i) / (count + 1))
		if not on_floor(p) or burning(p):
			return false
	return true


## Where to head for `to`: straight there, or through one of the map's crossing points.
func waypoint(from: Vector2, to: Vector2) -> Vector2:
	if ways.is_empty() or walkable(from, to):
		return to
	var best := to
	var cost := INF
	for point in ways:
		var w: Vector2 = point * (radius / 345.0)
		if from.distance_to(w) < 34.0 or not walkable(from, w):
			continue
		var c: float = from.distance_to(w) + w.distance_to(to) + (0.0 if walkable(w, to) else 600.0)
		if c < cost:
			cost = c
			best = w
	return best


# ---------------------------------------------------------------- height

const STEP := 0.35  # the most you can climb in one go; anything steeper is a cliff


## How high the ground is at `p`: 0 the floor, 1 or more on a terrace, -1 over a pit.
## Does this map have any raised ground or holes at all? Most do not, so height is just 0.
func _has_height() -> bool:
	if _tall < 0:
		_tall = 1 if deadly() or features.any(func(f): return f.t == "high" or f.t == "ramp" or f.t == "pit" or f.t == "shift") else 0
	return _tall == 1


func height(p: Vector2) -> float:
	if not _has_height():
		return 0.0
	if deadly() and not on_floor(p):
		return -1.0  # off the edge of a sky map is a drop like any other
	var h := 0.0
	for f in here(p):
		match f.t:
			"pit":
				if f.box.has_point(p) and not Works.carried(self, p):
					return -1.0
			"ramp":
				var box: Rect2 = f.box
				if box.has_point(p):
					var k: float
					if f.up.x > 0.0:
						k = (p.x - box.position.x) / box.size.x
					elif f.up.x < 0.0:
						k = (box.end.x - p.x) / box.size.x
					elif f.up.y > 0.0:
						k = (p.y - box.position.y) / box.size.y
					else:
						k = (box.end.y - p.y) / box.size.y
					return f.h - 1.0 + k
			"high":
				if f.box.has_point(p):
					h = maxf(h, f.h)
			"shift":
				if not _fixed_only and f.box.has_point(p) and shift_live(f):
					if f.d < 0:
						return -1.0
					h = maxf(h, 1.0)
	return h


## Is this moving ground up (or open) right now, or about to be?
func shift_live(f: Dictionary) -> bool:
	var c := _cycle(f)
	return c >= SHIFT_WARN and c < SHIFT_WARN + f.up


func shift_warn(f: Dictionary) -> bool:
	return _cycle(f) < SHIFT_WARN


## Is `p` over ground that is rising right now? Whoever was already standing there goes up with it.
func rising_at(p: Vector2) -> bool:
	for f in here(p):
		if f.t == "shift" and f.d > 0 and f.box.has_point(p) and shift_live(f):
			return true
	return false


## Is `p` over a pit that is open right now?
func opening_at(p: Vector2) -> bool:
	for f in here(p):
		if f.t == "shift" and f.d < 0 and f.box.has_point(p) and shift_live(f):
			return true
	return false


## Ground that is moving or about to: routes keep out of it, and so do bugs with any sense.
func shifting_at(p: Vector2, margin: float = 0.0) -> bool:
	for f in here(p):
		if f.t == "shift" and (shift_live(f) or shift_warn(f)) and f.box.grow(margin).has_point(p):
			return true
	return false


## The nearest ground that is not a pit, for a bug the floor just opened under.
func dry_spot(p: Vector2) -> Vector2:
	for reach in range(1, 14):
		for k in 16:
			var at: Vector2 = p + Vector2.from_angle(TAU * k / 16.0) * reach * 24.0
			if on_floor(at) and height(at) >= 0.0 and not shifting_at(at, 20.0):
				return at
	return nearest_floor(p)


## Burrow maps are walled in: the edge is a straight wall, not a drop or lava.
func walled() -> bool:
	return theme == "swarm" or theme == "earth" or theme == "silk" or (theme == "charge" and id != "titan")


## A silk map's edge is a wall of webs: whatever walks into it is caught, and shots stop.
func webbed() -> bool:
	return theme == "silk"


## Sky maps hang over nothing: whatever goes down there is gone.
func deadly() -> bool:
	return id == "titan" or (theme == "sky" and not id.begins_with("area"))  # in the adventure a fall only hurts


## Can a step from `from` land on `to`? Down is always fine; a cliff or a pit is not.
func passable(from: Vector2, to: Vector2) -> bool:
	var there := height(to)
	return there >= 0.0 and there <= maxf(height(from), 0.0) + STEP


## Does higher ground than `from` stand between the two? Attacks reach down, never up.
func rises(from: Vector2, to: Vector2) -> bool:
	var top: float = maxf(height(from), 0.0) + STEP
	var count := int(from.distance_to(to) / 20.0) + 1
	for i in range(1, count + 1):
		if height(from.lerp(to, float(i) / count)) > top:
			return true
	return false


# ---------------------------------------------------------------- where is what

static func _near_line(p: Vector2, a: Vector2, b: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))


## Seconds into this feature's cycle: it warns first, is live next, then rests.
func _cycle(f: Dictionary) -> float:
	if f.has("bridge"):
		return colony.bridge_cycle(time, f.bridge)
	return fposmod(time + f.phase, f.period)


func _arm_end(f: Dictionary) -> Vector2:
	return Vector2.from_angle(f.angle + time * f.spin) * f.get("len", 345.0)


## Lava at this spot? `soon` also counts what is about to burn.
func burning(p: Vector2, soon: bool = false, fixed_only: bool = false) -> bool:
	for f in here(p):
		if fixed_only and (f.t == "vent" or f.t == "arm" or f.t == "tide"):
			continue
		match f.t:
			"tide":
				if Tide.burns(self, f, p, soon):
					return true
			"lake":
				if Cinders.burns(self, f, p, fixed_only):
					return true
			"flood":
				if not fixed_only and not Cinders.dry_now(self, f, soon).has_point(p):
					return true
			"pool":
				if p.distance_to(f.p) < f.r - 4.0:
					return true
			"river":
				if _near_line(p, f.a, f.b) < f.w - 2.0:
					return true
			"vent":
				var c := _cycle(f)
				if c < VENT_WARN + VENT_LIVE and (soon or c >= VENT_WARN) and p.distance_to(f.p) < f.r:
					return true
			"arm":
				var end := _arm_end(f)
				if _near_line(p, Vector2.ZERO, end) < 18.0:
					return true
				# The floor just ahead of the arm is about to burn.
				if soon and _near_line(p, Vector2.ZERO, end.rotated(signf(f.spin) * 0.35)) < 24.0:
					return true
	return false


## Is a wall standing right now? Permanent walls always are.
func standing(f: Dictionary) -> bool:
	if f.get("open", false):
		return false  # a gate that has been opened
	if f.has("wood"):
		return f.wood > 0
	if not f.has("period"):
		return true
	var c := _cycle(f)
	return c >= WALL_WARN and c < WALL_WARN + f.up


## Somewhere a computer player should not walk. Monsters only know to avoid fire.
func danger(p: Vector2, clever: bool) -> bool:
	if coast and coast.unsafe(p):
		return true
	if weave and weave.unsafe(p):
		return true
	if nest and nest.danger(self, p):
		return true
	if shore and shore.danger(self, p):
		return true
	if glow and glow.danger(self, p):
		return true
	if theme == "charge" and Charge.danger(self, p):
		return true
	if burning(p, true) or height(p) < 0.0:
		return true
	for f in here(p):
		if f.t == "shift" and f.d < 0 and (shift_live(f) or shift_warn(f)) and f.box.grow(10.0).has_point(p):
			return true
		if Garden.danger(f, p, clever) or Works.danger(self, f, p):
			return true
	if not clever:
		return false
	for f in here(p):
		if f.t == "cobweb" and p.distance_to(f.p) < f.r + 12.0:
			return true
		if f.t == "tide" and Tide.threatens(self, f, p):
			return true
		if f.t == "stun" and f.wait <= 0.0 and p.distance_to(f.p) < 34.0:
			return true
		if f.t == "arc" and _cycle(f) < ARC_WARN + ARC_LIVE and _near_line(p, f.a, f.b) < 26.0:
			return true
	return false


# ---------------------------------------------------------------- finding a way


## A coarse picture of where a bug can stand, rebuilt as walls rise and the floor crumbles.
func _cell_index(c: Vector2i) -> int:
	return (c.x - centre.x + extent.x) * (extent.y * 2 + 1) + c.y - centre.y + extent.y


## What never changes is worked out once per map; only the cells near moving hazards are
## looked at again, so a phone is not rebuilding the whole grid several times a second.
func _build_grid() -> void:
	if grid == null:
		_build_static()
	elif radius < static_radius - 8.0:
		_shrink_static()
	grid_time = time
	for c in dyn_cells:
		var p: Vector2 = Vector2(c) * cell
		grid.set_point_solid(c, static_shut[_cell_index(c)] == 1 or burning(p) or solid_at(p, 16.0) != null or shifting_at(p, 14.0))


func _build_static() -> void:
	grid = AStarGrid2D.new()
	grid.region = Rect2i(centre - extent, extent * 2 + Vector2i.ONE)
	grid.cell_size = Vector2(cell, cell)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	static_radius = radius
	static_shut = PackedByteArray()
	static_shut.resize((extent.x * 2 + 1) * (extent.y * 2 + 1))
	windy.clear()
	dyn_cells.clear()
	has_moving = features.any(func(f): return f.t == "arm" or f.t == "vent" or f.t == "shift" or f.has("period") and f.t == "wall")
	_fixed_only = true
	for x in range(centre.x - extent.x, centre.x + extent.x + 1):
		for y in range(centre.y - extent.y, centre.y + extent.y + 1):
			var p := Vector2(x, y) * cell
			var shut: bool = _shut(p) if everything.is_empty() else _look(Vector2i(x, y))
			grid.set_point_solid(Vector2i(x, y), shut)
			static_shut[_cell_index(Vector2i(x, y))] = 1 if shut else 0
			var wind: Vector2 = wind_at(p)
			if wind != Vector2.ZERO:
				windy.append([Vector2i(x, y), wind])
				grid.set_point_weight_scale(Vector2i(x, y), 1.6)
	_fixed_only = false
	if not has_moving:
		return
	var seen := {}
	for f in features:
		var box := Rect2()
		if f.t == "vent":
			box = Rect2(f.p, Vector2.ZERO).grow(f.r + cell)
		elif f.t == "arm":
			box = Rect2(Vector2.ZERO, Vector2.ZERO).grow(f.get("len", 345.0) + cell)
		elif f.t == "wall" and f.has("period"):
			box = Rect2(f.a, Vector2.ZERO).expand(f.b).grow(WALL_HALF + 16.0 + cell)
		elif f.t == "shift":
			box = f.box.grow(cell * 2.0)
		else:
			continue
		var lo := Vector2i((box.position / cell).floor()).clamp(centre - extent, centre + extent)
		var hi := Vector2i((box.end / cell).ceil()).clamp(centre - extent, centre + extent)
		for x in range(lo.x, hi.x + 1):
			for y in range(lo.y, hi.y + 1):
				if not seen.has(Vector2i(x, y)):
					seen[Vector2i(x, y)] = true
					dyn_cells.append(Vector2i(x, y))


## Can a bug never stand here?
func _shut(p: Vector2) -> bool:
	for f in here(p):
		if f.t == "pitcher" and p.distance_to(f.p) < f.r + Garden.RIM:
			return true
	return not on_floor(p) or burning(p, false, true) or solid_at(p, 16.0, true) != null or _edge_below(p)


## The floor only ever shrinks: squares that have gone over the edge stay blocked.
func _shrink_static() -> void:
	static_radius = radius
	for x in range(-extent.x, extent.x + 1):
		for y in range(-extent.y, extent.y + 1):
			var c := Vector2i(x, y)
			var i := _cell_index(c)
			if static_shut[i] == 0 and not on_floor(Vector2(c) * cell):
				static_shut[i] = 1
				grid.set_point_solid(c, true)


## A pit, or the foot of a cliff: routes go round these and up by the ramps.
func _edge_below(p: Vector2) -> bool:
	if not _has_height():
		return false
	var h := height(p)
	if h < 0.0:
		return true
	# Looking a whole cell out, so a route never steps from one square straight up a cliff.
	for d in [Vector2(cell, 0), Vector2(-cell, 0), Vector2(0, cell), Vector2(0, -cell)]:
		if height(p + d) > h + STEP:
			return true
	return false


## Is there a step too high, or a pit, on the straight way between two near points?
func _walkable(from: Vector2, to: Vector2) -> bool:
	var under: float = maxf(height(from), 0.0)
	var count := int(from.distance_to(to) / 8.0) + 1
	for i in range(1, count + 1):
		var h := height(from.lerp(to, float(i) / count))
		if h < 0.0 or h > under + STEP:
			return false
		under = h
	return true


## The open square of the route grid nearest `p`. With `on_foot`, one that can be walked to from `p`:
## beside a cliff or a ramp the nearest square may lie on top of it.
func _free_cell(p: Vector2, on_foot := false) -> Vector2i:
	var at := Vector2i((p / cell).round()).clamp(centre - extent, centre + extent)
	if not grid.is_point_solid(at) and (not on_foot or _walkable(p, Vector2(at) * cell)):
		return at
	for reach in range(1, 6):
		for k in 8:
			var next := at + Vector2i((Vector2.from_angle(TAU * k / 8.0) * reach).round())
			if grid.region.has_point(next) and not grid.is_point_solid(next) and (not on_foot or _walkable(p, Vector2(next) * cell)):
				return next
	return at


## Which way the wind blows at `p`; zero where it is still.
func wind_at(p: Vector2) -> Vector2:
	if id == "dandelion":
		return Vector2.ZERO if clock_rest(time) else clock_wind(p)
	for f in here(p):
		if f.t == "gale" and f.box.has_point(p) or f.t == "span" and f.box.has_point(p) and Works.blowing(self, f):
			return f.dir
	return Vector2.ZERO


## Is the straight line wide enough for a bug of radius `r`?
func clear(from: Vector2, to: Vector2, r: float) -> bool:
	var side: Vector2 = (to - from).orthogonal().normalized() * r * 0.7
	var count := int(from.distance_to(to) / 24.0)
	var under: float = maxf(height(from), 0.0)
	for i in range(1, count + 1):
		var p: Vector2 = from.lerp(to, float(i) / (count + 1))
		var h := height(p)
		if h < 0.0 or h > under + STEP:
			return false
		under = h
		if wind_at(p).dot((to - from).normalized()) < -0.5:
			return false
		for q in [p, p + side, p - side]:
			if not on_floor(q) or burning(q) or solid_at(q, 0.0) != null:
				return false
	# The last step counts too, or a short hop would look fine straight into the side of a ramp.
	var last := height(to)
	return last < 0.0 or last <= under + STEP


## Which way to walk first to get from here round to `to`. Zero if there is no way.
func path_dir(a, to: Vector2) -> Vector2:
	if anchors.size() > 1:
		var local = _route_for(a.pos)
		if local != self:
			return local.path_dir(a, to)
	if grid == null or radius < static_radius - 8.0 or (has_moving and time - grid_time > 0.3):
		_build_grid()
	# Routes lean away from going against the wind.
	var want: Vector2 = (to - a.pos).normalized()
	for w in windy:
		grid.set_point_weight_scale(w[0], 6.0 if w[1].dot(want) < -0.5 else 1.6)
	var path := grid.get_id_path(_free_cell(a.pos, true), _free_cell(to))
	if path.size() < 2:
		return Vector2.ZERO
	# Aim for the furthest point along the route that can be walked to directly.
	var aim := Vector2(path[1]) * cell
	if _has_height() and not _walkable(a.pos, aim):
		aim = Vector2(path[0]) * cell  # first out from beside the cliff or ramp
	for i in range(2, mini(path.size(), 14)):
		var p := Vector2(path[i]) * cell
		if not clear(a.pos, p, a.radius):
			break
		aim = p
	return (aim - a.pos).normalized()


## Bends a computer player's walk away from danger, and round whatever is between it and `goal`.
func steer(a, move: Vector2, goal) -> Vector2:
	if a.flies() or (features.is_empty() and shapes.is_empty()):
		return move
	var clever: bool = a.kind == "wizard"
	if not on_floor(a.pos):
		return (nearest_floor(a.pos) - a.pos).normalized()
	if clever:
		var dry: Vector2 = Tide.escape(self, a)
		if dry != Vector2.ZERO:
			return dry
	# Counter the swirl and skirt the eye instead of repeatedly swimming into it.
	if id == "drains" and a.port_t <= 0 and not move.is_zero_approx():
		for i in 2:
			var offset: Vector2 = Shore.DRAINS[i] - a.pos
			if offset.length() >= 145:
				continue
			var inward := offset.normalized()
			var across := inward.orthogonal() * (1 if i else -1)
			var course := move.normalized()
			if offset.length() < 85 and course.dot(inward) > 0.2:
				course = across if course.dot(across) >= 0 else -across
			var current := inward * 105 + across * 72
			var drift := current - course * current.dot(course)
			var speed: float = maxf(a.speed, 1.0)
			return (course * sqrt(maxf(1.0, speed * speed - drift.length_squared())) - drift).normalized()
	if danger(a.pos, clever):
		for reach in [45.0, 90.0]:
			for i in 8:
				var out := Vector2.from_angle(TAU * i / 8.0 + 0.2)
				if not danger(a.pos + out * reach, clever) and on_floor(a.pos + out * reach):
					return out
		return move
	# Swim across the current when chasing someone in still air. A direct
	# pursuit would keep turning back toward the center on the far side.
	if id == "dandelion" and goal != null and move.dot(goal.pos - a.pos) > 0.0 and not wind_at(a.pos).is_zero_approx():
		if goal.pos.length() > CLOCK_OUTER:
			var ahead := fposmod(a.pos.angle_to(goal.pos), TAU)
			if ahead < 1.1 or ahead > TAU - 0.2:
				return a.pos.normalized() * move.length()
			return clock_wind(a.pos) * move.length()
		if goal.pos.length() < CLOCK_INNER:
			return -a.pos.normalized() * move.length()
	# Anyone who has been walking without getting anywhere tries another way for a moment.
	if time >= a.stuck_check:
		if a.wanted and a.pos.distance_to(a.stuck_from) < 14.0:
			a.side = -a.side
			a.unstick_until = time + 0.6
		a.stuck_check = time + 0.5
		a.stuck_from = a.pos
		a.wanted = false
	# Looking for a way round is the costly part, so each bug does it a few times a second.
	if time >= a.route_until:
		a.route_until = time + randf_range(0.14, 0.24)
		a.route_way = Vector2.ZERO
		if goal != null:
			var hidden_behind: bool = blocked(a.pos, goal.pos)
			if hidden_behind or (move.dot(goal.pos - a.pos) > 0.0 and not clear(a.pos, goal.pos, a.radius)):
				a.route_way = path_dir(a, goal.pos)
				if a.route_way == Vector2.ZERO and hidden_behind:
					a.route_way = (goal.pos - a.pos).normalized()
	var shut: bool = a.route_way != Vector2.ZERO and move == Vector2.ZERO
	if move == Vector2.ZERO:
		if not shut:
			return move
		move = a.route_way
	a.wanted = true
	if a.route_way != Vector2.ZERO:
		move = a.route_way * clampf(move.length(), 0.7, 1.0)
	if time < a.unstick_until:
		move = move.rotated(a.side * 1.7)
	var step: Vector2 = move.normalized() * 30.0
	for base in [0.0, 0.6, -0.6, 1.2, -1.2, 1.8, -1.8, 2.5, -2.5]:
		var turn: float = base * a.side
		var next: Vector2 = a.pos + step.rotated(turn)
		if on_floor(next) and passable(a.pos, next) and not danger(next, clever) and solid_at(next, a.radius * 0.8 - 3.0) == null:
			# Keep to the same side of an obstacle instead of dithering in front of it.
			if turn != 0.0:
				a.side = signf(turn)
			return move.rotated(turn)
	return Vector2.ZERO


## The nearest spot to `p` that is safe to start on.
func safe_spot(p: Vector2) -> Vector2:
	for reach in [0.0, 50.0, 90.0, 130.0, 180.0, 240.0]:
		for i in 12:
			var at: Vector2 = p + Vector2.from_angle(TAU * i / 12.0) * reach
			if on_floor(at) and edge_push(at, 26.0) == Vector2.ZERO and _level_ground(at) and not _bad_start(at):
				return at
	return nearest_floor(p)


func _level_ground(p: Vector2) -> bool:
	var h := height(p)
	if h < 0.0:
		return false
	for i in 8:
		if absf(height(p + Vector2.from_angle(TAU * i / 8.0) * 30.0) - h) > 0.1:
			return false
	return true


func _bad_start(p: Vector2) -> bool:
	if solid_at(p, 24.0) != null:
		return true
	for d in [Vector2.ZERO, Vector2(30, 0), Vector2(-30, 0), Vector2(0, 30), Vector2(0, -30)]:
		if wind_at(p + d) != Vector2.ZERO:
			return true
	for f in here(p):
		if Works.bad_start(f, p):
			return true
		match f.t:
			"flytrap", "sundew", "pitcher":
				if p.distance_to(f.p) < f.r + 44.0:
					return true
			"lake":
				if Cinders.bad_start(self, f, p):
					return true
			"pool", "bumper", "tree":
				if p.distance_to(f.p) < f.r + 26.0:
					return true
			"river", "arc":
				if _near_line(p, f.a, f.b) < f.get("w", 10.0) + 26.0:
					return true
			"stun", "node":
				if p.distance_to(f.p) < 55.0:
					return true
			"gate":
				if p.distance_to(f.p) < 55.0 or p.distance_to(f.q) < 55.0:
					return true
			"arm":
				if _near_line(p, Vector2.ZERO, _arm_end(f)) < 70.0:
					return true
	return false


func covered(p: Vector2) -> bool:
	for f in here(p):
		if f.t == "leaves" and p.distance_to(f.p) < f.r - 6.0:
			return true
		if f.t == "tree" and p.distance_to(f.p) < f.canopy - 6.0:
			return true
	return false


func has_cover() -> bool:
	return features.any(func(f): return f.t == "leaves" or f.t == "tree" or f.t == "flytrap")


## The sticky sundew at `p`, or null.
func sundew_at(p: Vector2):
	for f in here(p):
		if f.t == "sundew" and p.distance_to(f.p) < f.r:
			return f
	return null


## The solid thing a shot at `p` runs into, or null.
func solid_at(p: Vector2, r: float, fixed_only: bool = false):
	for f in here(p):
		if (f.t == "tree" or f.t == "bumper" or f.t == "rock") and p.distance_to(f.p) < f.r + r:
			return f
		if f.t == "wall" and not (fixed_only and f.has("period")) and standing(f) and _near_line(p, f.a, f.b) < WALL_HALF + r:
			return f
	return null


## Is there something solid between these two points, or ground too high to reach over?
func blocked(from: Vector2, to: Vector2) -> bool:
	if rises(from, to):
		return true
	for f in features:
		if (f.t == "tree" or f.t == "rock") and from.distance_to(f.p) > f.r + 2.0 and to.distance_to(f.p) > f.r + 2.0:
			if _near_line(f.p, from, to) < f.r - 4.0:
				return true
		elif f.t == "wall" and standing(f) and Geometry2D.segment_intersects_segment(from, to, f.a, f.b) != null:
			return true
	return false


# ---------------------------------------------------------------- the fruit tree

## Something struck the tree from `from`: a fruit falls near that side of the trunk.
func shake_tree(f: Dictionary, from: Vector2, arena) -> void:
	if fruit_wait > 0.0 or fruits.size() >= 4:
		return
	fruit_wait = 0.7
	var out: Vector2 = (from - f.p).normalized()
	if out == Vector2.ZERO:
		out = Vector2.DOWN
	var at: Vector2 = f.p + out.rotated(randf_range(-0.35, 0.35)) * (f.r + randf_range(30.0, 48.0))
	fruits.append({"pos": at, "t": 14.0})
	arena._ring(at, 16.0, Color(1.0, 0.45, 0.5))


## An attack that reaches `reach` from `from` (a swing or a burst) also shakes the tree.
func strike_area(from: Vector2, reach: float, dir: Vector2, half: float, arena, source = null) -> void:
	if fen and source!=null:
		fen.hit(arena,source,from,reach,dir,half)
	if weave and source != null:
		weave.hit(arena,source,from,reach,dir,half)
	if nest and source != null:
		nest.hit(self, arena, from, reach, dir, half, true)
	if id == "kinggrip" and source != null:
		shore.rescue(self, arena, from, reach, dir, half)
	if colony and source != null:
		colony.hit(self, arena, source, from, reach, dir, half)
	if id == "constellation":
		glow.strike(self, from, reach, dir, half)
	for f in features:
		if f.t != "tree":
			continue
		var to: Vector2 = f.p - from
		if to.length() > reach + f.r:
			continue
		if dir == Vector2.ZERO or absf(dir.angle_to(to)) <= half + asin(clampf(f.r / maxf(to.length(), 1.0), 0.0, 1.0)):
			shake_tree(f, from, arena)


# ---------------------------------------------------------------- every frame

func update(delta: float, arena) -> void:
	var before := time
	time += delta
	if id == "dandelion" and floori(time / CLOCK_PERIOD) > floori(before / CLOCK_PERIOD):
		_clock_burst(arena)
	fruit_wait -= delta
	for f in features:
		f.wait = maxf(0.0, f.wait - delta)
	for fruit in fruits:
		fruit.t -= delta
	Garden.update(self, delta, arena)
	Tide.update(self, arena)
	Cinders.update(self, arena)
	Works.update(self, delta, arena)
	if trails:
		trails.tick(arena,delta)
	if fen:
		fen.tick(arena,delta)
	if coast:
		coast.tick(arena,delta)
	if weave:
		weave.tick(arena,delta)
	if theme == "charge":
		Charge.update(self, arena, delta)
	if webbed():
		Silk.update(self, delta, arena)
	for a in arena.actors:
		if a.alive:
			_touch(a, delta, arena)
	if shore:
		shore.update(self, arena, delta)
	if nest:
		nest.update(self, arena, delta)
	if colony:
		colony.update(self, arena, delta)
	if glow:
		glow.update(self, arena, delta)
	fruits = fruits.filter(func(fruit): return fruit.t > 0.0)


func _touch(a, delta: float, arena) -> void:
	# Solid things push you out, dummies included. What flies passes over them, and over lava.
	for f in ([] if a.flies() else here(a.pos)):
		if f.t == "wall" and standing(f):
			_push_off_wall(a, f)
			continue
		if f.t != "tree" and f.t != "bumper" and f.t != "rock":
			continue
		var away: Vector2 = a.pos - f.p
		var gap: float = f.r + a.radius * 0.8
		if away.length() >= gap:
			continue
		var n: Vector2 = away.normalized() if away != Vector2.ZERO else Vector2.UP
		a.pos = f.p + n * gap
		if f.t == "bumper":
			a.knock = n * 640.0 * (1.0 - a.resist * 0.6)
			a.rush_t = 0.0
			f.flash = time
			Game.sfx("hit", a.pos)
	a.last_pos = a.pos
	if a.kind == "dummy":
		return
	if a.under or not a.hop.is_empty():
		return
	var wind: Vector2 = wind_at(a.pos)
	a.blown = wind != Vector2.ZERO
	if arena.gust != Vector2.ZERO and a.team == 0 and not arena.Bosses.SCRIPTS.emperor.sheltered(self, a.pos, arena.gust.normalized()):
		a.blown = true
		a.pos += arena.gust * delta
	if a.blown:
		a.pos += wind * GALE_PUSH * delta * (1.0 - a.resist * 0.7)
	a.hidden = covered(a.pos) and a.reveal_t <= 0.0

	if not a.flies() and not (a.boss() and not a.mind.is_empty()) and burning(a.pos):
		a.env_acc += LAVA_DPS * delta * (0.4 if a.kind == "warden" else 1.0) * arena.ground(a)
		if a.env_acc >= 6.0:
			arena.terrain(a, a.env_acc, Color(1.0, 0.6, 0.2))
			a.env_acc = 0.0
			arena.ignite(a, 3.0 * arena.ground(a), 1.0, null)
	if not a.alive:
		return

	for f in here(a.pos):
		match f.t:
			"stun":
				if f.wait <= 0.0 and a.pos.distance_to(f.p) < 26.0 + a.radius * 0.4:
					f.wait = 4.0
					arena._ring(f.p, 40.0, Color(1.0, 0.95, 0.4))
					stun(a, STUN_TIME, arena)
			"node":
				if f.wait <= 0.0 and a.pos.distance_to(f.p) < 24.0 + a.radius * 0.4:
					f.wait = 5.0
					_random_effect(a, f, arena)
			"gate":
				if a.port_t <= 0.0:
					for pair in [[f.p, f.q], [f.q, f.p]]:
						if a.pos.distance_to(pair[0]) < 24.0:
							a.port_t = 1.5
							arena._ring(pair[0], 34.0, Color(0.6, 0.8, 1.0))
							a.pos = pair[1]
							a.placed = false
							a.knock = Vector2.ZERO
							a.rush_t = 0.0
							arena._ring(pair[1], 34.0, Color(0.6, 0.8, 1.0))
							break
			"arc":
				var c := _cycle(f)
				if c >= ARC_WARN and c < ARC_WARN + ARC_LIVE and a.stun_guard <= 0.0 and _near_line(a.pos, f.a, f.b) < 8.0 + a.radius * 0.6:
					arena.terrain(a, 9.0, Color(1.0, 0.95, 0.5))
					stun(a, 0.9, arena)
			"cobweb":
				if a.pos.distance_to(f.p) < f.r + a.radius * 0.3:
					Silk.stick(arena, a)
			"bloom":
				if f.wait <= 0.0 and a.kind == "wizard" and a.hp < a.max_hp - 4.0 and a.pos.distance_to(f.p) < 20.0 + a.radius * 0.5:
					f.wait = 9.0
					arena.heal(a, 24.0)
					arena._ring(f.p, 30.0, Color(1.0, 0.7, 0.9))
			"spring":
				if a.kind == "wizard" and a.pos.distance_to(f.p) < f.r:
					a.spring_acc += 7.0 * delta
					if a.spring_acc >= 3.5:
						arena.heal(a, a.spring_acc)
						a.spring_acc = 0.0
	if a.kind == "wizard" and a.hp < a.max_hp - 1.0:
		for fruit in fruits:
			if fruit.t > 0.0 and a.pos.distance_to(fruit.pos) < a.radius + 10.0:
				fruit.t = 0.0
				arena.heal(a, 16.0)


## Keeps a bug on the side of the wall it came from, even at dashing speed.
func _push_off_wall(a, f: Dictionary) -> void:
	var near: Vector2 = Geometry2D.get_closest_point_to_segment(a.pos, f.a, f.b)
	var gap: float = WALL_HALF + a.radius * 0.8
	var crossed: bool = a.last_pos.distance_to(a.pos) < 80.0 and Geometry2D.segment_intersects_segment(a.last_pos, a.pos, f.a, f.b) != null
	if a.pos.distance_to(near) >= gap and not crossed:
		return
	var n: Vector2 = a.pos - near
	if crossed:
		near = Geometry2D.get_closest_point_to_segment(a.last_pos, f.a, f.b)
		n = a.last_pos - near
	if n == Vector2.ZERO:
		n = (f.b - f.a).orthogonal()
	if theme == "charge" and Charge.wall_contact(self, f, a, n.normalized()):
		return
	a.pos = near + n.normalized() * gap


func stun(a, seconds: float, arena) -> void:
	if a.stun_guard > 0.0 or a.shield_hp > 0.0 or a.boss():
		return
	a.stun_t = seconds
	a.stun_guard = seconds + STUN_GUARD
	a.rush_t = 0.0
	arena.say(a.pos, "PARALYZED", Color(1.0, 0.95, 0.4))


func _random_effect(a, f: Dictionary, arena) -> void:
	arena._ring(f.p, 40.0, Color(0.75, 0.6, 1.0))
	match randi() % 6:
		0:
			stun(a, STUN_TIME, arena)
		1:
			a.slow_t = 3.0
			arena.say(a.pos, "SLOWED", Color(0.6, 0.75, 1.0))
		2:
			a.haste_t = 4.0
			arena.say(a.pos, "HASTE", Color(1.0, 0.85, 0.3))
		3:
			arena.say(a.pos, "SHOCK", Color(1.0, 0.6, 0.6))
			arena.terrain(a, 14.0, Color(1.0, 0.95, 0.5))
		4:
			arena.say(a.pos, "WARP", Color(0.8, 0.7, 1.0))
			a.pos = safe_spot(nearest_floor((f.p if not everything.is_empty() else Vector2.ZERO) + Vector2(randf_range(-450.0, 450.0), randf_range(-260.0, 260.0)) * (radius / 345.0)))
			a.placed = false
			a.knock = Vector2.ZERO
			arena._ring(a.pos, 30.0, Color(0.75, 0.6, 1.0))
		5:
			arena.say(a.pos, "CHARGED", Color(0.55, 1.0, 0.65))
			arena.heal(a, 18.0)


# ---------------------------------------------------------------- drawing the floor

## The platform of a shaped map: a dark underside, a glowing rim and the floor itself.
func edge_color(t: float) -> Color:
	if backdrop == "lava":
		return Color(1.0, 0.55 + 0.1 * sin(t * 4.0), 0.15, 0.95)
	match theme:
		"lava": return Color("b9a9a4")
		"tide": return Color("baf9fc")
		"glow": return Color("57d8bd")
		"grove": return Color("9dd578")
		"trap": return Color("76deff")
		_: return Color(0.8, 0.9 + 0.05 * sin(t * 2.0), 1.0, 0.95)


func draw_platform(c: CanvasItem, t: float) -> void:
	if shore:
		shore.beach(c, self)
		return
	if nest:
		nest.platform(c, self)
		return
	if colony:
		colony.floor_art(c, self)
		return
	if glow:
		glow.platform(c, self)
		return
	if id == "titan":
		Charge.titan(c, self)
		return
	var k := radius / 345.0
	var look: Dictionary = THEMES[theme]
	var pieces: Array = []
	var outlines: Array = []
	for shape in shapes:
		var piece := PackedVector2Array()
		for p in shape:
			piece.append(p * k)
		pieces.append(piece)
		var closed := piece.duplicate()
		closed.append(piece[0])
		outlines.append(closed)
		if k < 0.999:
			var ghost: PackedVector2Array = shape.duplicate()
			ghost.append(shape[0])
			c.draw_polyline(ghost, Color(0, 0, 0, 0.25), 2.0, true)
	if Ground.has(theme) and not webbed() and not walled():
		Ground.platform(c, theme, pieces, func(p): return not on_floor(p))
		return
	var under := Color(0.13, 0.09, 0.1)
	c.draw_set_transform(Vector2(0, 14))
	for i in pieces.size():
		c.draw_polyline(outlines[i], under, 14.0, true)
		c.draw_colored_polygon(pieces[i], under)
	c.draw_set_transform(Vector2.ZERO)
	# All the rims first, then all the floors, so overlapping pieces join without seams.
	if webbed():
		Silk.rim(c, outlines, pieces)
		for piece in pieces:
			if Ground.has(theme):
				Ground.fill(c, piece, Ground.FLOORS[theme])
			else:
				c.draw_colored_polygon(piece, look.floor)
		return
	if walled():
		# A wall all the way round: a pale top, a dark face on the inside.
		for i in pieces.size():
			c.draw_polyline(outlines[i], Color(0.1, 0.07, 0.05), 112.0, true)
			c.draw_polyline(outlines[i], Color(0.5, 0.39, 0.27), 104.0, true)
			c.draw_polyline(outlines[i], Color(0.36, 0.27, 0.19), 52.0, true)
			c.draw_polyline(outlines[i], Color(0.22, 0.16, 0.11), 30.0, true)
		for piece in pieces:
			if Ground.has(theme):
				Ground.fill(c, piece, Ground.FLOORS[theme])
			else:
				c.draw_colored_polygon(piece, look.floor)
		return
	var rim := edge_color(t)
	for i in pieces.size():
		c.draw_polyline(outlines[i], rim, 14.0, true)
		for p in pieces[i]:
			c.draw_circle(p, 7.0, rim)
	for piece in pieces:
		c.draw_colored_polygon(piece, look.floor)
	for i in 110:
		var p := Vector2(fposmod(i * 197.3, 1100.0) - 550.0, fposmod(i * 89.7 + i * i * 3.1, 640.0) - 320.0) * k
		if on_floor(p) and on_floor(p + Vector2(10, 10)) and on_floor(p - Vector2(10, 10)):
			c.draw_rect(Rect2(p, Vector2(6, 6) if i % 3 else Vector2(10, 4)), look.lines)


## Is any of this feature inside `view`?
static func _seen(f: Dictionary, view: Rect2) -> bool:
	if not view.has_area() or f.t == "arm":
		return true
	if f.has("box"):
		return view.grow(60.0).intersects(f.box)
	if f.has("a"):
		return view.intersects(Rect2(f.a, Vector2.ZERO).expand(f.b).grow(40.0))
	var r: float = maxf(f.get("r", 40.0), f.get("canopy", 0.0)) + 40.0
	return view.grow(r).has_point(f.p) or (f.has("q") and view.grow(r).has_point(f.q))


## Moving ground: a faint seam at rest, shaking and dust in the warning, then a slab standing up
## out of the floor (d 1) or a hole (d -1).
func _draw_shift(c: CanvasItem, f: Dictionary) -> void:
	var box: Rect2 = f.box
	var ground: Color = THEMES[theme].floor
	var cyc := _cycle(f)
	if cyc < SHIFT_WARN:
		var k := cyc / SHIFT_WARN
		var shake := Vector2(sin(time * 55.0), cos(time * 47.0)) * (1.0 + 2.5 * k)
		var flash := 0.35 + 0.35 * sin(time * 18.0)
		c.draw_rect(Rect2(box.position + shake, box.size), ground.darkened(0.12 + 0.2 * k))
		c.draw_rect(box.grow(2.0), Color(1.0, 0.8, 0.35, flash * (0.4 + 0.6 * k)), false, 4.0)
		for i in 9:
			var at := box.position + Vector2(fposmod(i * 53.0 + time * 20.0, box.size.x), fposmod(i * 37.0 + 11.0 * i * i, box.size.y))
			c.draw_circle(at + shake, 2.0 + 2.0 * fposmod(time * 3.0 + i * 0.37, 1.0), Color(0.75, 0.65, 0.5, 0.55))
		return
	if not shift_live(f):
		c.draw_rect(box, ground.darkened(0.07))
		c.draw_rect(box, ground.darkened(0.35), false, 2.0)
		c.draw_line(box.position + Vector2(box.size.x * 0.3, 0), box.position + Vector2(box.size.x * 0.4, box.size.y), ground.darkened(0.22), 2.0)
		return
	var rise := clampf(minf(cyc - SHIFT_WARN, SHIFT_WARN + f.up - cyc) / 0.2, 0.1, 1.0)
	if f.d > 0 and c.get_viewport().disable_3d:
		return  # the 3D view raises a block here
	if f.d < 0:
		c.draw_rect(box.grow(7.0), ground.darkened(0.55))
		c.draw_rect(box, Color(0.035, 0.02, 0.045))
		c.draw_rect(Rect2(box.position, Vector2(box.size.x, minf(22.0, box.size.y * 0.3))), ground.darkened(0.72))
		c.draw_rect(box.grow(-18.0), Color(0, 0, 0, 0.5))
		c.draw_rect(box.grow(7.0), Color(1.0, 0.75, 0.3, 0.7), false, 3.0)
		return
	var top := ground.lightened(0.09)
	c.draw_rect(Rect2(box.position + Vector2(10, 14) * rise, box.size), Color(0, 0, 0, 0.35))
	c.draw_rect(box, top)
	var face: float = minf(26.0, box.size.y * 0.4) * rise
	var front := Rect2(box.position.x, box.end.y - face, box.size.x, face)
	c.draw_rect(front, ground.darkened(0.45))
	var x := front.position.x + 14.0
	while x < front.end.x - 6.0:
		c.draw_line(Vector2(x, front.position.y + 4.0), Vector2(x - 4.0, front.end.y - 3.0), ground.darkened(0.62), 3.0)
		x += 34.0
	c.draw_line(front.position, Vector2(front.end.x, front.position.y), top.lightened(0.35), 4.0)
	c.draw_rect(box, ground.darkened(0.65), false, 4.0)


## Terraces with their cliff faces, the ramps up to them, and the pits.
func _draw_terrain(c: CanvasItem, view: Rect2) -> void:
	if not features.any(func(f): return f.has("box")):
		return
	var ground: Color = THEMES[theme].floor
	for kind in ["high", "ramp", "pit"]:
		for f in features:
			if f.t != kind or (view.has_area() and not view.grow(60.0).intersects(f.box)):
				continue
			var box: Rect2 = f.box
			if kind == "high":
				var top := ground.lightened(0.09 * f.h)
				c.draw_rect(Rect2(box.position + Vector2(10, 14), box.size), Color(0, 0, 0, 0.35))
				c.draw_rect(box, top)
				if Ground.has(theme):
					Ground.fill(c, PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]),
						Ground.FLOORS[theme], Color(1.0 + 0.16 * f.h, 1.0 + 0.16 * f.h, 1.0 + 0.16 * f.h), Vector2(71, 133))
				# The face you see is the south side; the other edges get a lip.
				var face: float = minf(26.0, box.size.y * 0.4)
				var front := Rect2(box.position.x, box.end.y - face, box.size.x, face)
				c.draw_rect(front, ground.darkened(0.45))
				var x := front.position.x + 14.0
				while x < front.end.x - 6.0:
					c.draw_line(Vector2(x, front.position.y + 4.0), Vector2(x - 4.0, front.end.y - 3.0), ground.darkened(0.62), 3.0)
					x += 34.0
				c.draw_line(front.position, Vector2(front.end.x, front.position.y), top.lightened(0.35), 4.0)
				c.draw_rect(box, ground.darkened(0.65), false, 4.0)
			elif kind == "ramp":
				var low := ground.lightened(0.09 * (f.h - 1.0))
				var high := ground.lightened(0.09 * f.h)
				var up: Vector2 = f.up
				var long: float = absf(up.x) * box.size.x + absf(up.y) * box.size.y
				var wide := Vector2(absf(up.y) * box.size.x, absf(up.x) * box.size.y)
				var foot: Vector2 = box.get_center() - up * long / 2.0
				for i in 8:
					var at: Vector2 = foot + up * long * (i + 0.5) / 8.0
					var size: Vector2 = wide + Vector2(absf(up.x), absf(up.y)) * (long / 8.0 + 1.0)
					c.draw_rect(Rect2(at - size / 2.0, size), low.lerp(high, i / 7.0))
					var edge: Vector2 = foot + up * long * i / 8.0
					c.draw_line(edge - wide / 2.0, edge + wide / 2.0, ground.darkened(0.3), 3.0)
				for side in [-0.5, 0.5]:
					c.draw_line(foot + wide * side, foot + wide * side + up * long, ground.darkened(0.6), 5.0)
			else:
				c.draw_rect(box.grow(7.0), ground.darkened(0.55))
				if theme == "sky" and id.begins_with("area"):
					_draw_drop(c, box, ground)
					continue
				c.draw_rect(box, Color(0.035, 0.02, 0.045))
				c.draw_rect(Rect2(box.position, Vector2(box.size.x, minf(22.0, box.size.y * 0.3))), ground.darkened(0.72))
				c.draw_rect(box.grow(-18.0), Color(0, 0, 0, 0.5))
				c.draw_rect(box.grow(7.0), Color(1.0, 0.75, 0.3, 0.7), false, 3.0)


## The open sky below the Windshelf: cloud drifting by, far down.
func _draw_drop(c: CanvasItem, box: Rect2, ground: Color) -> void:
	c.draw_rect(box, Color(0.17, 0.27, 0.42))
	c.draw_rect(Rect2(box.position, Vector2(box.size.x, minf(26.0, box.size.y * 0.3))), ground.darkened(0.62))
	var room := box.grow(-34.0)
	if room.size.x > 20.0 and room.size.y > 20.0:
		for i in mini(14, int(box.get_area() / 14000.0) + 2):
			var at := room.position + Vector2(fposmod(i * 137.0 + time * (6.0 + i % 3), room.size.x), 14.0 + fposmod(i * 71.0, maxf(room.size.y - 14.0, 1.0)))
			_cloud(c, at, 18.0 + 6.0 * (i % 3), Color(0.62, 0.75, 0.88, 0.3))
	c.draw_rect(box, Color(0.93, 0.98, 1.0, 0.75), false, 3.0)


func _cloud(c: CanvasItem, p: Vector2, r: float, color: Color) -> void:
	load("res://world.gd")._blob(c, p, r, color)


static var solid3d := false  # the 3D view builds rocks, walls and tall grass itself, so they are not painted


## Whether the 3D view stands a model up for this feature.
func built(f: Dictionary) -> bool:
	match f.t:
		"rock":
			return not f.has("cap") and not f.has("root")
		"wall":
			return theme != "charge" or f.has("wood")  # the charge rails stay flat
		"leaves":
			return f.get("look", "") != "lava"
		"high", "ramp", "pit", "roller", "pylon", "ball", "tree", "bumper", "vent", "stun", "node", "gate", "press", "slab":
			return true
	return false


func draw_floor(c: CanvasItem, view: Rect2 = Rect2()) -> void:
	for f in features:
		if f.t == "tide" and _seen(f, view):
			Tide.draw(c, self, f)
	Cinders.draw(c, self, view)
	_draw_terrain(c, view)
	for f in features:
		if f.t == "tide" and _seen(f, view):
			Tide.draw_over(c, self, f)
	for f in features:
		if f.t == "shift" and id != "titan" and id != "sandbars" and _seen(f, view):
			_draw_shift(c, f)
	Works.draw(c, self, view)
	if trails:
		trails.draw(c,view,time)
	if fen:
		fen.draw(c,view,time)
	if coast:
		coast.draw(c,view)
	if weave:
		weave.draw(c,view,time)
	if shore:
		shore.draw(c, self)
	if nest:
		nest.draw(c, self)
	if colony:
		colony.draw(c, self)
	if glow:
		glow.draw(c, self)
	if theme == "charge":
		Charge.draw(c, self)
	if id == "dandelion":
		_draw_clock(c)
	for f in features:
		if f.t == "gale" and _seen(f, view):
			_draw_gale(c, f)
	for f in features:
		if f.t == "high" or f.t == "ramp" or f.t == "pit":
			continue
		if not _seen(f, view):
			continue
		match f.t:
			"pool":
				_lava_disc(c, f.p, f.r)
			"river":
				_lava_line(c, f.a, f.b, f.w)
			"vent":
				_draw_vent(c, f)
			"arm":
				var reach: float = f.get("len", 345.0) * radius / 345.0
				var end := _arm_end(f).limit_length(reach)
				_lava_line(c, Vector2.ZERO, end, 17.0)
				c.draw_line(Vector2.ZERO, _arm_end(f).rotated(signf(f.spin) * 0.3).limit_length(reach), Color(1.0, 0.5, 0.15, 0.25), 6.0, true)
			"stun":
				var live: bool = f.wait <= 0.0
				c.draw_circle(f.p, 28.0, Color(0.12, 0.13, 0.19))
				c.draw_circle(f.p, 23.0, Color(0.95, 0.82, 0.2, 0.75) if live else Color(0.42, 0.42, 0.45, 0.6))
				_bolt(c, f.p, 15.0, Color(0.15, 0.12, 0.05) if live else Color(0.2, 0.2, 0.22))
			"node":
				var on: bool = f.wait <= 0.0
				var hue := Color.from_hsv(fposmod(time * 0.35 + f.p.x * 0.003, 1.0), 0.6, 1.0) if on else Color(0.45, 0.45, 0.5)
				c.draw_circle(f.p, 26.0, Color(0.12, 0.13, 0.19))
				c.draw_arc(f.p, 20.0, 0, TAU, 32, hue, 4.0, true)
				c.draw_circle(f.p, 8.0, hue)
			"gate":
				for end in [f.p, f.q]:
					var col := Color(0.4, 0.75, 1.0) if f.p.x < 0.0 else Color(1.0, 0.55, 0.85)
					c.draw_circle(end, 30.0, Color(col, 0.22))
					for i in 3:
						var spin: float = time * 2.5 + TAU * i / 3.0
						c.draw_arc(end, 26.0, spin, spin + 1.4, 12, col, 4.0, true)
					c.draw_circle(end, 9.0, Color(col, 0.8))
			"bumper":
				var hot: bool = time - f.get("flash", -9.0) < 0.15
				c.draw_circle(f.p, f.r + 4.0, Color(0.11, 0.12, 0.17))
				c.draw_circle(f.p, f.r, Color(0.9, 0.95, 1.0) if hot else Color(0.35, 0.55, 0.9))
				c.draw_arc(f.p, f.r * 0.62, 0, TAU, 32, Color(0.75, 0.9, 1.0), 4.0, true)
			"arc":
				_draw_arc_trap(c, f)
			"spring":
				if solid3d:  # the 3D view lays level water here: only the damp earth is painted
					c.draw_circle(f.p, f.r * 1.12, Color(0.13, 0.17, 0.1, 0.5))
					continue
				c.draw_circle(f.p, f.r, Color(0.3, 0.7, 0.75, 0.55))
				for i in 3:
					var k := fposmod(time * 0.5 + i / 3.0, 1.0)
					c.draw_arc(f.p, f.r * k, 0, TAU, 36, Color(0.75, 1.0, 0.95, 0.7 * (1.0 - k)), 3.0, true)
			"bloom":
				_draw_bloom(c, f)
			"cobweb":
				Silk.draw_cobweb(c, f, time)
			"flytrap", "sundew", "pitcher":
				Garden.draw(c, f, time)
			"tree":
				c.draw_circle(f.p + Vector2(0, 8), f.r + 6.0, Color(0, 0, 0, 0.3))
				for i in 7:
					var d := Vector2.from_angle(TAU * i / 7.0 + 0.3)
					c.draw_line(f.p + d * f.r * 0.6, f.p + d * (f.r + 16.0), Color(0.33, 0.22, 0.13), 10.0, true)
				c.draw_circle(f.p, f.r, Color(0.42, 0.29, 0.17))
				for ring in [0.75, 0.5, 0.25]:
					c.draw_arc(f.p, f.r * ring, 0, TAU, 32, Color(0.3, 0.2, 0.12), 3.0, true)
	for f in features:
		if not _seen(f, view):
			continue
		# A wall that comes and goes keeps its painting: that is its warning.
		if solid3d and built(f) and (f.t == "rock" or f.t == "tree" or (f.t == "wall" and not f.has("period"))):
			continue
		if f.t == "rock" and id != "palace":
			if f.has("cap"):
				Fen.cap(c,f.p,Color("69eee3"),time)
			elif f.has("root"):
				Reach.tree(c,f.p)
			else:
				_draw_rock(c, f)
		elif f.t == "wall":
			_draw_wall(c, f)
	for fruit in fruits:
		var hop: float = absf(sin(fruit.t * 7.0)) * 5.0 * clampf(fruit.t - 12.5, 0.0, 1.0)
		var at: Vector2 = fruit.pos + Vector2(0, -hop)
		c.draw_circle(at, 12.0, Color(1.0, 0.85, 0.85, 0.35))
		c.draw_circle(at, 9.0, Color(0.93, 0.22, 0.33))
		c.draw_circle(at + Vector2(-3, -3), 2.6, Color(1.0, 0.8, 0.8))
		c.draw_line(at + Vector2(0, -8), at + Vector2(4, -13), Color(0.4, 0.75, 0.25), 3.0, true)


## A calm seed head inside a clockwise current. The breeze draws riders gently
## toward the middle of the ring, weakly enough to walk out on either side.
const CLOCK_INNER := 118.0
const CLOCK_OUTER := 240.0
const CLOCK_PERIOD := 8.0
const CLOCK_WARN := 1.5
const CLOCK_REST := 1.0


static func clock_rest(t: float) -> bool:
	return t >= CLOCK_PERIOD and fposmod(t, CLOCK_PERIOD) < CLOCK_REST


func _clock_burst(arena) -> void:
	for a in arena.actors:
		if not a.alive or a.under or not a.hop.is_empty() or a.pos.length() > CLOCK_OUTER:
			continue
		var outward: Vector2 = a.pos.normalized() if not a.pos.is_zero_approx() else Vector2.UP
		arena.shove(a, outward * lerpf(660.0, 350.0, a.pos.length() / CLOCK_OUTER))
	for p in arena.shots:
		if p.get("wild", false) and not p.get("released", false) and not clock_wind(p.pos).is_zero_approx():
			p.released = true
			p.vel = p.pos.normalized() * p.vel.length()
			p.home = 0.0
			p.life = maxf(p.life, 0.65)


static func clock_wind(p: Vector2) -> Vector2:
	var r := p.length()
	if r < CLOCK_INNER or r > CLOCK_OUTER:
		return Vector2.ZERO
	return p.rotated(PI * 0.5 + (r - (CLOCK_INNER + CLOCK_OUTER) * 0.5) * 0.003).normalized()


## Aim along a chord so the next point lies on the same orbit at any frame rate.
static func clock_velocity(p: Vector2, speed: float, delta: float) -> Vector2:
	var half_angle := asin(minf(1.0, speed * delta / (2.0 * p.length())))
	return p.normalized().rotated(PI * 0.5 + half_angle) * speed


func _draw_clock(c: CanvasItem) -> void:
	var cycle := fposmod(time, CLOCK_PERIOD)
	var charge := smoothstep(CLOCK_PERIOD - CLOCK_WARN, CLOCK_PERIOD, cycle)
	var release := clock_rest(time)
	var growth := 1.0
	var glow := charge * (0.78 + 0.22 * cos(18.0 * cycle))
	if charge > 0.0:
		c.draw_circle(Vector2.ZERO, 86.0 + 14.0 * glow, Color(1.0, 0.64, 0.1, 0.24 * glow))
		for i in 24:
			var angle := i * TAU / 24.0 + cycle * 0.24
			var dist := CLOCK_OUTER - 35.0 * (1.0 - charge)
			c.draw_arc(Vector2.ZERO, dist, angle, angle + 0.17, 6, Color(1.0, 0.82, 0.27, glow), 3.0, true)
	if release:
		var progress := cycle / CLOCK_REST
		var spray := PackedVector2Array()
		var stalks := PackedVector2Array()
		for i in 54:
			var way := Vector2.from_angle(i * 2.4 + 0.14 * sin(i + progress * 5.0))
			var head: Vector2 = way * (55.0 + (365.0 + 80.0 * sin(i * 3.7)) * (1.0 - pow(1.0 - progress, 2.0)))
			stalks.append(head - way * 25.0)
			stalks.append(head)
			for j in 5:
				spray.append(head)
				spray.append(head + way.rotated((j - 2) * 0.58) * 10.0)
		c.draw_multiline(stalks, Color(1.0, 0.76, 0.32, 1.0 - progress), 2.5)
		c.draw_multiline(spray, Color(1.0, 0.99, 0.86, 1.0 - progress * progress), 2.0)
		if progress < 0.5:
			return
		growth = smoothstep(0.49, 1.0, progress)
	var stems := PackedVector2Array()
	var tufts := PackedVector2Array()
	var tips := PackedVector2Array()
	for i in (0 if c.get_viewport().disable_3d else 32):  # in 3D the head is a model
		var a := i * 2.4
		var root := Vector2.from_angle(a + 0.045 * sin(time * 2.0 + a))
		var stem := root * (61.0 + 16.0 * sin(a * 5.1)) * (1.0 - 0.33 * charge) * growth
		stems.append(root * 20.0)
		stems.append(stem)
		for j in 5:
			var tip := stem + root.rotated((j - 2) * 0.54) * 12.0
			tufts.append(stem)
			tufts.append(tip)
			tips.append(tip)
			tips.append(tip + root * 2.4)
	c.draw_multiline(stems, Color(0.75, 0.91, 0.56, 0.52), 1.6)
	c.draw_multiline(tufts, Color(1.0, 0.98, 0.88, 0.55), 1.2)
	c.draw_multiline(tips, Color(1.0, 0.98 - 0.24 * charge, 0.82 - 0.66 * charge, 0.85), 2.7 + glow * 3.0)
	if release:
		return
	# Loose parachutes rise from the flower, then follow ripples in the ring.
	for i in 36:
		var phase := i * 2.4
		var age := fposmod(time * 0.16 + i * 0.618, 1.0)
		var r := lerpf(72.0, CLOCK_INNER + (CLOCK_OUTER - CLOCK_INNER) * fposmod(i * 0.373, 1.0), smoothstep(0.0, 0.15, age))
		var angle := phase + time * (1.72 + 0.29 * sin(phase))
		var radial := Vector2.from_angle(angle)
		var head := radial * (r + 5.0 * sin(time * 3.0 + phase))
		var fade := smoothstep(0.0, 0.1, age) * smoothstep(0.0, 0.14, 1.0 - age)
		var tangent := radial.rotated(PI * 0.5 + 0.38 * sin(phase + time * 3.0))
		if i % 3 == 0:
			c.draw_line(head, head - tangent * 14.0, Color(1.0, 0.94, 0.7, fade), 1.5, true)
			c.draw_line(head - tangent * 14.0, head - tangent * 19.0, Color(0.94, 0.63, 0.22, fade), 3.0, true)
			for j in 5:
				c.draw_line(head, head + tangent.rotated((j - 2) * 0.62) * 8.0, Color(1.0, 1.0, 0.9, fade), 1.4, true)
		else:
			var arc_len := 0.45 + 0.23 * sin(phase)
			c.draw_arc(Vector2.ZERO, head.length(), angle - arc_len, angle, 14, Color(0.76, 0.95, 1.0, fade * 0.26), 2.0, true)
			c.draw_circle(head, 2.1, Color(1.0, 0.97, 0.78, fade))


## Wind picks up leaves and pollen. Stable phases keep the artwork independent of gameplay RNG.
func _draw_gale(c: CanvasItem, f: Dictionary) -> void:
	var box: Rect2 = f.box
	var dir: Vector2 = f.dir
	var side := Vector2(-dir.y, dir.x)
	var long: float = absf(dir.x) * box.size.x + absf(dir.y) * box.size.y
	var wide: float = absf(dir.y) * box.size.x + absf(dir.x) * box.size.y
	var start: Vector2 = box.get_center() - dir * long / 2.0
	var phase := start.dot(Vector2(0.017, 0.031))
	var count := maxi(8, roundi(long * wide / 2600.0))
	for i in count:
		var seed_angle := phase + i * 2.4
		var wave := time * (2.6 + sin(seed_angle)) + seed_angle
		var across := fposmod(i * 0.618 + phase, 1.0) - 0.5
		var offset := side * (wide * across + 6.0 * sin(wave))
		var speed := 222.0 + 62.0 * cos(seed_angle * 1.7)
		var x := fposmod(time * speed + long * sin(seed_angle * 3.1), long)
		var p := start + dir * x + offset
		var fade := smoothstep(0.0, 32.0, minf(x, long - x))
		if i % 3 == 0:
			# A broad, translucent wake with a fine tapered highlight.
			var reach := minf(x, 108.0 + 51.0 * cos(seed_angle))
			if reach < 2.0:
				continue
			var spine := PackedVector2Array()
			var ribbon := PackedVector2Array()
			for j in 11:
				var u := j * 0.1
				var bend := (sin(wave - u * 4.0) - sin(wave)) * reach * 0.055
				var mid := p - dir * reach * u + side * bend
				spine.append(mid)
				var radius := 0.1 + 1.35 * sin(PI * u) * (1.6 - u)
				ribbon.append(mid + side * radius)
			for j in range(10, -1, -1):
				ribbon.append(2.0 * spine[j] - ribbon[j])
			var wake := ribbon.duplicate()
			for j in 11:
				var spread := (ribbon[j] - spine[j]) * 3.5
				wake[j] = spine[j] + spread
				wake[21 - j] = spine[j] - spread
			c.draw_colored_polygon(wake, Color(0.68, 0.95, 1.0, fade * 0.13))
			c.draw_colored_polygon(ribbon, Color(0.88, 1.0, 1.0, fade * 0.68))
		elif i % 3 == 1 and i % 2 == 1:
			var axis := dir.rotated(0.62 * sin(wave * 1.8)) * (8.5 + sin(seed_angle))
			var fold := axis.orthogonal() * (0.36 + 0.16 * cos(wave * 2.3))
			var leaf := Color(0.78, 0.94, 0.37, fade) if sin(seed_angle) > 0.0 else Color(1.0, 0.76, 0.29, fade)
			c.draw_colored_polygon(PackedVector2Array([p - axis, p + fold, p + axis, p - fold]), leaf.darkened(0.32))
			c.draw_colored_polygon(PackedVector2Array([p - axis, p + fold, p + axis]), leaf)
		else:
			c.draw_circle(p, 1.6 + 0.6 * sin(wave), Color(1.0, 0.98, 0.78, fade * 0.85), true, -1.0, true)


func _draw_rock(c: CanvasItem, f: Dictionary) -> void:
	var body := Color(0.45, 0.42, 0.42) if theme == "lava" else Color(0.5, 0.53, 0.45)
	c.draw_circle(f.p + Vector2(0, 8), f.r + 2.0, Color(0, 0, 0, 0.35))
	c.draw_circle(f.p, f.r + 2.5, Color(0.11, 0.1, 0.11))
	c.draw_circle(f.p, f.r, body.darkened(0.25))
	c.draw_circle(f.p + Vector2(-3, -5), f.r * 0.74, body)
	c.draw_circle(f.p + Vector2(-f.r * 0.3, -f.r * 0.35), f.r * 0.22, body.lightened(0.25))


## A rounded bar, drawn as a line with round ends.
func _bar(c: CanvasItem, a: Vector2, b: Vector2, w: float, color: Color) -> void:
	c.draw_line(a, b, color, w * 2.0, true)
	c.draw_circle(a, w, color)
	c.draw_circle(b, w, color)


func _draw_wall(c: CanvasItem, f: Dictionary) -> void:
	if colony:
		colony.wall(c, self, f)
		return
	if theme == "charge":
		Charge.draw_wall(c, f)
		return
	if f.get("look", theme) == "grove":
		_bar(c, f.a + Vector2(0, 7), f.b + Vector2(0, 7), WALL_HALF, Color(0, 0, 0, 0.3))
		_bar(c, f.a, f.b, WALL_HALF + 2.0, Color(0.12, 0.08, 0.05))
		_bar(c, f.a, f.b, WALL_HALF, Color(0.47, 0.32, 0.18))
		_bar(c, f.a.lerp(f.b, 0.08), f.a.lerp(f.b, 0.92), 3.0, Color(0.6, 0.43, 0.25))
		c.draw_arc(f.b, WALL_HALF * 0.55, 0, TAU, 16, Color(0.7, 0.55, 0.35), 2.5, true)
		return
	var rise := 1.0
	if f.has("period"):
		var cyc := _cycle(f)
		if not standing(f):
			# The slot it comes out of; it flickers just before it does.
			var warn: float = cyc / WALL_WARN if cyc < WALL_WARN else 0.0
			_bar(c, f.a, f.b, 7.0, Color(0.1, 0.11, 0.17))
			c.draw_line(f.a, f.b, Color(0.4, 0.8, 1.0, 0.25 + 0.75 * warn * (0.5 + 0.5 * sin(time * 30.0))), 4.0, true)
			return
		rise = clampf(minf(cyc - WALL_WARN, WALL_WARN + f.up - cyc) / 0.18, 0.15, 1.0)
	var lift := Vector2(0, -14.0 * rise)
	var side := Color(0.2, 0.35, 0.6) if theme == "trap" else Color(0.24, 0.18, 0.18)
	var top := Color(0.55, 0.85, 1.0) if theme == "trap" else Color(0.43, 0.36, 0.36)
	_bar(c, f.a + Vector2(0, 6), f.b + Vector2(0, 6), WALL_HALF, Color(0, 0, 0, 0.3))
	_bar(c, f.a, f.b, WALL_HALF + 2.0, Color(0.09, 0.09, 0.13))
	_bar(c, f.a, f.b, WALL_HALF, side)
	_bar(c, f.a + lift, f.b + lift, WALL_HALF + 1.5, Color(0.09, 0.09, 0.13))
	_bar(c, f.a + lift, f.b + lift, WALL_HALF - 1.0, top)
	c.draw_line(f.a + lift, f.b + lift, Color(1, 1, 1, 0.5), 3.0, true)


func _lava_disc(c: CanvasItem, p: Vector2, r: float) -> void:
	c.draw_circle(p, r + 5.0, Color(0.16, 0.09, 0.08))
	c.draw_circle(p, r, Color(0.78, 0.22, 0.05))
	for i in 5:
		var d := Vector2.from_angle(i * 2.39 + time * 0.25)
		var k := 0.5 + 0.5 * sin(time * 1.7 + i * 2.1)
		c.draw_circle(p + d * r * 0.55, r * (0.16 + 0.12 * k), Color(1.0, 0.55, 0.1, 0.75))
	c.draw_arc(p, r - 1.0, 0, TAU, 56, Color(1.0, 0.72, 0.2), 3.0, true)


func _lava_line(c: CanvasItem, a: Vector2, b: Vector2, w: float) -> void:
	for layer in [[w + 5.0, Color(0.16, 0.09, 0.08)], [w, Color(0.82, 0.25, 0.05)]]:
		c.draw_line(a, b, layer[1], layer[0] * 2.0, true)
		c.draw_circle(a, layer[0], layer[1])
		c.draw_circle(b, layer[0], layer[1])
	var count := maxi(1, int(a.distance_to(b) / 45.0))
	for i in count:
		var k := fposmod((i + time * 0.6) / count, 1.0)
		c.draw_circle(a.lerp(b, k), w * (0.35 + 0.15 * sin(time * 2.0 + i)), Color(1.0, 0.58, 0.1, 0.8))


func _draw_vent(c: CanvasItem, f: Dictionary) -> void:
	var cyc := _cycle(f)
	c.draw_circle(f.p, f.r * 0.3, Color(0.13, 0.08, 0.08))
	c.draw_arc(f.p, f.r, 0, TAU, 56, Color(1.0, 0.5, 0.2, 0.3), 2.0, true)
	for i in 3:
		var d := Vector2.from_angle(TAU * i / 3.0)
		c.draw_line(f.p, f.p + d * f.r * 0.45, Color(0.13, 0.08, 0.08), 5.0, true)
	if cyc < VENT_WARN:
		var k := cyc / VENT_WARN
		c.draw_circle(f.p, f.r * k, Color(1.0, 0.45, 0.1, 0.35))
		c.draw_arc(f.p, f.r, 0, TAU, 56, Color(1.0, 0.7, 0.25, 0.5 + 0.5 * k), 4.0, true)
	elif cyc < VENT_WARN + VENT_LIVE:
		_lava_disc(c, f.p, f.r)
		for i in 7:
			var d := Vector2.from_angle(i * 2.4 + cyc * 3.0)
			c.draw_circle(f.p + d * f.r * fposmod(i * 0.29 + cyc, 1.0), 9.0, Color(1.0, 0.85, 0.35, 0.9))


func _draw_arc_trap(c: CanvasItem, f: Dictionary) -> void:
	var cyc := _cycle(f)
	if cyc < ARC_WARN:
		c.draw_dashed_line(f.a, f.b, Color(1.0, 0.95, 0.4, 0.35 + 0.5 * cyc / ARC_WARN), 3.0, 14.0)
	elif cyc < ARC_WARN + ARC_LIVE:
		var side: Vector2 = (f.b - f.a).orthogonal().normalized()
		var pts := PackedVector2Array()
		var n := 14
		for i in n + 1:
			var jag: float = 0.0 if i == 0 or i == n else sin(i * 12.9 + floorf(time * 24.0) * 4.7) * 12.0
			pts.append(f.a.lerp(f.b, float(i) / n) + side * jag)
		c.draw_polyline(pts, Color(0.55, 0.7, 1.0, 0.6), 12.0, true)
		c.draw_polyline(pts, Color(1.0, 1.0, 0.8), 4.0, true)
	for end in [f.a, f.b]:
		c.draw_circle(end, 15.0, Color(0.11, 0.12, 0.17))
		c.draw_circle(end, 10.0, Color(1.0, 0.92, 0.4) if cyc < ARC_WARN + ARC_LIVE else Color(0.45, 0.55, 0.8))


func _draw_bloom(c: CanvasItem, f: Dictionary) -> void:
	for i in 4:
		var d := Vector2.from_angle(TAU * i / 4.0 + 0.6)
		c.draw_line(f.p, f.p + d * 22.0, Color(0.25, 0.55, 0.2), 7.0, true)
	if f.wait <= 0.0:
		var sway := sin(time * 2.0 + f.p.x) * 0.15
		for i in 6:
			var d := Vector2.from_angle(TAU * i / 6.0 + sway)
			c.draw_circle(f.p + d * 11.0, 8.0, Color(1.0, 0.6, 0.82))
		c.draw_circle(f.p, 8.0, Color(1.0, 0.9, 0.4))
	else:
		# The bud swells as it grows back.
		c.draw_circle(f.p, 3.0 + 6.0 * (1.0 - f.wait / 9.0), Color(0.55, 0.75, 0.35))


func _bolt(c: CanvasItem, p: Vector2, size: float, color: Color) -> void:
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(0.25, -1.0) * size, p + Vector2(-0.55, 0.15) * size,
		p + Vector2(-0.05, 0.15) * size, p + Vector2(-0.25, 1.0) * size, p + Vector2(0.55, -0.15) * size,
		p + Vector2(0.05, -0.15) * size]), color)


# ---------------------------------------------------------------- drawing the leaves

## Drawn over the bugs. A patch with one of your team in it turns see-through.
func draw_cover(c: CanvasItem, team: Array, view: Rect2 = Rect2()) -> void:
	for f in features:
		if f.t == "flytrap" and _seen(f, view):
			Garden.draw_over(c, f, time)
		if solid3d and f.t == "leaves" and f.get("look", "") != "lava":
			continue
		if (f.t != "leaves" and f.t != "tree") or not _seen(f, view):
			continue
		var r: float = f.r if f.t == "leaves" else f.canopy
		var thin: bool = team.any(func(a): return a.alive and a.pos.distance_to(f.p) < r - 4.0)
		var alpha := 0.42 if thin else 1.0
		if f.t == "tree":
			# A ring of foliage round the trunk, which stays in view.
			for i in 9:
				var at: Vector2 = f.p + Vector2.from_angle(TAU * i / 9.0) * (r - 42.0)
				leaf_patch(c, at, 46.0, alpha, i)
		else:
			leaf_patch(c, f.p, r, alpha, int(absf(f.p.x + f.p.y)), Color(1.0, 0.5, 0.42) if f.get("look", "") == "lava" else Color.WHITE)


## One clump of leaves of radius `r`. The phone build stamps it from the atlas.
static func leaf_patch(c: CanvasItem, p: Vector2, r: float, alpha: float, turn: int, tint: Color = Color.WHITE) -> void:
	var bugs = load("res://bugs.gd")
	var size := r / 64.0
	var xform := Transform2D(turn * 1.3, Vector2(size, size), 0.0, p)
	if bugs.atlas != null:
		bugs._stamp(c, "leaves", xform, Color(tint, alpha))
	else:
		c.draw_set_transform_matrix(xform)
		paint_leaves(c, alpha)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


## The clump itself, drawn for a radius of 64.
static func paint_leaves(c: CanvasItem, alpha: float) -> void:
	c.draw_circle(Vector2.ZERO, 56.0, Color(0.17, 0.33, 0.13, alpha))
	var greens := [Color(0.24, 0.46, 0.17), Color(0.33, 0.57, 0.2), Color(0.43, 0.66, 0.24), Color(0.29, 0.52, 0.19)]
	for i in 34:
		var rim := i < 17
		var turn: float = TAU * i / 17.0 + (0.0 if rim else 0.19)
		var at := Vector2.from_angle(turn) * ((50.0 if rim else 27.0) + (i % 3) * 3.0)
		var d := Vector2.from_angle(turn + 0.7 * sin(i * 3.1))
		var s := d.orthogonal()
		var leaf := PackedVector2Array([at - d * 17.0, at - d * 6.0 + s * 9.0, at + d * 7.0 + s * 7.0, at + d * 18.0,
			at + d * 7.0 - s * 7.0, at - d * 6.0 - s * 9.0])
		c.draw_colored_polygon(leaf, Color(greens[i % 4], alpha))
		c.draw_line(at - d * 14.0, at + d * 12.0, Color(0.15, 0.3, 0.1, alpha * 0.8), 1.6, true)
