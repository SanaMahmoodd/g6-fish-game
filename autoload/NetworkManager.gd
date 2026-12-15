
extends Node

const PORT = 7000
const MAX_CLIENTS = 1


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
		print("Failed to host game: ", error)
		return error

	multiplayer.multiplayer_peer = peer
	print("Game hosted on port ", PORT)
	return OK


func join_game(address: String) -> Error:
	var peer = ENetMultiplayerPeer.new()
	var error = peer.create_client(address, PORT)

	if error != OK:
		print("Failed to join game: ", error)
		return error

	multiplayer.multiplayer_peer = peer
	print("Connecting to ", address)
	return OK


func leave_game():
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		multiplayer.multiplayer_peer.close()

	multiplayer.multiplayer_peer = null
	print("Disconnected")


func _on_peer_connected(id: int):
	print("Player connected: ", id)


func _on_peer_disconnected(id: int):
	print("Player disconnected: ", id)


func _on_connected():
	print("Successfully connected to host!")


func _on_connection_failed():
	print("Connection failed!")
	leave_game()


func _on_server_disconnected():
	print("Host disconnected!")
	leave_game()
