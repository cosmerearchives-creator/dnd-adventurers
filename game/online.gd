extends Node
## Online play, PC only (design/online.md). This file is the lobby: one host and up to two friends
## connected over ENet. The host runs the game; friends see the title screen like anyone and only the
## host can start a fight. Nothing here touches the simulation yet. A node named "Online" under main,
## so its RPC path is the same on every machine.

signal changed
signal round_started(info: Dictionary)  # the host began a round: friends, build the arena
signal round_ended(result: String)
signal waiting(text: String)            # the host is choosing things: show this
signal back_to_title                    # the host is at the title screen again
signal snapshot_in(data: Dictionary)
signal draft_in(info: Dictionary)       # the host is racing for a slot: here is what is on offer, for you
signal claims_in(claims: Dictionary, names: Array)  # who has taken what so far
signal picked(peer: int, id: String)    # host: a friend tapped a card
signal prompt_in(info: Dictionary)      # Adventure: the host asks you to choose (a bug, a part, what grows)
signal replied(peer: int, choice: int)  # host: a friend chose
signal acted(peer: int, what: String)   # host: a friend asked for something (to molt)

const PORT := 24680
const MAX_PLAYERS := 3

var mode := "off"        # off, host, joining, client
var status := ""         # a line for the screen: what is going on, or what went wrong
var players: Array = []  # [{id, name}], the host first
var my_id := 1
var settings := {}       # the host's choices, shown to friends
var address := ""        # where friends can reach the host, when UPnP found out
var inputs := {}      # host: each friend's latest {move, turn, curve}
var cast_queue := {}  # host: slots each friend has pressed since the last tick
var keys := {}        # host: which copy of the game each friend is, whatever order they joined in
var _upnp: UPNP = null
var _thread: Thread = null


func _ready() -> void:
	multiplayer.peer_disconnected.connect(_left)
	multiplayer.connected_to_server.connect(_connected)
	multiplayer.connection_failed.connect(func(): leave("Could not connect."))
	multiplayer.server_disconnected.connect(func(): leave("The host left."))


func active() -> bool:
	return mode == "host" or mode == "client"


func is_host() -> bool:
	return mode == "host"


func version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "?"))


func name_of(id: int) -> String:
	for p in players:
		if p.id == id:
			return p.name
	return ""


## This copy of the game's own id, made once and kept in the save. A friend's Adventure run is filed
## under it on the host's side: "Friend 2" is only a seat, and seats go by who joined first.
func my_key() -> String:
	if not Game.data.has("player_id"):
		Game.data["player_id"] = Crypto.new().generate_random_bytes(8).hex_encode()
		Game.save()
	return str(Game.data["player_id"])


## Host: the id a friend's copy of the game sent, "" until it has arrived.
func key_of(id: int) -> String:
	return keys.get(id, "")


## Two copies sharing one save send the same id: the second to arrive is told apart.
func _take_key(id: int, sent: String) -> void:
	if name_of(id) == "" or keys.has(id) or sent == "":
		return
	var key := sent.left(32)
	var n := 2
	while keys.values().has(key):
		key = "%s#%d" % [sent.left(32), n]
		n += 1
	keys[id] = key


## "Host, Friend 2 (you)" for the title screen.
func roster() -> String:
	var out: Array = []
	for p in players:
		out.append(p.name + (" (you)" if p.id == my_id else ""))
	return ", ".join(out)


# ---------------------------------------------------------------- hosting

func host(port: int = PORT) -> bool:
	leave()
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(port, MAX_PLAYERS - 1) != OK:
		status = "Could not open port %d. Is another copy of the game already hosting?" % port
		changed.emit()
		return false
	multiplayer.multiplayer_peer = peer
	mode = "host"
	my_id = 1
	players = [{"id": 1, "name": "Host"}]
	push_settings()
	status = "Hosting on port %d (UDP). Looking for a way in through your router..." % port
	address = ""
	_thread = Thread.new()
	_thread.start(_open_router.bind(port))
	changed.emit()
	return true


## Asks the router to let friends in (UPnP). Runs on a thread: the search takes a couple of seconds.
func _open_router(port: int) -> void:
	var u := UPNP.new()
	var found := ""
	if u.discover(2000, 2, "InternetGatewayDevice") == UPNP.UPNP_RESULT_SUCCESS and u.get_gateway() != null and u.get_gateway().is_valid_gateway():
		if u.add_port_mapping(port, port, "Kickin Chitin", "UDP") == UPNP.UPNP_RESULT_SUCCESS:
			_upnp = u
			found = u.query_external_address()
	_router_done.call_deferred(found, port)


func _router_done(found: String, port: int) -> void:
	if _thread != null:
		_thread.wait_to_finish()
		_thread = null
	if mode != "host":
		return
	if found != "":
		address = "%s:%d" % [found, port]
		status = "Hosting. Friends join at %s" % address
	else:
		status = "Hosting on port %d (UDP). Your router did not open it by itself: forward that port to this PC." % port
	changed.emit()


## The host's choices, copied to every friend's title screen.
func push_settings() -> void:
	if mode != "host":
		return
	settings = {"ai": int(Game.data.get("ai", 1)), "race": bool(Game.data.get("race", true))}
	_lobby.rpc(players, settings)
	changed.emit()


# ---------------------------------------------------------------- joining

func join(where: String) -> bool:
	leave()
	var host_name := where.strip_edges()
	var port := PORT
	if host_name.contains(":"):
		port = int(host_name.get_slice(":", 1))
		host_name = host_name.get_slice(":", 0)
	if host_name == "" or port <= 0:
		status = "Type the host's address, like 203.0.113.5 or 203.0.113.5:24680."
		changed.emit()
		return false
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(host_name, port) != OK:
		status = "Could not connect to %s." % host_name
		changed.emit()
		return false
	multiplayer.multiplayer_peer = peer
	mode = "joining"
	status = "Connecting to %s..." % host_name
	changed.emit()
	return true


func _connected() -> void:
	_hello.rpc_id(1, version())


@rpc("any_peer", "call_remote", "reliable")
func _hello(their_version: String) -> void:
	if mode != "host":
		return
	var id := multiplayer.get_remote_sender_id()
	if their_version != version():
		_refused.rpc_id(id, "The host has version %s and you have %s. Update first." % [version(), their_version])
		return
	if players.size() >= MAX_PLAYERS:
		_refused.rpc_id(id, "The lobby is full.")
		return
	var taken := players.map(func(p): return p.name)
	var n := 2
	while taken.has("Friend %d" % n):
		n += 1
	players.append({"id": id, "name": "Friend %d" % n})
	_lobby.rpc(players, settings)
	status = "%s joined." % name_of(id)
	changed.emit()


@rpc("authority", "call_remote", "reliable")
func _refused(why: String) -> void:
	leave(why)


@rpc("authority", "call_remote", "reliable")
func _lobby(list: Array, their: Dictionary) -> void:
	if mode == "host":
		return
	var arriving := mode == "joining"
	mode = "client"
	my_id = multiplayer.get_unique_id()
	players = list
	settings = their
	status = "In the lobby. The host starts the game."
	if arriving:
		# Sent as a request rather than a new call, so other versions still get the "update first" answer.
		send_act("id:" + my_key())
	changed.emit()


func _left(id: int) -> void:
	if mode != "host":
		return
	var gone := name_of(id)
	players = players.filter(func(p): return p.id != id)
	inputs.erase(id)
	cast_queue.erase(id)
	keys.erase(id)
	_lobby.rpc(players, settings)
	status = "%s left." % gone if gone != "" else status
	changed.emit()


# ---------------------------------------------------------------- a game in progress
# The host sends the story (a round began, ended, it is choosing) and, many times a second, a
# snapshot of the round. A friend sends what its controls say: movement now and then, and each
# press of an ability, which must not be lost.

func send_round(info: Dictionary) -> void:
	if mode == "host" and players.size() > 1:
		_round.rpc(info)


func send_round_to(peer: int, info: Dictionary) -> void:
	if mode == "host":
		_round.rpc_id(peer, info)


func send_end(result: String) -> void:
	if mode == "host" and players.size() > 1:
		_end.rpc(result)


func send_waiting(text: String) -> void:
	if mode == "host" and players.size() > 1:
		_wait.rpc(text)


func send_back() -> void:
	if mode == "host" and players.size() > 1:
		_back.rpc()


## Snapshots go out squeezed: one packet is about 1400 bytes, and a busy round is several times that.
## One friend's view of the race on screen: what is on offer, what they have, what is taken.
func send_draft(peer: int, info: Dictionary) -> void:
	if mode == "host":
		_draft.rpc_id(peer, info)


func send_claims(claims: Dictionary, names: Array) -> void:
	if mode == "host" and players.size() > 1:
		_claims.rpc(claims, names)


func send_pick(id: String) -> void:
	if mode == "client":
		_pick.rpc_id(1, id)


func send_snapshot(data: Dictionary) -> void:
	if mode == "host" and players.size() > 1:
		var raw := var_to_bytes(data)
		_snap.rpc(raw.compress(FileAccess.COMPRESSION_DEFLATE), raw.size())


## A snapshot for one friend only: in a large world each gets what is near them.
func send_snapshot_to(peer: int, data: Dictionary) -> void:
	if mode == "host":
		var raw := var_to_bytes(data)
		_snap.rpc_id(peer, raw.compress(FileAccess.COMPRESSION_DEFLATE), raw.size())


func send_prompt(peer: int, info: Dictionary) -> void:
	if mode == "host":
		_prompt.rpc_id(peer, info)


func send_reply(choice: int) -> void:
	if mode == "client":
		_reply.rpc_id(1, choice)


func send_act(what: String) -> void:
	if mode == "client":
		_act.rpc_id(1, what)


## Round trip to the host in seconds (0 when not a friend).
func rtt() -> float:
	if mode != "client" or multiplayer.multiplayer_peer == null:
		return 0.0
	var p = multiplayer.multiplayer_peer.get_peer(1)
	if p == null:
		return 0.0
	return float(p.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)) / 1000.0


func send_input(move: Vector2, turn: Vector2, curve: float) -> void:
	if mode == "client":
		_ctl.rpc_id(1, move, turn, curve)


func send_cast(slot: int) -> void:
	if mode == "client":
		_cast.rpc_id(1, slot)


@rpc("authority", "call_remote", "reliable")
func _round(info: Dictionary) -> void:
	round_started.emit(info)


@rpc("authority", "call_remote", "reliable")
func _end(result: String) -> void:
	round_ended.emit(result)


@rpc("authority", "call_remote", "reliable")
func _wait(text: String) -> void:
	waiting.emit(text)


@rpc("authority", "call_remote", "reliable")
func _draft(info: Dictionary) -> void:
	draft_in.emit(info)


@rpc("authority", "call_remote", "reliable")
func _claims(claims: Dictionary, names: Array) -> void:
	claims_in.emit(claims, names)


@rpc("any_peer", "call_remote", "reliable")
func _pick(id: String) -> void:
	if mode == "host":
		picked.emit(multiplayer.get_remote_sender_id(), id)


@rpc("authority", "call_remote", "reliable")
func _prompt(info: Dictionary) -> void:
	prompt_in.emit(info)


@rpc("any_peer", "call_remote", "reliable")
func _reply(choice: int) -> void:
	if mode == "host":
		replied.emit(multiplayer.get_remote_sender_id(), choice)


@rpc("any_peer", "call_remote", "reliable")
func _act(what: String) -> void:
	if mode != "host":
		return
	if what.begins_with("id:"):
		_take_key(multiplayer.get_remote_sender_id(), what.substr(3))
		return
	acted.emit(multiplayer.get_remote_sender_id(), what)


@rpc("authority", "call_remote", "reliable")
func _back() -> void:
	back_to_title.emit()


@rpc("authority", "call_remote", "unreliable_ordered")
func _snap(packed: PackedByteArray, size: int) -> void:
	var data = bytes_to_var(packed.decompress(size, FileAccess.COMPRESSION_DEFLATE))
	if data is Dictionary:
		snapshot_in.emit(data)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _ctl(move: Vector2, turn: Vector2, curve: float) -> void:
	if mode == "host":
		inputs[multiplayer.get_remote_sender_id()] = {"move": move, "turn": turn, "curve": curve}


@rpc("any_peer", "call_remote", "reliable")
func _cast(slot: int) -> void:
	if mode != "host":
		return
	var id := multiplayer.get_remote_sender_id()
	if not cast_queue.has(id):
		cast_queue[id] = []
	if cast_queue[id].size() < 8:
		cast_queue[id].append(slot)


# ---------------------------------------------------------------- leaving

## Back to playing offline. `why` is shown on the screen afterwards.
func leave(why: String = "") -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	if _thread != null:
		_thread.wait_to_finish()
		_thread = null
	if _upnp != null:
		_upnp.delete_port_mapping(PORT, "UDP")
		_upnp = null
	var was := mode
	mode = "off"
	players = []
	settings = {}
	inputs = {}
	cast_queue = {}
	keys = {}
	address = ""
	status = why
	if was != "off" or why != "":
		changed.emit()


func _exit_tree() -> void:
	leave()
