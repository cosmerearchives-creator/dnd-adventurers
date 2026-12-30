extends RefCounted
## One wizard or monster. Whoever controls it (this device, the computer, and later a friend
## over the network) only writes `move`, `curve_in` and `casts`; the arena does the rest.

var kind := "wizard"  # "wizard" or a key of Data.FOES
var team := 0         # 0 players, 1 enemies
var control := "ai"   # "local", "ai" or "net" (a friend over the network)
var net_peer := 0     # the friend driving it, when control is "net"
var run: Dictionary = {}   # Adventure: this player's own run (parts, molts, XP); the host's is the shared one
var drop_left := false    # Adventure, per player: turned the parts down, step away before they are offered again
var spot_left := false
var nid := 0          # online: the same number on the host and on every friend's screen
var net_pos := Vector2.ZERO  # online, on a friend's screen: where the host says it is; it glides there
var title := ""
var color := Color.WHITE
var element := ""
var base := ""       # the bug this one started as; parts without an ability come from it
var act_t := 0.0     # a moment after using an ability, while that body part jabs
var act_slot := -1
var growth := {}     # Adventure: how far each body part has grown by molting (see run.gd)

var pos := Vector2.ZERO
var knock := Vector2.ZERO
var facing := Vector2.RIGHT
var look := Vector2.RIGHT  # the way the body is drawn; turns towards `facing`
var radius := 17.0
var speed := 175.0
var hp := 100.0
var max_hp := 100.0
var resist := 0.0
var power := 1.0   # multiplies the damage this actor deals
var might := 1.0   # the same, from the bug's own parts
var alive := true

var spells := ["", "", "", "", "", "", ""]  # ability ids by slot
var cds := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var levels := [1, 1, 1, 1, 1, 1, 1]  # ability levels by slot

# Commands for this tick.
var move := Vector2.ZERO
var turn_only := Vector2.ZERO   # fine aim (keyboard Ctrl): turn this way without walking
var curve_in := 0.0    # -1, 0 or 1: which way what this wizard attacks with now will bend (counterclockwise, straight, clockwise)
var rush_turn := 0.0   # radians a second the dash in progress bends
var casts: Array = []  # of [slot, aim point]
var casting := -1       # the slot being cast, -1 for none (Data.cast_time)
var cast_left := 0.0
var cast_curve := 0.0   # the bend held when the cast began

# Status timers.
var slow_t := 0.0
var burn_t := 0.0
var burn_dps := 0.0
var burn_acc := 0.0
var burn_from = null
var shield_t := 0.0
var shield_hp := 0.0
# A summoned errand ant: its summoner, how long it has left, and its burrowing away.
var owner = null
var life := 0.0
var burrow_t := 0.0
var struck := false
var done_t := 0.0
# Ant ring (a defensive of circling ants, each with its own health) and the Swarm ultimate.
var ring: Array = []
var ring_t := 0.0
var swarm_t := 0.0
var swarm_acc := 0.0
var swarm_ab := {}
var swarm_pow := 1.0
var relics: Array = []  # worn relics (legacy.gd), the Great Wilds only
var grown := {}        # molts by body part, Adventure's player only (growth.gd)
var force_t := 0.0     # until the right claw can shove double again
var force_open := 0.0
var spare := false     # a second ultimate is ready
var spare_t := -1.0
var crippled := false  # impaired twice over: takes more damage until free
var impair_at := 0.0
var impair_by := ""
var bleed_t := 0.0
var bleed_dps := 0.0
var bleed_acc := 0.0
var festers := false   # its wounds feed each other
var thrown := 0.0      # how hard it was last shoved, for what it hits on the way
var thrown_t := 0.0
var marked_t := 0.0   # marked by a Pincer Snap: ants chase it, and it takes more damage
# Crab: a held-claws counter (windup, then a short perfect window, then the rest of the hold), and a root.
var counter_wind := 0.0
var counter_window := 0.0
var counter_hold := 0.0
var counter_used := false
var counter_ab := {}
var root_t := 0.0
var web_guard := 0.0   # silk maps: cannot be stuck to a web again until this runs out
var wrap_t := 0.0      # spat on by the weaver: helpless, until a blow breaks the web
var grab_spot := Vector2.INF  # where the weaver is about to land on this bug
# Wasp: venom stacks (each hurts over time) and a short untouchable blur.
var cloak_t := 0.0   # the mantis's leaf mimic: foes lose track of it
var venom := 0.0
var venom_t := 0.0
var venom_acc := 0.0
var venom_from = null
var dodge_t := 0.0
var shield_snare := 0.0   # a silk coat roots whoever strikes it
var shield_thorns := 0.0   # what a defensive hurts whoever strikes it for
var aura_t := 0.0
var aura_r := 0.0
var aura_pow := 1.0
var field_t := 0.0
var field_r := 0.0
var field_pow := 1.0
var field_heal := 1.0
var field_tick := 0.0
var rush_t := 0.0
var leap := Vector2.ZERO  # the arc of a leap in progress over hills: how long it lasts, how high it goes
var rush_dir := Vector2.ZERO
var trail_t := 0.0
var trail := ""
var trail_pow := 1.0
var hurt_t := 0.0
var revive_t := 0.0  # Great Wilds co-op: how far a teammate has got with helping this one up
var reborn_t := 0.0  # just out of a spare shell: nothing hurts for a moment
var lava_t := 0.0

# Map effects.
var stun_t := 0.0
var stun_guard := 0.0  # no new stun while this lasts
var haste_t := 0.0
var port_t := 0.0      # just came through a gate
var reveal_t := 0.0    # attacking or being hit shows you up under leaves
var hidden := false
var env_acc := 0.0
var last_pos := Vector2.ZERO
# Getting round obstacles.
var side := 1.0           # which way round to try first
var wanted := false       # tried to walk since the last check
var stuck_check := 0.0
var stuck_from := Vector2.ZERO
var unstick_until := 0.0
var route_until := 0.0  # the route is only thought about a few times a second
var route_way := Vector2.ZERO
var spring_acc := 0.0
# Height.
var level := 0.0       # the ground you last stood on
var safe := Vector2.ZERO
var placed := false    # false after a spawn or a jump across the map: take the new ground as it is
var over_pit := false  # mid-dash over a hole
var lift := 0.0        # how far above the ground you are drawn while dropping
# Wind.
var under := false     # below the ground, out of reach (Mole Cricket, Antlion)
var hop := {}          # thrown by an updraft: from, to, t (works.gd)
var wade := 1.0        # how fast the ground lets you walk: deep ash slows you
var buried := false    # a Tick asleep under the ash (cinders.gd)
var blown := false     # a gale is carrying you: it can sweep you into a pit
var steady := false    # the dash in progress cannot be knocked off course
var rammed: Array = []  # who this roll has already struck
var ram: Dictionary = {}
var guard_t := 0.0     # a hardened shell: less damage, less shove
var guard_taken := 1.0
var guard_shove := 1.0

# Computer control.
var skill := 0.5
var pit_timer := 0.0
var pit_target := 0
var pit_side := 0.0
var think_t := 0.0
var strafe := 1.0
var attack_t := 1.0
# The attack a computer bug is turning to line up, if any.
var aim_slot := -1
var aim_who = null
var aim_error := Vector2.ZERO
var aim_t := 0.0       # how long it keeps trying
var aim_plan := false  # Hard: has this attack's bend been worked out
var aim_bend := 0.0    # -1, 0 or 1: the bend that plan chose
var aim_dir := Vector2.ZERO  # and the way to face for it
var tuned := false     # the difficulty setting has been added to its skill
var windup := 0.0
var anim := 0.0

# Practice range dummies.
var home := Vector2.ZERO
var bred := false  # crawled out of a mound: worth nothing, or you could farm it
var going_home := false  # gave up the chase and is walking back
var roams := false       # walks a beat round its camp while nobody is about
var wary := false        # squares up to you before it attacks
var alert := false
var elite := false
var twists := ["", "", "", "", "", "", ""]  # what cocoons have done to its abilities, by slot (twist.gd)
var echoes: Array = []  # second strikes still to come
var again_t := 0.0      # how long the spare use of a doubled movement lasts
var again_cd := 0.0
var rupture := 0.0      # the strength of the burst when its defensive ends
var mind := {}  # what a boss with moods of its own is up to (orchid.gd)
var seen := Vector2.INF  # where it last saw a foe: it searches there once the foe has hidden
var since_hit := 0.0

# Adventure monsters sleep until someone comes close.
var awake := true
var aggro := 320.0
var camp_slot := -1  # stable within a seeded camp across unload and resume
var camp := ""  # which camp it belongs to, so a cleared one stays cleared


## In the air: lava, pits, cliffs and rocks are nothing to it.
func flies() -> bool:
	return kind in ["emoth", "lacewing", "emperor", "kite_skater", "gust_gnat", "tailwind_midge",
		"nectar_bee", "lantern_fly", "barb_wasp", "balm_wasp", "crown_hornet", "relay_drone"]


func boss() -> bool:
	return kind in ["warden", "orchid", "antlion", "emperor", "cicada", "seamstress", "islander", "ironhorn", "regent", "widowqueen", "falsemoon", "thousandfoot", "matriarch"]
