extends RefCounted
## The sites of the Hollows (Burrow), the Windshelf (Gale) and the Humming Yard (Static), in the same
## form as World.SITES, and the dens of their bosses. What their features do is in works.gd.

const NEED := 3  # World.PETALS_NEEDED


static func _door(to: String, msg: String) -> Array:
	return [{"kind": "burrow", "box": Rect2(-65, -70, 130, 110), "to": to, "at": Vector2(0, 480), "petals": NEED, "msg": msg}]


static func _arch() -> Array:
	return [{"t": "rock", "p": Vector2(-200, -40), "r": 62.0}, {"t": "rock", "p": Vector2(200, -60), "r": 58.0},
		{"t": "rock", "p": Vector2(-110, -190), "r": 55.0}, {"t": "rock", "p": Vector2(110, -200), "r": 60.0}]


static func _roots() -> Array:
	var out := []
	for side in [-1,1]:
		for j in 3:
			out.append({"t":"rock","root":true,"r":62.0,"p":Vector2((j-1)*229,side*145+(-54 if j==1 else 32))})
	return out


static func shelters() -> Array:
	var out: Array = []
	for x in [-1,1]:
		for y in [-1,1]:
			out.append({"t":"rock","cap":true,"p":Vector2(248*x,162*y),"r":52.0})
	return out


static func all() -> Dictionary:
	return {
	# ------------------------------------------------ the Hollows
	"stampedestart":{"name":"Dustwell","theme":"stampede","camps":[],"f":[{"t":"spring","p":Vector2.ZERO,"r":85.0}]},
	"stampededoor":{"name":"The Thunder Bowl","theme":"stampede","camps":[],"f":_arch(),"links":_door("stampededen","The Thunder Bowl")},
	"stampede0":{"name":"The Cattle Run","theme":"stampede","chest":[310,-100,"shell"],"major":true,"guarded":true,
		"camps":[[240,-60,{"tumbler":1}],[-230,70,{"imp":2}]],"f":[{"t":"trail","p":Vector2.ZERO,"r":465.0}]},
	"stampede1":{"name":"Crossed Horns","theme":"stampede","chest":[0,-175,"part"],"major":true,"guarded":true,
		"camps":[[240,-60,{"tumbler":1}],[-230,70,{"brute":1}]],"f":[{"t":"trail","p":Vector2.ZERO,"r":465.0}]},
	"stampede2":{"name":"Switchback Pass","theme":"stampede","chest":[-296,110,"xp"],"major":true,"guarded":true,
		"camps":[[240,-60,{"tumbler":1}],[-230,70,{"spitter":2}]],"f":[{"t":"trail","p":Vector2.ZERO,"r":465.0}]},
	"stampede3":{"name":"The Last Rodeo","theme":"stampede","chest":[220,165,"part"],"major":true,"guarded":true,
		"camps":[[240,-60,{"tumbler":1}],[-230,70,{"tumbler":2}]],"f":[{"t":"trail","p":Vector2.ZERO,"r":465.0}]},
	"colonystart":{"name":"Sap Landing","theme":"colony","camps":[],"f":[{"t":"spring","p":Vector2.ZERO,"r":85.0}]},
	"colonydoor":{"name":"The Royal Vault","theme":"colony","camps":[],"f":_arch(),"links":_door("colonyden","The Royal Vault")},
	"colony0":{"name":"The Foraging Trail","theme":"colony","chest":[310,-100,"shell"],"major":true,"guarded":true,
		"camps":[[240,-60,{"marshal":1}],[-230,70,{"imp":2}]],"f":[{"t":"trail","p":Vector2.ZERO,"r":465.0}]},
	"colony1":{"name":"The Hatchery","theme":"colony","chest":[0,-175,"part"],"major":true,"guarded":true,
		"camps":[[240,-60,{"marshal":1}],[-230,70,{"brute":1}]],"f":[{"t":"trail","p":Vector2.ZERO,"r":465.0}]},
	"colony2":{"name":"Amber Spiral","theme":"colony","chest":[-296,110,"xp"],"major":true,"guarded":true,
		"camps":[[240,-60,{"marshal":1}],[-230,70,{"spitter":2}]],"f":[{"t":"trail","p":Vector2.ZERO,"r":465.0}]},
	"colony3":{"name":"The Marching Court","theme":"colony","chest":[220,165,"part"],"major":true,"guarded":true,
		"camps":[[240,-60,{"marshal":1}],[-230,70,{"marshal":2}]],"f":[{"t":"trail","p":Vector2.ZERO,"r":465.0}]},
	"thornstart":{"name":"Orchid Spring","theme":"thorn","camps":[],"f":[{"t":"spring","p":Vector2.ZERO,"r":85.0}]},
	"thorndoor":{"name":"The Hanging Hive","theme":"thorn","camps":[],"f":_arch(),"links":_door("thornden","The Hanging Hive")},
	"thorn0":{"name":"Nightshade Row","theme":"thorn","chest":[310,-100,"shell"],"major":true,"guarded":true,
		"camps":[[240,-60,{"needlewing":1}],[-230,70,{"imp":2}]],"f":[{"t":"trail","p":Vector2.ZERO,"r":465.0}]},
	"thorn1":{"name":"The Widow Garden","theme":"thorn","chest":[0,-175,"part"],"major":true,"guarded":true,
		"camps":[[240,-60,{"needlewing":1}],[-230,70,{"brute":1}]],"f":[{"t":"trail","p":Vector2.ZERO,"r":465.0}]},
	"thorn2":{"name":"Stinging Sundial","theme":"thorn","chest":[-296,110,"xp"],"major":true,"guarded":true,
		"camps":[[240,-60,{"needlewing":1}],[-230,70,{"spitter":2}]],"f":[{"t":"trail","p":Vector2.ZERO,"r":465.0}]},
	"thorn3":{"name":"The Blight Orchard","theme":"thorn","chest":[220,165,"part"],"major":true,"guarded":true,
		"camps":[[240,-60,{"needlewing":1}],[-230,70,{"needlewing":2}]],"f":[{"t":"trail","p":Vector2.ZERO,"r":465.0}]},
	"reedgate":{"name":"Reed Landing","theme":"fen","camps":[],"f":[{"t":"spring","p":Vector2.ZERO,"r":85.0}]},
	"moongate":{"name":"Moonfall Lake","theme":"fen","camps":[],"f":_arch(),"links":_door("moonlake","Moonfall Lake")},
	"lanterns":{"name":"The Lantern Marsh","theme":"fen","chest":[320,-60,"shell"],"major":true,"guarded":true,
		"camps":[[274,98,{"lure":1}],[-206,160,{"imp":2}]],"f":[{"t":"marsh","p":Vector2.ZERO,"r":500.0}]},
	"cathedral":{"name":"The Mushroom Cathedral","theme":"fen","chest":[0,-158,"part"],"major":true,"guarded":true,
		"camps":[[-170,-72,{"lure":1}],[174,-36,{"brute":1}]],"f":[{"t":"marsh","p":Vector2.ZERO,"r":465.0}]},
	"mirrorpool":{"name":"The Mirror Pools","theme":"fen","chest":[310,0,"xp"],"major":true,"guarded":true,
		"camps":[[-305,-120,{"spitter":2}],[255,85,{"lure":1}]],"f":[{"t":"marsh","p":Vector2.ZERO,"r":475.0}]},
	"festival":{"name":"The Festival of Lights","theme":"fen","chest":[0,-158,"part"],"major":true,"guarded":true,
		"camps":[[-410,-175,{"lure":1}],[401,170,{"imp":2}]],"f":[{"t":"marsh","p":Vector2.ZERO,"r":455.0}]},
	"jetty":{"name":"Driftwood Landing","theme":"reach","camps":[],"f":[{"t":"spring","p":Vector2.ZERO,"r":88.0}]},
	"caygate":{"name":"The Sleeping Cay","theme":"reach","camps":[],"f":_arch(),"links":_door("cay","The Sleeping Cay")},
	"vanishing":{"name":"The Vanishing Coast","theme":"reach","chest":[307,0,"shell"],"major":true,"guarded":true,
		"camps":[[305,-142,{"fiddler":1}],[-266,175,{"spitter":2}]],"f":[{"t":"coast","p":Vector2.ZERO,"r":490.0}]},
	"mangrove":{"name":"The Mangrove Maze","theme":"reach","chest":[345,100,"xp"],"major":true,"guarded":true,
		"camps":[[310,25,{"fiddler":1}],[-348,-110,{"imp":3}]],"f":_roots()},
	"shellbed":{"name":"The Shell Graveyard","theme":"reach","chest":[0,-94,"part"],"major":true,"guarded":true,
		"camps":[[-250,-85,{"fiddler":1}],[305,150,{"spitter":2}]],"f":[{"t":"coast","p":Vector2.ZERO,"r":470.0}]},
	"pearlbeds":{"name":"The Pearl Gardens","theme":"reach","chest":[0,0,"part"],"major":true,"guarded":true,
		"camps":[[-348,10,{"spitter":2}],[348,-45,{"spitter":2}],[50,253,{"fiddler":1}]],"f":[{"t":"coast","p":Vector2.ZERO,"r":445.0}]},
	"veil": {"name":"The Veil", "theme":"depths", "camps":[], "f":[{"t":"spring","p":Vector2.ZERO,"r":85.0}]},
	"courtgate": {"name":"The Hanging Court","theme":"depths","camps":[],"f":_arch(),"links":_door("court_den","The Hanging Court")},
	"whisper": {"name":"The Whispering Web","theme":"depths","chest":[0,0,"shell"],"major":true,"guarded":true,
		"camps":[[-315,30,{"trapdoor":1}],[295,-80,{"spitter":2}],[0,-265,{"brute":1}]],
		"f":[{"t":"silkwood","p":Vector2.ZERO,"r":500.0}]},
	"bundles": {"name":"The Cocoon Orchard","theme":"depths","chest":[0,-190,"part"],"major":true,"guarded":true,
		"camps":[[-280,80,{"trapdoor":1}],[250,-140,{"imp":3}]],"f":[{"t":"silkwood","p":Vector2.ZERO,"r":455.0}]},
	"crossing": {"name":"The Weaver's Crossing","theme":"depths","chest":[345,0,"xp"],"major":true,"guarded":true,
		"camps":[[320,60,{"brute":1}],[335,-220,{"spitter":1}],[-350,130,{"trapdoor":1}]],
		"f":[{"t":"silkwood","p":Vector2.ZERO,"r":470.0}]},
	"brood": {"name":"The Nursery","theme":"depths","chest":[0,-90,"part"],"major":true,"guarded":true,
		"camps":[[-310,-70,{"trapdoor":1}],[310,70,{"trapdoor":1}]],"f":[{"t":"silkwood","p":Vector2.ZERO,"r":450.0}]},
	"rootdoor": {"name": "The Root Door", "theme": "earth", "camps": [], "f": [
		{"t": "spring", "p": Vector2(0, -40), "r": 80.0}, {"t": "rock", "p": Vector2(-240, -150), "r": 56.0}, {"t": "rock", "p": Vector2(240, -170), "r": 50.0},
		{"t": "wall", "a": Vector2(-330, 120), "b": Vector2(-250, 230)}, {"t": "wall", "a": Vector2(330, 110), "b": Vector2(260, 230)}]},
	"sandpit": {"name": "The Antlion's Pit", "theme": "earth", "camps": [], "f": _arch(), "links": _door("pit", "The Antlion's Pit")},
	"heave": {"name": "The Breathing Hall", "theme": "earth", "chest": [0, 0, "shell"], "major": true, "guarded": true, "hedged": true,
		# The Hollows' landmark. No ramp leads up: stand on a stone and let the hall lift you.
		"camps": [[0, -40, {"spitter": 2}], [-480, 60, {"cricket": 2}], [470, -60, {"brute": 1, "imp": 1}]], "f": [
		{"t": "high", "box": Rect2(-150, -130, 300, 260), "h": 1},
		{"t": "shift", "box": Rect2(-270, -65, 120, 130), "period": 8.0, "phase": 0.0, "up": 3.0, "d": 1},
		{"t": "shift", "box": Rect2(-65, -250, 130, 120), "period": 8.0, "phase": 6.0, "up": 3.0, "d": 1},
		{"t": "shift", "box": Rect2(150, -65, 120, 130), "period": 8.0, "phase": 4.0, "up": 3.0, "d": 1},
		{"t": "shift", "box": Rect2(-65, 130, 130, 120), "period": 8.0, "phase": 2.0, "up": 3.0, "d": 1},
		{"t": "shift", "box": Rect2(-330, -310, 150, 130), "period": 8.0, "phase": 1.0, "up": 2.4, "d": -1},
		{"t": "shift", "box": Rect2(180, -310, 150, 130), "period": 8.0, "phase": 3.0, "up": 2.4, "d": -1},
		{"t": "shift", "box": Rect2(180, 180, 150, 130), "period": 8.0, "phase": 5.0, "up": 2.4, "d": -1},
		{"t": "shift", "box": Rect2(-330, 180, 150, 130), "period": 8.0, "phase": 7.0, "up": 2.4, "d": -1},
		{"t": "rock", "p": Vector2(-560, -260), "r": 52.0}, {"t": "rock", "p": Vector2(560, 260), "r": 56.0}]},
	"cavein": {"name": "The Falling Roof", "theme": "earth", "chest": [0, -20, "part"], "major": true, "guarded": true,
		# Stones fall on anyone here, so let them fall on your foes.
		"camps": [[0, 120, {"brute": 1, "imp": 2}], [-260, -160, {"cricket": 1}], [270, -130, {"spitter": 2}]], "f": [
		{"t": "cavein", "p": Vector2(0, 0), "r": 430.0},
		{"t": "rock", "p": Vector2(-390, -270), "r": 60.0}, {"t": "rock", "p": Vector2(400, -280), "r": 54.0}, {"t": "rock", "p": Vector2(410, 280), "r": 62.0},
		{"t": "rock", "p": Vector2(-400, 270), "r": 50.0}, {"t": "wall", "a": Vector2(-130, -120), "b": Vector2(130, -120)}]},
	"quake": {"name": "The Splitting Floor", "theme": "earth", "chest": [0, 0, "xp"], "major": true, "guarded": true,
		"camps": [[0, 60, {"cricket": 2}], [-560, 0, {"imp": 3}], [560, 20, {"spitter": 1, "brute": 1}]], "f": _quake()},
	"boulders": {"name": "Boulder Run", "theme": "earth", "chest": [0, -455, "part"], "major": true, "guarded": true,
		# Up the run between the boulders: one keeps left, the next keeps right.
		"camps": [[0, -440, {"spitter": 1}], [0, 520, {"imp": 2, "cricket": 1}], [0, -60, {"brute": 1}]], "f": [
		{"t": "wall", "a": Vector2(-150, -540), "b": Vector2(-150, 420)}, {"t": "wall", "a": Vector2(150, -540), "b": Vector2(150, 420)},
		{"t": "wall", "a": Vector2(-150, -540), "b": Vector2(150, -540)},
		{"t": "roller", "a": Vector2(-62, -350), "b": Vector2(-62, 430), "r": 62.0, "w": 90.0, "period": 5.6, "phase": 0.0},
		{"t": "roller", "a": Vector2(62, -350), "b": Vector2(62, 430), "r": 62.0, "w": 90.0, "period": 5.6, "phase": 2.8},
		{"t": "rock", "p": Vector2(-320, -200), "r": 58.0}, {"t": "rock", "p": Vector2(320, 160), "r": 52.0}]},
	# ------------------------------------------------ the Windshelf
	"landing": {"name": "The Landing", "theme": "sky", "camps": [], "f": [
		{"t": "spring", "p": Vector2(0, -40), "r": 80.0}, {"t": "rock", "p": Vector2(-240, -150), "r": 50.0}, {"t": "rock", "p": Vector2(250, -130), "r": 58.0},
		{"t": "pit", "box": Rect2(-330, 130, 130, 100)}, {"t": "pit", "box": Rect2(210, 140, 130, 100)}]},
	"aerie": {"name": "The Emperor's Eyrie", "theme": "sky", "camps": [], "f": _arch(), "links": _door("eyrie", "The Emperor's Eyrie")},
	"spans": {"name": "The Wind Bridges", "theme": "sky", "chest": [0, 0, "shell"], "major": true, "guarded": true, "hedged": true,
		# The Windshelf's landmark. Wind carries you in from the sides and out to the north and south.
		"camps": [[0, 10, {"spitter": 2}], [-620, 30, {"lacewing": 2}], [620, -30, {"brute": 1, "lacewing": 1}]], "f": [
		{"t": "pit", "box": Rect2(-480, -380, 960, 260)}, {"t": "pit", "box": Rect2(-480, 120, 960, 260)},
		{"t": "pit", "box": Rect2(-480, -120, 330, 240)}, {"t": "pit", "box": Rect2(150, -120, 330, 240)},
		{"t": "span", "box": Rect2(-495, -60, 360, 120), "dir": Vector2(1, 0), "period": 9.0, "phase": 0.0, "up": 5.5},
		{"t": "span", "box": Rect2(135, -60, 360, 120), "dir": Vector2(-1, 0), "period": 9.0, "phase": 4.5, "up": 5.5},
		{"t": "span", "box": Rect2(-60, -395, 120, 290), "dir": Vector2(0, -1), "period": 9.0, "phase": 2.0, "up": 5.5},
		{"t": "span", "box": Rect2(-60, 105, 120, 290), "dir": Vector2(0, 1), "period": 9.0, "phase": 6.5, "up": 5.5}]},
	"stones": {"name": "The Narrow Way", "theme": "sky", "chest": [-235, -155, "part"], "major": true, "guarded": true,
		# One thin path over the drop, with Lacewings to blow you off it.
		"camps": [[40, -155, {"lacewing": 2}], [200, 60, {"spitter": 1}], [-560, 200, {"imp": 3}]], "f": [
		{"t": "pit", "box": Rect2(-450, 260, 900, 80)}, {"t": "pit", "box": Rect2(260, -320, 190, 580)},
		{"t": "pit", "box": Rect2(-450, -320, 710, 105)}, {"t": "pit", "box": Rect2(-450, -215, 160, 355)},
		{"t": "pit", "box": Rect2(-290, -95, 430, 235)},
		{"t": "rock", "p": Vector2(-560, -100), "r": 50.0}, {"t": "rock", "p": Vector2(560, 250), "r": 46.0}]},
	"ledges": {"name": "The Updrafts", "theme": "sky", "chest": [240, -20, "part"], "major": true, "guarded": true,
		# No ramps: the wind throws you up to the first ledge, and from there to the second.
		"camps": [[-300, -20, {"spitter": 2}], [240, -60, {"lacewing": 1, "brute": 1}], [60, 420, {"imp": 2, "lacewing": 1}]], "f": [
		{"t": "high", "box": Rect2(-430, -140, 260, 250), "h": 1}, {"t": "high", "box": Rect2(70, -170, 340, 290), "h": 1},
		{"t": "pit", "box": Rect2(-170, -140, 240, 250)},
		{"t": "updraft", "p": Vector2(-300, 240), "r": 36.0, "to": Vector2(-300, 40)},
		{"t": "updraft", "p": Vector2(-215, -80), "r": 30.0, "to": Vector2(130, -80)},
		{"t": "rock", "p": Vector2(-520, 260), "r": 48.0}, {"t": "rock", "p": Vector2(520, -240), "r": 54.0}]},
	"court": {"name": "Whirlwind Court", "theme": "sky", "chest": [0, 0, "xp"], "major": true, "guarded": true,
		"camps": [[0, 60, {"brute": 1}], [-540, -60, {"lacewing": 2}], [540, 80, {"imp": 3}]], "f": [
		{"t": "whirl", "p": Vector2(0, 0), "orbit": 215.0, "eye": 44.0, "spin": 0.85, "angle": 0.0, "r": 280.0},
		{"t": "whirl", "p": Vector2(0, 0), "orbit": 215.0, "eye": 44.0, "spin": 0.85, "angle": PI, "r": 280.0},
		{"t": "whirl", "p": Vector2(0, 0), "orbit": 370.0, "eye": 48.0, "spin": -0.6, "angle": 0.8, "r": 440.0},
		{"t": "whirl", "p": Vector2(0, 0), "orbit": 370.0, "eye": 48.0, "spin": -0.6, "angle": 2.9, "r": 440.0},
		{"t": "whirl", "p": Vector2(0, 0), "orbit": 370.0, "eye": 48.0, "spin": -0.6, "angle": 5.0, "r": 440.0},
		{"t": "pit", "box": Rect2(-600, -430, 170, 140)}, {"t": "pit", "box": Rect2(430, -430, 170, 140)},
		{"t": "pit", "box": Rect2(-600, 290, 170, 140)}, {"t": "pit", "box": Rect2(430, 290, 170, 140)}]},
	# ------------------------------------------------ the Humming Yard
	"switch": {"name": "The Old Switch", "theme": "trap", "camps": [], "f": [
		{"t": "spring", "p": Vector2(0, -40), "r": 80.0}, {"t": "rock", "p": Vector2(-230, -170), "r": 48.0}, {"t": "bumper", "p": Vector2(250, -150), "r": 42.0},
		{"t": "wall", "a": Vector2(-320, 150), "b": Vector2(-190, 210)}, {"t": "wall", "a": Vector2(320, 150), "b": Vector2(190, 210)}]},
	"chamber_door": {"name": "The Resonance Chamber", "theme": "trap", "camps": [], "f": _arch(), "links": _door("chamber", "The Resonance Chamber")},
	"pylons": {"name": "The Pylon Choir", "theme": "trap", "spot": "pylons", "major": true, "hedged": true,
		# The Yard's landmark: touch the pylons in the order they flash (works.gd).
		"camps": [[-420, 0, {"clicker": 1, "imp": 1}], [420, 0, {"clicker": 1}], [0, 400, {"spitter": 2}]], "f": [
		{"t": "pylon", "p": Vector2(-270, -200), "r": 34.0, "site": 0}, {"t": "pylon", "p": Vector2(270, -200), "r": 34.0, "site": 1},
		{"t": "pylon", "p": Vector2(270, 200), "r": 34.0, "site": 2}, {"t": "pylon", "p": Vector2(-270, 200), "r": 34.0, "site": 3},
		{"t": "bumper", "p": Vector2(0, -230), "r": 40.0}, {"t": "bumper", "p": Vector2(0, 230), "r": 40.0},
		{"t": "stun", "p": Vector2(-150, 0)}, {"t": "stun", "p": Vector2(150, 0)},
		{"t": "wall", "a": Vector2(-520, -330), "b": Vector2(-340, -390)}, {"t": "wall", "a": Vector2(520, 330), "b": Vector2(340, 390)}]},
	"yardflats": {"name": "Static Flats", "theme": "trap", "chest": [0, -30, "xp"], "major": true, "guarded": true,
		"camps": [[0, 60, {"clicker": 2}], [-440, 200, {"imp": 3}], [450, -190, {"spitter": 2}]], "f": [
		{"t": "stun", "p": Vector2(-130, -110)}, {"t": "stun", "p": Vector2(0, -150)}, {"t": "stun", "p": Vector2(130, -110)},
		{"t": "stun", "p": Vector2(-180, 10)}, {"t": "stun", "p": Vector2(180, 10)}, {"t": "stun", "p": Vector2(-130, 130)}, {"t": "stun", "p": Vector2(130, 130)},
		{"t": "stun", "p": Vector2(0, 180)},
		{"t": "bumper", "p": Vector2(-300, -80), "r": 48.0}, {"t": "bumper", "p": Vector2(300, 90), "r": 48.0}, {"t": "bumper", "p": Vector2(-60, 310), "r": 40.0},
		{"t": "bumper", "p": Vector2(80, -310), "r": 40.0}, {"t": "node", "p": Vector2(-420, -260)}, {"t": "node", "p": Vector2(420, 270)}]},
	"yardcircuit": {"name": "Broken Circuit", "theme": "trap", "chest": [0, -430, "part"], "major": true, "guarded": true,
		"camps": [[-430, -100, {"clicker": 1, "imp": 1}], [430, -120, {"spitter": 2}], [0, -410, {"brute": 1}]], "f": [
		{"t": "high", "box": Rect2(-150, -540, 300, 210), "h": 1}, {"t": "ramp", "box": Rect2(-70, -330, 140, 130), "up": Vector2(0, -1), "h": 1},
		{"t": "wall", "a": Vector2(-600, 160), "b": Vector2(-200, 160)}, {"t": "wall", "a": Vector2(200, 160), "b": Vector2(600, 160)},
		{"t": "wall", "a": Vector2(-190, 160), "b": Vector2(190, 160), "period": 5.0, "phase": 0.0, "up": 2.2},
		{"t": "wall", "a": Vector2(-220, -330), "b": Vector2(-220, -100), "period": 6.0, "phase": 1.5, "up": 3.0},
		{"t": "wall", "a": Vector2(220, -330), "b": Vector2(220, -100), "period": 6.0, "phase": 4.5, "up": 3.0},
		{"t": "stun", "p": Vector2(0, 0)}, {"t": "stun", "p": Vector2(-110, -110)}, {"t": "stun", "p": Vector2(110, -110)},
		{"t": "arc", "a": Vector2(-560, -200), "b": Vector2(-300, -360), "period": 4.5, "phase": 0.0},
		{"t": "arc", "a": Vector2(560, -200), "b": Vector2(300, -360), "period": 4.5, "phase": 2.0}]},
	"coils": {"name": "The Coil Garden", "theme": "trap", "chest": [0, 0, "part"], "major": true, "guarded": true,
		"camps": [[0, 50, {"clicker": 1, "spitter": 1}], [-470, 0, {"imp": 3}], [470, 0, {"clicker": 1, "imp": 1}]], "f": _coils()},
	}


## Strips that open one after the other, left to right, on both sides of the chest.
static func _quake() -> Array:
	var out: Array = []
	for i in 3:
		out.append({"t": "shift", "box": Rect2(-420 + i * 100, -300, 100, 600), "period": 6.5, "phase": 6.5 - i * 1.5, "up": 1.5, "d": -1})
		out.append({"t": "shift", "box": Rect2(120 + i * 100, -300, 100, 600), "period": 6.5, "phase": 6.5 - 1.5 * (2 - i), "up": 1.5, "d": -1})
	for p in [Vector2(0, -330), Vector2(0, 330)]:
		out.append({"t": "rock", "p": p, "r": 60.0})
	return out


## Two rings of coils: lightning runs round each, a side at a time.
static func _coils() -> Array:
	var out: Array = []
	for ring in [[170.0, 3.6], [330.0, 4.8]]:
		for i in 6:
			out.append({"t": "arc", "a": Vector2.from_angle(TAU * i / 6.0) * ring[0], "b": Vector2.from_angle(TAU * (i + 1) / 6.0) * ring[0], "period": ring[1], "phase": ring[1] * i / 6.0})
	return out


## The bosses' dens.
static func dens() -> Dictionary:
	var pillars: Array = []
	for p in [Vector2(-480, -260), Vector2(0, -330), Vector2(480, -260), Vector2(-560, 190), Vector2(560, 190), Vector2(-220, 20), Vector2(220, 20)]:
		pillars.append({"t": "rock", "p": p, "r": 46.0, "pillar": true})
	var eyrie: Array = []
	for p in [Vector2(-380, -190), Vector2(380, -190), Vector2(-380, 210), Vector2(380, 210), Vector2(0, 10)]:
		eyrie.append({"t": "rock", "p": p, "r": 50.0})
	for box in [Rect2(-900, -600, 150, 1200), Rect2(750, -600, 150, 1200), Rect2(-750, -600, 1500, 110), Rect2(-750, 490, 560, 110), Rect2(190, 490, 560, 110)]:
		eyrie.append({"t": "pit", "box": box})
	var chamber: Array = []
	for p in [Vector2(-500, -290), Vector2(500, -290), Vector2(500, 290), Vector2(-500, 290)]:
		chamber.append({"t": "pylon", "p": p, "r": 34.0})
	for p in [Vector2(-720, 0), Vector2(720, 0)]:
		chamber.append({"t": "bumper", "p": p, "r": 44.0})
	return {
		"pit": {"name": "The Antlion's Pit", "theme": "earth", "exits": "s", "out": ["hollows", Vector2(2950, 2150)], "boss": [0, -150], "boss_kind": "antlion", "cocoon": Vector2(0, -110), "camps": [], "f": pillars},
		"eyrie": {"name": "The Emperor's Eyrie", "theme": "sky", "exits": "s", "out": ["windshelf", Vector2(-2950, 2150)], "boss": [0, -260], "boss_kind": "emperor", "cocoon": Vector2(0, -160), "camps": [], "f": eyrie},
		"chamber": {"name": "The Resonance Chamber", "theme": "trap", "exits": "s", "out": ["yard", Vector2(2950, -1750)], "boss": [0, -120], "boss_kind": "cicada", "cocoon": Vector2(0, -110), "camps": [], "f": chamber}}
