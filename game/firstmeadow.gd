extends RefCounted
## The Great Wilds starts at the southwest trailhead. Rows run west to east,
## starting at the bottom. Keep the order stable for saved camp and site IDs.
const HALF := Vector2(7200, 4800)
const ROWS := [
	["haven","meadow","snail","burrow","orchard","nest","springcourt","ledge"],
	["pond","thistles","nest","stone","woods","well","splitstem","husk"],
	["egg","well","mill","husk","crown","snail","nest","downs"],
	["glade","nest","springcourt","garden","stone","thistles","well","arch"],
	["husk","splitstem","snail","nest","ring","orchard","mound","stone"],
	["brambles","stone","arch","well","mill","nest","sentries","lair"]
]
const DISTRICTS := ["Buttercup Vale", "The Honeybanks", "Thistlewood", "Orchid Heights"]
const PETALS := [Color("ffd554"),Color("ff9058"),Color("b69aff"),Color("ff94bb")]


static func district(at: Vector2) -> int:
	return (1 if at.x >= 0 else 0) + (2 if at.y < 0 else 0)


static func layout(rows: Array = ROWS) -> Dictionary:
	var places := []
	var paths := []
	var logs := []
	for y in rows.size():
		for x in 8:
			var i := y * 8 + x
			var at := Vector2(-6300 + 1800*x, 3850 - 1540*y)
			# Stagger the ridges and side trails, keeping the first valley straight.
			if y > 0:
				at += Vector2(110 * sin(i * 1.71), 135 * cos(i * 2.3)).round()
			places.append([rows[y][x], at, true])
			if x > 0 and i not in [10, 14, 19, 26, 31, 37, 41]:
				paths.append([i-1, i])
				if i in [1,3,13,21,30,35,45]:
					logs.append(at.lerp(places[i-1][1],0.5).round())
			if y > 0 and i not in [11,13,17,21,24,28,30,34,38,43,46]:
				paths.append([i-8, i])
	return {"places":places, "paths":paths, "logs":logs}


static func sites() -> Dictionary:
	var defs := {}
	var haven := [{"t":"spring","p":Vector2.ZERO,"r":92}]
	for s in [-1,1]:
		haven.append({"t":"rock","p":Vector2(340,220*s),"r":64})
		haven.append({"t":"leaves","p":Vector2(-290,240*s),"r":115})
		for i in 4:
			haven.append({"t":"bloom","p":Vector2(70*i-120,175*s)})
	defs.haven = {"name":"Buttercup Hollow","theme":"meadow","camps":[],"f":haven}

	# A ring of cover with nectar in the center. Follow the gaps to the rival.
	var orchard := [{"t":"spring","p":Vector2.ZERO,"r":88}]
	for i in 8:
		var ray := Vector2.from_angle(TAU*(i+0.5)/8)
		orchard.append({"t":"tree","p":ray*418,"r":42,"canopy":100})
		orchard.append({"t":"bloom","p":ray*235})
	defs.orchard = {"name":"Honeydew Orchard","theme":"grove","chest":[0,-175,"part"],"guarded":true,
		"camps":[[-240,15,{"imp":2}],[220,15,{"spitter":1}],[0,-180,{"rival":1}]],"f":orchard}

	var thistles := []
	for i in 9:
		var p := Vector2.from_angle(TAU*i/9+0.2) * (365 if i%2 else 270)
		thistles.append({"t":"leaves","p":p,"r":104})
		thistles.append({"t":"rock","p":p*1.5,"r":36})
	defs.thistles = {"name":"Thistle Blind","theme":"grove","chest":[0,0,"xp"],"guarded":true,
		"camps":[[-220,120,{"imp":2}],[220,-120,{"spitter":1,"imp":1}]],"f":thistles}

	var springs := []
	for i in 3:
		var dir := Vector2.from_angle(TAU*i/3-PI/2)
		springs.append({"t":"spring","p":dir*215,"r":77})
		springs.append({"t":"rock","p":-dir*335,"r":62})
	defs.springcourt = {"name":"Three Drops","theme":"meadow","spot":"well","camps":[],"f":springs}

	var mill := []
	for i in 4:
		var dir := Vector2.RIGHT.rotated(i*PI/2)
		var p := dir*335
		var size := Vector2(95,390) if i%2==0 else Vector2(390,95)
		mill.append({"t":"gale","box":Rect2(p-size*0.5,size),"dir":dir.orthogonal()})
		mill.append({"t":"rock","p":p*1.5,"r":48})
	defs.mill = {"name":"Pollen Mill","theme":"meadow","chest":[0,0,"xp"],"guarded":true,
		"camps":[[0,-160,{"imp":2}],[0,160,{"spitter":1}]],"f":mill}

	var crossing := []
	for s in [-1,1]:
		crossing.append({"t":"pit","box":Rect2(Vector2(0,265*s)-Vector2(390,155),Vector2(780,310))})
		crossing.append({"t":"rock","p":Vector2(s*475, -s*130),"r":52})
	defs.splitstem = {"name":"Splitstem Crossing","theme":"earth","chest":[0,0,"part"],"guarded":true,
		"camps":[[-320,0,{"imp":2}],[320,0,{"spitter":1}],[0,0,{"brute":1}]],"f":crossing}

	var crown := []
	for i in 12:
		var ray := Vector2.from_angle(TAU*(i+0.5)/12)
		crown.append({"t":"rock","p":ray*510,"r":68 if i%3==1 else 42})
		crown.append({"t":"bloom","p":ray*290})
	defs.crown = {"name":"The Sun Crown","theme":"meadow","major":true,"guarded":true,
		"chest":[0,0,"shell"],"camps":[[0,-200,{"brute":1}],[240,100,{"spitter":1}],[-240,100,{"rival":1}]],"f":crown}

	var arch := []
	for s in [-1,1]:
		arch.append({"t":"wall","a":Vector2(-340,s*205),"b":Vector2(240,s*205)})
		arch.append({"t":"leaves","p":Vector2(380,s*165),"r":110})
		arch.append({"t":"bloom","p":Vector2(-400,s*115)})
	defs.arch = {"name":"The Stem Vault","theme":"grove","guarded":true,"chest":[-180,0,"xp"],
		"camps":[[0,0,{"rival":1}],[325,0,{"imp":2}]],"f":arch}

	defs.sentries = {"name":"The Last Watch","theme":"garden","guarded":true,"chest":[0,0,"shell"],
		"camps":[[-295,0,{"brute":1}],[295,0,{"brute":1}],[0,-210,{"rival":1}]],
		"f":[{"t":"flytrap","p":Vector2(0,240),"r":52},{"t":"sundew","p":Vector2(-215,-215),"r":78},
		{"t":"sundew","p":Vector2(215,-215),"r":78},{"t":"rock","p":Vector2(-410,230),"r":64},
		{"t":"rock","p":Vector2(410,230),"r":64}]}
	return defs
