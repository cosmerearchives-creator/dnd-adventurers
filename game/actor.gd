extends RefCounted
## One wizard or monster. Whoever controls it (this device, the computer, and later a friend
## over the network) only writes `move` and `casts`; the arena does the rest.

var kind := "wizard"  # "wizard" or a key of Data.FOES
var team := 0         # 0 players, 1 enemies
var control := "ai"   # "local" or "ai"
var title := ""
var color := Color.WHITE

var pos := Vector2.ZERO
var knock := Vector2.ZERO
var facing := Vector2.RIGHT
var radius := 17.0
var speed := 175.0
var hp := 100.0
var max_hp := 100.0
var resist := 0.0
var alive := true

var spells := ["", "", "", ""]
var levels := [0, 0, 0, 0]
var cds := [0.0, 0.0, 0.0, 0.0]

# Commands for this tick.
var move := Vector2.ZERO
var casts: Array = []  # of [slot, aim point]

# Status timers.
var slow_t := 0.0
var mirror_t := 0.0
var stone_t := 0.0
var rush_t := 0.0
var rush_dir := Vector2.ZERO
var rush_hit := {}
var hurt_t := 0.0
var lava_t := 0.0

# Computer control.
var skill := 0.5
var think_t := 0.0
var strafe := 1.0
var attack_t := 1.0
var windup := 0.0
var anim := 0.0

# Practice range dummies.
var home := Vector2.ZERO
var since_hit := 0.0
