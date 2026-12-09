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

const STATIC_QUESTIONS = [
	"who are you",
	"how many pearls are required per stage",
	"how do i control the blue fish",
	"how do i control the orange fish",
	"how do i pause the game",
	"which button opens the gate",
	"can i open the gate alone",
	"can we defeat the shark",
	"what happens if the shark catches me",
	"can i buy a new fish",
	"how can i shoot the shark",
	"is there a secret fifth stage",
	"can you give me unlimited time"
]

const JSON_INSTRUCTIONS = """

OUTPUT FORMAT:

Return exactly one valid JSON object.

Required fields:
- message: your response to the players.
- type: greeting, hint, encouragement, warning, celebration, or answer.

Do not use Markdown or code fences.
Do not write anything outside the JSON object.
Keep the message short, accurate and direct.
"""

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
var request_result: String = ""
var generation_active: bool = false

# Rate limiting
var last_player_request_time: int = -RATE_LIMIT_MS

# Response cache
var response_cache: Dictionary = {}
var cache_hits: int = 0
var cache_misses: int = 0


# Game Context
func get_gameplay_context() -> Dictionary:
	return GameManager.snapshot()


# Model Initialization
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
			"template_variables": {
				"enable_thinking": false
			}
		}
	)

	if chat == null:
		push_error("[AIService] Failed to load model.")
		return false

	is_ready = true
	print("[AIService] Model ready!")
	print("[AIService] Loading time: ", Time.get_ticks_msec() - start_time, " ms")
	return true


# Request Classification
func is_dynamic_event(question: String) -> bool:
	return question.strip_edges().begins_with("A gameplay event just happened.")


func normalize_question(question: String) -> String:
	var normalized = question.strip_edges().to_lower()
	normalized = normalized.replace("?", "")
	normalized = normalized.replace("!", "")
	return normalized.strip_edges()


# Cache Key
func build_cache_key(question: String, snapshot: Dictionary) -> String:
	var normalized = normalize_question(question)
	var stage = int(snapshot.get("stage", 0))
	var knowledge = GameKnowledge.get_knowledge(stage)

	# Static questions do not depend on live time.
	if normalized in STATIC_QUESTIONS:
		var static_data = {
			"question": normalized,
			"stage": stage,
			"knowledge": knowledge
		}
		return JSON.stringify(static_data).sha256_text()

	# Live questions depend on the complete state.
	var context = GameContext.build(snapshot)
	var hint = HintEngine.get_hint(snapshot)
	var cache_data = {
		"question": normalized,
		"snapshot": snapshot,
		"context": context,
		"knowledge": knowledge,
		"hint": hint
	}
	return JSON.stringify(cache_data).sha256_text()


# Cache Management
func clean_expired_cache() -> void:
	var now = Time.get_ticks_msec()
	for key in response_cache.keys():
		var entry: Dictionary = response_cache[key]
		var age = now - int(entry["timestamp"])
		if age >= CACHE_TTL_MS:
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
		hit_rate = (float(cache_hits) / float(total)) * 100.0

	return {
		"hits": cache_hits,
		"misses": cache_misses,
		"size": response_cache.size(),
		"hit_rate": hit_rate
	}


# Dynamic Event Prompt
func build_event_prompt(question: String, snapshot: Dictionary) -> String:
	var stage = int(snapshot.get("stage", 0))
	var collected = snapshot.get("collected", [])
	var remaining = ceili(float(snapshot.get("remaining", 0)))

	var stage_names = {
		1: "Sunlit Shoals",
		2: "Kelp Crossing",
		3: "Moonlit Grotto",
		4: "Fangtooth Trench"
	}
	var stage_name = stage_names.get(stage, "Unknown")

	return """
You are Ocean Guide, a friendly underwater companion.

Stage: %s
Pearls: %d/5
Time left: %d seconds
Exit active: %s

%s

React to the actual event.
Write one natural sentence, maximum 15 words.
Do not invent facts or unverified records.
Never celebrate a loss as a victory.
Never direct players to an inactive exit.
Avoid repeating previous expressions.
Return the reaction in the required JSON format.
""" % [
		stage_name,
		collected.size(),
		remaining,
		str(snapshot.get("exit_active", false)),
		question.strip_edges()
	]


# JSON Validation
func parse_response(raw_response: String) -> Dictionary:
	var clean = raw_response.strip_edges()

	if clean.begins_with("```json"):
		clean = clean.trim_prefix("```json")
	elif clean.begins_with("```"):
		clean = clean.trim_prefix("```")
	if clean.ends_with("```"):
		clean = clean.trim_suffix("```")

	clean = clean.strip_edges()
	var parser = JSON.new()
	var error = parser.parse(clean)

	if error != OK:
		push_warning("[AIService] Invalid JSON response.")
		return {}
	if not (parser.data is Dictionary):
		return {}

	var result: Dictionary = parser.data
	if not result.has("message"):
		return {}
	if not result.has("type"):
		return {}
	if not (result["message"] is String):
		return {}
	if not (result["type"] is String):
		return {}

	var message = str(result["message"]).strip_edges()
	var response_type = str(result["type"]).strip_edges().to_lower()

	if message.is_empty():
		return {}
	if response_type not in VALID_TYPES:
		return {}

	return {
		"message": message,
		"type": response_type
	}


# Timeout Handling
func _on_request_timeout(id: int) -> void:
	if id != request_id:
		return
	if request_finished:
		return

	request_timed_out = true
	request_finished = true
	request_result = "Unable to generate an answer."
	print("[AIService] Request timeout after %.1f seconds." % REQUEST_TIMEOUT)

	if generation_active and chat != null:
		if chat.has_method("stop_generation"):
			chat.stop_generation()


# Request Completion
func _finish_request(id: int, result: String) -> void:
	if id != request_id:
		return

	generation_active = false
	is_busy = false

	if request_timed_out:
		print("[AIService] Timed-out request cleared.")
		return

	request_result = result
	request_finished = true


# LLM Generation
func _execute_request(question: String, id: int, snapshot: Dictionary, cache_key: String) -> void:
	var initialized = await initialize()

	if request_timed_out:
		_finish_request(id, "")
		return
	if not initialized:
		_finish_request(id, "Ocean Guide is unavailable.")
		return

	var is_event = is_dynamic_event(question)
	var prompt: String = ""

	if is_event:
		prompt = build_event_prompt(question, snapshot)
		print("[AIService] Mode: Dynamic Companion")
	else:
		var stage = int(snapshot.get("stage", 0))
		var knowledge = GameKnowledge.get_knowledge(stage)

		# Static questions do not need live gameplay context.
		if normalize_question(question) in STATIC_QUESTIONS:
			prompt = OceanPrompt.build(
				question,
				"General game rules question.",
				knowledge,
				"Not required for this question."
			)
		else:
			var context = GameContext.build(snapshot)
			var hint = HintEngine.get_hint(snapshot)
			prompt = OceanPrompt.build(question, context, knowledge, hint)

		print("[AIService] Mode: Player Chat")

	prompt += JSON_INSTRUCTIONS

	# Reset history without unloading the model.
	if chat.has_method("reset_history"):
		await chat.reset_history()
		print("[AIService] Conversation context reset.")
	else:
		push_warning("[AIService] reset_history is unavailable.")

	if request_timed_out:
		_finish_request(id, "")
		return

	var start_time = Time.get_ticks_msec()
	print("[AIService] Prompt length: ", prompt.length())

	generation_active = true
	var stream = await chat.ask(prompt)

	if stream == null:
		_finish_request(id, "Unable to generate an answer.")
		return

	if request_timed_out:
		if chat.has_method("stop_generation"):
			chat.stop_generation()

	var response = await stream.completed()
	generation_active = false

	var elapsed = Time.get_ticks_msec() - start_time
	print("[AIService] Generation time: ", elapsed, " ms")

	if request_timed_out:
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
	print("[AIService] Response type: ", parsed["type"])

	# Cache only successful player responses.
	# Dynamic reactions always use the LLM.
	if not is_event and not cache_key.is_empty():
		save_cached_response(cache_key, parsed)

	_finish_request(id, str(parsed["message"]))


# Public AI Request
func ask(question: String) -> String:
	if question.strip_edges().is_empty():
		return "Please enter a question."
	if is_busy:
		return "Please wait for the current answer."

	last_response = {}
	var is_event = is_dynamic_event(question)
	var now = Time.get_ticks_msec()

	# Rate limit player questions only.
	if not is_event:
		var elapsed_since_last = now - last_player_request_time
		if elapsed_since_last < RATE_LIMIT_MS:
			print("[AIService] Rate limit applied.")
			return "Please wait before asking again."
		last_player_request_time = now

	var snapshot = get_gameplay_context().duplicate(true)
	var cache_key: String = ""

	# Dynamic events bypass the response cache.
	if not is_event:
		cache_key = build_cache_key(question, snapshot)
		var cached = get_cached_response(cache_key)
		if not cached.is_empty():
			last_response = cached
			print("[AIService] Returning cached LLM response.")
			return str(cached["message"])
	else:
		print("[AIService] Cache bypassed for dynamic event.")

	is_busy = true
	request_id += 1
	var id = request_id
	request_finished = false
	request_timed_out = false
	request_result = ""

	var timeout_timer = get_tree().create_timer(REQUEST_TIMEOUT, true, false, true)
	timeout_timer.timeout.connect(_on_request_timeout.bind(id))

	_execute_request(question, id, snapshot, cache_key)

	while not request_finished:
		await get_tree().process_frame

	return request_result
