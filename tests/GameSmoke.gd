extends Node

const Game := preload("res://gameplay/Game.tscn")
const Save := preload("res://gameplay/SaveManager.gd")
const Patrol := preload("res://gameplay/Shark.gd")
const DT := 1.0 / 60.0
const SUMMARY := "Center/Card/Summary/"
const TEST_SAVE := "user://pearl_quest_role2_smoke.cfg"
var app: Node
var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var missing := Save.new(TEST_SAVE + ".missing")
	missing.load_from_disk()
	_check(missing.volume("effects", 65.0) == 65.0 and missing.best_time(1) == -1.0,
		"missing save starts with defaults")
	var invalid := ConfigFile.new()
	invalid.set_value("settings", "music", "loud")
	invalid.set_value("settings", "motion", 8)
	invalid.set_value("best_seconds", "1", -3.0)
	_check(invalid.save(TEST_SAVE) == OK, "write the isolated test fixture")
	var loaded := Save.new(TEST_SAVE)
	loaded.load_from_disk()
	_check(loaded.volume("music", 55.0) == 55.0 and loaded.motion_enabled(), "invalid settings fall back safely")
	_check(loaded.best_time(1) == -1.0, "invalid completion record ignored")
	loaded.record_clear(1, -5.0)
	loaded.record_clear(1, INF)
	loaded.record_clear(1, NAN)
	_check(loaded.best_time(1) == -1.0, "invalid clear times are rejected")
	loaded.record_clear(1, 60.0)
	loaded.record_clear(1, 70.0)
	loaded.load_from_disk()
	_check(loaded.best_time(1) == 60.0, "a slower clearing time cannot overwrite a best")
	loaded.record_clear(1, 45.0)
	loaded.load_from_disk()
	_check(loaded.best_time(1) == 45.0, "a faster time replaces the saved best")
	# Clear the unit fixture so each stage below must produce its own completion record.
	_check(invalid.save(TEST_SAVE) == OK, "reset the isolated fixture before the full run")
	app = Game.instantiate()
	app.save = Save.new(TEST_SAVE)
	add_child(app)
	GameManager.set_physics_process(false)
	var local := app.get_node("LocalInput")
	local.set_physics_process(false)
	_press("Home/HowTo")
	_check(app.screen.name == "HowToPlay", "How to Play opens")
	_press("Steps/Crew/Menu")
	_press("Home/Settings")
	var volume := app.screen.get_node("Shade/Modal/SettingsPage/Music") as HSlider
	volume.value = 25.0
	loaded.load_from_disk()
	_check(loaded.volume("music", 0.0) == 25.0, "settings saved and loaded from disk")
	_press("Shade/Modal/SettingsPage/Back")
	_press("Home/ExitGame")
	_check(app.screen.get_node("ExitConfirmation").visible, "exit confirmation opens")
	_press("ExitConfirmation/Center/Card/Content/Actions/Stay")
	_press("Home/Play")
	_check(GameManager.state == GameManager.State.LOBBY, "lobby navigation")
	_press("Stage/Column/Card/Form/Choose/Host")
	_check(GameManager.state == GameManager.State.WAITING_ROOM, "local waiting room opens")
	var room := "Stage/Column/Card/Room/"
	var start := app.screen.get_node(room + "StartGame") as Button
	_check(start.disabled, "local ready confirmation required")
	(app.screen.get_node(room + "Ready") as CheckButton).button_pressed = true
	_check(not start.disabled, "Ready enables Start Game")
	_press(room + "StartGame")
	_check(GameManager.state == GameManager.State.STAGE_SELECTION, "stage selection opens")
	for stage_id in range(1, 5):
		_press("Card%d/Open" % stage_id)
		_check(GameManager.current_stage == stage_id and GameManager.is_running(),
			"selector starts stage %d" % stage_id)
		_check(Grid.bounds.size == Vector2i(20, 11), "stage %d map geometry" % stage_id)
		_check(Grid.tile_size == Vector2i(64, 64), "stage %d tile size" % stage_id)
		_check(Grid.pearls.size() == 5, "stage %d has exactly five unique pearls" % stage_id)
		_check(Grid.is_walkable(Grid.exit), "stage %d exit at %s is walkable (type %s)" % [stage_id, Grid.exit, Grid.get_cell_type(Grid.exit)])
		_check(Grid.world_to_grid(Grid.grid_to_world(Grid.exit)) == Grid.exit, "world/grid round-trip")
		_check_tile_map(stage_id)
		if stage_id == 1:
			_check_core_movement(local)
			_check(_go(1, Grid.exit), "a fish can arrive before collecting pearls")
			_check(GameManager.at_exit.is_empty(), "incomplete exit stays locked")
		if stage_id >= 3:
			_check_puzzle()
		if stage_id == 4:
			_check_shark()
		var pearls := Grid.pearls.values()
		for index in pearls.size():
			var id := 1 + index % 2
			_check(_go(id, pearls[index]), "stage %d player %d reaches pearl %d" % [stage_id, id, index + 1])
		_check(GameManager.collected.size() == 5, "shared count has all five pearls")
		_check(Grid.pearls.is_empty(), "collected pearls absent from logical map")
		_check(_go(1, Grid.exit), "first diver reaches beacon")
		_check(GameManager.state == GameManager.State.WAITING_FOR_PARTNER, "stage waits for second diver")
		var time := GameManager.remaining
		_press("Pause")
		GameManager.advance(0.1)
		_check(GameManager.remaining == time, "pausing at the exit freezes the clock")
		_press("Center/Card/Actions/Continue", app.pause_menu)
		_check(GameManager.state == GameManager.State.WAITING_FOR_PARTNER, "resume restores the waiting state")
		GameManager.advance(0.1)
		_check(GameManager.remaining < time, "timer continues while waiting")
		_check((app.screen.get_node("Info/Routes") as Label).text == "Waiting for your partner.", "waiting message")
		# Leaving the active beacon removes the diver from the exit count.
		var next := Grid.get_neighbors(Grid.exit)[0]
		_check(_go(1, next) and GameManager.at_exit.is_empty(), "leaving the exit clears occupancy")
		_check(_go(1, Grid.exit), "first diver returns")
		_check(_go(2, Grid.exit), "second diver reaches beacon")
		_check(GameManager.state == GameManager.State.STAGE_CLEAR, "both divers clear stage %d" % stage_id)
		if GameManager.state != GameManager.State.STAGE_CLEAR:
			print("Failed stage state: ", GameManager.snapshot())
			continue
		await get_tree().process_frame
		_check((app.screen.get_node(SUMMARY + "Stats/Score/Values/Value") as Label).text == "2 / 2", "result displays actual exit count")
		loaded.load_from_disk()
		_check(loaded.best_time(stage_id) >= 0.0, "stage %d best time persisted" % stage_id)
		_press(SUMMARY + "Again")
		_check(GameManager.state == GameManager.State.STAGE_SELECTION, "result returns to selection")
		_check_no_active_dive()

	_press("Card4/Open")
	_check_puzzle()
	_check(_go(1, Vector2i(6, 1)), "collect a pearl before restarting")
	_check(not GameManager.collected.is_empty() and not Grid.gate_cells.values().has(false),
		"restart fixture has changed gate and pearl state")
	_press("Pause")
	var previous_attempt := GameManager.attempt
	_press("Center/Card/Actions/Restart", app.pause_menu)
	_check(GameManager.attempt == previous_attempt + 1, "pause-menu restart begins a new attempt")
	_check_fresh_trench()
	_check(_go(1, Vector2i(6, 1)), "collect a pearl before timing out")
	GameManager.advance(91.0)
	_check(GameManager.state == GameManager.State.GAME_OVER, "expiration triggers Game Over")
	await get_tree().process_frame
	_check((app.screen.get_node(SUMMARY + "SharedTime") as Label).text.ends_with("00:00"), "timeout HUD")
	_check((app.screen.get_node(SUMMARY + "Stats/Count/Values/Value") as Label).text == "1 / 5",
		"Game Over keeps the actual pearl result")
	_press(SUMMARY + "Again")
	_check_fresh_trench()
	_check(JSON.parse_string(JSON.stringify(GameManager.snapshot())) is Dictionary, "snapshot round-trips through JSON")
	_check(AIService.get_gameplay_context() == GameManager.snapshot(), "Role 4 context matches state")
	var state := GameManager.snapshot()
	_check(state.players.size() == 2 and state.gates.size() == 1, "snapshot has both divers and gate")
	_press("Stages")
	_press("Back")
	_check(GameManager.state == GameManager.State.LOBBY, "stage navigation returns to lobby")
	_check_no_active_dive()
	app.stop_audio()
	await get_tree().create_timer(0.15).timeout
	app.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	print("Gameplay smoke suite finished with %d failure(s)." % failures)
	get_tree().quit(0 if failures == 0 else 1)


func _check_core_movement(local: Node) -> void:
	var keys := {&"p1_up": KEY_W, &"p1_down": KEY_S, &"p1_left": KEY_A, &"p1_right": KEY_D,
		&"p2_up": KEY_UP, &"p2_down": KEY_DOWN, &"p2_left": KEY_LEFT, &"p2_right": KEY_RIGHT,
		&"pause_game": KEY_ESCAPE, &"interact": KEY_E}
	for action: StringName in keys:
		var event := InputMap.action_get_events(action)[0] as InputEventKey
		_check(event.physical_keycode == keys[action], "physical binding for %s" % action)
	var first := Grid.players[1]
	var second := Grid.players[2]
	var player := app.screen.get_node("Board/Map/PlayerStarts/Player1") as Marker2D
	_check(player.is_processing(), "live player marker processes visual movement")
	# Drive the shipped Input Map and local controller.
	Input.action_press(&"p1_right")
	Input.action_press(&"p2_right")
	GameManager.local_input_enabled = false
	local._physics_process(DT)
	_check(not GameManager.is_swimming(1) and not GameManager.is_swimming(2),
		"local controller can be disabled for external input")
	GameManager.local_input_enabled = true
	local._physics_process(DT)
	Input.action_release(&"p1_right")
	Input.action_release(&"p2_right")
	_check(GameManager.is_swimming(1) and GameManager.is_swimming(2), "both input controllers accept commands")
	_check(not GameManager.request_move(1, Vector2i.UP), "overlapping command rejected")
	var before := GameManager.player_position(1)
	GameManager.advance(DT)
	_check(GameManager.player_position(1) != before and Grid.players[1] == first, "visual position interpolates between logical cells")
	player._process(DT)
	_check(player.global_position != Grid.grid_to_world(first), "fish visual follows the interpolated position")
	_step()
	_check(Grid.players[1] == first + Vector2i.RIGHT and Grid.players[2] == second + Vector2i.RIGHT, "both fish move independently")
	_check(_go(1, Vector2i(1, 5)), "reach edge for wall check")
	_check(not GameManager.request_move(1, Vector2i.LEFT), "wall blocks movement")
	_check(not Grid.is_inside_grid(Vector2i(-1, 5)) and not Grid.is_walkable(Vector2i(-1, 5)), "bounds reject outside cells")
	_check(not GameManager.request_move(99, Vector2i.RIGHT), "unknown player rejected")
	_check(not GameManager.request_move(1, Vector2i(1, 1)), "diagonal rejected")
	_press("Pause")
	var time := GameManager.remaining
	GameManager.advance(2.0)
	_check(GameManager.state == GameManager.State.PAUSED and time == GameManager.remaining, "pause freezes time")
	_check(not GameManager.request_move(1, Vector2i.RIGHT), "pause blocks input")
	_press("Center/Card/Actions/Continue", app.pause_menu)
	GameManager.advance(1.1)
	_check(GameManager.is_running() and GameManager.remaining < time, "resume restarts clock")
	_check((app.screen.get_node("SharedClock/Time") as Label).text == GameManager.time_text(), "clock label updates")
	var pearl: Vector2i = Grid.pearls.values()[0]
	var nearby := Grid.get_neighbors(pearl)[0]
	_check(_go(1, nearby, pearl) and _go(2, nearby, pearl), "both players swim beside the same pearl")
	var claims: Array[String] = []
	var observe_claim := func(id: String, _player_id: int) -> void: claims.append(id)
	GameManager.pearl_collected.connect(observe_claim)
	_check(GameManager.request_move(1, pearl - nearby), "orange begins pearl pickup")
	_check(GameManager.request_move(2, pearl - nearby), "blue begins pearl pickup in the same tick")
	_step()
	GameManager.pearl_collected.disconnect(observe_claim)
	_check(Grid.players[1] == pearl and Grid.players[2] == pearl, "both arrive at the same pearl cell")
	_check(GameManager.collected.size() == 1 and claims.size() == 1, "simultaneous pickup counts and signals once")
	_check((app.screen.get_node("Info/Target") as Label).text.ends_with("1/5"), "live HUD displays the shared count")


func _check_tile_map(stage_id: int) -> void:
	var seabed := app.screen.get_node("Board/Map/Seabed") as TileMapLayer
	var reef := app.screen.get_node("Board/Map/ReefDetails") as TileMapLayer
	_check(seabed != null and reef != null and seabed.tile_set == reef.tile_set,
		"both original TileMapLayer nodes share the tileset")
	var blocked: Array[Vector2i] = [Vector2i(3, 5), Vector2i(4, 3), Vector2i(6, 5), Vector2i(9, 4)]
	var cell := blocked[stage_id - 1]
	var expected := Constants.Cell.OBSTACLE if stage_id < 3 else Constants.Cell.WALL
	_check(Grid.get_cell_type(cell) == expected and not Grid.is_walkable(cell),
		"stage %d imports visual obstacles into logical collision" % stage_id)
	if stage_id == 1:
		var source := reef.get_cell_source_id(cell)
		var atlas := reef.get_cell_atlas_coords(cell)
		var variant := reef.get_cell_alternative_tile(cell)
		reef.erase_cell(cell)
		_check(reef.get_cell_source_id(cell) == -1 and not Grid.is_walkable(cell),
			"changing a live visual tile cannot bypass logical collision")
		reef.set_cell(cell, source, atlas, variant)


func _check_fresh_trench() -> void:
	_check(GameManager.is_running() and GameManager.remaining == 90.0, "restart restores countdown")
	_check(Grid.players == Grid.starts and Grid.pearls.size() == 5 and GameManager.collected.is_empty(),
		"restart restores fish and pearls")
	_check(GameManager.key_holder == 0 and GameManager.plate_holder == 0 and Grid.key != Constants.NO_CELL,
		"restart restores puzzle")
	_check(Grid.gate_cells.values().has(false) and Grid.enemy == Vector2i(12, 5),
		"restart restores gate and shark")


func _check_no_active_dive() -> void:
	var state := GameManager.snapshot()
	_check(state.stage == 0 and state.remaining == 0.0 and state.duration == 0.0,
		"navigation clears the inactive stage and timer")
	_check(state.players.is_empty() and state.collected.is_empty() and state.at_exit.is_empty()
		and state.gates.is_empty() and state.shark.is_empty() and state.key_holder == 0 and state.plate_holder == 0,
		"navigation clears shared dive data")


func _check_puzzle() -> void:
	var gate: Vector2i = Grid.gate_cells.keys()[0]
	var approach := gate + Vector2i.LEFT
	_check(_go(1, Grid.key), "retrieve authored shell key")
	_check(_go(1, approach), "key holder reaches closed gate")
	_check(not GameManager.request_move(1, Vector2i.RIGHT), "closed gate blocks key holder acting alone")
	_check(_go(2, Grid.plate), "partner reaches the plate")
	_check(not GameManager.request_interact(2), "plate holder cannot substitute for key holder")
	_check(GameManager.request_interact(1), "one at plate and other at gate opens sluice")
	_check(Grid.is_walkable(gate), "gate opens in logical grid")
	_check(_go(2, approach) and Grid.is_walkable(gate), "gate latches after partner leaves plate")


func _check_shark() -> void:
	var previous := GameManager.shark.position
	GameManager.advance(0.1)
	_check(GameManager.shark.position != previous, "shark patrol advances")
	_check(_go(1, Vector2i(10, 5)), "approach the shark crossing")
	while GameManager.shark.heading.x > 0.0 or GameManager.shark.position.x < Grid.grid_to_local(Vector2i(12, 5)).x:
		GameManager.advance(DT)
	var time := GameManager.remaining
	_check(GameManager.request_move(1, Vector2i.RIGHT), "enter patrol lane")
	for i in 380:
		GameManager.advance(DT)
		if Grid.players[1] == Grid.starts[1] and not GameManager.is_swimming(1):
			break
	_check(Grid.players[1] == Grid.starts[1], "shark contact returns affected fish to safe spawn")
	_check(time - GameManager.remaining >= 3.0, "shark applies configured time penalty")
	_check(Grid.players[2] != Grid.starts[2] and not Grid.gate_cells.values().has(false), "shark preserves partner and gate state")


func _go(id: int, destination: Vector2i, avoid: Vector2i = Constants.NO_CELL) -> bool:
	var steps := _route(Grid.players[id], destination, avoid)
	if steps.is_empty():
		return Grid.players[id] == destination
	if GameManager.shark:
		# Find a safe time to take the route using the same authored patrol.
		for frame in 600:
			if _safe_route(Grid.players[id], steps):
				break
			GameManager.advance(DT)
			if frame == 599:
				print("No safe route to ", destination, " from ", Grid.players[id], " using ", steps)
				return false
	for next in steps:
		var cell := Grid.players[id]
		if not GameManager.request_move(id, next - cell):
			return false
		_step()
		if Grid.players[id] != next:
			print("Movement interrupted on the way to ", destination, " at ", next, " fish now ", Grid.players[id])
			return false
	return true


func _route(origin: Vector2i, destination: Vector2i, avoid: Vector2i) -> Array[Vector2i]:
	var parent: Dictionary[Vector2i, Vector2i] = {origin: origin}
	var queue: Array[Vector2i] = [origin]
	var i := 0
	while i < queue.size() and not parent.has(destination):
		var cell := queue[i]
		i += 1
		for neighbor in Grid.get_neighbors(cell):
			if neighbor == avoid:
				continue
			# Use the upper and lower side passages to bypass the long patrol segment.
			if GameManager.shark and neighbor.y == 5 and neighbor.x >= 13 and neighbor.x <= 17:
				continue
			if not parent.has(neighbor):
				parent[neighbor] = cell
				queue.append(neighbor)
	var path: Array[Vector2i] = []
	if parent.has(destination):
		var cell := destination
		while cell != origin:
			path.push_front(cell)
			cell = parent[cell]
	return path


func _safe_route(origin: Vector2i, steps: Array[Vector2i]) -> bool:
	var live := GameManager.shark
	var prediction := Patrol.new(live.points, live.speed, live.radius, live.penalty_seconds)
	prediction.position = live.position
	prediction.target = live.target
	prediction.direction = live.direction
	var from := Grid.grid_to_local(origin)
	for cell in steps:
		var target := Grid.grid_to_local(cell)
		var last := from
		for step in range(1, ceili(Constants.SWIM_SECONDS / DT) + 1):
			var point := from.lerp(target, minf(step * DT / Constants.SWIM_SECONDS, 1.0))
			var shark_before := prediction.position
			prediction.advance(DT)
			if prediction.hits(last, point, shark_before):
				return false
			last = point
		from = target
	return true


func _step() -> void:
	for i in ceili(Constants.SWIM_SECONDS / DT):
		GameManager.advance(DT)


func _press(path: String, root: Node = null) -> void:
	var button := (root if root else app.screen).get_node(path) as BaseButton
	button.pressed.emit()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: " + message)
