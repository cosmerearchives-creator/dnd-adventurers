extends RefCounted
## Moves a 3D bug's whole body: each piece of its model swings from the joint where it meets the rest.
## view3d.gd collects the pieces as it builds a bug, and poses them every frame.

const Data = preload("res://data.gd")


## Remembers a piece and how it rests. `slot` is the part it came from ("head", "gun"... or "" for a wild bug).
static func limb(b: Dictionary, mesh: MeshInstance3D, slot: String) -> void:
	var label := String(mesh.name)
	var kind := slot
	for word in ["Leg", "Wing", "Jaw", "Elytron", "Claw", "Head", "Tail", "Abdomen", "Antenna"]:
		if label.contains(word):
			kind = word.to_lower()
			break
	var box: AABB = mesh.transform * mesh.get_aabb()
	var middle := box.get_center()
	# The joint: the edge of the piece nearest the middle of the bug.
	var joint := Vector3(clampf(0.0, box.position.x, box.end.x), middle.y, clampf(0.0, box.position.z, box.end.z))
	var side := 0.0 if absf(middle.x) < 1.0 else signf(middle.x)
	b.limbs.append({"mesh": mesh, "rest": mesh.transform, "joint": joint, "kind": kind, "slot": slot, "side": side, "at": middle.z})


static func _swing(limb: Dictionary, turn: Vector3, shift := Vector3.ZERO, puff := 1.0) -> void:
	var basis := Basis.from_euler(turn) * Basis.from_scale(Vector3.ONE * puff)
	var joint: Vector3 = limb.joint
	limb.mesh.transform = Transform3D(Basis(), joint + shift) * Transform3D(basis) * Transform3D(Basis(), -joint) * limb.rest


## One frame. Returns how the whole body rides: up and down, roll, and pitch.
static func pose(a, b: Dictionary, delta: float) -> Vector3:
	var walking: bool = a.move != Vector2.ZERO
	b.stride = move_toward(b.stride, 1.0 if walking else 0.0, delta * 6.0)
	var go: float = b.stride
	var own: float = float(a.get_instance_id() % 997) * 0.37  # no two bugs in step
	var t: float = a.anim + own
	var step := t * 16.0
	var still := 1.0 - go
	# A blow: out fast, back more slowly. act_t runs from 0.16 down to nothing.
	var strike: float = sin(PI * clampf(1.0 - a.act_t / 0.16, 0.0, 1.0) * 0.8 + 0.2) if a.act_t > 0.0 else 0.0
	var acting: int = a.act_slot if a.act_t > 0.0 else -1
	var flinch: float = clampf(a.hurt_t / 0.18, 0.0, 1.0)
	var breath := sin(t * 2.4)
	var rush: bool = a.rush_t > 0.0
	for l in b.limbs:
		var side: float = l.side
		match l.kind:
			"leg":
				# Two tripods: one lifts and reaches forward while the other pushes back.
				var front: float = 0.0 if l.at < -5.0 else (PI if l.at < 20.0 else 0.0)
				var phase := step + front + (PI if side > 0.0 else 0.0)
				var lift := maxf(0.0, cos(phase))
				_swing(l, Vector3(0, sin(phase) * 0.3 * go * side, (lift * 0.22 * go - (0.25 if rush else 0.0)) * side))
			"head", "antenna":
				var nod := sin(step * 2.0) * 0.06 * go + sin(t * 1.3) * 0.05 * still
				var look := sin(step) * 0.07 * go + (sin(t * 0.7) + 0.5 * sin(t * 1.9)) * 0.11 * still
				if acting == Data.ULTIMATE:
					nod -= 0.45 * strike
				_swing(l, Vector3(nod + flinch * 0.3, look, sin(step) * 0.04 * go))
			"claw", "jaw":
				# Mirrored pieces: the claws reach in turn as it walks, and open and close while it waits.
				var reach := sin(step + (PI if side > 0.0 else 0.0)) * go
				var gape := (0.07 + 0.07 * sin(t * 2.1 + side)) * still
				var mine: bool = (acting == Data.PRIMARY and l.slot == "gun") or (acting == Data.MELEE and l.slot == "melee") or (l.kind == "jaw" and acting >= 0)
				var hit := strike if mine else 0.0
				if l.kind == "jaw":  # jaws stay in their sockets: they only open wide and snap shut
					var snap: float = 0.0 if a.act_t <= 0.0 or not mine else (0.45 if a.act_t > 0.09 else -0.3)
					_swing(l, Vector3(0, side * (-gape + snap), 0))
				else:
					_swing(l, Vector3(-0.1 * maxf(0.0, reach) - 0.2 * hit, side * (-gape - 0.12 * reach + 0.55 * hit), 0),
						Vector3(0, maxf(0.0, reach) * 2.0, -reach * 3.0 - hit * 9.0))
			"elytron":
				var open: float = 0.06 * go * (0.5 + 0.5 * sin(step * 2.0)) + (0.015 + 0.015 * breath) * still + (0.45 if rush else 0.0)
				_swing(l, Vector3(open * 0.5, side * open, side * open * 0.4))
			"tail", "abdomen", "pack":
				var sway := sin(step) * 0.16 * go + sin(t * 1.1) * 0.05 * still
				var kick := strike if acting == Data.UTILITY else 0.0
				_swing(l, Vector3(sin(step * 2.0) * 0.06 * go + breath * 0.035 * still - kick * 0.35, sway, 0), Vector3.ZERO, 1.0 + breath * 0.025 * still + kick * 0.12)
			"can":
				var bounce := absf(sin(step)) * 2.2 * go + breath * 0.7 * still
				var kick := strike if acting == Data.SECONDARY else 0.0
				_swing(l, Vector3(-kick * 0.4, 0, sin(step) * 0.07 * go), Vector3(0, bounce, kick * 6.0), 1.0 + kick * 0.25 + breath * 0.03)
			"body":
				_swing(l, Vector3(0, -sin(step) * 0.04 * go, 0), Vector3.ZERO, 1.0 + breath * 0.012 * still)
	return Vector3(absf(sin(step)) * 0.035 * go + breath * 0.006 * still,
		sin(step) * 0.055 * go, -0.07 * go - (0.14 if rush else 0.0) + flinch * 0.16 + (0.12 * strike if acting == Data.MELEE else 0.0))
