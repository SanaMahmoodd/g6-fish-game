
extends Node

const GameContext = preload("res://ai/core/GameContext.gd")
const GameKnowledge = preload("res://ai/core/GameKnowledge.gd")
const HintEngine = preload("res://ai/core/HintEngine.gd")
const OceanPrompt = preload("res://ai/prompts/OceanPrompt.gd")

const MODEL_PATH = "res://ai/models/Qwen_Qwen3-1.7B-Q4_K_M.gguf"
var generation_timeout_ms := 30000
var load_timeout_ms := 30000
const LOAD_RETRY_DELAY_MS := 1500
var load_issue := ""
var loading := false
var load_start := 0
var load_id := 0
var player_waiting := false
const RATE_LIMIT_MS: int = 2000
const CACHE_TTL_MS: int = 30000
const MAX_CACHE_SIZE: int = 50

const VALID_TYPES = [
	"greeting", "hint", "encouragement",
	"warning", "celebration", "answer"
]

# Model state
var chat = null
var is_ready: bool = false
var is_busy: bool = false
var last_response: Dictionary = {}

# Request state
var request_id: int = 0
var request_timed_out: bool = false
var request_cancelled: bool = false
var current_request_is_event: bool = false
var generation_active: bool = false
var last_player_request_time: int = -RATE_LIMIT_MS

# Cache state
var response_cache: Dictionary = {}
var cache_hits: int = 0
var cache_misses: int = 0

func get_gameplay_context() -> Dictionary:
	return GameManager.snapshot()

func _trace(message: String) -> void:
	# The two game windows write to the same Godot Output panel.
	print("[AIService pid=%d] %s" % [OS.get_process_id(), message])

func _model_file() -> String:
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path(MODEL_PATH)
	var base := OS.get_executable_path().get_base_dir()
	if OS.has_feature("macos"):
		base = base.get_base_dir().path_join("Resources")
	return base.path_join(MODEL_PATH.trim_prefix("res://"))

# Model initialization
func initialize(retry_empty_load := false) -> bool:
	if is_ready:
		return true
	var path := _model_file()
	if not FileAccess.file_exists(path):
		load_issue = "Ocean Guide's model file is missing."
		_trace("Model file missing at " + path)
		push_error("[AIService] Model not found.")
		return false

	if not loading:
		load_issue = ""
		loading = true
		load_id += 1
		load_start = Time.get_ticks_msec()
		_load_model(load_id, retry_empty_load)
	while loading:
		if Time.get_ticks_msec() - load_start >= load_timeout_ms:
			_expire_load()
			return false
		await get_tree().process_frame
	return is_ready

func _expire_load() -> void:
	load_id += 1
	loading = false
	load_issue = "Ocean Guide took too long to load. Please try again."
	_trace("Model load timed out after %d ms" % load_timeout_ms)
	push_warning("[AIService] Model loading timeout")

func _create_worker():
	return await NobodyWhoChat.create(
		_model_file(),
		{
			"use_gpu": false,
			"n_ctx": 4096,
			"system_prompt": OceanPrompt.SYSTEM_PROMPT,
			"template_variables": {"enable_thinking": false}
		}
	)

func _load_model(id: int, retry_empty_load: bool) -> void:
	# Retry only a completed, empty creation for a player's question.
	# Both attempts share the original deadline. Never retry a pending load.
	var worker = await _create_worker()
	if id != load_id:
		return
	var remaining_ms := load_timeout_ms - (Time.get_ticks_msec() - load_start)
	if worker == null and retry_empty_load and not request_cancelled and remaining_ms > LOAD_RETRY_DELAY_MS:
		_trace("NobodyWhoChat.create returned null. Retrying once in %d ms" % LOAD_RETRY_DELAY_MS)
		var retry_at := Time.get_ticks_msec() + LOAD_RETRY_DELAY_MS
		while id == load_id and not request_cancelled and Time.get_ticks_msec() < retry_at:
			await get_tree().process_frame
		if id != load_id:
			return
		if request_cancelled:
			loading = false
			return
		if Time.get_ticks_msec() - load_start >= load_timeout_ms:
			_expire_load()
			return
		worker = await _create_worker()
		if id != load_id:
			return
	if Time.get_ticks_msec() - load_start >= load_timeout_ms:
		_expire_load()
		return
	loading = false
	chat = worker
	is_ready = chat != null
	if not is_ready:
		load_issue = "Ocean Guide couldn't load the model. Please try again shortly."
		_trace("Model load failed. NobodyWhoChat.create returned null")
		push_error("[AIService] Failed to load model.")
		return
	_trace("Model ready in %d ms" % (Time.get_ticks_msec() - load_start))

# Request classification
func knowledge_stage(question: String, current_stage: int) -> int:
	var names = ["", "one", "two", "three", "four"]
	var ordinal = ["", "first", "second", "third", "fourth"]
	var q = question.to_lower().replace("level", "stage").replace("-", " ").replace(" ", "")
	for stage in range(1, 5):
		if OceanPrompt.contains_any(q, ["stage%d" % stage, "stage" + names[stage], ordinal[stage] + "stage"]):
			return stage
	return current_stage

func build_prompt(question: String, snapshot: Dictionary, plan := {}) -> String:
	# Keep simple prompts small. Replies still go through generation and validation.
	var q := question.strip_edges().to_lower().trim_suffix("?").trim_suffix("!").strip_edges()
	if q in ["hi", "hello", "hey"]:
		return OceanPrompt.format_prompt(question, "Greet the player briefly as Ocean Guide.", "greeting")
	if snapshot.stage > 0 and q in [
		"how many pearls have we collected so far",
		"how many pearls have we collected",
		"how many pearls do we have"
	]:
		var count := int(snapshot.get("collected", []).size())
		return OceanPrompt.format_prompt(question, "Team pearls collected this stage: %d out of 5." % count, "answer")
	var stage = knowledge_stage(question, snapshot.stage)
	plan.merge(OceanPrompt.gate_plan(question, snapshot, stage))
	if plan:
		return plan.prompt
	return OceanPrompt.build(
		question, GameContext.build(snapshot),
		GameKnowledge.get_knowledge(stage), HintEngine.get_hint(snapshot, false)
	)

# Cache management
func clean_expired_cache() -> void:
	var now = Time.get_ticks_msec()
	for key in response_cache.keys():
		var entry: Dictionary = response_cache[key]
		if now - int(entry["timestamp"]) >= CACHE_TTL_MS:
			response_cache.erase(key)

func get_cached_response(key: String) -> Dictionary:
	clean_expired_cache()
	if not response_cache.has(key):
		cache_misses += 1
		print("[AIService] Cache MISS | Total misses: ", cache_misses)
		return {}

	var entry: Dictionary = response_cache[key]
	cache_hits += 1
	print("[AIService] Cache HIT | Total hits: ", cache_hits)
	return entry["response"].duplicate(true)

func save_cached_response(key: String, response: Dictionary) -> void:
	clean_expired_cache()

	if response_cache.size() >= MAX_CACHE_SIZE:
		var oldest_key: String = ""
		var oldest_time: int = Time.get_ticks_msec()

		for existing_key in response_cache.keys():
			var entry: Dictionary = response_cache[existing_key]
			var timestamp = int(entry["timestamp"])
			if oldest_key.is_empty() or timestamp < oldest_time:
				oldest_time = timestamp
				oldest_key = existing_key

		if not oldest_key.is_empty():
			response_cache.erase(oldest_key)

	response_cache[key] = {
		"response": response.duplicate(true),
		"timestamp": Time.get_ticks_msec()
	}
	print("[AIService] Response cached. Cache size: ", response_cache.size())

func clear_cache() -> void:
	response_cache.clear()
	print("[AIService] Cache cleared.")

func get_cache_stats() -> Dictionary:
	clean_expired_cache()
	var total = cache_hits + cache_misses
	var hit_rate: float = 0.0
	if total > 0:
		hit_rate = float(cache_hits) / float(total) * 100.0

	return {
		"hits": cache_hits,
		"misses": cache_misses,
		"size": response_cache.size(),
		"hit_rate": hit_rate
	}

# JSON validation
func parse_response(raw_response: String) -> Dictionary:
	var clean = raw_response.strip_edges()

	if clean.begins_with("<think>") and "</think>" in clean:
		clean = clean.substr(clean.find("</think>") + 8).strip_edges()
	if clean.begins_with("```") and clean.ends_with("```"):
		clean = clean.substr(3, clean.length() - 6).trim_prefix("json")
	var parser = JSON.new()
	if parser.parse(clean.strip_edges()) != OK:
		push_warning("[AIService] Invalid JSON response.")
		return {}
	if not (parser.data is Dictionary):
		return {}

	var result: Dictionary = parser.data
	if result.size() != 2 or not result.has("message") or not result.has("type"):
		return {}
	if not (result["message"] is String) or not (result["type"] is String):
		return {}

	var message = str(result["message"]).strip_edges()
	var response_type = str(result["type"]).strip_edges().to_lower()

	if message.is_empty() or response_type not in VALID_TYPES:
		return {}

	return {"message": message, "type": response_type}

func cancel_dynamic_request() -> void:
	if current_request_is_event and not request_cancelled:
		cancel_request()

func cancel_request() -> void:
	player_waiting = false
	if not is_busy or request_cancelled:
		return
	request_cancelled = true
	if generation_active and chat != null:
		chat.stop_generation()

func _generate(worker, prompt: String, id: int, job: Dictionary) -> void:
	await worker.reset_history()
	if id != request_id or request_cancelled:
		job.done = true
		return
	generation_active = true
	var stream = await worker.ask(prompt)
	if stream == null:
		job.error = "Null stream"
	else:
		if id != request_id or request_cancelled:
			worker.stop_generation()
		var response = await stream.completed()
		if response == null:
			job.error = "Null completion"
		else:
			job.raw = str(response)
	job.done = true

func _execute_request(prompt: String, plan: Dictionary, event_type: String) -> Dictionary:
	if not await initialize(event_type.is_empty()) or request_cancelled:
		return {}
	for attempt in 2:
		var job = {"done": false, "raw": "", "error": ""}
		var start = Time.get_ticks_msec()
		_generate(chat, prompt, request_id, job)
		while not job.done:
			if Time.get_ticks_msec() - start >= generation_timeout_ms:
				request_timed_out = true
				_trace("Generation timed out after %d ms. Retiring this worker" % generation_timeout_ms)
				push_warning("[AIService] Generation timeout after %d ms" % generation_timeout_ms)
				if generation_active:
					chat.stop_generation()
				# Retire this worker. Late completion can only write to its own job.
				request_id += 1
				chat = null
				is_ready = false
				return {}
			await get_tree().process_frame
		generation_active = false
		print("[AIService] Generation time: ", Time.get_ticks_msec() - start, " ms")
		if request_cancelled:
			return {}
		print("[AIService] Raw response: ", job.raw)
		var parsed = {} if job.error else parse_response(job.raw)
		if job.error:
			push_warning("[AIService] " + job.error)
		elif parsed.is_empty() or (event_type and parsed.type != event_type):
			push_warning("[AIService] JSON schema or type validation failed")
		elif not plan.is_empty() and not OceanPrompt.valid_gate(parsed.message, plan):
			push_warning("[AIService] Gate facts validation failed")
		else:
			return parsed
		prompt += "\nTry again. Follow all listed assignments and limits exactly. Output only valid JSON."
	return {}

func ask(question: String, event_type := "", gate_event := false) -> String:
	if question.strip_edges().is_empty():
		return "Please enter a question."
	var is_event = not event_type.is_empty()
	if is_busy and current_request_is_event and not is_event and not player_waiting:
		cancel_dynamic_request()
		player_waiting = true
		while is_busy:
			await get_tree().process_frame
		if not player_waiting:
			return ""
		player_waiting = false
	elif is_busy or player_waiting:
		return "Please wait for the current answer."

	last_response = {}
	var snapshot = get_gameplay_context()
	var plan = {}
	var prompt: String
	var cache_key := ""
	if not is_event:
		var now = Time.get_ticks_msec()
		if now - last_player_request_time < RATE_LIMIT_MS:
			return "Please wait before asking again."
		last_player_request_time = now
		prompt = build_prompt(question, snapshot, plan)
		cache_key = prompt.sha256_text()
		var cached = get_cached_response(cache_key)
		if not cached.is_empty():
			last_response = cached
			return cached.message
	else:
		if gate_event:
			plan = OceanPrompt.gate_plan("hint", snapshot, snapshot.stage)
		prompt = plan.prompt if plan else OceanPrompt.format_prompt("React to this event.", question, event_type)

	is_busy = true
	current_request_is_event = is_event
	request_id += 1
	request_timed_out = false
	request_cancelled = false
	var parsed = await _execute_request(prompt, plan, event_type)
	generation_active = false
	is_busy = false
	current_request_is_event = false
	if request_cancelled:
		return ""
	if parsed.is_empty():
		if request_timed_out:
			return "Ocean Guide took too long to answer. Please try again."
		if not is_ready and not load_issue.is_empty():
			return load_issue
		return "Unable to generate an answer."
	last_response = parsed
	if not cache_key.is_empty():
		save_cached_response(cache_key, parsed)
	return parsed.message
