extends RefCounted
## The Great Wilds' regions. Each is one large area with four districts; districts are numbered
## across the regions (First Meadow 0-3, Ancient Woodland 4-7), so ids built from them never clash.

const First = preload("res://firstmeadow.gd")

const AREAS := ["first_meadow", "woodland"]
const NAMES := {"first_meadow": "The First Meadow", "woodland": "The Ancient Woodland"}
const DISTRICTS := ["Buttercup Vale", "The Honeybanks", "Thistlewood", "Orchid Heights",
	"Rootgate", "The Fallen Reach", "The Fungal Deeps", "The Heartwood"]
const PETALS := [Color("ffd554"), Color("ff9058"), Color("b69aff"), Color("ff94bb"),
	Color("9fd66a"), Color("e0a05a"), Color("d87ac8"), Color("7fe0c0")]


static func wild(area: String) -> bool:
	return area in AREAS


static func base(area: String) -> int:
	return 4 if area == "woodland" else 0


static func district(area: String, at: Vector2) -> int:
	return First.district(at) + base(area)
