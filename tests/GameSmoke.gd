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
	loaded.record_clear(3, 32.0, 2, 3)
	loaded.load_from_disk()
	_check(not loaded.can_enter(3) and not loaded.can_enter(4), "a later guest result cannot skip a stage")
	loaded.record_clear(1, 54.0, 4, 1)
	loaded.load_from_disk()
	_check(loaded.campaign().scores[0].last == 54.0 and loaded.best_time(1) == 45.0, "last result and best stay distinct")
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
	for stage in [3,4]:
		_check(app.screen.get_node("Steps/Reefs/Stage%d/Route" % stage).text.contains(" E "),
			"gate interaction explained for stage %d" % stage)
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
	_press("Stage/Column/Card/Form/PlayLocally")
	_check(GameManager.state == GameManager.State.WAITING_ROOM, "local waiting room opens")
	var room := "Stage/Column/Card/Room/"
	var start := app.screen.get_node(room + "StartGame") as Button
	_check(start.disabled, "local ready confirmation required")
	(app.screen.get_node(room + "Ready") as CheckButton).button_pressed = true
	_check(not start.disabled, "Ready enables Start Game")
	_press(room + "StartGame")
	_check(GameManager.state == GameManager.State.STAGE_SELECTION, "stage selection opens")
	_check(app.save.cleared_in_order == 0, "new campaign starts with one stage")
	app.select_stage(4)
	app._preview_stage(2)
	_check(app.screen.has_node("Card1/Open") and not GameManager.is_running(), "direct locked launches rejected")
	for stage_id in range(1, 5):
		for candidate in range(1, 5):
			var card := app.screen.get_node("Card%d" % candidate) as Panel
			_check(card.get_node("Open").disabled == (candidate > stage_id), "only the next stage and replays are available")
			_check(card.has_node("Lock") == (candidate > stage_id), "lock follows stage availability")
			_check(card.has_node("Cleared") == (candidate < stage_id), "check appears for cleared stages")
		_press("Card%d/Open" % stage_id)
		_check(app.screen.name == "Briefing" and not GameManager.is_running(), "briefing precedes the live clock")
		_press("Skip")
		_check(GameManager.current_stage == stage_id and GameManager.is_running(),
			"selector starts stage %d" % stage_id)
		_check(Grid.bounds.size == Vector2i(20, 11), "stage %d map geometry" % stage_id)
		_check(Grid.tile_size == Vector2i(64, 64), "stage %d tile size" % stage_id)
		_check(Grid.pearls.size() == 5, "stage %d has exactly five unique pearls" % stage_id)
		_check(Grid.is_walkable(Grid.exit), "stage %d exit at %s is walkable (type %s)" % [stage_id, Grid.exit, Grid.get_cell_type(Grid.exit)])
		_check(Grid.world_to_grid(Grid.grid_to_world(Grid.exit)) == Grid.exit, "world/grid round-trip")
		_check_tile_map(stage_id)
		_check_views()
		_check(GameManager.ability_left == {1: 0.0, 2: 0.0} and GameManager.pearl_owners.is_empty(), "new stage clears personal data")
		for cell in GameManager.tide.vents:
			_check(Grid.is_walkable(cell) and not Grid.pearls.values().has(cell), "vortex is on a clear water lane")
		_check_danger_layout(stage_id)
		if stage_id in [2,3]:
			await _lose_and_retry(stage_id, "hook" if stage_id == 2 else "puffer")
		_check_routes(stage_id)
		if stage_id == 2:
			_check_currents()
		if stage_id == 3:
			_check_key_expiry()
		if stage_id == 1:
			_check_core_movement(local)
			_check_abilities(local)
			_check(_go(1, Grid.exit), "a fish can arrive before collecting pearls")
			_check(GameManager.at_exit.is_empty(), "incomplete exit stays locked")
		if stage_id >= 3:
			_check_puzzle()
		if stage_id == 4:
			var before := GameManager.shark.position
			GameManager.advance(0.1)
			_check(GameManager.shark.position != before, "shark patrol advances")
		if stage_id == 2:
			_check(_go(1, Grid.pearls["Pearl3"]), "reach upper synchronized pearl")
			_check(Grid.pearls.has("Pearl3") and Grid.pearls.has("Pearl4"), "one fish alone cannot score the pair")
			_check(_go(1, Grid.pearls["Pearl4"]), "visit both linked pearls alone")
			_check(Grid.pearls.has("Pearl3") and Grid.pearls.has("Pearl4"), "separate touches cannot collect them")
			_check(_go(2, Grid.pearls["Pearl3"]), "hold two distinct pearls at the same time")
			_check(GameManager.pearl_owners.get("Pearl3")==2 and GameManager.pearl_owners.get("Pearl4")==1, "pair credits both players")
		var pearls := Grid.pearls.values()
		for index in pearls.size():
			var id := 1 + index % 2
			_check(_go(id, pearls[index]), "stage %d player %d reaches pearl %d" % [stage_id, id, index + 1])
		_check(GameManager.collected.size() == 5, "shared count has all five pearls")
		_check(GameManager.personal_count(1) + GameManager.personal_count(2) == 5, "five unique personal credits")
		for slot in [1, 2]:
			_check(app.screen.get_node("Info/P%d/Count" % slot).text == str(GameManager.personal_count(slot)), "live personal count")
		_check(Grid.pearls.is_empty(), "collected pearls absent from logical map")
		_check(_go(1, Grid.exit), "first diver reaches beacon")
		_check(GameManager.state == GameManager.State.WAITING_FOR_PARTNER, "stage waits for second diver")
		var time := GameManager.remaining
		_press("Pause")
		GameManager.advance(0.1)
		_check(GameManager.remaining == time, "pausing at the exit freezes the clock")
		_check(app.pause_menu.visible and app.pause_menu.get_index() > app.screen.get_node("TwinView").get_index(), "pause is above both maps")
		_press("Center/Card/Actions/Continue", app.pause_menu)
		_check(GameManager.state == GameManager.State.WAITING_FOR_PARTNER, "resume restores the waiting state")
		GameManager.advance(0.1)
		_check(GameManager.remaining < time, "timer continues while waiting")
		_check(app.screen.get_node("Info/Crew").text.ends_with("1 / 2"), "arrival updates the shared exit counter")
		_check(app.screen.get_node("TwinView/P2/Exit").text == "1 / 2", "partner sees the exit count")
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
		for slot in [1, 2]:
			_check(app.screen.get_node(SUMMARY + "Crew/P%d/Count" % slot).text == str(GameManager.personal_count(slot)), "results match owner count")
		if stage_id >= 3:
			var opener := GameManager.gate_opener
			_check(opener in [1,2], "gate opener persists")
			var badge := "Opened one gate" if stage_id == 3 else "Unlocked the gate"
			var pad := "Opened one gate" if stage_id == 3 else "Held the switch"
			_check(app.screen.get_node(SUMMARY + "Crew/P%d/Role" % opener).text == badge, "actual key holder credited")
			_check(app.screen.get_node(SUMMARY + "Crew/P%d/Role" % (3-opener)).text == pad, "actual switch holder credited")
		loaded.load_from_disk()
		_check(loaded.best_time(stage_id) >= 0.0, "stage %d best time persisted" % stage_id)
		var saved: Dictionary = loaded.campaign().scores[stage_id - 1]
		_check(loaded.cleared_in_order == stage_id and loaded.can_enter(mini(stage_id+1,4)), "disk progress survives reload")
		_check(saved.orange == GameManager.personal_count(1) and saved.blue == GameManager.personal_count(2), "saved split follows the two fish")
		_press(SUMMARY + "Again")
		_check(app.screen.has_node("Card%d/Latest" % stage_id), "visible saved result")
		_check(GameManager.state == GameManager.State.STAGE_SELECTION, "result returns to selection")
		_check_no_active_dive()

	# Swap tasks and confirm that the result follows actions rather than fish color.
	_press("Card3/Open")
	_press("Skip")
	_check(Grid.gate_cells.size() == 2 and not Grid.gate_cells.values().has(true), "both doors reset")
	_check(_go(1, Grid.plate) and _go(2, Grid.key) and _go(2, Grid.active_gate + Vector2i.LEFT), "blue can hold the key")
	_check(GameManager.can_unlock(2) and GameManager.gate_opener == 0, "no unlock before blue presses E")
	_keypress()
	_check(GameManager.gate_opener == 2 and Grid.gate_cells.values().count(false) == 1, "blue opens only the first gate")
	_check(_go(2, Grid.plate) and _go(1, Grid.key) and _go(1, Grid.active_gate + Vector2i.LEFT), "roles can change between locks")
	_keypress()
	_check(GameManager.gate_opener == 1 and GameManager.gate_owners.values() == [2,1], "players share credit")
	for cell in Grid.pearls.values():
		_check(_go(2, cell), "second player collects a pearl")
	_check(_go(1, Grid.exit) and _go(2, Grid.exit), "clear with roles reversed")
	await get_tree().process_frame
	for id in [1,2]:
		_check(app.screen.get_node(SUMMARY + "Crew/P%d/Role" % id).text == "Opened one gate", "both divers earned gate credit")
	_press(SUMMARY + "Again")
	_press("Card4/Open")
	_press("Skip")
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
	var before_loss: Dictionary = app.save.campaign()
	GameManager.advance(91.0)
	loaded.load_from_disk()
	_check(loaded.campaign() == before_loss, "a loss cannot erase an earlier win")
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
	await _lose_and_retry(4, "shark")
	_check_fresh_trench()
	_press("Pause")
	_press("Center/Card/Actions/AllStages", app.pause_menu)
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


func _check_views() -> void:
	var clock := GameManager.remaining
	var start := Grid.players.duplicate()
	var twin := app.screen.get_node("TwinView") as Control
	for path in ["Info/Strip","Info/HintTag","Info/Routes","TwinView/P1/Route","TwinView/P2/Route","TwinView/P1/Badge","TwinView/P2/Badge"]:
		_check(not app.screen.has_node(path), "no gameplay prompt at " + path)
	_check(app.level.board.canvas_transform == Transform2D.IDENTITY, "stage starts with a steady board")
	_check(twin.visible and not app.screen.get_node("FullView").visible, "local game opens both views")
	_check(twin.get_node("P1/Sea").texture == twin.get_node("P2/Sea").texture, "split views share one board")
	for id in [1, 2]:
		_press("ChangeView")
		_check(app.screen.get_node("FullView").visible and app.screen.get_node("Info/P%d/Tag" % id).visible, "personal view highlights player %d" % id)
		_check(app.screen.get_node("Info/Skill%d" % id).is_visible_in_tree(), "personal skill %d is visible" % id)
		_check(not app.screen.get_node("Info/Skill%d" % (3-id)).visible, "partner skill hidden")
	_press("ChangeView")
	_check(twin.visible and GameManager.remaining == clock and Grid.players == start, "switching view preserves state")


func _check_core_movement(local: Node) -> void:
	var keys := {&"p1_up": KEY_W, &"p1_down": KEY_S, &"p1_left": KEY_A, &"p1_right": KEY_D,
		&"p2_up": KEY_UP, &"p2_down": KEY_DOWN, &"p2_left": KEY_LEFT, &"p2_right": KEY_RIGHT,
		&"pause_game": KEY_ESCAPE, &"interact": KEY_E,
		&"use_ability": KEY_SPACE, &"local_radar": KEY_M}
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
	var blocked: Array[Vector2i] = [Vector2i(3, 5), Vector2i(5, 7), Vector2i(7, 4), Vector2i(9, 4)]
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


func _check_routes(stage_id: int) -> void:
	var bed: TileMapLayer = app.screen.get_node("Board/Map/Seabed")
	var details: TileMapLayer = app.screen.get_node("Board/Map/ReefDetails")
	var grass := 0
	var stones := 0
	for cell in bed.get_used_cells():
		var surface: String = bed.get_cell_tile_data(cell).get_custom_data("surface")
		var detail := details.get_cell_tile_data(cell)
		if surface != "sand":
			_check(not Grid.is_walkable(cell), "rock wall blocks %s" % cell)
		elif detail and detail.get_custom_data("surface") == "pebbles":
			stones += 1
			_check(not Grid.is_walkable(cell), "rock cluster blocks %s" % cell)
		elif detail and detail.get_custom_data("surface") in ["kelp", "sea_grass"]:
			grass += 1
			_check(Grid.is_walkable(cell), "grass leaves channel open at %s" % cell)
		for target in Grid.get_neighbors(cell):
			_check(Grid.can_step(target, cell) and cell.distance_squared_to(target) == 1,
				"movement never cuts a corner or crosses a one-way seam")
	if stage_id == 2:
		_check(stones >= 6 and grass >= 2, "two winding routes through the rocks")
		for cell in [Vector2i(5, 9), Vector2i(16, 6), Vector2i(5, 3)]:
			_check(_go(2, cell), "swim through grass at %s" % cell)
		for start in Grid.starts.values():
			_check(_route(start, Grid.exit).size() >= 30, "no direct shortcut through the middle")
			for pearl in Grid.pearls.values():
				_check(not _route(start, pearl).is_empty(), "both players can reach the pearl at %s" % pearl)
		_check(not Grid.is_walkable(Vector2i(5, 5)) and not Grid.is_walkable(Vector2i(13, 5)),
			"solid middle reefs")
	if stage_id >= 3:
		for start in Grid.starts.values():
			_check(_route(start, Grid.exit).is_empty(), "closed gate cannot be bypassed")
	if stage_id == 3:
		_check(stones >= 4 and grass >= 2 and Grid.gate_cells.size() == 2, "two-lock grotto and stone barriers")
		_check(not Grid.is_walkable(Vector2i(16, 5)), "solid middle of final barrier")
		_check(not app.level.board.get_node("KeyToken2").visible and not app.level.board.get_node("PressurePad2").visible, "second pair inactive")
		_check(_route(Grid.starts[1], Vector2i(13,9)).is_empty(), "second key unreachable before first gate")
	print("Routes verified for stage ", stage_id, " · open grass ", grass, " · in-water stones ", stones)


func _check_abilities(local: Node) -> void:
	_check(GameManager.personal_count(1) + GameManager.personal_count(2) == 1,
		"simultaneous pickup credits exactly one player")
	_check(_go(1, Vector2i(1, 4)), "boost starts next to outer wall")
	for action in [&"use_ability", &"local_radar"]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = true
		local._input(event)
	_check(GameManager.ability_active(1) and GameManager.ability_active(2), "independent local ability keys")
	_check(not GameManager.request_ability(1) and not GameManager.request_ability(2), "no repeated activation")
	_check(not GameManager.request_move(1, Vector2i.LEFT), "boost cannot jump over the bank")
	_check(not GameManager.request_move(1, Vector2i(2, 0)), "boost is never a two-tile jump")
	_check(GameManager.request_move(1, Vector2i.RIGHT), "boost starts a valid step")
	GameManager.advance(Constants.SWIM_SECONDS * 0.5)
	_check(Grid.players[1] == Vector2i(2, 4), "boost completes one step in half the time")
	GameManager.toggle_pause()
	var frozen := GameManager.ability_left.duplicate()
	GameManager.advance(1.1)
	_check(frozen == GameManager.ability_left, "pause freezes ability clocks")
	GameManager.toggle_pause()
	GameManager.advance(3.0 - Constants.SWIM_SECONDS * 0.5 + 0.001)
	_check(not GameManager.ability_active(1) and not GameManager.ability_active(2), "3s powers expire")
	GameManager.advance(14.9)
	_check(not GameManager.request_ability(1), "cooldown blocks early reuse")
	GameManager.advance(0.1)
	_check(GameManager.request_ability(1) and GameManager.ability_uses[1] == 2, "15s cooldown recharges boost")
	_check(_go(1, Vector2i(2, 5)), "approach stone while boosted")
	_check(not GameManager.request_move(1, Vector2i.RIGHT), "boost respects pebbles")
	var saved := GameManager.snapshot()
	var owners := GameManager.pearl_owners.duplicate()
	GameManager.collected.clear()
	GameManager.pearl_owners.clear()
	GameManager.ability_left[1] = 0
	GameManager.apply_network_snapshot(JSON.parse_string(JSON.stringify(saved)))
	_check(owners == GameManager.pearl_owners and GameManager.ability_active(1), "replicate owner and ability data")
	# An invalid interpolation target must not draw a guest fish through a wall.
	saved.players["1"]["target"] = [3, 5]
	saved.players["1"]["move_elapsed"] = 0.1
	GameManager.apply_network_snapshot(saved)
	_check(not GameManager.is_swimming(1), "guest rejects a path into a rock")


func _check_fresh_trench() -> void:
	_check(not app.screen.has_node("TeamHearts") and GameManager.caught == 0, "clean start, no lives system")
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


func _keypress() -> void:
	var key_event := InputEventKey.new()
	key_event.physical_keycode = KEY_E
	key_event.pressed = true
	app.get_node("LocalInput")._input(key_event)


func _check_currents() -> void:
	var vent := Vector2i(5,2)
	var launch := Vector2i(5,1)
	_check(_go(1,launch), "approach a current")
	var tide := GameManager.tide
	while not tide.pulling(vent) or tide.phase(vent) > tide.calm + 0.2:
		GameManager.advance(DT)
	var left := GameManager.remaining
	var was := tide.age
	_press("Pause")
	GameManager.advance(1.2)
	_check(tide.age == was, "pause freezes all currents")
	_press("Center/Card/Actions/Continue",app.pause_menu)
	_check(GameManager.request_move(1,Vector2i.DOWN), "enter red current")
	_step()
	_step()
	_check(tide.hits[1] == 1 and Grid.players[1] == launch, "red current returns fish over the same edge")
	_check(left - GameManager.remaining > 2.3 and left - GameManager.remaining < 2.5, "single two-second penalty")
	_check(not GameManager.request_move(1,Vector2i.DOWN), "no repeated drain from one pulse")
	_check(_go(1,Vector2i(5,3)), "cross safely on green")
	_check(tide.hits[1] == 1, "safe crossing free of penalties")


func _check_key_expiry() -> void:
	var spawn := Grid.key
	_check(_go(1, spawn) and GameManager.key_left > 6.9, "key timer starts on collection")
	_press("Pause")
	var left := GameManager.key_left
	GameManager.advance(2.0)
	_check(GameManager.key_left == left, "pause freezes the key")
	_press("Center/Card/Actions/Continue",app.pause_menu)
	_check(_go(1, Grid.get_neighbors(spawn)[0]), "swim away from key")
	GameManager.advance(7.1)
	_check(Grid.key == spawn and GameManager.key_holder == 0 and app.level.board.get_node("KeyToken").visible, "expired key returns and can be collected again")


func _check_puzzle() -> void:
	var count := 2 if GameManager.current_stage == 3 else 1
	_check(Grid.gate_cells.size() == count, "authored gate count")
	for index in count:
		var gate := Grid.active_gate
		var approach := gate + Vector2i.LEFT
		var opener := 1 + index
		var partner := 3 - opener
		if index == 1:
			_check(GameManager.required_opener() == 2, "other fish must take the second key")
			_check(_go(1, Grid.key) and GameManager.key_holder == 0, "wrong fish cannot take the second key")
		var pad_near := Grid.get_neighbors(Grid.plate)[0]
		_check(_go(partner, pad_near), "partner reaches switch approach")
		_check(_go(opener, Grid.key), "retrieve authored shell key")
		_check(GameManager.key_left > 0 and GameManager.key_left <= GameManager.key_duration(), "key timer initialized")
		_check(_go(opener, approach), "key holder reaches closed gate")
		_check(not GameManager.request_move(opener, Vector2i.RIGHT), "closed gate blocks key holder acting alone")
		_keypress()
		_check(not Grid.is_walkable(gate) and GameManager.key_holder == opener, "E without switch keeps key and door locked")
		_check(_go(partner, Grid.plate), "partner reaches the plate")
		GameManager.advance(0.22)
		_check(not Grid.is_walkable(gate) and GameManager.can_unlock(opener), "both ready still requires E")
		_check(not GameManager.request_interact(partner), "switch holder cannot use key")
		_check(_go(partner, pad_near), "step off plate")
		_keypress()
		_check(not Grid.is_walkable(gate), "leaving the switch cancels readiness")
		_check(_go(partner, Grid.plate), "return to the plate")
		_keypress()
		_check(GameManager.gate_opener == opener and GameManager.key_holder == 0, "E consumes one key")
		_check(not GameManager.request_interact(opener), "one key cannot open both locks")
		_check(Grid.is_walkable(gate) and Grid.gate_cells.values().count(true) == index+1, "individual unlock")
		if index+1 < count:
			_check(_route(approach, Grid.exit).is_empty(), "second gate cannot be bypassed")
			_check(app.level.board.get_node("KeyToken2").visible and app.level.board.get_node("PressurePad2").visible, "second pair activated")
			_check(Grid.key == Vector2i(13,9) and Grid.plate == Vector2i(13,1), "distinct second pair")
		_check(_go(partner, approach) and Grid.is_walkable(gate), "gate latches after partner leaves plate")
		_check(GameManager.snapshot().gates[index].opener == opener, "gate contribution survives synchronization")
	if GameManager.current_stage == 3:
		var path := _route(Vector2i(15, 5), Vector2i(17, 5))
		_check(not path.is_empty() and (Vector2i(16, 2) in path or Vector2i(16, 8) in path),
			"last pearl requires a side passage")
		_check(Grid.active_gate == Constants.NO_CELL and Grid.key == Constants.NO_CELL, "no more locks or keys")


func _check_danger_layout(stage_id: int) -> void:
	var d := GameManager.danger
	_check((stage_id > 1) == (d.hooks.size() > 0), "hook difficulty starts in stage 2")
	_check((stage_id > 2) == (d.puffer_start != Vector2i.ZERO), "puffer difficulty starts in stage 3")
	for hook: Vector2i in d.hooks:
		_check(Grid.is_walkable(hook) and not Grid.starts.values().has(hook) and not Grid.pearls.values().has(hook)
			and hook != Grid.exit and not GameManager.tide.vents.has(hook), "clear hook lane")
		var time := fposmod(-float(d.hooks[hook]),d.cycle)
		var at := Grid.grid_to_local(hook)
		_check(d.contact(at,at,time,time+1.49).is_empty(), "warning is harmless")
		_check(d.contact(at,at,time+1.50,time+1.51).get("kind") == "hook","danger on landing")
		_check(d.contact(at,at,time+3.6,time+3.61).is_empty(),"hook clears")
		_check(d.contact(at-Vector2(0,64),at-Vector2(0,64),time+1.6,time+1.61).is_empty(), "line is harmless")
	if d.puffer_start != Vector2i.ZERO:
		for i in 2:
			var tile := d.puffer_start + Vector2i.RIGHT*i
			_check(Grid.can_step(tile,tile+Vector2i.RIGHT), "puffer path is open water")
		var here := d.puffer_position(0.0)
		_check(d.contact(here,here,0,0.02).is_empty(), "small puffer is safe")


func _lose_and_retry(stage_id: int, cause: String) -> void:
	var won: int = app.save.cleared_in_order
	var d := GameManager.danger
	var slot := 2 if stage_id == 3 else 1
	match cause:
		"hook":
			Grid.players[slot] = Vector2i(7,3)
			GameManager.advance(1.45)
			_check(GameManager.is_running(), "hook shadow does not kill")
			_press("Pause")
			GameManager.advance(0.8)
			_check(is_equal_approx(GameManager.tide.age,1.45), "pausing freezes warning")
			_press("Center/Card/Actions/Continue",app.pause_menu)
			GameManager.advance(0.09)
		"puffer":
			GameManager.advance(d.puff_cycle-1.8)
			Grid.players[slot] = Grid.local_to_grid(d.puffer_position(GameManager.tide.age))
			GameManager.advance(DT)
		"shark":
			Grid.players[slot] = Grid.local_to_grid(GameManager.shark.position)
			GameManager.advance(DT)
	_check(GameManager.state == GameManager.State.GAME_OVER and GameManager.remaining > 75, "one contact ends the team attempt")
	_check(GameManager.cause == cause and GameManager.snapshot().caught == slot, "authoritative victim and reason")
	_check(not GameManager.request_move(3-slot, Vector2i.LEFT), "partner input frozen after fatal contact")
	_check(app.save.cleared_in_order == won, "loss cannot unlock another stage")
	await get_tree().create_timer(1.21).timeout
	var why := str(app.screen.get_node(SUMMARY+"Reason").text)
	_check(why.contains(["","", "hooked", "spikes", "shark"][stage_id]), "result explains the loss")
	_press(SUMMARY + "Again")
	_check(GameManager.current_stage == stage_id and Grid.players == Grid.starts and Grid.pearls.size()==5
		and GameManager.collected.is_empty() and not Grid.gate_cells.values().has(true)
		and GameManager.caught==0 and GameManager.remaining==90.0, "both restart only this stage")


func _hazardous(cell: Vector2i) -> bool:
	var d := GameManager.danger
	return d.hooks.has(cell) or (d.puffer_start != Vector2i.ZERO and cell.y == d.puffer_start.y
		and cell.x >= d.puffer_start.x and cell.x <= d.puffer_start.x + 2)


func _open_window(steps: Array[Vector2i]) -> bool:
	var d := GameManager.danger
	var lead := 0.0
	for tile in steps:
		if not _hazardous(tile):
			break
		for k in 24:
			var t := GameManager.tide.age + lead + k*DT
			if d.hooks.has(tile):
				if d.hook_down(d.hook_phase(tile,t)):
					return false
			elif d.spiky(t):
				return false
		lead += ceili(Constants.SWIM_SECONDS / DT) * DT
	return true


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
		if _hazardous(next):
			for wait in 400:
				if _open_window(steps.slice(steps.find(next))):
					break
				GameManager.advance(DT)
		if GameManager.tide.vents.has(next):
			for wait in 300:
				if GameManager.tide.phase(next) < GameManager.tide.calm - 0.45:
					break
				GameManager.advance(DT)
		var cell := Grid.players[id]
		if GameManager.shark and next.y == 5 and next.x in [11,12] and cell.y != 5:
			var tail: Array[Vector2i] = steps.slice(steps.find(next))
			for wait in 420:
				if _safe_route(cell, tail):
					break
				GameManager.advance(DT)
		if not GameManager.request_move(id, next - cell):
			return false
		_step()
		if Grid.players[id] != next:
			print("Movement interrupted on the way to ", destination, " at ", next, " fish now ", Grid.players[id])
			return false
	return true


func _route(origin: Vector2i, destination: Vector2i, avoid: Vector2i = Constants.NO_CELL) -> Array[Vector2i]:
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
	var prediction := Patrol.new(live.points, live.speed, live.radius)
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
