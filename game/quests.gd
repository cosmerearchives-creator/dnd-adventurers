extends RefCounted
## The Great Wilds' stories. Each district has one in three chapters, the first being its village's
## trouble (town.gd); each village has a side request; one chain is hidden.
##
## A chapter is one of: "camp" (clear it), "points" (walk to each), "escort" (bring someone home,
## sometimes past their captors), "found" (discover things). Its camps are dormant until the chapter is
## taken on. Progress is in the expedition's world state: `quest` (id -> {s: chapter, on: taken, n: points
## reached, at: escort position, with: following, home: arrived, done}), `tracked` (the quest followed).

const Town = preload("res://town.gd")
const Discovery = preload("res://discovery.gd")
const Regions = preload("res://regions.gd")

const NEAR := 58.0
const WALK := 185.0   # how fast someone you are leading goes
const DISTRICT_QUESTS := ["vale", "honey", "thistle", "heights", "roots", "rot", "", "", "reeds", "tide"]

## giver: [village, role], empty for the hidden chain. reward: [experience, royal jelly, amber].
const LIST := {
	"vale": {"name": "The Fading Bloom: Buttercup Vale", "district": 0, "giver": [0, "elder"], "main": true, "stages": [
		{"kind": "points", "count": 3, "goal": "Wake the three dry springs", "reward": [35, 1, 20],
			"ask": "The ticks were a symptom, dear. The springs under us are going quiet. Walk to each and rouse it, would you?",
			"wait": "Three springs. You will know them: the ground around them has given up.",
			"thanks": "I can hear water. You have good feet."},
		{"kind": "escort", "who": ["Gatherer Tansy", "tumbler", Color(1.0, 0.8, 0.4)], "guard": {"imp": 2, "spitter": 2}, "goal": "Rescue Gatherer Tansy and walk her home", "reward": [60, 1, 30],
			"ask": "Tansy went to look at the last spring and has not come back. There are biting things out there. Bring her home.",
			"wait": "Clear whatever holds her, then let her walk beside you. She is slow but stubborn.",
			"thanks": "My girl is home. Look at the hearth flowers: they know it too."}]},
	"honey": {"name": "The Fading Bloom: The Honeybanks", "district": 1, "giver": [1, "elder"], "main": true, "stages": [
		{"kind": "escort", "who": ["Porter Dob", "clicker", Color(0.9, 0.7, 0.4)], "goal": "Walk Porter Dob and the seed stores home", "reward": [40, 1, 25],
			"ask": "Item: our porter is out there with the winter stores, too frightened to move. Escort him.",
			"wait": "Porters do not hurry. Stay near him, and clear the way.",
			"thanks": "Stores accounted for, to the seed."},
		{"kind": "camp", "beast": "The Hive Robber", "pack": {"brute": 1, "spitter": 2}, "goal": "Hunt the Hive Robber", "reward": [60, 1, 35],
			"ask": "Someone has been helping himself to our combs, and the flowers with them. Put a stop to him.",
			"wait": "He is large, greedy and not difficult to find. Survive him.",
			"thanks": "Final entry: one robber, struck off. The banks are sweet again."}]},
	"thistle": {"name": "The Fading Bloom: Thistlewood", "district": 2, "giver": [2, "elder"], "main": true, "stages": [
		{"kind": "camp", "pack": {"spitter": 2, "imp": 3}, "goal": "Clear the nest choking the old roots", "reward": [45, 1, 25],
			"ask": "Something has nested in the roots that feed the wood. My web trembles with it. Will you clear them out?",
			"wait": "Follow the trembling. They have not moved.",
			"thanks": "The strands are still. That is a good stillness."},
		{"kind": "points", "count": 3, "goal": "Light the three old waymarks", "reward": [50, 1, 30],
			"ask": "Once, three waymarks lit this wood so no one strayed. Touch each, and the flowers will find their way back.",
			"wait": "Three. Old eyes forget where; your map will not.",
			"thanks": "Light in the wood again. I did not think I would see it."}]},
	"heights": {"name": "The Fading Bloom: Orchid Heights", "district": 3, "giver": [3, "elder"], "main": true, "stages": [
		{"kind": "points", "count": 3, "goal": "Replant the three withered beds", "reward": [45, 1, 25],
			"ask": "The high beds are bare. Carry our last bulbs to them. I would go, but the gate.",
			"wait": "Three beds. Bulbs do not plant themselves.",
			"thanks": "Green already. Sentimental nonsense. Give me a moment."},
		{"kind": "camp", "beast": "The Wilt Stag", "pack": {"brute": 1}, "goal": "Defeat the Wilt Stag", "reward": [80, 2, 50],
			"ask": "It is the stag that drinks the roots dry. I have seen it. No speeches this time: end it.",
			"wait": "Go prepared. Rest first.",
			"thanks": "It is finished. The Heights will remember who did it."}]},
	"nectar": {"name": "Nib's Remedy", "district": 0, "giver": [0, "healer"], "stages": [
		{"kind": "points", "count": 3, "goal": "Gather three drops of morning nectar", "reward": [30, 1, 15],
			"ask": "I'm low on nectar, and I can't patch you up on good wishes. Three drops?",
			"wait": "Three drops. Try not to drink them.",
			"thanks": "Lovely. Sticky, but lovely."}]},
	"wander": {"name": "Burr Wants to Know", "district": 1, "giver": [1, "villager"], "stages": [
		{"kind": "found", "ids": ["land 2", "land 3"], "goal": "See the Amber Lamps and the Broken Spout", "reward": [35, 0, 30],
			"ask": "I never go anywhere. Are the Amber Lamps real? And the Spout? Go and look, then tell me.",
			"wait": "Have you seen both? Don't just say yes.",
			"thanks": "So they're real. Huh. I might go myself one day. Tuesday, maybe."}]},
	"youngling": {"name": "The Little One", "district": 2, "giver": [2, "merchant"], "stages": [
		{"kind": "escort", "who": ["Bramble", "tumbler", Color(0.8, 0.85, 1.0)], "guard": {"imp": 3}, "goal": "Find Pennyroyal's youngling", "reward": [50, 1, 30],
			"ask": "My little Bramble chased a floating seed and never came back. Please. I'll pay what I have.",
			"wait": "Bramble is small. Look closely, and keep them near you coming back.",
			"thanks": "There you are! Take this, take it, I won't hear otherwise."}]},
	"glimmer": {"name": "Pip's Collection", "district": 3, "giver": [3, "villager"], "stages": [
		{"kind": "found", "need": 3, "ids": ["seed 18", "seed 19", "seed 20", "seed 21", "seed 22", "seed 23"], "goal": "Find three glimmer seeds in Orchid Heights", "reward": [30, 1, 25],
			"ask": "I collect glimmer seeds. I have none. It's a very small collection. Could you find three up here?",
			"wait": "Three! They glint. You can't miss them. I miss them constantly.",
			"thanks": "THREE. That is infinitely more than before."}]},
	"reeds": {"name": "The Guiding Lights", "district": 8, "giver": [8, "elder"], "main": true, "stages": [
		{"kind": "points", "count": 3, "goal": "Rekindle the three reed beacons", "reward": [80, 1, 35],
			"ask": "Three beacons kept our rafts off the mire. Light them again, and mind the wisps: they are not beacons.",
			"wait": "Three beacons. If a light moves, it is not one of mine.",
			"thanks": "Three steady lights. The rafts can go out."},
		{"kind": "camp", "beast": "The Lantern Thief", "pack": {"bog_lantern": 1, "lantern_fly": 2}, "goal": "Defeat the Lantern Thief", "reward": [130, 2, 70],
			"ask": "Something has been putting our lights out, one by one. Put it out instead.",
			"wait": "It comes to anything bright. You are fairly bright.",
			"thanks": "No more dark gaps. Thank you."}]},
	"tide": {"name": "The Rising Water", "district": 9, "giver": [9, "elder"], "main": true, "stages": [
		{"kind": "escort", "who": ["Poler Sedge", "cricket", Color(0.6, 0.85, 0.9)], "guard": {"wick_skipper": 2, "dew_mender": 1}, "goal": "Bring Poler Sedge home", "reward": [80, 1, 35],
			"ask": "Sedge poled out to sound the deep water and never poled back. Find them.",
			"wait": "Sedge will not leave until the way is clear.",
			"thanks": "Sedge is dry. Well. Dryer."},
		{"kind": "camp", "beast": "The Mire Tyrant", "pack": {"bog_lantern": 2, "wick_skipper": 1}, "goal": "Drive the Mire Tyrant from the sluice", "reward": [130, 2, 70],
			"ask": "The sluice is blocked by something fat and pleased with itself. Unblock it.",
			"wait": "The water is still rising.",
			"thanks": "Listen. That is water leaving."}]},
	"mooncaps": {"name": "Silt's Poultice", "district": 8, "giver": [8, "healer"], "stages": [
		{"kind": "points", "count": 3, "goal": "Gather three moon mosses", "reward": [50, 1, 25],
			"ask": "Moon moss draws the burn out of a wisp sting. I have none. Three clumps?",
			"wait": "It grows where the water is quiet.",
			"thanks": "Cool and slimy. Perfect."}]},
	"oldlights": {"name": "What Dabble Saw", "district": 9, "giver": [9, "villager"], "stages": [
		{"kind": "found", "ids": ["land 18", "land 19"], "goal": "See the two lights Dabble describes", "reward": [60, 0, 40],
			"ask": "There are lights out there as big as houses. Nobody believes me. Go and see!",
			"wait": "Both of them. Then tell everyone.",
			"thanks": "I KNEW it. Tell the elder. Tell them slowly."}]},
	"roots": {"name": "The Root Lamps", "district": 4, "giver": [4, "elder"], "main": true, "stages": [
		{"kind": "points", "count": 3, "goal": "Kindle the three root lamps", "reward": [60, 1, 30],
			"ask": "Three lamps marked the safe ways once. Kindle them, so my gatherers can come home after dark.",
			"wait": "Three lamps. The dark between them is not empty.",
			"thanks": "I can see all three from the hearth."},
		{"kind": "camp", "beast": "The Sawjaw", "pack": {"timber_borer": 1, "bark_skitter": 2}, "goal": "Defeat the Sawjaw", "reward": [100, 2, 60],
			"ask": "Something is sawing through the roots that hold our roofs. Put an end to it.",
			"wait": "You will hear it before you see it.",
			"thanks": "Quiet roots. Sleep at last."}]},
	"rot": {"name": "The Spreading Rot", "district": 5, "giver": [5, "elder"], "main": true, "stages": [
		{"kind": "escort", "who": ["Cutter Elm", "clicker", Color(0.8, 0.6, 0.35)], "guard": {"bark_skitter": 2, "sap_weevil": 1}, "goal": "Bring Cutter Elm home", "reward": [60, 1, 30],
			"ask": "My best cutter went to find where the rot begins. Not back. Fetch Elm.",
			"wait": "Elm is stubborn and slow. Clear the way first.",
			"thanks": "Elm's home, and knows where it starts."},
		{"kind": "camp", "beast": "The Rot Mother", "pack": {"spore_mite": 2, "timber_borer": 1}, "goal": "Burn out the rot at its root", "reward": [100, 2, 60],
			"ask": "A great mite sits on the rot and feeds it. Kill her.",
			"wait": "Go prepared. She does not go alone.",
			"thanks": "Sound wood again. You've earned your place here."}]},
	"lanterncaps": {"name": "Caps for the Healer", "district": 4, "giver": [4, "healer"], "stages": [
		{"kind": "points", "count": 3, "goal": "Gather three blue caps", "reward": [45, 1, 25],
			"ask": "Blue caps, three of them. Not the pink ones. Never the pink ones.",
			"wait": "Blue. If it swells, it was the wrong one.",
			"thanks": "Perfect. Nobody exploded."}]},
	"oldrings": {"name": "Splinter's Rings", "district": 5, "giver": [5, "villager"], "stages": [
		{"kind": "found", "ids": ["land 10", "land 11"], "goal": "See the Split Colossus and the Woodpecker's Post", "reward": [50, 0, 40],
			"ask": "They say one tree was so big it took a year to walk round. Go look at what's left.",
			"wait": "Both of them. I want it confirmed.",
			"thanks": "A year. Well. An afternoon, maybe. Still."}]},
	"carvings": {"name": "The Old Carvings", "district": 0, "giver": [], "stages": [
		{"kind": "points", "count": 1, "near": 1, "goal": "A carving in a puzzle stone points to Wanderer's Stones", "reward": [20, 0, 0], "thanks": "More carving, older. It shows a great cap."},
		{"kind": "points", "count": 1, "near": 4, "goal": "Search beneath Grandmother Cap", "reward": [30, 1, 0], "thanks": "Scratched in the stem: a throne of petals."},
		{"kind": "points", "count": 1, "near": 7, "goal": "Dig before the Petal Throne", "reward": [80, 3, 40], "thanks": "A hoard of the first gardeners, who kept the bloom before you."}]},
}


# ---------------------------------------------------------------- laying out

static func place(land: Dictionary, run_seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("quests %d" % run_seed)
	var taken: Array = []
	for kind in ["landmarks", "clearings", "puzzles", "seeds", "rares"]:
		for one in land.finds[kind]:
			taken.append(one.at)
	for one in land.finds.burrows:
		taken.append_array(one.ends)
	for village in land.towns:
		taken.append(village.goal)
		taken.append_array(village.get("bundles", []))
	var out := {}
	var base: int = land.get("base", 0)
	for id in LIST:
		var def: Dictionary = LIST[id]
		if int(def.district) / 4 != base / 4:
			continue
		var village: Dictionary = Town.of(land, def.district)
		var stages: Array = []
		for k in def.stages.size():
			var stage: Dictionary = def.stages[k]
			var spot := {}
			match stage.kind:
				"points":
					var list: Array = []
					for n in stage.count:
						if stage.has("near"):
							list.append(_spot(land, rng, land.finds.landmarks[stage.near].at, taken, 110.0, 190.0))
						else:
							list.append(_spot(land, rng, village.at, taken, 650.0, 1500.0))
					spot.points = list
				"camp", "escort":
					var p := _spot(land, rng, village.at, taken, 900.0, 1600.0)
					spot.at = p
					var pack: Dictionary = stage.get("pack", stage.get("guard", {}))
					if not pack.is_empty():
						spot.camp = land.camps.size()
						land.camps.append([p.x, p.y, pack, "quest %s %d" % [id, k]])
			stages.append(spot)
		out[id] = stages
	land["quests"] = out


## Open ground within a range of somewhere, clear of every village, site and obstacle.
static func _spot(land: Dictionary, rng: RandomNumberGenerator, from: Vector2, taken: Array, near: float, far: float) -> Vector2:
	var p: Vector2 = from + Vector2(near, 0)
	var room: Vector2 = land.half - Vector2(250, 250)
	for attempt in 3000:
		var stretch := 1.0 if attempt < 900 else 1.5
		p = (from + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(near, far * stretch)).round()
		if absf(p.x) > room.x or absf(p.y) > room.y:
			continue
		if land.towns.any(func(t): return t.at.distance_to(p) < 620.0 and near > 500.0):
			continue
		if attempt < 1800 and taken.any(func(t): return t.distance_to(p) < (260.0 if near > 500.0 else 90.0)):
			continue
		if land.sites.any(func(s): return Rect2(s.at - s.reach, s.reach * 2.0).grow(120.0).has_point(p)):
			continue
		if land.f.any(func(f):
			if f.has("box"):
				return f.box.grow(50.0).has_point(p)
			if f.has("a"):
				return Geometry2D.get_closest_point_to_segment(p, f.a, f.b).distance_to(p) < 50.0
			return f.has("p") and f.p.distance_to(p) < f.get("r", 20.0) + 30.0):
			continue
		break
	taken.append(p)
	return p


# ---------------------------------------------------------------- state

static func of(w: Dictionary, id: String) -> Dictionary:
	return w.get("quest", {}).get(id, {})


static func _keep(w: Dictionary, id: String, q: Dictionary) -> void:
	var all: Dictionary = w.get("quest", {})
	all[id] = q
	w.quest = all


static func chapter(w: Dictionary, id: String) -> int:
	return int(of(w, id).get("s", 0))


static func done(w: Dictionary, id: String) -> bool:
	return of(w, id).get("done", false)


static func restored(w: Dictionary, district: int) -> bool:
	return district < DISTRICT_QUESTS.size() and done(w, DISTRICT_QUESTS[district])


## Whether this story can be taken up yet. A district's story waits on its village's trouble.
static func open(w: Dictionary, id: String) -> bool:
	var def: Dictionary = LIST[id]
	if def.get("main", false):
		return Town.state(w, def.district) >= 2
	if id == "carvings":
		return w.get("found", []).any(func(one): return str(one).begins_with("puzzle "))
	return true


## Camps that belong to a chapter only appear while it is being done.
static func dormant(w: Dictionary, camp: String) -> bool:
	if not camp.begins_with("quest "):
		return false
	var id := camp.get_slice(" ", 1)
	var q := of(w, id)
	return not (q.get("on", false) and not q.get("done", false) and int(q.get("s", 0)) == int(camp.get_slice(" ", 2)))


static func given_by(village: int, role: String) -> Array:
	return LIST.keys().filter(func(id): return not LIST[id].giver.is_empty() and LIST[id].giver[0] == village and LIST[id].giver[1] == role)


static func camp_cleared(land: Dictionary, w: Dictionary, area: String, id: String) -> bool:
	var spot: Dictionary = land.quests[id][chapter(w, id)]
	return not spot.has("camp") or w.cleared.has("%s#%d" % [area, spot.camp])


## Whether what the chapter asked has been done.
static func met(land: Dictionary, w: Dictionary, area: String, id: String) -> bool:
	if not land.quests.has(id):
		return false
	var q := of(w, id)
	var stage: Dictionary = LIST[id].stages[chapter(w, id)]
	match stage.kind:
		"points":
			return q.get("n", []).size() >= int(stage.count)
		"escort":
			return q.get("home", false)
		"camp":
			return camp_cleared(land, w, area, id)
	var have: int = stage.ids.filter(func(one): return w.get("found", []).has(one)).size()
	return have >= int(stage.get("need", stage.ids.size()))


## Where to go next for a quest.
static func target(land: Dictionary, w: Dictionary, area: String, id: String) -> Vector2:
	if not land.quests.has(id):
		return land.start
	var def: Dictionary = LIST[id]
	var home: Vector2 = Town.of(land, def.district if def.giver.is_empty() else def.giver[0]).at
	if done(w, id):
		return home
	var q := of(w, id)
	if not def.giver.is_empty():
		var giver: Vector2 = home + Town.PLACES[def.giver[1]]
		if not q.get("on", false) or met(land, w, area, id):
			return giver
	var s := chapter(w, id)
	var stage: Dictionary = def.stages[s]
	var spot: Dictionary = land.quests[id][s]
	match stage.kind:
		"points":
			for k in spot.points.size():
				if not _has(q.get("n", []), k):
					return spot.points[k]
		"escort":
			if not q.get("with", false):
				return _at(q, spot.at)
			return home
		"camp":
			return spot.at
		"found":
			for one in stage.ids:
				if not w.get("found", []).has(one):
					for list in [land.finds.landmarks, land.finds.seeds]:
						for thing in list:
							if thing.id == one:
								return thing.at
	return home


static func _has(list: Array, k: int) -> bool:  # a saved list comes back as floats
	return list.has(k) or list.has(float(k))


static func _at(q: Dictionary, otherwise: Vector2) -> Vector2:
	var at: Array = q.get("at", [])
	return Vector2(at[0], at[1]) if at.size() == 2 else otherwise


## What the journal and the screen say is left to do.
static func goal_line(land: Dictionary, w: Dictionary, area: String, id: String) -> String:
	var def: Dictionary = LIST[id]
	if done(w, id):
		return "Done."
	if not land.quests.has(id):
		return "Waits in %s." % Regions.LANDS[Regions.home(int(def.district))].name
	var q := of(w, id)
	var stage: Dictionary = def.stages[chapter(w, id)]
	if not def.giver.is_empty() and not q.get("on", false):
		return "Speak to the %s of %s." % [def.giver[1], Town.def_of(def.giver[0]).name]
	if not def.giver.is_empty() and met(land, w, area, id):
		return "Return to %s." % Town.def_of(def.giver[0]).name
	var text: String = stage.goal
	if stage.kind == "points" and int(stage.count) > 1:
		text += " (%d/%d)" % [q.get("n", []).size(), stage.count]
	return text


## Quests worth listing: taken up, finished, or waiting at a village you have visited.
static func journal(w: Dictionary) -> Array:
	return LIST.keys().filter(func(id):
		if not of(w, id).is_empty():
			return true
		if not open(w, id):
			return false
		return LIST[id].giver.is_empty() or w.get("found", []).has("town %d" % LIST[id].giver[0]))


static func accept(w: Dictionary, id: String) -> void:
	var q := of(w, id).duplicate()
	q.s = int(q.get("s", 0))
	q.on = true
	_keep(w, id, q)
	w.tracked = id


## Turns in the chapter and returns its reward. The next one has to be asked for.
static func finish(land: Dictionary, w: Dictionary, area: String, id: String) -> Array:
	if done(w, id) or not of(w, id).get("on", false) or not met(land, w, area, id):
		return []
	var s := chapter(w, id)
	var reward: Array = LIST[id].stages[s].reward
	var q := {"s": s + 1, "on": false}
	if s + 1 >= LIST[id].stages.size():
		q = {"s": s, "on": false, "done": true}
		if w.get("tracked", "") == id:
			w.tracked = ""
			w.guide = []
	_keep(w, id, q)
	return reward


# ---------------------------------------------------------------- playing

static func step(arena, delta: float) -> void:
	if not arena.land_finds():
		return
	var land: Dictionary = arena.area_def()
	var w: Dictionary = arena.world_state()
	var me = arena.me
	# The hidden chain begins by itself.
	if of(w, "carvings").is_empty() and open(w, "carvings"):
		accept(w, "carvings")
		w.tracked = ""
		arena.banner = "Old carvings on the stone... (see your journal)"
		arena.banner_t = 4.0
	for id in LIST:
		var q := of(w, id)
		if not q.get("on", false) or q.get("done", false) or not land.quests.has(id):
			continue
		var s := chapter(w, id)
		var stage: Dictionary = LIST[id].stages[s]
		var spot: Dictionary = land.quests[id][s]
		if stage.kind == "points":
			var reached: Array = q.get("n", [])
			for k in spot.points.size():
				if not _has(reached, k) and me.alive and me.pos.distance_to(spot.points[k]) < NEAR:
					reached.append(k)
					q.n = reached
					arena.say(spot.points[k], "%d of %d" % [reached.size(), stage.count], Color(0.75, 1.0, 0.7))
					Game.sfx("win", me.pos)
					arena.Run.save(arena)
			if LIST[id].giver.is_empty() and met(land, w, arena.area, id):
				var reward := finish(land, w, arena.area, id)
				w.amber = int(w.get("amber", 0)) + int(reward[2])
				arena.reward(reward[0], reward[1])
				arena.banner = stage.thanks
				arena.banner_t = 5.0
				if not done(w, id):
					accept(w, id)
				arena.Run.save(arena)
		elif stage.kind == "escort" and not q.get("home", false):
			_lead(arena, land, w, id, q, stage, spot, delta)
	var tracked: String = w.get("tracked", "")
	if tracked != "" and land.quests.has(tracked) and not done(w, tracked):
		var to := target(land, w, arena.area, tracked)
		w.guide = [to.x, to.y] if me.pos.distance_to(to) > 170.0 else []


## Someone following you home. They cannot be hurt, but they will not walk into a fight.
static func _lead(arena, land: Dictionary, w: Dictionary, id: String, q: Dictionary, stage: Dictionary, spot: Dictionary, delta: float) -> void:
	var at := _at(q, spot.at)
	var me = arena.me
	var home: Vector2 = Town.of(land, LIST[id].district).at
	if not camp_cleared(land, w, arena.area, id):
		return
	if not q.get("with", false):
		if me.alive and me.pos.distance_to(at) < NEAR + 20.0:
			q.with = true
			arena.say(at, "Don't walk too fast!", Color(1.0, 0.95, 0.75))
			arena.banner = "%s is with you. Lead the way to %s." % [stage.who[0], Town.of(land, LIST[id].district).name]
			arena.banner_t = 3.5
		return
	# They retrace your own steps, so no log or ledge can strand them.
	var trail: Array = q.get("trail", [])
	var last: Vector2 = at if trail.is_empty() else Vector2(trail.back()[0], trail.back()[1])
	if me.alive and me.pos.distance_to(last) > 45.0 and trail.size() < 600:
		trail.append([me.pos.x, me.pos.y])
	if me.pos.distance_to(at) <= 75.0:
		trail.clear()
	elif arena.Run.calm(arena):
		var stride := WALK * delta
		while stride > 0.0 and not trail.is_empty():
			var next := Vector2(trail[0][0], trail[0][1])
			var gone := minf(stride, at.distance_to(next))
			at = at.move_toward(next, gone)
			stride -= gone
			if at.distance_to(next) < 1.0:
				trail.pop_front()
	q.trail = trail
	q.at = [at.x, at.y]
	if at.distance_to(home) < Town.RADIUS:
		q.home = true
		arena.banner = "%s is safely home." % stage.who[0]
		arena.banner_t = 3.0
		Game.sfx("win", me.pos)
		arena.Run.save(arena)


## Brought along when the party jumps somewhere (burrows and the map).
static func bring(w: Dictionary, to: Vector2) -> void:
	for id in w.get("quest", {}):
		if w.quest[id].get("with", false) and not w.quest[id].get("home", false):
			w.quest[id].at = [to.x, to.y + 60.0]
			w.quest[id].erase("trail")


# ---------------------------------------------------------------- what is on the ground

## Things to walk to, and what they turn into: [{at, done, district}].
static func marks(land: Dictionary, w: Dictionary) -> Array:
	var out: Array = []
	for id in land.quests:
		var q := of(w, id)
		for s in LIST[id].stages.size():
			if LIST[id].stages[s].kind != "points":
				continue
			var past: bool = done(w, id) or s < int(q.get("s", 0))
			if not past and not (q.get("on", false) and s == int(q.get("s", 0))):
				continue
			var spot: Dictionary = land.quests[id][s]
			for k in spot.points.size():
				out.append({"at": spot.points[k], "done": past or _has(q.get("n", []), k), "district": LIST[id].district})
	return out


## The people out in the world because of a chapter: captives, and those you are leading.
static func wanderers(land: Dictionary, w: Dictionary) -> Array:
	var out: Array = []
	for id in land.quests:
		var q := of(w, id)
		if not q.get("on", false) or q.get("done", false):
			continue
		var s := int(q.get("s", 0))
		var stage: Dictionary = LIST[id].stages[s]
		if stage.kind == "escort":
			out.append({"name": stage.who[0], "model": stage.who[1], "tint": stage.who[2], "at": _at(q, land.quests[id][s].at)})
	return out
