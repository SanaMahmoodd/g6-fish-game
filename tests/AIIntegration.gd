extends Node

# Frozen simulation, real autoloads, model, signals and UI. Pass -- quick for contention tests.
var failures := 0
var delivered := 0

func check(label: String, ok: bool) -> void:
	print("CHECK ", label, " ", ok)
	if not ok:
		failures += 1

func stage(number: int, count := 0, opened := 0) -> void:
	Grid.reset_grid()
	Grid.players.assign({1: Vector2i.ZERO, 2: Vector2i.ONE})
	GameManager.begin_stage(number, 90)
	GameManager.remaining = 52
	for i in 5:
		var pearl := "Pearl%d" % i
		if i < count:
			GameManager.collected.append(pearl)
			GameManager.pearl_owners[pearl] = 1 + i % 2
		else:
			Grid.pearls[pearl] = Vector2i(i, 3)
	for i in [0, 0, 0, 2, 1][number]:
		var cell := Vector2i(i, 5)
		Grid.gate_cells[cell] = i < opened
		Grid.gate_keys[cell] = Vector2i(i, 6)
		if i < opened:
			GameManager.gate_owners[cell] = i + 1
			GameManager.gate_opener = i + 1
		else:
			Grid.active_gate = cell
	OceanEvents.pending_event.clear()

func run_case(label: String, question := "") -> void:
	while AIService.is_busy:
		await get_tree().process_frame
	var before := delivered
	var start := Time.get_ticks_msec()
	print("CASE ", label, " ", question)
	if question.is_empty():
		var event = OceanEvents.pending_event.duplicate(true)
		OceanEvents.pending_event.clear()
		check(label + " valid", OceanEvents._event_is_valid(event))
		await OceanEvents._generate_message(event)
		check(label + " delivered", delivered == before + 1)
	else:
		AIService.last_player_request_time = -AIService.RATE_LIMIT_MS
		await AIService.ask(question)
		check(label + " answered", not AIService.last_response.is_empty())
	var m = str(AIService.last_response.get("message", "")).to_lower().replace("-", " ").replace("five", "5").replace("seven", "7")
	if label.begins_with("gate") or label.begins_with("roles") or label in ["next", "live", "swap", "key", "orange_live", "orange_key"]:
		var duration = GameManager.key_duration()
		check(label + " instructions", "plate" in m and "key" in m and "gate" in m and "pearl" not in m
			and "both" not in m and "%d second" % duration in m and "%d second" % (12 - duration) not in m
			and RegEx.create_from_string("press(es|ing)? e\\b").search_all(m).size() == 1)
		var holder = GameManager.required_opener() if GameManager.required_opener() else GameManager.key_holder
		if holder:
			var key = "orange" if holder == 1 else "blue"
			var plate = "blue" if holder == 1 else "orange"
			check(label + " assigned actions", m.find(key) >= 0 and m.find(plate) >= 0
				and m.rfind(key, m.find("key")) > m.rfind(plate, m.find("key"))
				and m.rfind(key, m.find("press", m.find("key"))) > m.rfind(plate, m.find("press", m.find("key")))
				and m.rfind(plate, m.find("plate")) > m.rfind(key, m.find("plate")))
		else:
			check(label + " key holder", "key holder" in m or "keyholder" in m)
	if label == "victory":
		check("separate victory", "5 pearl" in m and "exit" in m and "gate" in m)
	if label.begins_with("identity"):
		var host = label == "identity1"
		check(label + " isolated", ("lina" in m and "orange" in m and "host" in m and "sam" not in m and "blue" not in m) if host else
			("sam" in m and "blue" in m and "guest" in m and "lina" not in m and "orange" not in m))
	if label in ["duration3", "duration4"]:
		check(label + " seconds", "%d second" % GameManager.key_duration() in m)
	print("RESULT ", label, " ", Time.get_ticks_msec() - start, " ", JSON.stringify(AIService.last_response))

func gate_matrix() -> void:
	stage(1)
	check("cross-stage gate", "5 seconds" in AIService.build_prompt("Level four gate?", GameManager.snapshot()))
	check("cross-stage duration", "7 seconds" in AIService.build_prompt("How long does a stage-3 key last?", GameManager.snapshot()))
	var plan = {"holder": 2, "duration": 7}
	for invalid in ["Orange gets the key and presses E beside the gate within 7 seconds while Blue stays on the plate.",
			"Blue takes the key and presses E beside the gate within 7 seconds, Orange stays on the plate and presses E.",
			"Blue takes the key and presses E beside the gate within 5 seconds while Orange holds the plate."]:
		check("reject contradiction", not AIService.OceanPrompt.valid_gate(invalid, plan))
	stage(4)
	await run_case("victory", "How do we win level 4?")
	var questions = ["How do we open the stage 4 gate?", "Level four: do we need pearls to unlock the door?", "What's required at the fourth level gate?"]
	for i in 3:
		stage(4, [0, 2, 5][i])
		AIService.clear_cache()
		await run_case("gate%d" % i, questions[i])
	for slot in [1, 2]:
		var peer := ENetMultiplayerPeer.new()
		var error := peer.create_server(0) if slot == 1 else peer.create_client("127.0.0.1", 7000)
		check("role peer", error == OK)
		multiplayer.multiplayer_peer = peer
		for opener in [1, 2]:
			stage(3, 2, 1)
			GameManager.gate_opener = opener
			GameManager.gate_owners[Vector2i(0, 5)] = opener
			GameManager.plate_holder = opener
			if slot == opener:
				GameManager.key_holder = 3 - opener
				GameManager.key_left = 3
			AIService.clear_cache()
			await run_case("roles%d%d" % [slot, opener], "Who switches roles for the second gate in level 3?" if slot == 1 else "Stage three: who should press E now?")
		multiplayer.multiplayer_peer = null
		peer.close()

func recovery() -> void:
	stage(4)
	var ui = OceanGuideUi
	var old_timeout = AIService.generation_timeout_ms
	AIService.generation_timeout_ms = 100
	AIService.last_player_request_time = -2000
	await AIService.ask("How do we open the gate?")
	check("timeout released", AIService.request_timed_out and not AIService.is_busy and AIService.last_response.is_empty())
	AIService.generation_timeout_ms = old_timeout
	await run_case("gate_recovery", "How do we open the gate?")
	AIService.clear_cache()
	ui.toggle_chat()
	check("gameplay hint", "plate" in AIService.HintEngine.get_hint(GameManager.snapshot()))
	AIService.ask("First pearl collected.", "celebration")
	await get_tree().create_timer(0.15).timeout
	AIService.last_player_request_time = -2000
	ui.message_input.text = "How do we open the gate?"
	await ui.send_message()
	check("user wins", "plate" in AIService.last_response.get("message", "") and not AIService.is_busy)
	AIService.last_player_request_time = -2000
	ui.message_input.text = "How do we avoid the shark?"
	ui.send_message()
	await get_tree().create_timer(0.2).timeout
	check("inference started", AIService.generation_active)
	var rows = ui.messages_box.get_child_count()
	ui.close_chat()
	check("close resumes", GameManager.is_running())
	while ui.sending:
		await get_tree().process_frame
	check("no stale reply", rows == ui.messages_box.get_child_count() and AIService.last_response.is_empty() and not AIService.is_busy)
	check("wrapped JSON", AIService.parse_response('<think></think>\n```json\n{"message":"hello","type":"answer"}\n```').get("message") == "hello")

func _ready() -> void:
	GameManager.set_physics_process(false)
	OceanEvents.set_process(false)
	OceanEvents.companion_message.connect(func(_message): delivered += 1)
	get_tree().multiplayer_poll = false
	if "live" in OS.get_cmdline_user_args():
		var level = preload("res://gameplay/LevelController.gd").new()
		var view = level.build(4)
		add_child(view)
		view.add_child(level)
		level.start(4)
		GameManager.set_physics_process(true)
		await get_node("/root/AiLiveTest").run_test()
		check("live advice", "plate" in AIService.last_response.get("message", "") and GameManager.is_running() and GameManager.remaining < GameManager.duration)
		get_tree().quit(failures)
		return
	if "load_timeout" in OS.get_cmdline_user_args():
		AIService.load_timeout_ms = 1
		check("load deadline", not await AIService.initialize() and not AIService.loading)
		AIService.load_timeout_ms = 30000
		stage(4)
		await run_case("gate_after_load_timeout", "How do we open this gate?")
		get_tree().quit(failures)
		return
	if "matrix" in OS.get_cmdline_user_args():
		await gate_matrix()
		get_tree().quit(failures)
		return
	if not await AIService.initialize():
		get_tree().quit(1)
		return
	stage(4, 2)
	await run_case("next", "What should we do next?")
	await run_case("puffer", "How do we avoid the pufferfish?")
	await run_case("gate", "How do we open the gate?")
	if "quick" in OS.get_cmdline_user_args():
		get_tree().quit(failures)
		return

	stage(1)
	GameManager.pearl_count_changed.emit(0)
	await run_case("welcome")
	var orange := "What is Orange's ability?"
	await run_case("orange", orange)
	var cached = AIService.last_response.duplicate()
	GameManager.remaining -= 1
	await run_case("repeat", orange)
	check("cache", AIService.cache_hits == 1 and cached == AIService.last_response)
	for entry in AIService.response_cache.values():
		entry.timestamp -= AIService.CACHE_TTL_MS
	check("cache expiry", AIService.get_cache_stats().size == 0)
	var id = AIService.request_id
	check("rate", await AIService.ask("Another?") == "Please wait before asking again." and id == AIService.request_id)
	await run_case("blue", "What is Blue's ability?")
	await run_case("cooldown", "How long is the cooldown?")
	await run_case("local", "Who am I?")
	GameManager.request_ability(2)
	await run_case("ability")
	stage(1, 1)
	GameManager.pearl_count_changed.emit(1)
	await run_case("first")
	stage(2, 3)
	GameManager.pearl_count_changed.emit(3)
	await run_case("progress")
	await run_case("gold", "How do we collect golden pearls?")
	await run_case("tide", "What happens if I touch a red whirlpool?")
	await run_case("hook", "How long is the hook warning?")
	GameManager.tide_hit.emit(1, Vector2i.ZERO)
	await run_case("pushed")
	stage(3, 2, 1)
	GameManager.gate_opened.emit()
	await run_case("swap")
	await run_case("roles", "Who should collect the next key?")
	await run_case("duration3", "How long does the key last?")
	GameManager.key_holder = 2
	GameManager.key_left = 7
	GameManager.plate_holder = 1
	GameManager.key_collected.emit(2)
	await run_case("key")
	var bubble = OceanGuideUi.messages_box.get_child(-1)
	await run_case("live", "What should we do next?")
	GameManager._expire_key()
	await run_case("expired")
	check("key bubble removed", not is_instance_valid(bubble))
	await run_case("expiry", "What happens when the key expires?")
	stage(4, 3, 1)
	await run_case("duration4", "How long does the key last?")
	await run_case("shark", "Do we respawn after a shark attack?")
	GameManager.remaining = 12
	GameManager.timer_updated.emit(12)
	await run_case("low3")
	stage(4, 5, 1)
	GameManager.pearl_count_changed.emit(5)
	await run_case("full")
	GameManager.remaining = 12
	GameManager.timer_updated.emit(12)
	await run_case("low5")
	GameManager.at_exit.append(1)
	await run_case("exit", "What should we do next?")
	GameManager.at_exit.append(2)
	GameManager._finish(true)
	await run_case("win")
	for cause in ["shark", "puffer", "hook", "timeout"]:
		stage(4, 2)
		GameManager.cause = cause
		if cause == "timeout":
			GameManager.remaining = 0
		else:
			GameManager.caught = 2
		GameManager._finish(false)
		await run_case(cause + "_loss")

	stage(3)
	GameManager.key_holder = 1
	GameManager.key_left = 0.1
	GameManager.key_collected.emit(1)
	var before := delivered
	OceanEvents._process(0)
	await get_tree().create_timer(0.15).timeout
	GameManager._expire_key()
	while OceanEvents.generating or AIService.is_busy:
		await get_tree().process_frame
	check("expired during inference", delivered == before)
	check("cancelled", AIService.request_cancelled)
	for bad in ['{}', '[]', 'bad', '{"message":"x","type":"bad"}', '{"message":2,"type":"hint"}']:
		check("reject " + bad, AIService.parse_response(bad).is_empty())

	NetworkManager.players = {1: "Lina", 88: "Sam"}
	for slot in [1, 2]:
		var peer := ENetMultiplayerPeer.new()
		var error := peer.create_server(0) if slot == 1 else peer.create_client("127.0.0.1", 7000)
		check("peer", error == OK)
		multiplayer.multiplayer_peer = peer
		check("slot", NetworkManager.get_local_player_id() == slot)
		var misses = AIService.cache_misses
		await run_case("identity%d" % slot, "Who am I?")
		check("identity cache isolation", AIService.cache_misses == misses + 1)
		multiplayer.multiplayer_peer = null
		peer.close()
	stage(4, 2)
	GameManager.key_holder = 1
	GameManager.key_left = 5
	GameManager.plate_holder = 2
	GameManager.key_collected.emit(1)
	await run_case("orange_key")
	await run_case("orange_live", "What should we do next?")
	await gate_matrix()
	await recovery()
	print("DONE failures ", failures)
	get_tree().quit(failures)
