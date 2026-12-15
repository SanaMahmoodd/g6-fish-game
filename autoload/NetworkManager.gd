
extends Node

signal players_updated
signal guest_left
signal session_ended(message: String)

const PORT = 7000
const MAX_CLIENTS = 1

var player_name: String = "Player"
var players: Dictionary = {}
var ready_players: Dictionary = {}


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
	ready_players.clear()
	players[1] = player_name
	players_updated.emit()

	print("Game hosted on port ", PORT)
	return OK


func join_game(address: String) -> Error:
	var peer = ENetMultiplayerPeer.new()
	var error = peer.create_client(address, PORT)

	if error != OK:
		return error

	players.clear()
	ready_players.clear()
	multiplayer.multiplayer_peer = peer

	print("Connecting to ", address)
	return OK


func leave_game():
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		multiplayer.multiplayer_peer.close()

	multiplayer.multiplayer_peer = null
	players.clear()
	ready_players.clear()
	players_updated.emit()
	print("Disconnected")


func _on_peer_connected(id: int):
	print("Player connected: ", id)


func _on_peer_disconnected(id: int):
	print("Player disconnected: ", id)

	if multiplayer.is_server():
		players.erase(id)
		ready_players.clear()
		players_updated.emit()
		guest_left.emit()


func _on_connected():
	print("Successfully connected to host!")
	register_player.rpc_id(1, player_name)


func _on_connection_failed():
	print("Connection failed!")
	leave_game()
	session_ended.emit("Could not connect. Check the host's IP address.")


func _on_server_disconnected():
	print("Host disconnected!")
	leave_game()
	session_ended.emit("The host left the game.")


# Tell the other player right away when this window is closed.
func _exit_tree() -> void:
	if is_online_game():
		multiplayer.multiplayer_peer.close()


@rpc("any_peer", "call_remote", "reliable")
func register_player(nickname: String):
	if not multiplayer.is_server():
		return

	var id = multiplayer.get_remote_sender_id()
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

	open_stage_selection.rpc()


@rpc("authority", "call_local", "reliable")
func open_stage_selection():
	get_tree().current_scene.show_stage_selection()
func is_online_game() -> bool:
	return multiplayer.multiplayer_peer is ENetMultiplayerPeer


func get_local_player_id() -> int:
	if not is_online_game():
		return 0

	if multiplayer.is_server():
		return 1

	return 2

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
		receive_game_snapshot.rpc(GameManager.snapshot())


@rpc("authority", "call_remote", "unreliable_ordered")
func receive_game_snapshot(data: Dictionary) -> void:
	if multiplayer.is_server():
		return

	GameManager.apply_network_snapshot(data)

func select_online_stage(stage_id: int) -> void:
	if not is_online_game():
		return

	if not multiplayer.is_server():
		return

	load_online_stage.rpc(stage_id)


@rpc("authority", "call_local", "reliable")
func load_online_stage(stage_id: int) -> void:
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

	receive_final_snapshot.rpc(GameManager.snapshot())


@rpc("authority", "call_remote", "reliable")
func receive_final_snapshot(data: Dictionary) -> void:
	if multiplayer.is_server():
		return

	GameManager.apply_network_snapshot(data)

func send_pause() -> void:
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
