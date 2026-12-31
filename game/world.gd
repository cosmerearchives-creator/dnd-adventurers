extends RefCounted
## The adventure's world. A stage is one large area ("bloom") you explore freely, put together
## from SITES (points of interest) plus scenery and small camps that differ from run to run.
## Some sites lead into smaller areas of their own (the Warren, the boss's den).
## All of it is data: the same features as the arena maps (see maps.gd), sleeping camps, chests.

const Wildlife = preload("res://wildlife.gd")
const Maps = preload("res://maps.gd")
const Sites = preload("res://worldsites.gd")

const HALF := Vector2(900, 600)  # a small area is 1800 x 1200
const DOOR := 150.0              # half the width of the opening in a small area's edge
const PETALS_NEEDED := 3         # major sites to beat before the boss's den opens
const MEALS := 3                 # foes the garden's plants must eat before the great flower opens
const FOG := 300.0
const SIDES := {"n": Vector2i(0, -1), "s": Vector2i(0, 1), "e": Vector2i(1, 0), "w": Vector2i(-1, 0)}

## Points of interest, laid out round their own middle.
## camps: [x, y, {monster: count}] where "rival" is a rival bug and "novice" one with a single
## ability. chest: [x, y, reward]: "xp", "part" (three to choose from) or "shell" (a spare).
## guarded: the chest stays shut while anything in the site's camps is alive.
## major: its chest also holds a petal. links: ways into other areas.
## spot: something to visit in the middle: "well", "husk", "egg", "snail", "stone" or "flower" (arena.gd, _visit).
## hides: where its camps may lie; which camp lies where differs from run to run.
## hedged: paths stop at its edge instead of running through the middle.
static var SITES := {
	"crossroads": {"name": "The Crossroads", "theme": "meadow", "camps": [], "f": [
		{"t": "high", "box": Rect2(-760, -500, 380, 250), "h": 1},
		{"t": "ramp", "box": Rect2(-640, -250, 140, 130), "up": Vector2(0, -1), "h": 1},
		{"t": "pit", "box": Rect2(180, -450, 220, 150)},
		{"t": "spring", "p": Vector2(0, 0), "r": 80.0},
		{"t": "gale", "box": Rect2(-330, 300, 660, 100), "dir": Vector2(1, 0)},
		{"t": "bloom", "p": Vector2(-190, -130)}, {"t": "bloom", "p": Vector2(190, -130)},
		{"t": "bloom", "p": Vector2(-190, 130)}, {"t": "bloom", "p": Vector2(190, 130)},
		{"t": "rock", "p": Vector2(540, 300), "r": 60.0},
		{"t": "leaves", "p": Vector2(520, -350), "r": 90.0}, {"t": "leaves", "p": Vector2(-540, 340), "r": 90.0},
		{"t": "wall", "a": Vector2(420, 120), "b": Vector2(640, 120)}]},
	"meadow": {"name": "Low Meadow", "theme": "meadow", "chest": [0, 520, "xp"],
		# The training ground: sized for one bug with one ability, ending in a rival with one of its own.
		"camps": [[-320, 90, {"imp": 1}], [380, 60, {"imp": 1}], [680, -120, {"spitter": 1}], [-480, 420, {"imp": 2}], [0, 430, {"novice": 1}]], "f": [
		{"t": "high", "box": Rect2(-840, 110, 260, 220), "h": 1},
		{"t": "ramp", "box": Rect2(-580, 160, 140, 120), "up": Vector2(-1, 0), "h": 1},
		{"t": "pit", "box": Rect2(-660, -350, 200, 140)},
		{"t": "gale", "box": Rect2(-380, -270, 760, 100), "dir": Vector2(1, 0)},
		{"t": "pit", "box": Rect2(500, 260, 220, 140)},
		{"t": "leaves", "p": Vector2(-150, -60), "r": 100.0}, {"t": "leaves", "p": Vector2(170, 180), "r": 100.0},
		{"t": "leaves", "p": Vector2(620, -330), "r": 110.0}, {"t": "bloom", "p": Vector2(0, 40)},
		{"t": "rock", "p": Vector2(-780, -150), "r": 50.0}, {"t": "rock", "p": Vector2(330, -300), "r": 45.0},
		{"t": "wall", "a": Vector2(-260, 420), "b": Vector2(-260, 560)}, {"t": "wall", "a": Vector2(260, 420), "b": Vector2(260, 560)}]},
	"woods": {"name": "Whisper Woods", "theme": "grove", "chest": [-740, 420, "xp"],
		"camps": [[260, 260, {"imp": 2}], [-300, -240, {"spitter": 1, "imp": 1}], [-520, 250, {"brute": 1}]], "f": [
		{"t": "high", "box": Rect2(-470, -430, 340, 270), "h": 1},
		{"t": "ramp", "box": Rect2(-370, -160, 140, 130), "up": Vector2(0, -1), "h": 1},
		{"t": "pit", "box": Rect2(520, -270, 200, 150)},
		{"t": "wall", "a": Vector2(420, -420), "b": Vector2(420, -150)}, {"t": "wall", "a": Vector2(80, -140), "b": Vector2(420, -150)},
		{"t": "wall", "a": Vector2(-120, 120), "b": Vector2(-120, 450)}, {"t": "wall", "a": Vector2(-650, 60), "b": Vector2(-380, 60)},
		{"t": "leaves", "p": Vector2(300, 40), "r": 100.0}, {"t": "leaves", "p": Vector2(-20, -330), "r": 120.0},
		{"t": "leaves", "p": Vector2(-560, -300), "r": 120.0}, {"t": "leaves", "p": Vector2(-330, 330), "r": 90.0},
		{"t": "leaves", "p": Vector2(560, 380), "r": 110.0}, {"t": "leaves", "p": Vector2(-700, 420), "r": 100.0},
		{"t": "bloom", "p": Vector2(180, -300)}, {"t": "rock", "p": Vector2(100, 380), "r": 48.0}]},
	"glade": {"name": "Old Tree Glade", "theme": "grove", "chest": [0, -430, "xp"], "major": true, "guarded": true,
		"camps": [[-430, 220, {"spitter": 2}], [430, 180, {"brute": 1, "imp": 1}], [0, -300, {"brute": 1}]], "f": [
		{"t": "high", "box": Rect2(-240, -600, 480, 260), "h": 1},
		{"t": "ramp", "box": Rect2(240, -520, 140, 130), "up": Vector2(-1, 0), "h": 1},
		{"t": "tree", "p": Vector2(0, -20), "r": 90.0, "canopy": 220.0},
		{"t": "pit", "box": Rect2(-760, -420, 180, 190)}, {"t": "pit", "box": Rect2(580, -420, 180, 190)},
		{"t": "leaves", "p": Vector2(-650, -60), "r": 120.0}, {"t": "leaves", "p": Vector2(650, -80), "r": 120.0},
		{"t": "leaves", "p": Vector2(-300, 400), "r": 100.0}, {"t": "leaves", "p": Vector2(320, 420), "r": 100.0},
		{"t": "bloom", "p": Vector2(-260, -20)}, {"t": "bloom", "p": Vector2(260, -20)},
		{"t": "rock", "p": Vector2(-650, 380), "r": 60.0}, {"t": "rock", "p": Vector2(660, 360), "r": 50.0}]},
	"pond": {"name": "Dew Pond", "theme": "meadow", "camps": [], "f": [
		{"t": "spring", "p": Vector2(0, 0), "r": 110.0},
		{"t": "bloom", "p": Vector2(-200, -60)}, {"t": "bloom", "p": Vector2(200, 60)}, {"t": "bloom", "p": Vector2(30, 210)},
		{"t": "leaves", "p": Vector2(-260, 200), "r": 110.0}, {"t": "leaves", "p": Vector2(270, -190), "r": 110.0},
		{"t": "rock", "p": Vector2(-190, -230), "r": 50.0}, {"t": "rock", "p": Vector2(250, 270), "r": 42.0}]},
	"nest": {"name": "Rival's Nest", "theme": "grove", "camps": [[0, 0, {"rival": 1, "imp": 1}]], "f": [
		{"t": "wall", "a": Vector2(-270, -220), "b": Vector2(-80, -230)}, {"t": "wall", "a": Vector2(130, -240), "b": Vector2(260, -240)}, {"t": "wall", "a": Vector2(-280, -180), "b": Vector2(-300, 160)},
		{"t": "wall", "a": Vector2(290, -120), "b": Vector2(300, 190)},
		{"t": "leaves", "p": Vector2(-200, 300), "r": 100.0}, {"t": "leaves", "p": Vector2(400, -240), "r": 110.0},
		{"t": "bloom", "p": Vector2(170, 330)}, {"t": "rock", "p": Vector2(-410, -60), "r": 46.0}]},
	"ledge": {"name": "The Long Ledge", "theme": "meadow", "chest": [0, -110, "part"], "major": true, "guarded": true,
		# The spitters cannot be hit from below: you have to go up by one of the ramps.
		"camps": [[-250, -100, {"spitter": 1}], [250, -100, {"spitter": 1}], [0, 330, {"imp": 3}]], "f": [
		{"t": "high", "box": Rect2(-600, -220, 1200, 240), "h": 1},
		{"t": "ramp", "box": Rect2(-740, -170, 140, 140), "up": Vector2(1, 0), "h": 1},
		{"t": "ramp", "box": Rect2(600, -170, 140, 140), "up": Vector2(-1, 0), "h": 1},
		{"t": "pit", "box": Rect2(-480, 150, 260, 120)}, {"t": "pit", "box": Rect2(220, 150, 260, 120)},
		{"t": "rock", "p": Vector2(-640, 260), "r": 55.0}, {"t": "leaves", "p": Vector2(640, 280), "r": 110.0}]},
	"ring": {"name": "Stone Ring", "theme": "meadow", "chest": [0, 0, "shell"], "major": true, "guarded": true,
		"camps": [[0, 60, {"brute": 2}]], "f": _ring()},
	"downs": {"name": "Windy Downs", "theme": "meadow", "chest": [0, -145, "xp"], "major": true, "guarded": true,
		"camps": [[0, 150, {"spitter": 2}], [0, -480, {"imp": 3}], [-60, -145, {"brute": 1}]], "f": [
		{"t": "gale", "box": Rect2(-620, -360, 1240, 110), "dir": Vector2(1, 0)},
		{"t": "gale", "box": Rect2(-620, -50, 1240, 110), "dir": Vector2(-1, 0)},
		{"t": "gale", "box": Rect2(-620, 250, 1240, 110), "dir": Vector2(1, 0)},
		{"t": "pit", "box": Rect2(630, -370, 130, 130)}, {"t": "pit", "box": Rect2(-760, -60, 130, 130)}, {"t": "pit", "box": Rect2(630, 240, 130, 130)},
		{"t": "rock", "p": Vector2(-380, -150), "r": 45.0}, {"t": "rock", "p": Vector2(380, 155), "r": 45.0}]},
	"brambles": {"name": "Bramble Hollow", "theme": "grove", "chest": [0, 0, "xp"], "major": true, "guarded": true,
		"camps": [[0, 60, {"brute": 1, "spitter": 1}], [-400, 0, {"imp": 2}], [400, 0, {"imp": 2}]], "f": [
		# two rings of logs: the outer one opens south and north-east, the inner one only north
		{"t": "wall", "a": Vector2(-560, -400), "b": Vector2(130, -400)}, {"t": "wall", "a": Vector2(330, -400), "b": Vector2(560, -400)}, {"t": "wall", "a": Vector2(-560, -400), "b": Vector2(-560, 400)},
		{"t": "wall", "a": Vector2(560, -400), "b": Vector2(560, 400)}, {"t": "wall", "a": Vector2(-560, 400), "b": Vector2(-90, 400)},
		{"t": "wall", "a": Vector2(90, 400), "b": Vector2(560, 400)},
		{"t": "wall", "a": Vector2(-260, -190), "b": Vector2(-90, -190)}, {"t": "wall", "a": Vector2(90, -190), "b": Vector2(260, -190)},
		{"t": "wall", "a": Vector2(-260, -190), "b": Vector2(-260, 190)}, {"t": "wall", "a": Vector2(260, -190), "b": Vector2(260, 190)},
		{"t": "wall", "a": Vector2(-260, 190), "b": Vector2(260, 190)},
		{"t": "leaves", "p": Vector2(-410, -290), "r": 95.0}, {"t": "leaves", "p": Vector2(410, 290), "r": 95.0}, {"t": "bloom", "p": Vector2(0, -300)}]},
	"garden": {"name": "The Hungry Garden", "theme": "garden", "spot": "flower", "major": true, "hedged": true,
		# The Bloom's landmark. Its plants eat anyone; three foes fed to them open the great flower.
		"camps": [[-400, 20, {"imp": 2}], [400, -30, {"spitter": 1, "imp": 1}], [-40, -400, {"brute": 1}]], "f": [
		{"t": "flytrap", "p": Vector2(-230, -70), "r": 50.0}, {"t": "flytrap", "p": Vector2(235, 60), "r": 50.0},
		{"t": "flytrap", "p": Vector2(60, -235), "r": 50.0}, {"t": "flytrap", "p": Vector2(-90, 290), "r": 50.0},
		{"t": "flytrap", "p": Vector2(-440, 230), "r": 50.0}, {"t": "flytrap", "p": Vector2(450, -230), "r": 50.0},
		{"t": "sundew", "p": Vector2(-270, -290), "r": 85.0}, {"t": "sundew", "p": Vector2(250, 290), "r": 85.0},
		{"t": "pitcher", "p": Vector2(-250, 130), "r": 42.0}, {"t": "pitcher", "p": Vector2(260, -150), "r": 42.0}, {"t": "pitcher", "p": Vector2(440, 190), "r": 42.0},
		{"t": "bloom", "p": Vector2(-560, -90)}, {"t": "bloom", "p": Vector2(570, 60)},
		{"t": "leaves", "p": Vector2(-520, -340), "r": 95.0}, {"t": "leaves", "p": Vector2(520, 370), "r": 95.0},
		{"t": "wall", "a": Vector2(-620, 390), "b": Vector2(-390, 440)}, {"t": "wall", "a": Vector2(390, -440), "b": Vector2(620, -390)}]},
	"well": {"name": "Nectar Well", "theme": "meadow", "spot": "well", "camps": [], "f": [
		{"t": "leaves", "p": Vector2(-190, -120), "r": 95.0}, {"t": "rock", "p": Vector2(180, -110), "r": 44.0}, {"t": "rock", "p": Vector2(130, 180), "r": 36.0}]},
	"husk": {"name": "Old Husk", "theme": "grove", "spot": "husk", "camps": [], "f": [
		{"t": "leaves", "p": Vector2(210, -150), "r": 100.0}, {"t": "leaves", "p": Vector2(-200, 180), "r": 90.0}, {"t": "rock", "p": Vector2(-210, -160), "r": 46.0}]},
	"snail": {"name": "Trader Snail", "theme": "meadow", "spot": "snail", "camps": [], "f": [
		{"t": "wall", "a": Vector2(-190, -170), "b": Vector2(150, -190)}, {"t": "leaves", "p": Vector2(230, -60), "r": 90.0}, {"t": "bloom", "p": Vector2(-190, 60)}]},
	"stone": {"name": "Molting Stone", "theme": "earth", "spot": "stone", "camps": [], "f": [
		{"t": "rock", "p": Vector2(-170, -110), "r": 40.0}, {"t": "rock", "p": Vector2(170, -110), "r": 40.0},
		{"t": "rock", "p": Vector2(-190, 110), "r": 34.0}, {"t": "rock", "p": Vector2(190, 110), "r": 34.0}]},
	"egg": {"name": "Sealed Egg", "theme": "grove", "spot": "egg", "major": true, "camps": [], "f": [
		{"t": "rock", "p": Vector2(-330, -210), "r": 58.0}, {"t": "rock", "p": Vector2(340, 190), "r": 52.0},
		{"t": "leaves", "p": Vector2(350, -220), "r": 100.0}, {"t": "leaves", "p": Vector2(-340, 220), "r": 100.0},
		{"t": "bloom", "p": Vector2(0, -290)}, {"t": "bloom", "p": Vector2(0, 290)}]},
	"mound": {"name": "Swarm Mound", "theme": "earth", "chest": [0, -190, "xp"], "major": true, "guarded": true,
		"camps": [[0, 0, {"mound": 1}], [0, 150, {"imp": 2}]], "f": [
		{"t": "rock", "p": Vector2(-280, -160), "r": 55.0}, {"t": "rock", "p": Vector2(290, -120), "r": 48.0}, {"t": "rock", "p": Vector2(-250, 230), "r": 42.0},
		{"t": "leaves", "p": Vector2(320, 230), "r": 95.0}]},
	"burrow": {"name": "The Burrow Warren", "theme": "earth", "camps": [], "f": [
		{"t": "rock", "p": Vector2(-190, -60), "r": 50.0}, {"t": "rock", "p": Vector2(180, -90), "r": 58.0}],
		"links": [{"kind": "burrow", "box": Rect2(-60, -60, 120, 100), "to": "warren", "at": Vector2(0, -480), "msg": "The Burrow Warren"}]},
	"lair": {"name": "The Orchid Bower", "theme": "garden", "camps": [], "f": [
		{"t": "rock", "p": Vector2(-200, -40), "r": 62.0}, {"t": "rock", "p": Vector2(200, -60), "r": 58.0},
		{"t": "rock", "p": Vector2(-110, -190), "r": 55.0}, {"t": "rock", "p": Vector2(110, -200), "r": 60.0}],
		"links": [{"kind": "burrow", "box": Rect2(-65, -70, 130, 110), "to": "den", "at": Vector2(0, 480), "petals": PETALS_NEEDED, "msg": "One of these flowers is not a flower."}]},
	# Not in any world yet: kept for the Static world. Their camps are still sized for three bugs.
	"flats": {"name": "Static Flats", "theme": "trap", "chest": [720, 420, "part"],
		"camps": [[-200, 280, {"imp": 5}], [380, -220, {"spitter": 3}], [520, 280, {"rival": 1, "imp": 2}]], "f": [
		{"t": "pit", "box": Rect2(-430, -450, 230, 160)},
		{"t": "pit", "box": Rect2(280, 340, 200, 140)},
		{"t": "stun", "p": Vector2(-420, 0)}, {"t": "stun", "p": Vector2(-330, -90)}, {"t": "stun", "p": Vector2(-330, 90)},
		{"t": "stun", "p": Vector2(120, -60)}, {"t": "stun", "p": Vector2(220, 60)}, {"t": "stun", "p": Vector2(120, 180)},
		{"t": "node", "p": Vector2(-60, -260)}, {"t": "node", "p": Vector2(600, 0)}, {"t": "node", "p": Vector2(-560, 320)},
		{"t": "bumper", "p": Vector2(-120, 30), "r": 50.0}, {"t": "bumper", "p": Vector2(420, 120), "r": 40.0},
		{"t": "bumper", "p": Vector2(-500, -300), "r": 45.0}, {"t": "wall", "a": Vector2(600, 180), "b": Vector2(600, 500)},
		{"t": "wall", "a": Vector2(180, -430), "b": Vector2(180, -200)}]},
	"circuit": {"name": "Broken Circuit", "theme": "trap", "chest": [0, -460, "key"],
		"camps": [[-480, -100, {"rival": 1}], [480, -120, {"rival": 1}], [0, -250, {"brute": 1, "spitter": 2}]], "f": [
		{"t": "high", "box": Rect2(-140, -580, 280, 200), "h": 1},
		{"t": "ramp", "box": Rect2(-70, -380, 140, 120), "up": Vector2(0, -1), "h": 1},
		{"t": "pit", "box": Rect2(-820, -90, 180, 220)}, {"t": "pit", "box": Rect2(640, -90, 180, 220)},
		{"t": "gate", "p": Vector2(-700, 400), "q": Vector2(700, -400)}, {"t": "gate", "p": Vector2(700, 400), "q": Vector2(-700, -400)},
		{"t": "wall", "a": Vector2(-700, 160), "b": Vector2(-220, 160)}, {"t": "wall", "a": Vector2(220, 160), "b": Vector2(700, 160)},
		{"t": "wall", "a": Vector2(-200, 160), "b": Vector2(200, 160), "period": 5.0, "phase": 0.0, "up": 2.2},
		{"t": "wall", "a": Vector2(-240, -340), "b": Vector2(-240, -120), "period": 6.0, "phase": 1.5, "up": 3.0},
		{"t": "wall", "a": Vector2(240, -340), "b": Vector2(240, -120), "period": 6.0, "phase": 4.5, "up": 3.0},
		{"t": "stun", "p": Vector2(-190, -300)}, {"t": "stun", "p": Vector2(190, -300)}, {"t": "node", "p": Vector2(0, -60)},
		{"t": "arc", "a": Vector2(-640, -200), "b": Vector2(-360, -360), "period": 4.5, "phase": 0.0},
		{"t": "arc", "a": Vector2(640, -200), "b": Vector2(360, -360), "period": 4.5, "phase": 2.0}]},
	"gate": {"name": "The Ashen Gate", "theme": "lava", "camps": [], "f": [
		{"t": "spring", "p": Vector2(0, -40), "r": 80.0}, {"t": "rock", "p": Vector2(-230, -170), "r": 58.0}, {"t": "rock", "p": Vector2(240, -150), "r": 50.0},
		{"t": "rock", "p": Vector2(270, 180), "r": 62.0}, {"t": "pool", "p": Vector2(60, -330), "r": 90.0}]},
	"caldera": {"name": "The Scorpion's Den", "theme": "lava", "camps": [], "f": [
		{"t": "rock", "p": Vector2(-200, -40), "r": 62.0}, {"t": "rock", "p": Vector2(200, -60), "r": 58.0},
		{"t": "rock", "p": Vector2(-110, -190), "r": 55.0}, {"t": "rock", "p": Vector2(110, -200), "r": 60.0}],
		"links": [{"kind": "burrow", "box": Rect2(-65, -70, 130, 110), "to": "scorpion", "at": Vector2(0, 480), "petals": PETALS_NEEDED, "msg": "The Scorpion's Den"}]},
	"tide": {"name": "The Lava Tide", "theme": "lava", "chest": [0, 30, "shell"], "major": true, "guarded": true, "hedged": true,
		# The Cinderlands' landmark (tide.gd). Three islands stand out of the basin; the chest is at its lowest point.
		# Its camps sleep where the lava never comes, or the tide would do your fighting for you.
		"camps": [[-295, 5, {"spitter": 2}], [295, -15, {"emoth": 2}], [0, 560, {"brute": 1, "imp": 2}]], "f": [
		{"t": "tide", "p": Vector2(0, 0), "r": 450.0, "period": 40.0, "phase": 24.0},
		{"t": "high", "box": Rect2(-390, -80, 180, 170), "h": 1}, {"t": "ramp", "box": Rect2(-210, -45, 110, 100), "up": Vector2(-1, 0), "h": 1},
		{"t": "high", "box": Rect2(210, -100, 180, 170), "h": 1}, {"t": "ramp", "box": Rect2(100, -65, 110, 100), "up": Vector2(1, 0), "h": 1},
		{"t": "high", "box": Rect2(-95, -370, 190, 150), "h": 1}, {"t": "ramp", "box": Rect2(-50, -220, 100, 110), "up": Vector2(0, -1), "h": 1},
		{"t": "rock", "p": Vector2(-560, -330), "r": 56.0}, {"t": "rock", "p": Vector2(570, 330), "r": 50.0}]},
	"vents": {"name": "The Vent Field", "theme": "lava", "chest": [0, 0, "xp"], "major": true, "guarded": true,
		# Moths do not mind the fire below them, so you have to go in after them.
		"camps": [[0, 0, {"emoth": 2}], [-250, 430, {"spitter": 2}], [270, -430, {"brute": 1, "imp": 1}]], "f": _vent_field()},
	"bridge": {"name": "The Broken Bridge", "theme": "lava", "chest": [0, 20, "part"], "major": true, "guarded": true,
		# The south bridge sinks slab by slab behind you; the north one has lost its middle.
		"camps": [[0, -15, {"spitter": 2}], [0, 440, {"imp": 3}], [0, -450, {"emoth": 1, "brute": 1}]], "f": [
		{"t": "lake", "box": Rect2(-700, -300, 1400, 600)}, {"t": "isle", "p": Vector2(0, 0), "r": 130.0},
		{"t": "slab", "box": Rect2(-45, 112, 90, 64)}, {"t": "slab", "box": Rect2(-45, 176, 90, 64)}, {"t": "slab", "box": Rect2(-45, 240, 90, 64)},
		{"t": "slab", "box": Rect2(-45, -176, 90, 64)}, {"t": "slab", "box": Rect2(-45, -304, 90, 64)},
		{"t": "rock", "p": Vector2(-90, 345), "r": 26.0}, {"t": "rock", "p": Vector2(90, 345), "r": 26.0},
		{"t": "rock", "p": Vector2(-90, -345), "r": 26.0}, {"t": "rock", "p": Vector2(90, -345), "r": 26.0},
		{"t": "rock", "p": Vector2(-520, 430), "r": 56.0}, {"t": "rock", "p": Vector2(540, -440), "r": 60.0}]},
	"ash": {"name": "The Ash Drift", "theme": "lava", "chest": [0, 0, "xp"], "major": true, "guarded": true,
		# It looks deserted. Ticks lie buried in the middle and in three of the other drifts.
		"camps": [[0, 0, {"imp": 4}], [0, 0, {"imp": 3}], [0, 0, {"imp": 3}], [0, 0, {"imp": 2}]],
		"hides": [Vector2(-400, -230), Vector2(10, -390), Vector2(400, -200), Vector2(380, 270), Vector2(-20, 400), Vector2(-390, 250)], "f": [
		{"t": "drift", "p": Vector2(0, 0), "r": 145.0}, {"t": "drift", "p": Vector2(-400, -230), "r": 120.0}, {"t": "drift", "p": Vector2(10, -390), "r": 112.0},
		{"t": "drift", "p": Vector2(400, -200), "r": 125.0}, {"t": "drift", "p": Vector2(380, 270), "r": 115.0}, {"t": "drift", "p": Vector2(-20, 400), "r": 120.0},
		{"t": "drift", "p": Vector2(-390, 250), "r": 110.0}, {"t": "rock", "p": Vector2(-600, 20), "r": 50.0}, {"t": "rock", "p": Vector2(190, -200), "r": 34.0},
		{"t": "rock", "p": Vector2(-190, 190), "r": 38.0}, {"t": "rock", "p": Vector2(600, 40), "r": 44.0}]},
	"cinder": {"name": "Cinder Pass", "theme": "lava", "chest": [-690, -400, "part"], "major": true, "guarded": true,
		"camps": [[-430, 100, {"imp": 3}], [430, -120, {"brute": 1}], [-350, -350, {"emoth": 2}], [400, 320, {"spitter": 1, "imp": 2}]], "f": [
		{"t": "high", "box": Rect2(-520, -500, 260, 240), "h": 1},
		{"t": "ramp", "box": Rect2(-440, -260, 140, 110), "up": Vector2(0, -1), "h": 1},
		{"t": "pit", "box": Rect2(560, 130, 220, 130)},
		{"t": "river", "a": Vector2(-740, 250), "b": Vector2(-240, 200), "w": 42.0},
		{"t": "river", "a": Vector2(240, 80), "b": Vector2(740, 50), "w": 42.0},
		{"t": "river", "a": Vector2(-200, -180), "b": Vector2(200, -230), "w": 36.0},
		{"t": "pool", "p": Vector2(0, 40), "r": 110.0}, {"t": "pool", "p": Vector2(-640, -120), "r": 90.0},
		{"t": "pool", "p": Vector2(620, -360), "r": 100.0}, {"t": "pool", "p": Vector2(-250, 420), "r": 70.0},
		{"t": "vent", "p": Vector2(230, 260), "r": 75.0, "period": 4.5, "phase": 0.0},
		{"t": "vent", "p": Vector2(-260, -40), "r": 75.0, "period": 4.5, "phase": 2.0},
		{"t": "rock", "p": Vector2(-200, -470), "r": 55.0}, {"t": "rock", "p": Vector2(200, -470), "r": 55.0}]},
}

## Where the sites of the Bloom world lie: [site, middle]. The first is where a run starts.
## "+" is a place for one of BLOOM_BIG and "-" for one of BLOOM_SMALL, drawn afresh each run.
const BLOOM := [
	["crossroads", Vector2(-2600, 1650)], ["meadow", Vector2(-700, 1780)], ["burrow", Vector2(950, 1800)],
	["+", Vector2(-2700, 150)], ["-", Vector2(-950, 420)], ["garden", Vector2(850, 350)], ["+", Vector2(2550, 1350)],
	["+", Vector2(-2600, -1500)], ["-", Vector2(-950, -750)], ["-", Vector2(-700, -1900)], ["+", Vector2(900, -1500)],
	["-", Vector2(2550, -50)], ["+", Vector2(2450, -1050)], ["lair", Vector2(2950, -1950)],
	["-", Vector2(-1700, 900)], ["-", Vector2(1350, -600)], ["-", Vector2(-1700, -650)],
]
## Worn paths between them, by place in the list above.
const BLOOM_PATHS := [[0, 1], [1, 2], [0, 3], [1, 4], [0, 14], [14, 4], [4, 5], [2, 5], [2, 6], [5, 6], [3, 7], [4, 8], [8, 9], [7, 9], [3, 16], [16, 8], [9, 10], [5, 15], [15, 10], [5, 11], [6, 11], [11, 12], [12, 13]]
## Five of these eight, and seven of the small ones: the first four of those are in every run,
## because you need the rivals' parts and somewhere to heal.
const BLOOM_BIG := ["woods", "glade", "ledge", "ring", "downs", "brambles", "egg", "mound"]
const BLOOM_ALWAYS := ["nest", "nest", "nest", "pond"]
const BLOOM_SMALL := ["well", "husk", "snail", "stone"]

## What a world's major sites give, and what that opens.
const First = preload("res://firstmeadow.gd")
const GOAL := {"first_meadow":["petal","The Orchid Bower in the north-east"], "woodland":["heartwood","The Rotting Stair in the north-east"], "marsh":["moon drop","The Sunken Stair in the north-east"], "thorn":["sting barb","The Hanging Hive in the north-east"], "colony":["amber bead","The Royal Vault in the south-east"], "stampede":["horn shard","The Thunder Bowl in the north-west"], "fen":["moon drop","Moonfall Lake in the north-east"], "reach":["sea pearl","The Sleeping Cay in the south-east"], "bloom": ["petal", "The Orchid Bower in the north-east"], "ember": ["ember", "The Scorpion's Den in the north-west"],
	"hollows": ["geode", "The Antlion's Pit in the south-east"], "windshelf": ["feather", "The Emperor's Eyrie in the south-west"],
	"depths": ["silk spool", "The Hanging Court in the north-west"],
	"yard": ["spark", "The Resonance Chamber in the north-east"]}

## The Cinderlands: the same shape of world the other way round. BLOOM_PATHS fits both.
const EMBER := [
	["gate", Vector2(2600, 1650)], ["-", Vector2(700, 1780)], ["+", Vector2(-950, 1800)],
	["+", Vector2(2700, 150)], ["-", Vector2(950, 420)], ["tide", Vector2(-850, 350)], ["+", Vector2(-2550, 1350)],
	["+", Vector2(2600, -1500)], ["-", Vector2(950, -750)], ["-", Vector2(700, -1900)], ["+", Vector2(-900, -1500)],
	["-", Vector2(-2550, -50)], ["+", Vector2(-2450, -1050)], ["caldera", Vector2(-2950, -1950)],
	["-", Vector2(1700, 900)], ["-", Vector2(-1350, -600)], ["-", Vector2(1700, -650)],
]
const EMBER_OWN := ["cinder", "vents", "bridge", "ash"]  # in every run, with two of the others
const EMBER_BIG := ["ring", "mound", "egg", "ledge", "downs", "brambles"]

## Every area you can be in. The large ones also have: half (their size), sites, paths.
## out: where walking out of an exit of a small area leads.
## aggro: how near you come before its camps wake, if not the usual.
static var AREAS := {
	"bloom": _bloom(1),
	"ember": _ember(1),
	"hollows": _later("hollows", 1),
	"windshelf": _later("windshelf", 1),
	"stampede": _later("stampede",1),
	"rotheart": {"name":"The Rotting Heart","theme":"woodland","exits":"s","out":["woodland",Vector2.ZERO],"boss":[0,-160],"boss_kind":"thousandfoot","flag":"wood_boss","camps":[],"f":[
		{"t":"rock","p":Vector2(-520,-260),"r":70.0},{"t":"rock","p":Vector2(520,-260),"r":70.0},{"t":"rock","p":Vector2(-520,280),"r":70.0},{"t":"rock","p":Vector2(520,280),"r":70.0}]},
	"drownedmoon": {"name":"The Drowned Moon","theme":"fen","exits":"s","out":["marsh",Vector2.ZERO],"boss":[0,-118],"boss_kind":"falsemoon","flag":"fen_boss","camps":[],"f":Sites.shelters()},
	"stampededen": {"name":"The Thunder Bowl","theme":"stampede","exits":"s","out":["stampede",Vector2(-2950,-1750)],"boss":[0,-118],"boss_kind":"ironhorn","cocoon":Vector2(0,-110),"camps":[],"f":[]},
	"colony": _later("colony",1),
	"colonyden": {"name":"The Royal Vault","theme":"colony","exits":"s","out":["colony",Vector2(2950,1750)],"boss":[0,-118],"boss_kind":"regent","cocoon":Vector2(0,-110),"camps":[],"f":[]},
	"thorn": _later("thorn",1),
	"thornden": {"name":"The Hanging Hive","theme":"thorn","exits":"s","out":["thorn",Vector2(2950,-1750)],"boss":[0,-118],"boss_kind":"widowqueen","cocoon":Vector2(0,-110),"camps":[],"f":[]},
	"fen": _later("fen",1),
	"moonlake": {"name":"Moonfall Lake","theme":"fen","exits":"s","out":["fen",Vector2(2950,-1750)],"boss":[0,-118],"boss_kind":"falsemoon","cocoon":Vector2(0,-110),"camps":[],"f":Sites.shelters()},
	"reach": _later("reach",1),
	"cay": {"name":"The Sleeping Cay","theme":"reach","exits":"s","out":["reach",Vector2(2950,2150)],"boss":[0,-85],"boss_kind":"islander","cocoon":Vector2(0,-110),"camps":[],"f":[]},
	"depths": _later("depths", 1),
	"court_den": {"name":"The Hanging Court", "theme":"depths", "exits":"s", "out":["depths",Vector2(-2950,-1750)], "boss":[0,-160], "boss_kind":"seamstress", "cocoon":Vector2(0,-110), "camps":[], "f":[]},
	"yard": _later("yard", 1),
	"pit": Sites.dens().pit,
	"eyrie": Sites.dens().eyrie,
	"chamber": Sites.dens().chamber,
	"scorpion": {"name": "The Scorpion's Den", "theme": "lava", "exits": "s", "out": ["ember", Vector2(-2950, -1750)], "boss": [0, -220], "boss_kind": "warden", "cocoon": Vector2(0, -110),
		"camps": [], "f": [
		{"t": "flood", "box": Rect2(-900, -600, 1800, 1200)},
		{"t": "pit", "box": Rect2(-780, -90, 160, 240)}, {"t": "pit", "box": Rect2(620, -90, 160, 240)},
		{"t": "pool", "p": Vector2(-520, -260), "r": 140.0}, {"t": "pool", "p": Vector2(520, -260), "r": 140.0},
		{"t": "pool", "p": Vector2(-560, 260), "r": 100.0}, {"t": "pool", "p": Vector2(560, 260), "r": 100.0},
		{"t": "rock", "p": Vector2(-240, 80), "r": 55.0}, {"t": "rock", "p": Vector2(240, 80), "r": 55.0},
		{"t": "vent", "p": Vector2(-300, -250), "r": 80.0, "period": 5.0, "phase": 0.0},
		{"t": "vent", "p": Vector2(300, -250), "r": 80.0, "period": 5.0, "phase": 2.5}]},
	"den": {"name": "The Orchid Bower", "theme": "garden", "exits": "s", "out": ["bloom", Vector2(2950, -1750)], "boss": [0, -180], "boss_kind": "orchid", "cocoon": Vector2(0, -110),
		"camps": [], "f": [
		{"t": "flytrap", "p": Vector2(-410, -150), "r": 52.0}, {"t": "flytrap", "p": Vector2(410, -150), "r": 52.0},
		{"t": "flytrap", "p": Vector2(0, 40), "r": 52.0}, {"t": "flytrap", "p": Vector2(0, -270), "r": 52.0},
		{"t": "flytrap", "p": Vector2(-370, 250), "r": 52.0}, {"t": "flytrap", "p": Vector2(370, 250), "r": 52.0},
		# Sundews catch her petals, so they are somewhere to shelter behind.
		{"t": "sundew", "p": Vector2(-700, 320), "r": 80.0}, {"t": "sundew", "p": Vector2(700, 320), "r": 80.0}]},
	"warren": {"name": "The Burrow Warren", "theme": "earth", "exits": "n", "out": ["bloom", Vector2(950, 1930)], "chest": [0, 0, "part"], "major": true, "aggro": 170.0,
		"start": Vector2(0, -480), "guarded": true, "camps": [[0, 0, {"brute": 1, "spitter": 2}]], "f": _maze(),
		"links": [
			{"kind": "hole", "box": Rect2(-340, -545, 110, 110), "to": "under", "at": Vector2(-700, -300), "hurt": 0.18, "msg": "You fell! Find the stairs back up."},
			{"kind": "hole", "box": Rect2(-650, 210, 120, 120), "to": "under", "at": Vector2(-700, 300), "hurt": 0.18, "msg": "You fell! Find the stairs back up."},
			# Past the chest, not by the doorway: you must not walk onto them on your way in.
			{"kind": "stairs", "box": Rect2(-410, -50, 100, 100), "to": "warren", "at": Vector2(0, -480), "msg": "A short way back to the start."},
		] + _holes()},
	"under": {"name": "Under the Warren", "theme": "earth", "exits": "", "start": Vector2(600, -330),
		"camps": [[0, 0, {"imp": 3}], [250, -230, {"spitter": 2}], [-200, 250, {"imp": 2}]], "f": [
		{"t": "rock", "p": Vector2(-300, -100), "r": 55.0}, {"t": "rock", "p": Vector2(350, 150), "r": 60.0},
		{"t": "rock", "p": Vector2(100, 350), "r": 50.0}, {"t": "rock", "p": Vector2(-450, 150), "r": 45.0},
		{"t": "rock", "p": Vector2(450, -350), "r": 50.0}],
		"links": [
			{"kind": "stairs", "box": Rect2(690, -520, 120, 110), "to": "warren", "at": Vector2(0, -480), "msg": "Back up to the start of the warren."},
		]},
}


## Lays a world out afresh for this run: which site is where, the scenery and the small camps.
static func prepare(run_seed: int, wilds := false) -> void:
	if wilds:
		if not SITES.has("haven"):
			SITES.merge(First.sites())
		var plan := First.layout()
		AREAS.first_meadow = _large("The First Meadow", "meadow", plan.places, plan.paths, First.HALF, run_seed, plan.logs)
		load("res://discovery.gd").place(AREAS.first_meadow, run_seed)
		load("res://town.gd").place(AREAS.first_meadow, run_seed)
		load("res://quests.gd").place(AREAS.first_meadow, run_seed)
		var Under = load("res://underground.gd")
		AREAS.underroot = Under.build(run_seed)
		Under.entrances(AREAS.first_meadow, AREAS.underroot, run_seed)
		var Wood = load("res://woodland.gd")
		if not SITES.has("w_grove"):
			SITES.merge(Wood.sites(SITES))
		var trees: Dictionary = Wood.layout()
		AREAS.woodland = _large("The Ancient Woodland", "woodland", trees.places, trees.paths, First.HALF, run_seed + 1, trees.logs)
		AREAS.woodland.base = 4  # its districts, villages and discoveries are numbered on from the meadow's
		load("res://discovery.gd").place(AREAS.woodland, run_seed + 1)
		load("res://town.gd").place(AREAS.woodland, run_seed + 1)
		load("res://quests.gd").place(AREAS.woodland, run_seed + 1)
		Wood.connect_lands(AREAS.first_meadow, AREAS.woodland, AREAS.underroot, run_seed)
		var Marsh = load("res://fenland.gd")
		if not SITES.has("rootdoor"):
			SITES.merge(Sites.all())
		if not SITES.has("m_landing"):
			SITES.merge(Marsh.sites(SITES))
		var reeds: Dictionary = Marsh.layout()
		AREAS.marsh = _large("The Midnight Fen", "fen", reeds.places, reeds.paths, First.HALF, run_seed + 2, reeds.logs)
		AREAS.marsh.base = 8
		load("res://discovery.gd").place(AREAS.marsh, run_seed + 2)
		load("res://town.gd").place(AREAS.marsh, run_seed + 2)
		load("res://quests.gd").place(AREAS.marsh, run_seed + 2)
		Marsh.connect_lands(AREAS.woodland, AREAS.marsh, AREAS.underroot, run_seed)
		for pair in [[AREAS.woodland, "rotheart"], [AREAS.marsh, "drownedmoon"]]:
			for site in pair[0].sites:
				if site.get("to", "") == pair[1]:
					AREAS[pair[1]].out = ["woodland" if pair[1] == "rotheart" else "marsh", site.at + Vector2(0, 190)]
		load("res://endgame.gd").prepare(load("res://world.gd"), run_seed)
		return
	AREAS.bloom = _bloom(run_seed)
	AREAS.ember = _ember(run_seed)
	for key in LATER:
		AREAS[key] = _later(key, run_seed)


# Two hollow logs on the east trail. Walls use the same collision, pathfinding
# and projectile tests as other logs. The canopy is cut away in overhead view.
const LOGS := [Vector2(-1740, 1710), Vector2(285, 1790)]
const LOG_LENGTH := 320.0
const LOG_RADIUS := 105.0

static func _bloom(run_seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("sites %d" % run_seed)
	return _large("The Bloom", "meadow", _fill(BLOOM, BLOOM_BIG, 3, rng), BLOOM_PATHS, Vector2(3600, 2400), run_seed, LOGS)


static func _tunnels(land: Dictionary) -> void:
	for mid in land.logs:
		for side in [-1, 1]:
			var p: Vector2 = mid + Vector2(0, side * LOG_RADIUS)
			var span := Vector2(LOG_LENGTH / 2, 0)
			land.f.append({"t":"wall", "a":p-span, "b":p+span, "look":"grove", "hollow":true})


static func _ember(run_seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("ember %d" % run_seed)
	return _large("The Cinderlands", "lava", _fill(EMBER, EMBER_OWN + _shuffled(EMBER_BIG, rng).slice(0, 2), 4, rng), BLOOM_PATHS, Vector2(3600, 2400), run_seed)


## The Hollows, the Windshelf and the Humming Yard: the Cinderlands' places turned another way round,
## with sites of their own (worldsites.gd) and a foe found nowhere else.
const LATER := {
	"thorn":{"name":"The Thorn Canopy","theme":"thorn","flip":Vector2(-1,1),"gate":"thornstart","tide":"thorn0","caldera":"thorndoor","own":["thorn1", "thorn2", "thorn3"]},
	"colony":{"name":"The Amber Colony","theme":"colony","flip":Vector2(-1,-1),"gate":"colonystart","tide":"colony0","caldera":"colonydoor","own":["colony1", "colony2", "colony3"]},
	"stampede":{"name":"The Thunder Plains","theme":"stampede","flip":Vector2(1,1),"gate":"stampedestart","tide":"stampede0","caldera":"stampededoor","own":["stampede1", "stampede2", "stampede3"]},
	"fen":{"name":"The Midnight Fen","theme":"fen","flip":Vector2(-1,1),"gate":"reedgate","tide":"lanterns","caldera":"moongate","own":["cathedral","mirrorpool","festival"]},
	"reach":{"name":"The Saltwater Reach","theme":"reach","flip":Vector2(-1,-1),"gate":"jetty","tide":"vanishing","caldera":"caygate","own":["mangrove","shellbed","pearlbeds"]},
	"depths": {"name":"The Silken Depths", "theme":"depths", "flip":Vector2.ONE, "gate":"veil", "tide":"whisper", "caldera":"courtgate", "own":["bundles","crossing","brood"]},
	"hollows": {"name": "The Hollows", "theme": "earth", "flip": Vector2(-1, -1), "gate": "rootdoor", "tide": "heave", "caldera": "sandpit", "own": ["cavein", "quake", "boulders"]},
	"windshelf": {"name": "The Windshelf", "theme": "sky", "flip": Vector2(1, -1), "gate": "landing", "tide": "spans", "caldera": "aerie", "own": ["stones", "ledges", "court"]},
	"yard": {"name": "The Humming Yard", "theme": "trap", "flip": Vector2(-1, 1), "gate": "switch", "tide": "pylons", "caldera": "chamber_door", "own": ["yardflats", "yardcircuit", "coils"]},
}
const NATIVE := {"thorn":"needlewing", "colony":"marshal", "stampede":"tumbler", "fen":"lure", "reach":"fiddler", "depths":"trapdoor", "lava": "emoth", "earth": "cricket", "sky": "lacewing", "trap": "clicker"}


static func _later(key: String, run_seed: int) -> Dictionary:
	if not SITES.has("rootdoor"):
		SITES.merge(Sites.all())
	var def: Dictionary = LATER[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s %d" % [key, run_seed])
	var layout: Array = []
	for place in EMBER:
		layout.append([def.get(place[0], place[0]), place[1] * def.flip])
	return _large(def.name, def.theme, _fill(layout, def.own + _shuffled(EMBER_BIG, rng).slice(0, 3), 4, rng), BLOOM_PATHS, Vector2(3600, 2400), run_seed)


## Draws what stands at a world's "+" and "-" places.
static func _fill(layout: Array, large_ones: Array, spare: int, rng: RandomNumberGenerator) -> Array:
	var big := _shuffled(large_ones, rng)
	var small := _shuffled(BLOOM_SMALL, rng).slice(0, spare)
	small = _shuffled(small + BLOOM_ALWAYS, rng)
	var places: Array = []
	for place in layout:
		var what: String = place[0]
		if what == "+":
			what = big.pop_back()
		elif what == "-":
			what = small.pop_back()
		places.append([what, place[1], what == place[0]])
	return places


## Array.shuffle cannot be told a seed, and a run must come out the same each time it is loaded.
static func _shuffled(list: Array, rng: RandomNumberGenerator) -> Array:
	var out := list.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var k := rng.randi() % (i + 1)
		var keep = out[i]
		out[i] = out[k]
		out[k] = keep
	return out


static func _moved(d: Dictionary, by: Vector2) -> Dictionary:
	var copy := d.duplicate()
	for key in ["p", "q", "a", "b", "to"]:
		if copy.has(key) and copy[key] is Vector2:
			copy[key] += by
	if copy.has("box"):
		copy.box = Rect2(copy.box.position + by, copy.box.size)
	return copy


## How far a site reaches from its middle.
static func _reach(site: Dictionary) -> Vector2:
	var out := Vector2(220, 220)
	for f in site.f:
		if f.has("box"):
			out = out.max(f.box.position.abs()).max(f.box.end.abs())
		elif f.has("a"):
			out = out.max(f.a.abs()).max(f.b.abs())
		else:
			out = out.max(f.p.abs() + Vector2(f.get("r", 20.0), f.get("r", 20.0)))
	return out


static func _large(title: String, theme: String, places: Array, paths: Array, half_size: Vector2, run_seed: int, logs: Array = []) -> Dictionary:
	var world := {"name": title, "theme": theme, "half": half_size, "start": places[0][1] + Vector2(0, 110), "exits": "",
		"sites": [], "paths": [], "camps": [], "chests": [], "links": [], "spots": [], "f": []}
	for i in places.size():
		var def: Dictionary = SITES[places[i][0]]
		var mid: Vector2 = places[i][1]
		var id := "%s %d" % [places[i][0], i]
		# Nothing is green in the Cinderlands.
		var soil: String = theme if theme != "meadow" and def.theme in ["meadow", "grove", "earth"] else def.theme
		world.sites.append({"id": id, "name": def.name, "at": mid, "reach": _reach(def), "theme": soil, "major": def.has("major"), "lair": false, "fixed": places[i][2]})
		for f in def.f:
			var piece := _moved(f, mid)
			piece.look = soil
			world.f.append(piece)
		var hides: Array = []
		if def.has("hides"):
			var rng := RandomNumberGenerator.new()
			rng.seed = hash("hides %d" % run_seed)
			hides = [Vector2.ZERO] + _shuffled(def.hides, rng)  # the first camp is always in the middle
		for k in def.camps.size():
			var camp: Array = def.camps[k]
			var lies: Vector2 = mid + Vector2(camp[0], camp[1]) + (hides[k] if not hides.is_empty() else Vector2.ZERO)
			world.camps.append([lies.x, lies.y, camp[2], id])
		if def.has("chest"):
			world.chests.append({"id": id, "at": mid + Vector2(def.chest[0], def.chest[1]), "gives": def.chest[2], "major": def.has("major"), "guarded": def.has("guarded")})
		if def.has("spot"):
			world.spots.append({"id": id, "kind": def.spot, "at": mid})
		for link in def.get("links", []):
			world.links.append(_moved(link, mid))
			world.sites[i].to = link.to
			world.sites[i].major = AREAS_MAJOR.has(link.to)
			world.sites[i].lair = link.has("petals")
	for pair in paths:
		# Paths stop at the edge of a site that changes from run to run, or they would run into its cliffs.
		var ends: Array = []
		for k in 2:
			var from: Vector2 = places[pair[k]][1]
			var way: Vector2 = places[pair[1 - k]][1] - from
			var reach: Vector2 = world.sites[pair[k]].reach
			var share: float = minf(reach.x / maxf(absf(way.x), 1.0), reach.y / maxf(absf(way.y), 1.0))
			ends.append(from if places[pair[k]][2] and not SITES[places[pair[k]][0]].has("hedged") else from + way * minf(share, 0.45))
		if ends[0].distance_to(ends[1]) > 260.0:
			world.paths.append(ends)
	var fixed_count: int = world.f.size()
	_scatter(world, run_seed)
	# Leave the seeded camp order (including existing saves) undisturbed.
	if theme in ["meadow", "woodland"] or not logs.is_empty() and half_size == First.HALF:
		for i in range(world.f.size() - 1, fixed_count - 1, -1):
			var f: Dictionary = world.f[i]
			for mid in logs:
				var clear := Rect2(mid - Vector2(205, 138), Vector2(410, 276))
				if (f.has("p") and clear.grow(f.get("r", 20)).has_point(f.p)) or (f.has("a") and clear.intersects(Rect2(f.a, Vector2.ZERO).expand(f.b).grow(16))):
					world.f.remove_at(i)
					break
		world.logs = logs
		_tunnels(world)
	Wildlife.populate(world)
	# Dew Pond is present in every layout and has clear ground to its north.
	for site in world.sites:
		if site.id.begins_with("pond "):
			world.spots.append({"kind":"shrine","id":"twist_shrine","at":site.at+Vector2(0,-168)})
			site.name = "Shrine of Metamorphosis"
	var leaders := []
	for i in world.camps.size():
		var camp: Array = world.camps[i]
		if camp[3]=="" and camp[2].keys().any(func(k): return Wildlife.species.has(k)):
			leaders.append(i)
	if leaders.size()<3:
		for i in world.camps.size():
			if not i in leaders and world.camps[i][2].keys().any(func(k): return Wildlife.species.has(k)):
				leaders.append(i)
				if leaders.size()==3:
					break
	var roll := RandomNumberGenerator.new()
	roll.seed = hash("elites %d %s" % [run_seed,theme])
	world["elites"] = _shuffled(leaders,roll).slice(0,3)
	return world


const AREAS_MAJOR := ["warren"]  # areas below a site whose chest holds a petal


## Scenery and small camps between the sites.
static func _scatter(world: Dictionary, run_seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("scatter %d" % run_seed)
	var wide: bool = world.half == First.HALF
	var burnt: bool = world.theme == "lava"
	var wild: bool = NATIVE.has(world.theme)
	var taken: Array = []  # [middle, room it needs]
	var free := func(p: Vector2, room: float, from_path: float) -> bool:
		if absf(p.x) > world.half.x - room - 60.0 or absf(p.y) > world.half.y - room - 60.0:
			return false
		for site in world.sites:
			if Rect2(site.at - site.reach, site.reach * 2.0).grow(room + 70.0).has_point(p):
				return false
		for path in world.paths:
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, path[0], path[1])) < from_path + room:
				return false
		for other in taken:
			if p.distance_to(other[0]) < room + other[1] + 80.0:
				return false
		return true
	var spot := func(room: float, from_path: float) -> Vector2:
		for attempt in (14 if wide else 60):
			var p := Vector2(rng.randf_range(-world.half.x, world.half.x), rng.randf_range(-world.half.y, world.half.y))
			if free.call(p, room, from_path):
				taken.append([p, room])
				return p
		return Vector2.INF
	# Small camps first, stronger the further you are from where you start.
	for i in (84 if wide else 16):
		var p: Vector2 = spot.call(230.0, 60.0)
		if p == Vector2.INF:
			continue
		var far: float = p.distance_to(world.start) / (4000.0 if wide else 2000.0) + (0.6 if wild else 0.0)
		var kinds: Array = [{"imp": 1}, {"imp": 2}, {"spitter": 1}] if far < 1.0 else ([{"imp": 3}, {"spitter": 1, "imp": 1}, {"brute": 1}] if far < 2.0 else [{"brute": 1, "imp": 1}, {"spitter": 2}, {"imp": 4}])
		if wild:
			var own: String = NATIVE[world.theme]
			kinds += [{own: 1}, {own: 1, "imp": 1}] if far < 1.5 else [{own: 2}, {own: 1, "brute": 1}]
		world.camps.append([p.x, p.y, kinds[rng.randi() % kinds.size()], ""])
	for i in (18 if wide else 5):
		# A terrace with a ramp up its south side.
		var p: Vector2 = spot.call(250.0, 70.0)
		if p != Vector2.INF:
			world.f.append({"t": "high", "box": Rect2(p.x - 190, p.y - 190, 380, 220), "h": 1, "look": world.theme})
			world.f.append({"t": "ramp", "box": Rect2(p.x - 70, p.y + 30, 140, 130), "up": Vector2(0, -1), "h": 1, "look": world.theme})
	for i in (32 if wide else 10):
		var p: Vector2 = spot.call(130.0, 80.0)
		if p != Vector2.INF:
			var size := Vector2(rng.randf_range(150, 230), rng.randf_range(110, 170))
			world.f.append({"t": "pit", "box": Rect2(p - size / 2.0, size), "look": world.theme})
	if burnt:
		for i in 26:
			var r := rng.randf_range(60.0, 115.0)
			var p: Vector2 = spot.call(r, 70.0)
			if p != Vector2.INF:
				world.f.append({"t": "pool", "p": p, "r": r, "look": world.theme})
		for i in 14:
			var p: Vector2 = spot.call(80.0, 60.0)
			if p != Vector2.INF:
				world.f.append({"t": "vent", "p": p, "r": 75.0, "period": 5.0, "phase": rng.randf() * 5.0, "look": world.theme})
	match world.theme:
		"earth":
			for i in 14:
				var p: Vector2 = spot.call(110.0, 60.0)
				if p != Vector2.INF:
					world.f.append({"t": "shift", "box": Rect2(p - Vector2(75, 65), Vector2(150, 130)), "period": 7.0, "phase": rng.randf() * 7.0, "up": 2.4, "d": -1 if i % 3 else 1, "look": world.theme})
			for i in 5:
				var p: Vector2 = spot.call(170.0, 90.0)
				if p != Vector2.INF:
					world.f.append({"t": "cavein", "p": p, "r": 165.0, "look": world.theme})
		"sky":
			for i in 22:
				var p: Vector2 = spot.call(190.0, 70.0)
				if p != Vector2.INF:
					var size := Vector2(rng.randf_range(190, 340), rng.randf_range(150, 260))
					world.f.append({"t": "pit", "box": Rect2(p - size / 2.0, size), "look": world.theme})
			for i in 10:
				var p: Vector2 = spot.call(250.0, 40.0)
				if p != Vector2.INF:
					var flat: bool = rng.randf() < 0.6
					var size := Vector2(440, 110) if flat else Vector2(110, 380)
					world.f.append({"t": "gale", "box": Rect2(p - size / 2.0, size), "dir": (Vector2.RIGHT if flat else Vector2.DOWN) * (1.0 if rng.randf() < 0.5 else -1.0), "look": world.theme})
		"trap":
			for i in 16:
				var p: Vector2 = spot.call(110.0, 60.0)
				if p != Vector2.INF:
					for k in 3:
						world.f.append({"t": "stun", "p": p + Vector2.from_angle(TAU * k / 3.0 + i) * 62.0, "look": world.theme})
			for i in 14:
				var p: Vector2 = spot.call(60.0, 70.0)
				if p != Vector2.INF:
					world.f.append({"t": "bumper", "p": p, "r": rng.randf_range(34.0, 50.0), "look": world.theme})
			for i in 9:
				var p: Vector2 = spot.call(50.0, 60.0)
				if p != Vector2.INF:
					world.f.append({"t": "node", "p": p, "look": world.theme})
			for i in 9:
				var p: Vector2 = spot.call(170.0, 60.0)
				if p != Vector2.INF:
					var along := Vector2.from_angle(rng.randf() * TAU) * 140.0
					world.f.append({"t": "arc", "a": p - along, "b": p + along, "period": 4.5, "phase": rng.randf() * 4.5, "look": world.theme})
	for i in (12 if wild else (184 if wide else 46)):
		var r := rng.randf_range(80.0, 125.0)
		var p: Vector2 = spot.call(r, 20.0)
		if p != Vector2.INF:
			world.f.append({"t": "leaves", "p": p, "r": r, "look": world.theme})
	for i in (160 if wide else 40):
		var r := rng.randf_range(32.0, 62.0)
		var p: Vector2 = spot.call(r, 70.0)
		if p != Vector2.INF:
			world.f.append({"t": "rock", "p": p, "r": r, "look": world.theme})
	for i in (48 if wide else 12):
		var p: Vector2 = spot.call(130.0, 60.0)
		if p != Vector2.INF:
			var along := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(70, 120)
			world.f.append({"t": "wall", "a": p - along, "b": p + along, "look": world.theme if wild else "grove"})
	for i in (64 if wide else 14):
		var p: Vector2 = spot.call(25.0, 40.0)
		if p != Vector2.INF:
			world.f.append({"t": "bloom", "p": p, "look": world.theme})


## Six columns of vents, each erupting a second after the one to its west: a wave that crosses the
## field at about walking pace. The ground between four vents never burns.
static func _vent_field() -> Array:
	var out: Array = []
	for x in 6:
		for y in 4:
			out.append({"t": "vent", "p": Vector2(-425 + x * 170, -255 + y * 170), "r": 76.0, "period": 7.0, "phase": 7.0 - x})
	for p in [Vector2(-600, -330), Vector2(610, 330)]:
		out.append({"t": "rock", "p": p, "r": 52.0})
	return out


## Standing stones in a circle, with a way in on the left and on the right.
static func _ring() -> Array:
	var out: Array = []
	for i in 12:
		if i != 0 and i != 6:
			out.append({"t": "rock", "p": Vector2.from_angle(TAU * i / 12.0) * 330.0, "r": 58.0})
	out.append({"t": "bloom", "p": Vector2(-430, 130)})
	out.append({"t": "bloom", "p": Vector2(430, -130)})
	return out


## Holes in the warren's winds, on alternating sides: you cannot stop, so you steer between them.
## Each leaves a gap along one wall. `--warrentest` checks that the slowest bug can get through.
static func _holes() -> Array:
	var out: Array = []
	for box in [
		# the outer ring: along the top, down the right, along the bottom, up the left
		Rect2(430, -490, 70, 110), Rect2(790, -250, 110, 70), Rect2(680, 60, 110, 70),
		Rect2(430, 490, 70, 110), Rect2(110, 380, 70, 110), Rect2(-210, 490, 70, 110), Rect2(-500, 380, 70, 110),
		Rect2(-900, 200, 110, 70),
		# the inner ring
		Rect2(-330, -380, 70, 110), Rect2(-20, -270, 70, 110), Rect2(270, -380, 70, 110)]:
		out.append({"kind": "hole", "box": box, "to": "under", "at": Vector2(-700, -300 if out.size() % 2 else 300), "hurt": 0.18, "msg": "You fell! Find the stairs back up."})
	return out


## The warren: a two-ring spiral of walls and one-way winds, with a calm bay where each ring is
## entered. The ends of the rings are dead ends with holes in them.
static func _maze() -> Array:
	var out: Array = []
	var segs := [
		# the outer wall of the inner ring, open on the left (y -60..60)
		[-680, -380, 680, -380], [680, -380, 680, 380], [680, 380, -680, 380], [-680, -380, -680, -60], [-680, 60, -680, 380],
		# the centre room, open on the right (y -60..60)
		[-460, -160, 460, -160], [-460, -160, -460, 160], [460, 160, -460, 160], [460, -160, 460, -60], [460, 60, 460, 160],
		# blockers that make the ends of the rings
		[-200, -600, -200, -380], [-680, 100, -460, 100]]
	for s in segs:
		out.append({"t": "wall", "a": Vector2(s[0], s[1]), "b": Vector2(s[2], s[3])})
	var winds := [
		# The entrance (x -200 to 200) is calm, or the wind would carry you past the way out.
		[Rect2(-900, -600, 700, 220), Vector2(1, 0)], [Rect2(200, -600, 480, 220), Vector2(1, 0)], [Rect2(680, -600, 220, 980), Vector2(0, 1)],
		[Rect2(-680, 380, 1580, 220), Vector2(-1, 0)], [Rect2(-900, 60, 220, 540), Vector2(0, -1)], [Rect2(-900, -380, 220, 320), Vector2(0, -1)],
		[Rect2(-680, -380, 1140, 220), Vector2(1, 0)], [Rect2(460, -380, 220, 320), Vector2(0, 1)],
		[Rect2(-460, 160, 1140, 220), Vector2(-1, 0)], [Rect2(-680, -160, 220, 260), Vector2(0, -1)],
		[Rect2(-680, 100, 220, 280), Vector2(-1, 0)]]
	for w in winds:
		out.append({"t": "gale", "box": w[0], "dir": w[1]})
	return out


static func half(key: String) -> Vector2:
	return AREAS[key].get("half", HALF)


## Is this one of the large worlds, where only what is near you is awake?
static func large(key: String) -> bool:
	return AREAS[key].has("sites")


static func chests(key: String) -> Array:
	var area: Dictionary = AREAS[key]
	if area.has("chest"):
		return [{"id": key, "at": Vector2(area.chest[0], area.chest[1]), "gives": area.chest[2], "major": area.has("major"), "guarded": area.has("guarded")}]
	return area.get("chests", [])


## The squares the map of a large world uncovers in.
static func fog_size(key: String) -> Vector2i:
	return Vector2i((half(key) * 2.0 / FOG).ceil())


## A camp's name in the save file.
static func camp_id(key: String, n: int) -> String:
	return "%s#%d" % [key, n]


## The camps that guard a chest.
static func guards(key: String, chest: Dictionary) -> Array:
	var out: Array = []
	if chest.guarded:
		for n in AREAS[key].camps.size():
			var camp: Array = AREAS[key].camps[n]
			if camp.size() < 4 or camp[3] == chest.id:
				out.append(camp_id(key, n))
	return out


## The site you are at, or an empty dictionary out in the open.
static func site_at(key: String, p: Vector2) -> Dictionary:
	for site in AREAS[key].get("sites", []):
		if Rect2(site.at - site.reach, site.reach * 2.0).grow(60.0).has_point(p):
			return site
	return {}


## The middle of an edge's opening in a small area.
static func door(side: String) -> Vector2:
	return Vector2(SIDES[side]) * HALF


static func make_map(key: String):
	var area: Dictionary = AREAS[key]
	var m = Maps.new()
	var size := half(key)
	m.id = "area " + key
	m.title = area.name
	m.theme = area.theme
	if m.theme in Maps.Trails.THEMES:
		m.trails=Maps.Trails.new()
		m.trails.setup(area)
	if m.theme=="fen":
		m.fen=Maps.Fen.new()
		m.fen.setup(area)
	if m.theme=="reach":
		m.coast=Maps.Reach.new()
		m.coast.setup(area)
	if m.theme == "depths":
		m.weave = Maps.Depths.new()
		m.weave.setup(area)
	m.shapes.append(PackedVector2Array([-size, Vector2(size.x, -size.y), size, Vector2(-size.x, size.y)]))
	m.cell = 32.0
	m.extent = Vector2i((HALF / 32.0).ceil())
	var list: Array = []
	for f in area.f:
		var copy: Dictionary = f.duplicate()
		copy.wait = 0.0
		list.append(copy)
	if large(key):
		m.everything = list
		m.index_camps(area.camps)
		m.follow(area.start)
	else:
		m.features = list
	return m


# ---------------------------------------------------------------- drawing

const EDGE := {"woodland": Color(0.05, 0.1, 0.05), "thorn":Color("191326"), "colony":Color("21180e"), "stampede":Color("301e13"), "fen":Color("0a132d"), "reach":Color("166979"), "depths":Color("111427"), "garden": Color(0.1, 0.19, 0.12), "earth": Color(0.2, 0.14, 0.1), "meadow": Color(0.11, 0.2, 0.11), "grove": Color(0.08, 0.16, 0.08), "trap": Color(0.09, 0.1, 0.16), "lava": Color(0.16, 0.09, 0.09), "sky": Color(0.2, 0.3, 0.44)}


static var disc: ImageTexture = null


## A filled circle that costs one batched quad.
static func _blob(c: CanvasItem, p: Vector2, r: float, color: Color) -> void:
	if disc == null:
		var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		for y in 128:
			for x in 128:
				var d := Vector2(x - 63.5, y - 63.5).length()
				img.set_pixel(x, y, Color(1, 1, 1, clampf(63.5 - d, 0.0, 1.0)))
		img.generate_mipmaps()
		disc = ImageTexture.create_from_image(img)
	c.draw_texture_rect(disc, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, color)


## The ground and whatever walls the area in. Painted once when you arrive.
static func draw_ground(c: CanvasItem, key: String) -> void:
	var area: Dictionary = AREAS[key]
	var look: Dictionary = Maps.THEMES[area.theme]
	var edge: Color = EDGE[area.theme]
	c.draw_rect(Rect2(-HALF - Vector2(700, 500), HALF * 2.0 + Vector2(1400, 1000)), edge)
	c.draw_rect(Rect2(-HALF, HALF * 2.0), look.floor)
	# Worn paths lead from the middle to each way out.
	var path: Color = look.floor.lightened(0.09)
	for side in area.exits:
		var mouth := door(side)
		c.draw_line(Vector2.ZERO, mouth + mouth.normalized() * 260.0, path, 170.0 if side in ["e", "w"] else 190.0)
	c.draw_circle(Vector2.ZERO, 130.0, path)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	for i in 260:
		var p := Vector2(rng.randf_range(-HALF.x, HALF.x - 14), rng.randf_range(-HALF.y, HALF.y - 14))
		c.draw_rect(Rect2(p, Vector2(7, 7) if i % 3 else Vector2(13, 5)), look.lines)
	# Trees, boulders or spires stand along the edges, leaving the openings clear.
	var woody: bool = area.theme == "meadow" or area.theme == "grove" or area.theme == "garden"
	for side in SIDES:
		var across: bool = side == "n" or side == "s"
		var span: float = HALF.x if across else HALF.y
		var along := -span - 40.0
		while along <= span + 40.0:
			if not (side in area.exits and absf(along) < DOOR + 30.0):
				var out := rng.randf_range(16.0, 44.0)
				var p := Vector2(along, (HALF.y + out) * SIDES[side].y) if across else Vector2((HALF.x + out) * SIDES[side].x, along)
				var r := rng.randf_range(34.0, 52.0)
				var body: Color = edge.lightened(0.22) if woody else edge.lightened(0.16)
				_blob(c, p + Vector2(0, 8), r, Color(0, 0, 0, 0.3))
				_blob(c, p, r, body)
				_blob(c, p + Vector2(-8, -10), r * 0.6, body.lightened(0.12))
				if area.theme == "lava":
					_blob(c, p + Vector2(10, 12), r * 0.14, Color(1.0, 0.5, 0.1))
				elif area.theme == "trap":
					_blob(c, p, r * 0.16, Color(0.45, 0.8, 1.0))
			along += 74.0
	c.draw_rect(Rect2(-HALF, HALF * 2.0), edge.lightened(0.3), false, 4.0)


## The ground of a large world: its floor, the sites' own soil and the paths. A few big shapes, painted once.
static func draw_land(c: CanvasItem, key: String) -> void:
	if key == "underroot":
		load("res://underground.gd").draw_land(c, _blob)
		return
	var area: Dictionary = AREAS[key]
	var size := half(key)
	var look: Dictionary = Maps.THEMES[area.theme]
	c.draw_rect(Rect2(-size - Vector2(700, 500), size * 2.0 + Vector2(1400, 1000)), EDGE[area.theme])
	c.draw_rect(Rect2(-size, size * 2.0), look.floor)
	for site in area.sites:
		if site.theme != area.theme:
			for k in 5:
				_blob(c, site.at + Vector2.from_angle(TAU * k / 5.0) * site.reach * 0.35, maxf(site.reach.x, site.reach.y) * 0.75, Maps.THEMES[site.theme].floor.lerp(look.floor, 0.25))
	var path: Color = look.floor.lightened(0.09)
	for way in area.paths:
		# A gentle bend, so the land does not look ruled.
		var bend: Vector2 = (way[1] - way[0]).orthogonal() * 0.03
		var line := PackedVector2Array()
		for i in 25:
			line.append(way[0].lerp(way[1], i / 24.0) + bend * sin(TAU * i / 24.0))
		c.draw_polyline(line, path, 110.0)  # one draw call a path
	if area.has("logs"):
		for mid in area.logs:
			# A cutaway shadow and end bands mark both mouths from above.
			c.draw_rect(Rect2(mid - Vector2(160,105), Vector2(320,210)), Color(0.13,0.06,0.02,0.36))
			for side in [-1,1]:
				for i in 3:
					var at: Vector2 = mid + Vector2(side*(156-i*10),0)
					c.draw_line(at-Vector2(0,93),at+Vector2(0,93),Color(0.95,0.74,0.36,0.32-i*0.07),4)
	for site in area.sites:
		if site.fixed and not site.id.begins_with("garden") and not site.id.begins_with("tide") and not site.id.begins_with("heave") and not site.id.begins_with("spans") and not site.id.begins_with("pylons"):
			_blob(c, site.at, 130.0, path if site.theme == area.theme else Maps.THEMES[site.theme].floor.lightened(0.09))


## Grass, flowers and the woods along the edge, for one tile of a large world. Each tile is its
## own canvas layer, so Godot skips the ones off screen.
static func draw_tile(c: CanvasItem, key: String, tile: Rect2) -> void:
	if key == "underroot":
		load("res://underground.gd").draw_tile(c, tile, _blob)
		return
	var area: Dictionary = AREAS[key]
	var size := half(key)
	var look: Dictionary = Maps.THEMES[area.theme]
	var inside := Rect2(-size, size * 2.0).grow(-14.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s %s" % [key, tile.position])
	for i in 90:
		var p := tile.position + Vector2(rng.randf(), rng.randf()) * tile.size
		if inside.has_point(p):
			c.draw_rect(Rect2(p, Vector2(7, 7) if i % 3 else Vector2(13, 5)), look.lines)
	# Drifts of small flowers.
	for i in 5:
		var mid := tile.position + Vector2(rng.randf(), rng.randf()) * tile.size
		var petal: Color = [Color(0.95, 0.6, 0.75), Color(0.98, 0.9, 0.55), Color(0.85, 0.8, 1.0)][rng.randi() % 3]
		if key == "woodland":
			petal = [Color(0.55, 0.95, 0.7), Color(0.95, 0.65, 0.9), Color(0.75, 0.85, 0.45)][rng.randi() % 3]  # glowcaps and moss
		elif key == "marsh":
			petal = [Color(0.4, 1.0, 0.88), Color(1.0, 0.94, 0.58), Color(0.52, 0.73, 1.0)][rng.randi() % 3]
		elif key == "first_meadow":
			petal = First.PETALS[First.district(mid)]
		elif area.theme == "lava":
			petal = Color(0.75, 0.3, 0.14)  # embers in the ash
		elif area.theme in Maps.Trails.THEMES:
			petal=Maps.Trails.Foe.PALETTE[Maps.Trails.THEMES.find(area.theme)]
			if inside.grow(-90).has_point(mid):
				Maps.Trails.scenery(c,mid,area.theme,petal)
		elif area.theme=="fen":
			petal=Color("65e9ca")
			if inside.grow(-64).has_point(mid):
				Maps.Fen.reeds(c,mid)
		elif area.theme=="reach":
			petal=Color("ff9764")
			if inside.grow(-65).has_point(mid):
				Maps.Reach.beach_grass(c,mid)
		elif area.theme == "depths":
			petal = Color("81acbb")
			if inside.grow(-100).has_point(mid):
				for j in 5:
					var d:=Vector2.from_angle(j*2.4+mid.x)
					_blob(c,mid+d*40,26,Color("253349"))
					c.draw_line(mid,mid+d*54,Color("444060"),3)
				if i%2==0:
					Maps.Depths.web(c,mid,68,7,0)
		elif area.theme == "earth":
			petal = [Color(0.5, 0.85, 0.8), Color(0.75, 0.6, 0.95)][rng.randi() % 2]  # crystals and glow-worms
		elif area.theme == "sky":
			petal = Color(0.85, 0.93, 1.0)
		elif area.theme == "trap":
			petal = Color(0.4, 0.75, 1.0)
		for k in 7:
			var p := mid + Vector2(rng.randf_range(-70, 70), rng.randf_range(-50, 50))
			if inside.has_point(p):
				_blob(c, p, 6.5, petal.darkened(0.25))
				_blob(c, p, 3.0, Color(1.0, 0.95, 0.7))
	# Two rows of trees along the edge.
	var edge: Color = EDGE[area.theme]
	for side in SIDES:
		var across: bool = side == "n" or side == "s"
		var span: float = (size.x if across else size.y) + 100.0
		var n := 0
		var along := -span
		while along <= span:
			n += 1
			along += 74.0
			for row in 2:
				var jitter := fposmod(sin(n * 12.9898 + row * 78.233 + span) * 43758.5453, 1.0)
				var out := 88.0 - row * 62.0 + jitter * 24.0
				var p := Vector2(along + row * 37.0, (size.y + out) * SIDES[side].y) if across else Vector2((size.x + out) * SIDES[side].x, along + row * 37.0)
				if not tile.has_point(p.clamp(-size + Vector2.ONE, size - Vector2.ONE)):
					continue
				var r := 36.0 + 18.0 * jitter
				var body: Color = edge.lightened(0.16 + 0.06 * row)
				_blob(c, p + Vector2(0, 8), r, Color(0, 0, 0, 0.3))
				_blob(c, p, r, body)
				_blob(c, p + Vector2(-8, -10), r * 0.6, body.lightened(0.12))


## Chests, open or shut, and the ways into other areas. Drawn every frame.
static func draw_things(c: CanvasItem, key: String, opened: Array, petals: int, t: float, view: Rect2 = Rect2(), fed: int = 0) -> void:
	var area: Dictionary = AREAS[key]
	var props = load("res://props.gd")
	for chest in chests(key):
		var p: Vector2 = chest.at
		if view.has_area() and not view.has_point(p):
			continue
		c.draw_circle(p + Vector2(0, 12), 26.0, Color(0, 0, 0, 0.3))
		if props.has():
			var shine := Color(1.0, 0.55, 0.75) if chest.major else Color(0.95, 0.85, 0.5)
			props.put(c, "chest_box" if chest.id in opened else "chest_lid", p, Vector2(58, 0))
			if not chest.id in opened:
				c.draw_arc(p, 36.0 + sin(t * 3.0) * 3.0, 0, TAU, 32, Color(shine, 0.7), 3.0, true)
			continue
		c.draw_rect(Rect2(p + Vector2(-24, -14), Vector2(48, 30)), Color(0.45, 0.28, 0.14))
		c.draw_rect(Rect2(p + Vector2(-24, -14), Vector2(48, 30)), Color(0.1, 0.07, 0.04), false, 3.0)
		if chest.id in opened:
			c.draw_rect(Rect2(p + Vector2(-20, -10), Vector2(40, 10)), Color(0.07, 0.05, 0.03))
		else:
			var glow := Color(1.0, 0.55, 0.75) if chest.major else Color(0.95, 0.85, 0.5)
			c.draw_rect(Rect2(p + Vector2(-24, -4), Vector2(48, 6)), glow)
			c.draw_circle(p + Vector2(0, -1), 6.0, glow.lightened(0.3))
			c.draw_arc(p, 34.0 + sin(t * 3.0) * 3.0, 0, TAU, 32, Color(glow, 0.5), 2.0, true)
	for spot in area.get("spots", []):
		if not view.has_area() or view.grow(150.0).has_point(spot.at):
			if spot.kind == "flower":
				Maps.Garden.draw_flower(c, spot.at, spot.id in opened, fed, MEALS, t)
				continue
			_draw_spot(c, spot, spot.id in opened, t)
	for link in area.get("links", []):
		var box: Rect2 = link.box
		if view.has_area() and not view.grow(120.0).intersects(box):
			continue
		if link.kind == "pass":
			continue  # painted with the woodland's things (woodland.gd)
		if link.kind == "burrow":
			# A mound of earth with a dark mouth, shut by a closed bud until you have the petals.
			var mid := box.get_center()
			var stands: bool = c.get_viewport().disable_3d  # the 3D view stands the burrow here
			if not stands:
				_blob(c, mid + Vector2(0, 14), 118.0, Color(0, 0, 0, 0.3))
				_blob(c, mid, 112.0, Color(0.3, 0.21, 0.14))
				_blob(c, mid + Vector2(-12, -16), 88.0, Color(0.4, 0.29, 0.19))
				_blob(c, mid, 64.0, Color(0.1, 0.065, 0.05))
				_blob(c, mid, 52.0, Color(0.02, 0.012, 0.02))
			var need := int(link.get("petals", 0))
			for i in need:
				var way := Vector2.from_angle(TAU * i / need - PI / 2.0)
				var won: bool = i < petals
				if stands:  # in a row before the mouth
					way = Vector2((i - (need - 1) / 2.0) * 0.5, 0.95)
				_blob(c, mid + way * 78.0, 17.0, Color(0.1, 0.07, 0.05))
				_blob(c, mid + way * 78.0, 13.0, Color(1.0, 0.55, 0.75) if won else Color(0.3, 0.25, 0.25))
			if petals < need:
				for i in 5:
					c.draw_line(mid + Vector2(-50 + i * 25, -38), mid + Vector2(50 - i * 25, 38), Color(0.35, 0.5, 0.25), 9.0, true)
			else:
				c.draw_arc(mid, 60.0 + 3.0 * sin(t * 3.0), 0, TAU, 40, Color(1.0, 0.9, 0.6, 0.5), 3.0, true)
		elif link.kind == "hole":
			# A dark drop with a warning rim, and a ragged lip of earth.
			c.draw_rect(box.grow(9.0), Color(0.09, 0.06, 0.04))
			c.draw_rect(box, Color(0.02, 0.012, 0.02))
			c.draw_rect(box.grow(-16.0), Color(0, 0, 0, 0.6))
			c.draw_rect(box.grow(9.0), Color(1.0, 0.75, 0.3, 0.55 + 0.25 * sin(t * 4.0)), false, 3.0)
		elif not c.get_viewport().disable_3d:
			# Steps going up: lighter and lighter, with a glow so it reads as a way out.
			var rungs := 6
			for i in rungs:
				var step := Rect2(box.position + Vector2(0, box.size.y * i / rungs), Vector2(box.size.x, box.size.y / rungs + 1.0))
				c.draw_rect(step, Color(0.36, 0.3, 0.22).lightened(0.07 * i))
				c.draw_line(step.position, step.position + Vector2(step.size.x, 0), Color(0.1, 0.07, 0.05), 3.0)
			c.draw_rect(box, Color(0.1, 0.07, 0.05), false, 4.0)
			c.draw_rect(box.grow(10.0), Color(1.0, 0.95, 0.6, 0.35 + 0.2 * sin(t * 3.0)), false, 3.0)


## Something to visit, fresh or spent.
static func _draw_spot(c: CanvasItem, spot: Dictionary, used: bool, t: float) -> void:
	var p: Vector2 = spot.at
	var glow := 0.45 + 0.25 * sin(t * 3.0)
	match spot.kind:
		"shrine":
			if Maps.solid3d:  # the 3D view builds the shrine: only its shadow is painted
				c.draw_circle(p, 74.0, Color(0.08, 0.05, 0.12, 0.35))
				return
			var ink := Color("382647")
			var gold := ink.lightened(0.25) if used else Color("ffce64")
			c.draw_circle(p,56,ink)
			for i in 3:
				c.draw_arc(p,48-i*12,0,TAU,6,gold,3,true)
			if not used:
				c.draw_circle(p,12+6*glow,Color.WHITE)
				c.draw_string(ThemeDB.fallback_font,p+Vector2(-200,-68),"Shrine of Metamorphosis",1,400,22,gold)
		"well":
			# A great flower cupping a pool of nectar.
			var props = load("res://props.gd")
			if props.has():
				var dim := Color(0.55, 0.55, 0.6) if used else Color.WHITE
				for i in 8:
					var way := Vector2.from_angle(TAU * i / 8.0)
					props.put(c, "nectar_well_petal", p + way * 50.0, Vector2(48, 60), way.angle() + PI / 2.0, dim)
				props.put(c, "nectar_well_bowl", p, Vector2(92, 0), 0.0, dim)
				if not used:
					c.draw_arc(p, 86.0, 0, TAU, 40, Color(1.0, 0.8, 0.4, glow), 3.0, true)
				return
			for i in 8:
				var way := Vector2.from_angle(TAU * i / 8.0)
				_blob(c, p + way * 46.0, 27.0, Color(0.12, 0.06, 0.08))
				_blob(c, p + way * 46.0, 23.5, Color(0.55, 0.42, 0.42) if used else Color(0.95, 0.55, 0.7))
			_blob(c, p, 44.0, Color(0.2, 0.12, 0.08))
			_blob(c, p, 38.0, Color(0.3, 0.22, 0.15) if used else Color(1.0, 0.72, 0.2))
			if not used:
				_blob(c, p + Vector2(-10, -11), 12.0, Color(1.0, 0.93, 0.6))
				c.draw_arc(p, 82.0, 0, TAU, 40, Color(1.0, 0.8, 0.4, glow), 3.0, true)
		"husk":
			# A shed shell far bigger than you.
			var bugs = load("res://bugs.gd")
			_blob(c, p + Vector2(0, 14), 92.0, Color(0, 0, 0, 0.25))
			if not c.get_viewport().disable_3d:  # the 3D view stands its model here
				bugs.draw_husk(c, bugs.build(["", "", "", "", "", "", ""], "beetle"), p, 0.5, 2.3, 0.45 if used else 1.0, true)
			if not used:
				c.draw_arc(p, 98.0, 0, TAU, 48, Color(0.95, 0.85, 0.55, glow), 3.0, true)
		"snail":
			_blob(c, p + Vector2(6, 18), 62.0, Color(0, 0, 0, 0.28))
			var props = load("res://props.gd")
			if props.has():
				var dim := Color(0.6, 0.6, 0.65) if used else Color.WHITE
				props.put(c, "snail_body", p + Vector2(2, 10), Vector2(150, 0), 0.0, dim)
				props.put(c, "snail_shell", p + Vector2(-10, -10), Vector2(98, 0), 0.0, dim)
				if not used:
					for i in 3:
						_blob(c, p + Vector2(-36 + i * 26, 34 + 3.0 * sin(t * 2.0 + i)), 7.0, [Color(1.0, 0.5, 0.3), Color(0.5, 0.95, 0.5), Color(0.6, 0.8, 1.0)][i])
					c.draw_arc(p, 84.0, 0, TAU, 40, Color(0.7, 1.0, 0.7, glow), 3.0, true)
				return
			for k in 2:
				var skin := Color(0.12, 0.09, 0.07) if k == 0 else Color(0.78, 0.68, 0.5)
				var fat := 3.0 * (1 - k)
				c.draw_line(p + Vector2(-58, 24), p + Vector2(52, 24), skin, 26.0 + fat * 2.0)
				_blob(c, p + Vector2(54, 14), 19.0 + fat, skin)
				_blob(c, p + Vector2(-60, 26), 12.0 + fat, skin)
				for eye in [Vector2(50, -24), Vector2(68, -20)]:
					c.draw_line(p + Vector2(57, 6), p + eye, skin, 6.0 + fat * 2.0)
					_blob(c, p + eye, 6.0 + fat, skin)
			_blob(c, p + Vector2(-8, -8), 48.0, Color(0.12, 0.08, 0.06))
			_blob(c, p + Vector2(-8, -8), 44.0, Color(0.45, 0.4, 0.4) if used else Color(0.72, 0.36, 0.3))
			var coil := PackedVector2Array()
			for i in 40:
				coil.append(p + Vector2(-8, -8) + Vector2.from_angle(i * 0.42) * (38.0 - i * 0.95))
			c.draw_polyline(coil, Color(0.95, 0.8, 0.55), 5.0, true)
			if not used:
				# Its wares hang from the shell.
				for i in 3:
					_blob(c, p + Vector2(-36 + i * 26, 34 + 3.0 * sin(t * 2.0 + i)), 7.0, [Color(1.0, 0.5, 0.3), Color(0.5, 0.95, 0.5), Color(0.6, 0.8, 1.0)][i])
				c.draw_arc(p, 84.0, 0, TAU, 40, Color(0.7, 1.0, 0.7, glow), 3.0, true)
		"stone":
			var body := Color(0.33, 0.31, 0.36) if used else Color(0.5, 0.44, 0.62)
			_blob(c, p + Vector2(0, 16), 60.0, Color(0, 0, 0, 0.3))
			var props = load("res://props.gd")
			if props.has():
				props.put(c, "standing_stone", p + Vector2(1, -18), Vector2(98, 0), 0.0, Color(0.55, 0.55, 0.6) if used else Color.WHITE)
				if not used:
					c.draw_arc(p, 76.0, t * 0.6, t * 0.6 + 4.6, 40, Color(0.9, 0.75, 1.0, glow), 3.0, true)
				return
			var slab := PackedVector2Array([p + Vector2(-44, 26), p + Vector2(-34, -44), p + Vector2(4, -66), p + Vector2(38, -36), p + Vector2(46, 28)])
			c.draw_colored_polygon(slab, body)
			slab.append(slab[0])
			c.draw_polyline(slab, Color(0.1, 0.08, 0.12), 5.0, true)
			for i in 3:
				c.draw_arc(p + Vector2(0, -14), 10.0 + i * 9.0, t * (0.0 if used else 0.6) + i, t * (0.0 if used else 0.6) + i + 4.2, 20, Color(0.2, 0.18, 0.24) if used else Color(0.9, 0.75, 1.0, 0.5 + glow * 0.6), 4.0, true)
		"egg":
			if used:
				for i in 7:
					_blob(c, p + Vector2.from_angle(i * 0.9) * (24.0 + 5.0 * (i % 3)), 9.0, Color(0.85, 0.82, 0.68))
				return
			_blob(c, p + Vector2(0, 26), 46.0, Color(0, 0, 0, 0.3))
			var props = load("res://props.gd")
			if props.has():
				props.put(c, "egg", p + Vector2(0, -4), Vector2(0, 112))
				c.draw_arc(p, 66.0, 0, TAU, 40, Color(1.0, 0.6, 0.8, glow), 3.0, true)
				return
			for k in 2:
				var shell := Color(0.14, 0.1, 0.08) if k == 0 else Color(0.92, 0.88, 0.7)
				for i in 5:
					_blob(c, p + Vector2(0, 14 - i * 9), 36.0 - i * 3.6 + 4.0 * (1 - k), shell)
			for spot_at in [Vector2(-14, 8), Vector2(12, -2), Vector2(-4, -22), Vector2(16, 20)]:
				_blob(c, p + spot_at, 6.0, Color(0.55, 0.75, 0.4))
			c.draw_arc(p, 62.0, 0, TAU, 40, Color(1.0, 0.6, 0.8, glow), 3.0, true)
