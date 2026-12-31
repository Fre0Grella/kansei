extends RefCounted
## Races between phones on the same Wi-Fi, without a server. One phone is the host: it answers those that search
## and passes on what each one says. Design: docs/design/online.md#same-wi-fi

signal started(grid: Array[int])
signal heard(id: int, state: PackedFloat64Array)
signal left(id: int)
signal closed ## The host left, or cannot be reached.

enum Message { CAR, PLAYERS, START, STATE }

const Rival := preload("res://sandbox/rival.gd")

const GREETING := "KANSEI 1" # A new number whenever the messages or the state of a car change.
const SEARCH_PORT := 47260
const GAME_PORT := 47261
const HOST := 1
const MOST_PLAYERS := 8
const FORGET := 5000 # Milliseconds without an answer before a game leaves the list.
const NOT_WIFI: Array[String] = ["rmnet", "ccmni", "pdp", "tun", "ppp", "docker"] # Mobile data and tunnels.

var games: Dictionary[int, Dictionary] = {} # Found nearby, by a number that the host draws: address, slot, players, seen.
var players: Dictionary[int, Vector2i] = {} # Car and paint of each one, the player included.
var mine := Vector2i.ZERO # Car and paint.
var peer: ENetMultiplayerPeer # Only in a game.
var search: PacketPeerUDP # Asks for games, or answers those who ask.
var game_number := 0
var round_number := 0 # What is left of the race before is not mixed with this one.
var asked := 254 # Last part of the address asked last.
var networks: Array[String] = []


# ---------- Finding a game ----------

func look_for_games() -> void:
	leave()
	search = PacketPeerUDP.new()
	search.set_broadcast_enabled(true)


## One address at each step, so that a whole network takes about two seconds. The first is 255, which reaches
## everyone at once; the others help where the router drops that one.
func _ask() -> void:
	asked = asked % 255 + 1
	if asked == 255 or networks.is_empty():
		networks = _find_networks()
	for network in networks:
		search.set_dest_address(network + str(asked), SEARCH_PORT)
		search.put_packet(GREETING.to_utf8_buffer())
	while search.get_available_packet_count() > 0:
		var answer: Variant = bytes_to_var(search.get_packet())
		if _fits(answer, [TYPE_INT, TYPE_VECTOR2I, TYPE_INT]) and Rival.is_slot(answer[1]):
			games[answer[0]] = { "address": search.get_packet_ip(), "slot": answer[1], "players": answer[2], "seen": Time.get_ticks_msec() }
	for number: int in games.keys():
		if Time.get_ticks_msec() - games[number].seen > FORGET:
			games.erase(number)


## The first three parts of each address of this phone, also when it is the hotspot of the others.
static func _find_networks() -> Array[String]:
	var found: Array[String] = []
	for link: Dictionary in IP.get_local_interfaces():
		if NOT_WIFI.any(func(name: String) -> bool: return link.name.begins_with(name)):
			continue
		for address: String in link.addresses:
			var parts := address.split(".")
			if parts.size() == 4 and (parts[0] in ["10", "127"] or address.begins_with("192.168.") or parts[0] == "172" and parts[1].to_int() in range(16, 32)):
				var network := address.trim_suffix(parts[3])
				if network not in found:
					found.append(network)
	return found


func _answer() -> void:
	while search.get_available_packet_count() > 0:
		if search.get_packet() == GREETING.to_utf8_buffer():
			search.set_dest_address(search.get_packet_ip(), search.get_packet_port())
			search.put_packet(var_to_bytes([game_number, mine, players.size()]))


# ---------- A game ----------

## False when the phone cannot, for example because another game here is already the host.
func create(slot: Vector2i) -> bool:
	leave()
	mine = slot
	peer = ENetMultiplayerPeer.new()
	search = PacketPeerUDP.new()
	search.set_broadcast_enabled(true) # Without it Android does not hear them.
	if peer.create_server(GAME_PORT, MOST_PLAYERS - 1) != OK or search.bind(SEARCH_PORT) != OK:
		leave()
		return false
	game_number = randi()
	players[HOST] = slot
	peer.peer_connected.connect(_notice_silence)
	peer.peer_disconnected.connect(func(id: int) -> void:
		if players.erase(id):
			_send([Message.PLAYERS, players])
			left.emit(id))
	return true


func join(address: String, slot: Vector2i) -> bool:
	leave()
	mine = slot
	peer = ENetMultiplayerPeer.new()
	if peer.create_client(address, GAME_PORT) != OK:
		leave()
		return false
	peer.peer_connected.connect(func(id: int) -> void:
		_notice_silence(id)
		_send([Message.CAR, mine]))
	return true


func leave() -> void:
	if peer:
		peer.close()
	if search:
		search.close()
	peer = null
	search = null
	players.clear()
	games.clear()


func is_host() -> bool:
	return peer != null and me() == HOST


func me() -> int:
	return peer.get_unique_id()


## A phone that goes away without a word is missed after a few seconds, not half a minute.
func _notice_silence(id: int) -> void:
	peer.get_peer(id).set_timeout(32, 4000, 8000)


## Seconds a message of the host takes to get here.
func delay() -> float:
	return minf(peer.get_peer(HOST).get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME) / 2000.0, 0.1)


## The host starts a race for everyone, with a new grid each time.
func start() -> void:
	var grid := players.keys()
	grid.shuffle()
	round_number += 1
	_send([Message.START, round_number, grid])
	started.emit(grid)


func tell(state: PackedFloat64Array) -> void:
	_send([Message.STATE, round_number, me(), state], MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED)


## To everyone else from the host, but not back to the one it came `from`; to the host from the others.
func _send(message: Array, transfer := MultiplayerPeer.TRANSFER_MODE_RELIABLE, from := HOST) -> void:
	peer.transfer_mode = transfer
	var to: Array[int] = [HOST]
	if is_host():
		to = players.keys().filter(func(id: int) -> bool: return id not in [HOST, from])
	for id in to:
		peer.set_target_peer(id)
		peer.put_packet(var_to_bytes(message))


## Call it at each step.
func poll() -> void:
	if search and peer:
		_answer()
	elif search:
		_ask()
	if peer == null:
		return
	peer.poll()
	while peer and peer.get_available_packet_count() > 0: # A message can end the game.
		var from := peer.get_packet_peer()
		var message: Variant = bytes_to_var(peer.get_packet())
		if message is Array and message:
			_hear(from, message)
	if peer and peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED:
		leave()
		closed.emit()


## Other phones can send anything: what does not fit is dropped.
func _hear(from: int, message: Array) -> void:
	if _fits(message, [TYPE_INT, TYPE_INT, TYPE_INT, TYPE_PACKED_FLOAT64_ARRAY]) and message[0] == Message.STATE:
		if message[1] != round_number:
			return
		var id: int = from if is_host() else message[2]
		if is_host():
			_send([Message.STATE, round_number, id, message[3]], MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED, id)
		heard.emit(id, message[3])
	elif is_host():
		if _fits(message, [TYPE_INT, TYPE_VECTOR2I]) and message[0] == Message.CAR and Rival.is_slot(message[1]):
			players[from] = message[1]
			_send([Message.PLAYERS, players])
	elif _fits(message, [TYPE_INT, TYPE_DICTIONARY]) and message[0] == Message.PLAYERS:
		var before := players.keys()
		players.clear()
		for id: Variant in message[1]:
			if id is int and Rival.is_slot(message[1][id]):
				players[id] = message[1][id]
		for id: int in before:
			if id not in players:
				left.emit(id)
	elif _fits(message, [TYPE_INT, TYPE_INT, TYPE_ARRAY]) and message[0] == Message.START and me() in message[2]:
		round_number = message[1]
		var grid: Array[int] = []
		grid.assign(message[2].filter(func(id: Variant) -> bool: return id is int and id in players))
		started.emit(grid)


static func _fits(message: Variant, types: Array[int]) -> bool:
	return message is Array and message.map(func(part: Variant) -> int: return typeof(part)) == types
