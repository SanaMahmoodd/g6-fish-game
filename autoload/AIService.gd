
extends Node

const GameContext = preload("res://ai/core/GameContext.gd")
const GameKnowledge = preload("res://ai/core/GameKnowledge.gd")
const HintEngine = preload("res://ai/core/HintEngine.gd")
const OceanPrompt = preload("res://ai/prompts/OceanPrompt.gd")

const MODEL_PATH = "res://ai/models/Qwen_Qwen3-1.7B-Q4_K_M.gguf"
const REQUEST_TIMEOUT: float = 10.0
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
var request_finished: bool = false
var request_timed_out: bool = false
var request_cancelled: bool = false
var current_request_is_event: bool = false
var request_result: String = ""
var generation_active: bool = false
var last_player_request_time: int = -RATE_LIMIT_MS

# Cache state
var response_cache: Dictionary = {}
var cache_hits: int = 0
var cache_misses: int = 0

func get_gameplay_context() -> Dictionary:
	return GameManager.snapshot()

# Model initialization
func initialize() -> bool:
	if is_ready:
		return true
	if not FileAccess.file_exists(MODEL_PATH):
		push_error("[AIService] Model not found.")
		return false

	print("[AIService] Loading Qwen3-1.7B...")
	var start_time = Time.get_ticks_msec()

	chat = await NobodyWhoChat.create(
		ProjectSettings.globalize_path(MODEL_PATH),
		{
			"use_gpu": false,
			"n_ctx": 4096,
			"system_prompt": OceanPrompt.SYSTEM_PROMPT,
			"template_variables": {"enable_thinking": false}
		}
	)

	if chat == null:
		push_error("[AIService] Failed to load model.")
		return false

	is_ready = true
	print("[AIService] Model ready!")
	print("[AIService] Loading time: ", Time.get_ticks_msec() - start_time, " ms")
	return true

# Request classification
func knowledge_stage(question: String, current_stage: int) -> int:
	var q = question.to_lower()
	for stage in range(1, 5):
		if q.contains("stage %d" % stage):
			return stage
	return current_stage

func build_prompt(question: String, snapshot: Dictionary) -> String:
	var stage = knowledge_stage(question, snapshot.stage)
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

	if clean.begins_with("```json"):
		clean = clean.trim_prefix("```json")
	elif clean.begins_with("```"):
		clean = clean.trim_prefix("```")
	if clean.ends_with("```"):
		clean = clean.trim_suffix("```")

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

# Request cancellation
func cancel_dynamic_request() -> void:
	if not is_busy or not current_request_is_event:
		return
	if request_finished or request_cancelled:
		return

	request_cancelled = true
	print("[AIService] Outdated event cancellation requested.")

	if generation_active and chat != null and chat.has_method("stop_generation"):
		chat.stop_generation()

# Timeout handling
func _on_request_timeout(id: int) -> void:
	if id != request_id or request_finished:
		return

	request_timed_out = true
	request_finished = true
	request_result = "Unable to generate an answer."
	print("[AIService] Request timeout after %.1f seconds." % REQUEST_TIMEOUT)

	if generation_active and chat != null and chat.has_method("stop_generation"):
		chat.stop_generation()

func _finish_request(id: int, result: String) -> void:
	if id != request_id:
		return

	generation_active = false
	is_busy = false
	current_request_is_event = false

	if request_timed_out:
		print("[AIService] Timed-out request cleared.")
		return

	if request_cancelled:
		request_result = ""
		request_finished = true
		print("[AIService] Cancelled event cleared.")
		return

	request_result = result
	request_finished = true

# LLM inference
func _execute_request(prompt: String, id: int, cache_key: String) -> void:
	var initialized = await initialize()

	if request_timed_out or request_cancelled:
		_finish_request(id, "")
		return
	if not initialized:
		_finish_request(id, "Ocean Guide is unavailable.")
		return

	if chat.has_method("reset_history"):
		await chat.reset_history()
		print("[AIService] Conversation context reset.")
	else:
		push_warning("[AIService] reset_history is unavailable.")

	if request_timed_out or request_cancelled:
		_finish_request(id, "")
		return

	var start_time = Time.get_ticks_msec()
	print("[AIService] Prompt length: ", prompt.length())
	generation_active = true

	var stream = await chat.ask(prompt)

	if stream == null:
		_finish_request(id, "Unable to generate an answer.")
		return

	if request_timed_out or request_cancelled:
		if chat.has_method("stop_generation"):
			chat.stop_generation()

	var response = await stream.completed()
	generation_active = false

	print("[AIService] Generation time: ", Time.get_ticks_msec() - start_time, " ms")

	if request_timed_out or request_cancelled:
		_finish_request(id, "")
		return
	if response == null:
		_finish_request(id, "Unable to generate an answer.")
		return

	var raw_response = str(response).strip_edges()
	print("[AIService] Raw response: ", raw_response)

	var parsed = parse_response(raw_response)
	if parsed.is_empty():
		push_warning("[AIService] JSON validation failed.")
		_finish_request(id, "Unable to generate an answer.")
		return

	last_response = parsed
	print("[AIService] Valid JSON: ", JSON.stringify(parsed))
	print("[AIService] Response source: NobodyWho LLM")
	print("[AIService] Response type: ", parsed["type"])

	if not cache_key.is_empty():
		save_cached_response(cache_key, parsed)

	_finish_request(id, str(parsed["message"]))

# Public AI request
func ask(question: String, event_type := "") -> String:
	if question.strip_edges().is_empty():
		return "Please enter a question."
	if is_busy:
		return "Please wait for the current answer."

	last_response = {}
	var is_event = not event_type.is_empty()
	var now = Time.get_ticks_msec()

	if not is_event:
		if now - last_player_request_time < RATE_LIMIT_MS:
			print("[AIService] Rate limit applied.")
			return "Please wait before asking again."
		last_player_request_time = now

	var prompt: String
	var cache_key := ""

	if not is_event:
		prompt = build_prompt(question, get_gameplay_context())
		cache_key = prompt.sha256_text()
		var cached = get_cached_response(cache_key)
		if not cached.is_empty():
			last_response = cached
			print("[AIService] Returning cached LLM response.")
			return str(cached["message"])
	else:
		prompt = OceanPrompt.format_prompt("React to this event.", question, event_type)

	is_busy = true
	current_request_is_event = is_event
	request_id += 1
	var id = request_id
	request_finished = false
	request_timed_out = false
	request_cancelled = false
	request_result = ""

	var timeout_timer = get_tree().create_timer(REQUEST_TIMEOUT, true, false, true)
	timeout_timer.timeout.connect(_on_request_timeout.bind(id))

	_execute_request(prompt, id, cache_key)

	while not request_finished:
		await get_tree().process_frame

	return request_result
