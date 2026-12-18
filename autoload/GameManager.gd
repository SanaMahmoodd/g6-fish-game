extends Node

signal game_state_changed(state: int)
signal player_move_started(player_id: int, direction: Vector2i)
signal player_moved(player_id: int, cell: Vector2i)
signal player_respawned(player_id: int)
signal pearl_collected(pearl_id: String, player_id: int)
signal pearl_count_changed(count: int)
signal ability_used(player_id: int)
signal timer_updated(seconds: int)
signal player_reached_exit(player_id: int)
signal exit_progress_changed(count: int)
signal pressure_plate_activated(player_id: int)
signal key_collected(player_id: int)
signal gate_opened
signal key_expired
signal tide_hit(id: int, cell: Vector2i)
signal stage_completed(stage: int, elapsed: float)
signal game_over(stage: int)

enum State { MAIN_MENU, LOBBY, WAITING_ROOM, STAGE_SELECTION, PLAYING,
	PAUSED, WAITING_FOR_PARTNER, STAGE_CLEAR, GAME_OVER }

const Patrol = preload("res://gameplay/Shark.gd")

var state: State = State.MAIN_MENU
var current_stage := 0
var remaining := 0.0
var duration := 0.0
var danger := preload("res://gameplay/ReefDanger.gd").new()
var cause := ""
var caught := 0
var snag := Constants.NO_CELL
var catch_age := 0.0
var tide := preload("res://gameplay/TideField.gd").new()
var key_left := 0.0
var gate_opener := 0
var gate_owners: Dictionary[Vector2i, int] = {}
var key_holder := 0
var plate_holder := 0
var at_exit: Array[int] = []
var collected: Array[String] = []
# Ownership is recorded once by the host. The team total is still collected.size().
var pearl_owners: Dictionary[String, int] = {}
const ACTIVE_SECONDS := 3.0
const RECHARGE_SECONDS := 15.0
const BOOST_MULTIPLIER := 2.0
var ability_left: Dictionary[int, float] = {1: 0.0, 2: 0.0}
var ability_uses: Dictionary[int, int] = {1: 0, 2: 0}
var shark: Patrol
var attempt := 0
var guide_users: Array[int] = []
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
	guide_users.clear()
	current_stage = 0
	duration = 0.0
	remaining = 0.0
	gate_opener = 0
	gate_owners.clear()
	cause = ""
	caught = 0
	snag = Constants.NO_CELL
	catch_age = 0.0
	danger.setup(0)
	key_left = 0.0
	tide.reset(0)
	key_holder = 0
	plate_holder = 0
	at_exit.clear()
	collected.clear()
	pearl_owners.clear()
	for id in Constants.PLAYER_IDS:
		ability_left[id] = 0.0
		ability_uses[id] = 0
	_moves.clear()
	shark = null
	_display_seconds = -1


## Called after the level controller registers its authored cells.
func begin_stage(stage: int, seconds: float, patrol: Patrol = null) -> void:
	_reset_attempt()
	current_stage = stage
	tide.reset(stage)
	danger.setup(stage)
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


func set_guide(slot: int, opened: bool) -> void:
	if not is_running() and guide_users.is_empty():
		return
	if opened == guide_users.has(slot):
		return
	if opened:
		guide_users.append(slot)
		state = State.PAUSED
	else:
		guide_users.erase(slot)
		if guide_users.is_empty():
			state = State.WAITING_FOR_PARTNER if at_exit.size() == 1 else State.PLAYING
	game_state_changed.emit(state)


func toggle_pause() -> void:
	if not guide_users.is_empty():
		return
	if is_running():
		state = State.PAUSED
	elif state == State.PAUSED:
		state = State.WAITING_FOR_PARTNER if at_exit.size() == 1 else State.PLAYING
	else:
		return
	game_state_changed.emit(state)


func is_swimming(player_id: int) -> bool:
	return _moves.has(player_id)


func personal_count(id: int) -> int:
	return pearl_owners.values().count(id)


func ability_active(id: int) -> bool:
	return ability_left.get(id, 0.0) > RECHARGE_SECONDS


func request_ability(id: int) -> bool:
	if not is_running() or not Grid.players.has(id) or id not in Constants.PLAYER_IDS:
		return false
	if ability_left[id] > 0.0 or (id == 2 and Grid.pearls.is_empty()):
		return false
	ability_left[id] = ACTIVE_SECONDS + RECHARGE_SECONDS
	ability_uses[id] += 1
	ability_used.emit(id)
	return true


func _tick_abilities(delta: float) -> void:
	for id in Constants.PLAYER_IDS:
		var next := ability_left[id] - delta
		ability_left[id] = 0.0 if next < 0.00001 else next


## Returns whether an authoritative four-direction move was accepted.
func request_move(player_id: int, direction: Vector2i) -> bool:
	if not is_running() or not Grid.players.has(player_id) or is_swimming(player_id):
		return false
	if direction not in Constants.DIRECTIONS:
		return false
	var target := Grid.players[player_id] + direction
	if tide.last_hit[player_id] == target and tide.pulling(target):
		return false
	if not Grid.can_step(Grid.players[player_id], target):
		return false
	_moves[player_id] = {"target": target, "elapsed": 0.0}
	player_move_started.emit(player_id, direction)
	_refresh_occupancy()
	return true


func key_duration() -> float:
	return 5.0 if current_stage == 4 else 7.0


func required_opener() -> int:
	# In the grotto the player who held the first pad gets the second key.
	if current_stage == 3 and gate_owners.size() == 1:
		return 3 - gate_opener
	return 0


func _expire_key() -> void:
	key_holder = 0
	key_left = 0.0
	Grid.key = Grid.gate_keys[Grid.active_gate]
	key_expired.emit()


## The keycap and the host's E check use precisely the same conditions.
func can_unlock(player_id: int) -> bool:
	if not is_running() or remaining <= 0 or player_id not in Constants.PLAYER_IDS:
		return false
	if key_left <= 0.0 or key_holder != player_id or plate_holder == 0 or plate_holder == player_id:
		return false
	if is_swimming(plate_holder) or Grid.players.get(plate_holder) != Grid.plate:
		return false
	return (not is_swimming(player_id) and Grid.players.has(player_id)
		and Grid.beside_active_gate(Grid.players[player_id]))


func request_interact(player_id: int) -> bool:
	if not can_unlock(player_id):
		return false
	_open_gate(Grid.active_gate, player_id)
	return true


func _open_gate(cell: Vector2i, opener: int) -> void:
	Grid.gate_cells[cell] = true
	gate_owners[cell] = opener
	gate_opener = opener
	key_left = 0.0
	key_holder = 0
	plate_holder = 0
	Grid.select_next_gate()
	pressure_plate_activated.emit(0)
	gate_opened.emit()


func player_position(player_id: int) -> Vector2:
	var origin := Grid.grid_to_local(Grid.players[player_id])
	if not _moves.has(player_id):
		return origin
	var move := _moves[player_id]
	return origin.lerp(Grid.grid_to_local(move.target),
		clampf(move.elapsed / Constants.SWIM_SECONDS, 0.0, 1.0))


# Integrate elapsed swim time. Boost changes speed, never distance per step.
# Even the last partial boost tick is checked against just one neighboring cell.
func _swim_delta(id: int, delta: float) -> float:
	if id != 1:
		return delta
	var boosted := clampf(ability_left[1] - RECHARGE_SECONDS, 0.0, delta)
	return delta + boosted * (BOOST_MULTIPLIER - 1.0)


func exit_active() -> bool:
	return collected.size() == Constants.PEARLS_REQUIRED and not Grid.gate_cells.values().has(false)


func _process(delta: float) -> void:
	if caught and state == State.GAME_OVER:
		catch_age = minf(catch_age + delta, danger.CATCH_SECONDS)


func catch_lift() -> float:
	return smoothstep(0.12, danger.CATCH_SECONDS, catch_age)


func display_position(id: int) -> Vector2:
	var point := player_position(id)
	if caught == id and cause == "hook":
		var target := Grid.grid_to_local(snag)
		point = point.lerp(target, smoothstep(0.0,0.14,catch_age))
		point.y -= (target.y + 78.0) * catch_lift()
	return point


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

	tide.advance(delta)
	key_left = maxf(0.0, key_left - delta)
	for player_id: int in _moves:
		_moves[player_id].elapsed += _swim_delta(player_id, delta)
	_tick_abilities(delta)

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

	tide.advance(delta)
	if key_holder != 0:
		key_left -= delta
		if key_left <= 0.0:
			_expire_key()

	var orange_delta := _swim_delta(1, delta)
	_tick_abilities(delta)
	var previous_shark := Vector2.ZERO
	if shark:
		previous_shark = shark.position
		shark.advance(delta)
		Grid.enemy = Grid.local_to_grid(shark.position)

	for player_id: int in Grid.players:
		var previous := player_position(player_id)
		if _moves.has(player_id):
			var target: Vector2i = _moves[player_id].target
			if Grid.can_step(Grid.players[player_id], target):
				_moves[player_id].elapsed += orange_delta if player_id == 1 else delta
			else:
				_moves.erase(player_id)
		var current := player_position(player_id)
		var hit := danger.contact(previous,current,tide.age-delta,tide.age)
		if shark and shark.hits(previous, current, previous_shark):
			hit = {"kind":"shark"}
		if not hit.is_empty():
			caught = player_id
			cause = hit.kind
			snag = hit.get("cell", Constants.NO_CELL)
			_finish(false)
			return
		if _moves.has(player_id) and _moves[player_id].elapsed >= Constants.SWIM_SECONDS:
			var cell: Vector2i = _moves[player_id].target
			_moves.erase(player_id)
			if tide.vents.has(cell):
				tide.entry[player_id] = Grid.players[player_id]
			Grid.players[player_id] = cell
			player_moved.emit(player_id, cell)
			_collect_at(cell, player_id)
		var here: Vector2i = Grid.players[player_id]
		if not is_swimming(player_id) and tide.pulling(here) and tide.entry.has(player_id):
			# Return along the same open edge, never through a wall or across the board.
			var back: Vector2i = tide.entry[player_id]
			if Grid.can_step(here, back):
				tide.last_hit[player_id] = here
				tide.hits[player_id] += 1
				_moves[player_id] = {"target": back, "elapsed": 0.0}
				player_move_started.emit(player_id, back - here)
				remaining = maxf(0.0, remaining - tide.LOSS)
				tide_hit.emit(player_id, here)
				_emit_clock()
				if remaining <= 0.0:
					_finish(false)
					return
	_refresh_occupancy()


const TWIN_PEARLS := ["Pearl3", "Pearl4"]


func _award(pearl_id: String, player_id: int) -> void:
	Grid.pearls.erase(pearl_id)
	pearl_owners[pearl_id] = player_id
	collected.append(pearl_id)
	pearl_collected.emit(pearl_id, player_id)
	pearl_count_changed.emit(collected.size())


func _collect_at(cell: Vector2i, player_id: int) -> void:
	for pearl_id: String in Grid.pearls:
		if Grid.pearls[pearl_id] != cell:
			continue
		if current_stage == 2 and pearl_id in TWIN_PEARLS:
			# Both fish must be stationary on separate gold pearls. Either can arrive first.
			var other := 3 - player_id
			var twin: String = TWIN_PEARLS[1 - TWIN_PEARLS.find(pearl_id)]
			if not is_swimming(other) and Grid.pearls.get(twin) == Grid.players[other]:
				_award(twin, other)
				_award(pearl_id, player_id)
		else:
			_award(pearl_id, player_id)
		break
	if Grid.key == cell and required_opener() in [0, player_id]:
		key_left = key_duration()
		Grid.key = Constants.NO_CELL
		key_holder = player_id
		key_collected.emit(player_id)


func _refresh_occupancy() -> void:
	var next_holder := 0
	var next_exit: Array[int] = []
	for player_id: int in Grid.players:
		if is_swimming(player_id):
			continue
		if Grid.players[player_id] == Grid.plate and next_holder == 0 and player_id != required_opener():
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
	if not is_running():
		return
	if not won and caught == 0:
		cause = "timeout"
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
		var record := {"cell": [cell.x, cell.y], "ability_left": ability_left[player_id],
			"ability_uses": ability_uses[player_id], "hits": tide.hits[player_id]}
		if _moves.has(player_id):
			var move := _moves[player_id]
			record["target"] = [move.target.x, move.target.y]
			record["move_elapsed"] = move.elapsed
		players[str(player_id)] = record
	var gates: Array[Dictionary] = []
	for cell: Vector2i in Grid.gate_cells:
		gates.append({"cell": [cell.x, cell.y], "open": Grid.gate_cells[cell],
			"opener": gate_owners.get(cell, 0)})
	var enemy := {}
	if shark:
		enemy = {"cell": [Grid.enemy.x, Grid.enemy.y], "position": [shark.position.x, shark.position.y],
			"heading": [shark.heading.x, shark.heading.y], "target": shark.target, "direction": shark.direction}
	return {"guide_users": guide_users.duplicate(), "attempt": attempt, "stage": current_stage, "state": state, "duration": duration,
		"tide_age": tide.age, "key_left": key_left, "loss": cause, "caught": caught,
		"snag": [snag.x,snag.y],
		"remaining": remaining, "players": players, "collected": collected.duplicate(),
		"pearl_owners": pearl_owners.duplicate(),
		"gate_opener": gate_opener, "key_holder": key_holder, "plate_holder": plate_holder, "gates": gates,
		"exit_active": exit_active(), "at_exit": at_exit.duplicate(), "shark": enemy}

func apply_network_snapshot(data: Dictionary) -> void:
	if int(data["stage"]) != current_stage:
		return

	remaining = float(data["remaining"])
	tide.age = float(data.get("tide_age", 0.0))
	cause = str(data.get("loss",""))
	caught = int(data.get("caught",0))
	var hook: Array = data.get("snag",[-1,-1])
	snag = Vector2i(hook[0],hook[1])

	gate_opener = int(data.get("gate_opener", 0))
	# Open the guest's grid before validating any same-tick gate crossing.
	for gate in data["gates"]:
		var position := Vector2i(gate["cell"][0], gate["cell"][1])
		if Grid.gate_cells.has(position) and not Grid.gate_cells[position] and gate["open"]:
			_open_gate(position, int(gate.get("opener", gate_opener)))

	for id in data["players"]:
		var player_id := int(id)
		if player_id not in Constants.PLAYER_IDS:
			continue
		var record: Dictionary = data["players"][id]
		ability_left[player_id] = float(record.get("ability_left", 0.0))
		var uses := int(record.get("ability_uses", 0))
		var previous_uses := ability_uses[player_id]
		ability_uses[player_id] = uses
		if uses > previous_uses and ability_active(player_id):
			ability_used.emit(player_id)

		var cell := Vector2i(
			record["cell"][0],
			record["cell"][1]
		)

		if not Grid.is_walkable(cell):
			_moves.erase(player_id)
			continue
		var previous_target := Constants.NO_CELL
		if _moves.has(player_id):
			previous_target = _moves[player_id].target

		var hit_count := int(record.get("hits", 0))
		if hit_count > tide.hits[player_id]:
			tide.hits[player_id] = hit_count
			tide_hit.emit(player_id, cell)
		var changed := Grid.players[player_id] != cell
		Grid.players[player_id] = cell
		if changed:
			player_moved.emit(player_id, cell)

		if record.has("target"):
			var target := Vector2i(
				record["target"][0],
				record["target"][1]
			)
			if not Grid.can_step(cell, target):
				_moves.erase(player_id)
				continue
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
			var owner := int(data.get("pearl_owners", {}).get(pearl_id, 0))
			pearl_owners[pearl_id] = owner
			pearl_collected.emit(pearl_id, owner)
			pearl_count_changed.emit(collected.size())

	var new_key_holder := int(data["key_holder"])
	key_left = float(data.get("key_left", 0.0))
	if new_key_holder != 0:
		Grid.key = Constants.NO_CELL
	if new_key_holder != key_holder:
		if new_key_holder == 0 and Grid.active_gate != Constants.NO_CELL:
			_expire_key()
		else:
			key_holder = new_key_holder
			if key_holder != 0:
				key_collected.emit(key_holder)

	var new_plate_holder := int(data["plate_holder"])

	if new_plate_holder != plate_holder:
		plate_holder = new_plate_holder
		pressure_plate_activated.emit(plate_holder)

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

	var users = data.get("guide_users", [])
	if new_state != state or guide_users != users:
		guide_users.assign(users)
		state = new_state as State
		game_state_changed.emit(state)

		if state == State.STAGE_CLEAR:
			stage_completed.emit(
				current_stage, duration - remaining
			)

		elif state == State.GAME_OVER:
			game_over.emit(current_stage)

	_emit_clock()
