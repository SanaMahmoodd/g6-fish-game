extends Node

signal game_state_changed(state: int)
signal player_move_started(player_id: int, direction: Vector2i)
signal player_moved(player_id: int, cell: Vector2i)
signal player_respawned(player_id: int)
signal pearl_collected(pearl_id: String, player_id: int)
signal pearl_count_changed(count: int)
signal timer_updated(seconds: int)
signal player_reached_exit(player_id: int)
signal exit_progress_changed(count: int)
signal pressure_plate_activated(player_id: int)
signal key_collected(player_id: int)
signal gate_opened
signal stage_completed(stage: int, elapsed: float)
signal game_over(stage: int)

enum State { MAIN_MENU, LOBBY, WAITING_ROOM, STAGE_SELECTION, PLAYING,
	PAUSED, WAITING_FOR_PARTNER, STAGE_CLEAR, GAME_OVER }

const Patrol = preload("res://gameplay/Shark.gd")

var state: State = State.MAIN_MENU
var current_stage := 0
var remaining := 0.0
var duration := 0.0
var key_holder := 0
var plate_holder := 0
var at_exit: Array[int] = []
var collected: Array[String] = []
var shark: Patrol
var attempt := 0
var local_input_enabled := true

var _moves: Dictionary[int, Dictionary] = {}
var _display_seconds := -1


func navigate(next: State) -> void:
	if next not in [State.MAIN_MENU, State.LOBBY, State.WAITING_ROOM, State.STAGE_SELECTION]:
		return
	_reset_attempt()
	state = next
	Grid.reset_grid()
	game_state_changed.emit(state)


func _reset_attempt() -> void:
	current_stage = 0
	duration = 0.0
	remaining = 0.0
	key_holder = 0
	plate_holder = 0
	at_exit.clear()
	collected.clear()
	_moves.clear()
	shark = null
	_display_seconds = -1


## Called after the level controller registers its authored cells.
func begin_stage(stage: int, seconds: float, patrol: Patrol = null) -> void:
	_reset_attempt()
	current_stage = stage
	attempt += 1
	duration = maxf(seconds, 1.0)
	remaining = duration
	shark = patrol
	if shark:
		Grid.enemy = Grid.local_to_grid(shark.position)
	state = State.PLAYING
	game_state_changed.emit(state)
	pearl_count_changed.emit(0)
	exit_progress_changed.emit(0)
	_emit_clock()


func is_running() -> bool:
	return state == State.PLAYING or state == State.WAITING_FOR_PARTNER


func toggle_pause() -> void:
	if is_running():
		state = State.PAUSED
	elif state == State.PAUSED:
		state = State.WAITING_FOR_PARTNER if at_exit.size() == 1 else State.PLAYING
	else:
		return
	game_state_changed.emit(state)


func is_swimming(player_id: int) -> bool:
	return _moves.has(player_id)


## Returns whether an authoritative four-direction move was accepted.
func request_move(player_id: int, direction: Vector2i) -> bool:
	if not is_running() or not Grid.players.has(player_id) or is_swimming(player_id):
		return false
	if direction not in Constants.DIRECTIONS:
		return false
	var target := Grid.players[player_id] + direction
	if Grid.gate_cells.has(target) and not Grid.gate_cells[target]:
		request_interact(player_id)
	if not Grid.is_walkable(target):
		return false
	_moves[player_id] = {"target": target, "elapsed": 0.0}
	player_move_started.emit(player_id, direction)
	_refresh_occupancy()
	return true


## Gate interaction works from any adjoining walkable cell.
func request_interact(player_id: int) -> bool:
	if not is_running() or not Grid.players.has(player_id) or is_swimming(player_id):
		return false
	if key_holder != player_id or plate_holder == 0 or plate_holder == player_id:
		return false
	for gate: Vector2i in Grid.gate_cells:
		var offset := gate - Grid.players[player_id]
		if not Grid.gate_cells[gate] and offset in Constants.DIRECTIONS:
			Grid.gate_cells[gate] = true
			key_holder = 0
			gate_opened.emit()
			_refresh_occupancy()
			return true
	return false


func player_position(player_id: int) -> Vector2:
	var origin := Grid.grid_to_local(Grid.players[player_id])
	if not _moves.has(player_id):
		return origin
	var move := _moves[player_id]
	return origin.lerp(Grid.grid_to_local(move.target),
		clampf(move.elapsed / Constants.SWIM_SECONDS, 0.0, 1.0))


func exit_active() -> bool:
	return collected.size() == Constants.PEARLS_REQUIRED and not Grid.gate_cells.values().has(false)


func _physics_process(delta: float) -> void:
	if NetworkManager.is_online_game() and not multiplayer.is_server():
		_advance_guest_view(delta)
		return

	advance(delta)


# Guest only: keeps fish and shark moving smoothly until the next snapshot.
# The host still decides every real position.
func _advance_guest_view(delta: float) -> void:
	if not is_running():
		return

	for player_id: int in _moves:
		_moves[player_id].elapsed += delta

	if shark:
		shark.advance(delta)


func advance(delta: float) -> void:
	if not is_running() or delta <= 0.0:
		return
	remaining = maxf(remaining - delta, 0.0)
	_emit_clock()
	if remaining <= 0.0:
		_finish(false)
		return

	var previous_shark := Vector2.ZERO
	if shark:
		previous_shark = shark.position
		shark.advance(delta)
		Grid.enemy = Grid.local_to_grid(shark.position)

	for player_id: int in Grid.players:
		var previous := player_position(player_id)
		if _moves.has(player_id):
			_moves[player_id].elapsed += delta
		if shark and shark.hits(previous, player_position(player_id), previous_shark):
			_moves.erase(player_id)
			Grid.players[player_id] = Grid.starts[player_id]
			remaining = maxf(remaining - shark.penalty_seconds, 0.0)
			player_respawned.emit(player_id)
			_emit_clock()
			# Evaluate exit progress after the respawn, including on a fatal penalty.
			_refresh_occupancy()
			if remaining <= 0.0:
				_finish(false)
				return
		elif _moves.has(player_id) and _moves[player_id].elapsed >= Constants.SWIM_SECONDS:
			var cell: Vector2i = _moves[player_id].target
			_moves.erase(player_id)
			Grid.players[player_id] = cell
			player_moved.emit(player_id, cell)
			_collect_at(cell, player_id)
	_refresh_occupancy()


func _collect_at(cell: Vector2i, player_id: int) -> void:
	for pearl_id: String in Grid.pearls:
		if Grid.pearls[pearl_id] == cell:
			# Remove from the authoritative grid before any listener can observe the pickup.
			Grid.pearls.erase(pearl_id)
			collected.append(pearl_id)
			pearl_collected.emit(pearl_id, player_id)
			pearl_count_changed.emit(collected.size())
			break
	if Grid.key == cell:
		Grid.key = Constants.NO_CELL
		key_holder = player_id
		key_collected.emit(player_id)


func _refresh_occupancy() -> void:
	var next_holder := 0
	var next_exit: Array[int] = []
	for player_id: int in Grid.players:
		if is_swimming(player_id):
			continue
		if Grid.players[player_id] == Grid.plate and next_holder == 0:
			next_holder = player_id
		if Grid.players[player_id] == Grid.exit and exit_active():
			next_exit.append(player_id)

	if next_holder != plate_holder:
		plate_holder = next_holder
		pressure_plate_activated.emit(plate_holder)

	if next_exit != at_exit:
		var old_exit := at_exit
		at_exit = next_exit
		for player_id in at_exit:
			if not old_exit.has(player_id):
				player_reached_exit.emit(player_id)
		exit_progress_changed.emit(at_exit.size())
	if remaining <= 0.0:
		return
	if at_exit.size() == Constants.PLAYER_IDS.size():
		_finish(true)
		return
	var next_state := State.WAITING_FOR_PARTNER if at_exit.size() == 1 else State.PLAYING
	if next_state != state:
		state = next_state
		game_state_changed.emit(state)



func _finish(won: bool) -> void:
	state = State.STAGE_CLEAR if won else State.GAME_OVER

	NetworkManager.send_final_snapshot()

	game_state_changed.emit(state)

	if won:
		stage_completed.emit(current_stage, duration - remaining)
	else:
		game_over.emit(current_stage)



func _emit_clock() -> void:
	var seconds := ceili(remaining)
	if seconds != _display_seconds:
		_display_seconds = seconds
		timer_updated.emit(seconds)


func time_text() -> String:
	var seconds := ceili(remaining)
	return "%02d:%02d" % [floori(seconds / 60.0), seconds % 60]


## JSON-safe snapshot. The transport owns ordering, peer authentication and replication.
func snapshot() -> Dictionary:
	var players := {}
	for player_id: int in Grid.players:
		var cell := Grid.players[player_id]
		var record := {"cell": [cell.x, cell.y]}
		if _moves.has(player_id):
			var move := _moves[player_id]
			record["target"] = [move.target.x, move.target.y]
			record["move_elapsed"] = move.elapsed
		players[str(player_id)] = record
	var gates: Array[Dictionary] = []
	for cell: Vector2i in Grid.gate_cells:
		gates.append({"cell": [cell.x, cell.y], "open": Grid.gate_cells[cell]})
	var enemy := {}
	if shark:
		enemy = {"cell": [Grid.enemy.x, Grid.enemy.y], "position": [shark.position.x, shark.position.y],
			"heading": [shark.heading.x, shark.heading.y], "target": shark.target, "direction": shark.direction}
	return {"attempt": attempt, "stage": current_stage, "state": state, "duration": duration,
		"remaining": remaining, "players": players, "collected": collected.duplicate(),
		"key_holder": key_holder, "plate_holder": plate_holder, "gates": gates,
		"exit_active": exit_active(), "at_exit": at_exit.duplicate(), "shark": enemy}

func apply_network_snapshot(data: Dictionary) -> void:
	if int(data["stage"]) != current_stage:
		return

	remaining = float(data["remaining"])

	for id in data["players"]:
		var player_id := int(id)
		var record: Dictionary = data["players"][id]

		var cell := Vector2i(
			record["cell"][0],
			record["cell"][1]
		)

		var previous_target := Constants.NO_CELL
		if _moves.has(player_id):
			previous_target = _moves[player_id].target

		Grid.players[player_id] = cell

		if record.has("target"):
			var target := Vector2i(
				record["target"][0],
				record["target"][1]
			)
			_moves[player_id] = {
				"target": target,
				"elapsed": float(record["move_elapsed"])
			}

			# A new move started, so turn the fish to face it.
			if target != previous_target:
				player_move_started.emit(player_id, target - cell)
		else:
			_moves.erase(player_id)

	for pearl_id in data["collected"]:
		if not collected.has(pearl_id):
			collected.append(pearl_id)
			Grid.pearls.erase(pearl_id)
			pearl_collected.emit(pearl_id, 0)
			pearl_count_changed.emit(collected.size())

	var new_key_holder := int(data["key_holder"])

	if new_key_holder != key_holder:
		key_holder = new_key_holder

		if key_holder != 0:
			Grid.key = Constants.NO_CELL
			key_collected.emit(key_holder)

	var new_plate_holder := int(data["plate_holder"])

	if new_plate_holder != plate_holder:
		plate_holder = new_plate_holder
		pressure_plate_activated.emit(plate_holder)

	for gate in data["gates"]:
		var cell := Vector2i(gate["cell"][0], gate["cell"][1])

		if Grid.gate_cells.has(cell):
			if Grid.gate_cells[cell] != gate["open"]:
				Grid.gate_cells[cell] = gate["open"]

				if gate["open"]:
					gate_opened.emit()

	if shark and not data["shark"].is_empty():
		var shark_data: Dictionary = data["shark"]

		shark.position = Vector2(
			shark_data["position"][0],
			shark_data["position"][1]
		)

		Grid.enemy = Vector2i(
			shark_data["cell"][0],
			shark_data["cell"][1]
		)

		shark.heading = Vector2(
			shark_data["heading"][0],
			shark_data["heading"][1]
		)
		shark.target = int(shark_data["target"])
		shark.direction = int(shark_data["direction"])

	var next_exit: Array[int] = []

	for id in data["at_exit"]:
		next_exit.append(int(id))

	if next_exit != at_exit:
		var old_exit := at_exit.duplicate()
		at_exit = next_exit

		for player_id in at_exit:
			if not old_exit.has(player_id):
				player_reached_exit.emit(player_id)

		exit_progress_changed.emit(at_exit.size())

	var new_state := int(data["state"])

	if new_state != state:
		state = new_state as State
		game_state_changed.emit(state)

		if state == State.STAGE_CLEAR:
			stage_completed.emit(
				current_stage, duration - remaining
			)

		elif state == State.GAME_OVER:
			game_over.emit(current_stage)

	_emit_clock()
