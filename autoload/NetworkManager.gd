
extends Node

signal players_updated
signal guest_left
signal session_ended(message: String)

const PORT = 7000
const MAX_CLIENTS = 1

# Room codes: 8 letters that hold the host's local network address and a
# random key, so every new room gets a different code.
# 0, 1, I and O are left out because they look alike.
const CODE_LETTERS := "23456789ABCDEFGHJKLMNPQRSTUVWXYZ"
const CODE_LENGTH := 8
const CODE_KEYS := 1024
const CODE_MIX := 2654435761
const CODE_MASK := 0x3FFFFFFF
const CODE_NETWORKS: Array[int] = [10, 172, 192, 100]
const VIRTUAL_ADAPTERS: Array[String] = ["virtual", "vethernet", "vmware", "hyper-v",
	"wsl", "docker", "vpn", "hamachi", "radmin", "zerotier", "tailscale", "bluetooth"]

var room_code := ""
var lan_address := ""

var player_name: String = "Player"
var players: Dictionary = {}
var ready_players: Dictionary = {}
var partner_cleared := 0


func _ready():
	print("Network Manager initialized")
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


func host_game() -> Error:
	var peer = ENetMultiplayerPeer.new()
	var error = peer.create_server(PORT, MAX_CLIENTS)

	if error != OK:
		return error

	multiplayer.multiplayer_peer = peer
	players.clear()
	partner_cleared = 0
	ready_players.clear()
	lan_address = find_lan_address()
	room_code = make_room_code(lan_address)
	players[1] = player_name
	players_updated.emit()

	print("Game hosted on port ", PORT, " | code: ", room_code, " | address: ", lan_address)
	return OK


func join_game(address: String, typed_code := "") -> Error:
	var peer = ENetMultiplayerPeer.new()
	var error = peer.create_client(address, PORT)

	if error != OK:
		return error

	players.clear()
	partner_cleared = 0
	ready_players.clear()
	room_code = "" if typed_code.contains(".") else typed_code.strip_edges().to_upper()
	multiplayer.multiplayer_peer = peer

	print("Connecting to ", address)
	return OK


func leave_game():
	for slot in GameManager.guide_users.duplicate():
		GameManager.set_guide(slot, false)
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		multiplayer.multiplayer_peer.close()

	multiplayer.multiplayer_peer = null
	players.clear()
	partner_cleared = 0
	ready_players.clear()
	players_updated.emit()
	print("Disconnected")


func _on_peer_connected(id: int):
	print("Player connected: ", id)


func _on_peer_disconnected(id: int):
	print("Player disconnected: ", id)

	if multiplayer.is_server():
		partner_cleared = 0
		GameManager.set_guide(2, false)
		players.erase(id)
		ready_players.clear()
		players_updated.emit()
		guest_left.emit()


func _on_connected():
	print("Successfully connected to host!")
	register_player.rpc_id(1, player_name, get_tree().current_scene.save.cleared_in_order)


func _on_connection_failed():
	print("Connection failed!")
	leave_game()
	session_ended.emit("Could not connect. Check the code and use the same Wi-Fi.")


func _on_server_disconnected():
	print("Host disconnected!")
	leave_game()
	session_ended.emit("The host left the game.")


# Tell the other player right away when this window is closed.
func _exit_tree() -> void:
	if is_online_game():
		multiplayer.multiplayer_peer.close()


@rpc("any_peer", "call_remote", "reliable")
func register_player(nickname: String, completed: int):
	if not multiplayer.is_server():
		return

	var id = multiplayer.get_remote_sender_id()
	if id == 1 or players.has(id):
		return
	partner_cleared = clampi(completed,0,4)
	players[id] = nickname.strip_edges().left(24)
	ready_players[id] = false
	sync_players.rpc(players)
	_broadcast_ready()


@rpc("authority", "call_remote", "reliable")
func sync_players(updated_players: Dictionary):
	players = updated_players
	players_updated.emit()


func set_player_ready(value: bool):
	if not multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		return

	if multiplayer.is_server():
		ready_players[1] = value
		_broadcast_ready()
	else:
		request_player_ready.rpc_id(1, value)


@rpc("any_peer", "call_remote", "reliable")
func request_player_ready(value: bool):
	if not multiplayer.is_server():
		return

	var id = multiplayer.get_remote_sender_id()

	if not players.has(id):
		return

	ready_players[id] = value
	_broadcast_ready()


func _broadcast_ready():
	sync_ready.rpc(ready_players)
	players_updated.emit()


@rpc("authority", "call_remote", "reliable")
func sync_ready(values: Dictionary):
	ready_players = values
	players_updated.emit()


func all_players_ready() -> bool:
	if players.size() != 2:
		return false

	for id in players:
		if not ready_players.get(id, false):
			return false

	return true
func start_online_game():
	if not multiplayer.is_server():
		return

	if not all_players_ready():
		return

	send_stage_selection()


@rpc("authority", "call_local", "reliable")
func open_stage_selection(book: Dictionary) -> void:
	get_tree().current_scene.show_stage_selection(book)


func send_stage_selection() -> void:
	if multiplayer.is_server():
		var book: Dictionary = get_tree().current_scene.save.campaign()
		book.cleared = mini(book.cleared, partner_cleared)
		open_stage_selection.rpc(book)


func is_online_game() -> bool:
	return multiplayer.multiplayer_peer is ENetMultiplayerPeer


func get_local_player_id() -> int:
	if not is_online_game():
		return 0

	if multiplayer.is_server():
		return 1

	return 2

# Room peer IDs are random. Gameplay slots are always 1 (host) and 2 (guest).
var local_names := {1: "Orange", 2: "Blue"}


func diver_name(slot: int) -> String:
	if is_online_game():
		for peer_id in players:
			if (peer_id == 1) == (slot == 1):
				var nickname := str(players[peer_id]).strip_edges()
				if not nickname.is_empty():
					return nickname.left(20)
		return "Host" if slot == 1 else "Guest"
	return local_names[slot]


func send_ability(slot: int) -> void:
	if not is_online_game():
		GameManager.request_ability(slot)
	elif slot == get_local_player_id():
		if multiplayer.is_server():
			GameManager.request_ability(1)
		else:
			request_network_ability.rpc_id(1, _stage_round)


@rpc("any_peer", "call_remote", "reliable")
func request_network_ability(stage_round: int) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if multiplayer.is_server() and stage_round == _stage_round and sender != 1 and players.has(sender):
		GameManager.request_ability(2)


func send_move(player_id: int, direction: Vector2i) -> void:
	if not is_online_game():
		GameManager.request_move(player_id, direction)
		return

	if player_id != get_local_player_id():
		return

	if multiplayer.is_server():
		GameManager.request_move(1, direction)
	else:
		request_network_move.rpc_id(1, direction)


@rpc("any_peer", "call_remote", "reliable")
func request_network_move(direction: Vector2i) -> void:
	if not multiplayer.is_server():
		return

	var sender := multiplayer.get_remote_sender_id()

	if sender == 1 or not players.has(sender):
		return

	if direction not in Constants.DIRECTIONS:
		return

	GameManager.request_move(2, direction)

var snapshot_timer: float = 0.0

# These two numbers let the guest ignore late snapshots.
var _stage_round := 0      # goes up every time the host opens a stage
var _snapshot_number := 0  # goes up with every snapshot


func _process(delta: float) -> void:
	if not is_online_game():
		return

	if not multiplayer.is_server():
		return

	if not GameManager.is_running():
		return

	snapshot_timer += delta

	if snapshot_timer >= 0.05:
		snapshot_timer = 0.0
		_snapshot_number += 1
		receive_game_snapshot.rpc(_stage_round, _snapshot_number, GameManager.snapshot())


@rpc("authority", "call_remote", "unreliable_ordered")
func receive_game_snapshot(stage_round: int, number: int, data: Dictionary) -> void:
	_apply_newer_snapshot(stage_round, number, data)


# Guest only: skips snapshots from an old attempt or that arrive out of order.
func _apply_newer_snapshot(stage_round: int, number: int, data: Dictionary) -> void:
	if multiplayer.is_server():
		return

	if stage_round != _stage_round or number <= _snapshot_number:
		return

	_snapshot_number = number
	GameManager.apply_network_snapshot(data)


@rpc("authority", "call_local", "reliable")
func show_briefing(stage_id: int) -> void:
	if stage_id in [1, 2, 3, 4] and GameManager.state == GameManager.State.STAGE_SELECTION:
		get_tree().current_scene.show_briefing(stage_id)


func select_online_stage(stage_id: int) -> void:
	if not is_online_game():
		return

	if not multiplayer.is_server():
		return

	if stage_id <= partner_cleared + 1 and get_tree().current_scene.save.can_enter(stage_id):
		load_online_stage.rpc(stage_id, _stage_round + 1)


@rpc("authority", "call_local", "reliable")
func load_online_stage(stage_id: int, stage_round: int) -> void:
	_stage_round = stage_round
	_snapshot_number = 0
	get_tree().current_scene.start_stage(stage_id)


func send_interact(player_id: int) -> void:
	if not is_online_game():
		GameManager.request_interact(player_id)
		return

	if player_id != get_local_player_id():
		return

	if multiplayer.is_server():
		GameManager.request_interact(1)
	else:
		request_network_interact.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func request_network_interact() -> void:
	if not multiplayer.is_server():
		return

	var sender := multiplayer.get_remote_sender_id()

	if sender == 1 or not players.has(sender):
		return

	GameManager.request_interact(2)

func send_final_snapshot() -> void:
	if not is_online_game():
		return

	if not multiplayer.is_server():
		return

	_snapshot_number += 1
	receive_final_snapshot.rpc(_stage_round, _snapshot_number, GameManager.snapshot())


@rpc("authority", "call_remote", "reliable")
func receive_final_snapshot(stage_round: int, number: int, data: Dictionary) -> void:
	_apply_newer_snapshot(stage_round, number, data)


# Round-trip time to the other player in milliseconds, or -1 if unknown.
func get_ping() -> int:
	if not is_online_game():
		return -1

	var peers := multiplayer.get_peers()
	if peers.is_empty():
		return -1

	var enet := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	var link := enet.get_peer(peers[0])
	if link == null:
		return -1

	return int(link.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME))


func send_guide(opened: bool) -> void:
	if not is_online_game() or multiplayer.is_server():
		GameManager.set_guide(get_local_player_id(), opened)
		send_final_snapshot()
	else:
		request_network_guide.rpc_id(1, _stage_round, opened)


@rpc("any_peer", "call_remote", "reliable")
func request_network_guide(stage_round: int, opened: bool) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if multiplayer.is_server() and stage_round == _stage_round and sender != 1 and players.has(sender):
		GameManager.set_guide(2, opened)
		send_final_snapshot()


func send_pause() -> void:
	if not GameManager.guide_users.is_empty():
		return
	if not is_online_game():
		GameManager.toggle_pause()
		return

	if multiplayer.is_server():
		_toggle_online_pause()
	else:
		request_network_pause.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func request_network_pause() -> void:
	if not multiplayer.is_server():
		return

	if not players.has(multiplayer.get_remote_sender_id()):
		return

	_toggle_online_pause()


func _toggle_online_pause() -> void:
	GameManager.toggle_pause()
	send_final_snapshot()


# Turns a local address such as 192.168.1.5 into an 8-letter room code.
# Returns "" if the address cannot be shared as a code.
func make_room_code(address: String) -> String:
	var parts := address.split(".")
	if parts.size() != 4:
		return ""

	var network := CODE_NETWORKS.find(parts[0].to_int())
	if network == -1:
		return ""

	var number := network
	for i in [1, 2, 3]:
		number = number * 256 + parts[i].to_int()

	# Check value: every real code divides by 13, so most typos are caught.
	number *= 16
	number += posmod(-number, 13)

	# The random key scrambles the number and is stored in front of it.
	var key := randi() % CODE_KEYS
	number ^= (key * CODE_MIX) & CODE_MASK
	number |= key << 30

	var code := ""
	for i in CODE_LENGTH:
		code = CODE_LETTERS[number & 31] + code
		number >>= 5
	return code


# Turns a room code back into an address. A typed IP address also works.
# Returns "" if the text is not valid.
func read_room_code(text: String) -> String:
	var code := text.strip_edges().to_upper()
	if code.is_valid_ip_address():
		return code
	if code.length() != CODE_LENGTH:
		return ""

	var number := 0
	for letter in code:
		var value := CODE_LETTERS.find(letter)
		if value == -1:
			return ""
		number = number * 32 + value

	# Read the key, then use it to unscramble the number.
	var key := number >> 30
	number = (number & CODE_MASK) ^ ((key * CODE_MIX) & CODE_MASK)

	if number % 13 != 0:
		return ""

	number >>= 4
	return "%d.%d.%d.%d" % [CODE_NETWORKS[number >> 24],
		(number >> 16) & 255, (number >> 8) & 255, number & 255]


# Finds this PC's Wi-Fi or Ethernet address and avoids virtual adapters.
func find_lan_address() -> String:
	var best := "127.0.0.1"
	var best_score := -100

	for adapter in IP.get_local_interfaces():
		var adapter_name := str(adapter["friendly"]).to_lower()

		for entry in adapter["addresses"]:
			var address := str(entry)
			if address.contains(":") or address.begins_with("127.") or address.begins_with("169.254."):
				continue

			var score := 0
			if adapter_name.contains("wi-fi") or adapter_name.contains("wlan"):
				score += 3
			if address.ends_with(".1"):
				score -= 2
			if not CODE_NETWORKS.has(address.get_slice(".", 0).to_int()):
				score -= 5
			if address.begins_with("192.168.56."):
				score -= 10
			for word in VIRTUAL_ADAPTERS:
				if adapter_name.contains(word):
					score -= 10

			if score > best_score:
				best_score = score
				best = address

	return best
