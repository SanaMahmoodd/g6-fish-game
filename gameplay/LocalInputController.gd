
extends Node

const ACTIONS := [
	[&"p1_up", &"p1_down", &"p1_left", &"p1_right"],
	[&"p2_up", &"p2_down", &"p2_left", &"p2_right"],
]


func is_typing() -> bool:
	return get_viewport().gui_get_focus_owner() is LineEdit


func get_controlled_players() -> Array[int]:
	var player_id := NetworkManager.get_local_player_id()

	if player_id == 0:
		return [1, 2]

	return [player_id]


func _physics_process(_delta: float) -> void:
	if not GameManager.local_input_enabled or not GameManager.is_running():
		return

	if is_typing():
		return

	for player_id in get_controlled_players():
		var action_index := player_id - 1

		if NetworkManager.is_online_game():
			action_index = 0

		for i in Constants.DIRECTIONS.size():
			if Input.is_action_pressed(ACTIONS[action_index][i]):
				NetworkManager.send_move(player_id, Constants.DIRECTIONS[i])
				break


func _input(event: InputEvent) -> void:
	if not GameManager.local_input_enabled:
		return

	if is_typing():
		return

	if (GameManager.is_running() or GameManager.state == GameManager.State.PAUSED
		) and event.is_action_pressed(&"pause_game"):
		NetworkManager.send_pause()
		get_viewport().set_input_as_handled()

	elif GameManager.is_running() and event.is_action_pressed(&"interact"):
		for player_id in get_controlled_players():
			NetworkManager.send_interact(player_id)
		get_viewport().set_input_as_handled()

	elif GameManager.is_running():
		for actions in ACTIONS:
			for action in actions:
				if event.is_action(action):
					get_viewport().set_input_as_handled()
					return
