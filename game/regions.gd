extends RefCounted
## The Great Wilds' regions. Each is one large area with four districts; districts are numbered
## across the regions (First Meadow 0-3, Ancient Woodland 4-7, Midnight Fen 8-11), so ids built from
## them never clash. A new region is one more entry here, its own file and its rows in the tables
## that are indexed by district.

const First = preload("res://firstmeadow.gd")

const AREAS := ["first_meadow", "woodland", "marsh"]
## `count` is the save key for the three tokens that open `den`; `flag` marks its boss beaten.
const LANDS := {
	"first_meadow": {"name": "The First Meadow", "base": 0, "count": "petals", "den": "den", "flag": "boss"},
	"woodland": {"name": "The Ancient Woodland", "base": 4, "count": "heartwood", "den": "rotheart", "flag": "wood_boss"},
	"marsh": {"name": "The Midnight Fen", "base": 8, "count": "moondrops", "den": "drownedmoon", "flag": "fen_boss"},
}
const DISTRICTS := ["Buttercup Vale", "The Honeybanks", "Thistlewood", "Orchid Heights",
	"Rootgate", "The Fallen Reach", "The Fungal Deeps", "The Heartwood",
	"Reedmouth", "The Glimmer Flats", "The Drowned Grove", "Moonfall Reach"]
const PETALS := [Color("ffd554"), Color("ff9058"), Color("b69aff"), Color("ff94bb"),
	Color("9fd66a"), Color("e0a05a"), Color("d87ac8"), Color("7fe0c0"),
	Color("68ffe0"), Color("fff095"), Color("84baff"), Color("ff7596")]


static func wild(area: String) -> bool:
	return area in AREAS


## The region an area belongs to, dens included; "" if it is none of them.
static func of(area: String) -> String:
	for key in LANDS:
		if key == area or LANDS[key].den == area:
			return key
	return ""


static func base(area: String) -> int:
	return LANDS[area].base if LANDS.has(area) else 0


## The region a district (or village) is in.
static func home(district: int) -> String:
	return AREAS[district / 4]


static func district(area: String, at: Vector2) -> int:
	return First.district(at) + base(area)
