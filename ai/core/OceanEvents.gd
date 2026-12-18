
extends Node

const HintEngine = preload("res://ai/core/HintEngine.gd")
const Context = preload("res://ai/core/GameContext.gd")
const Knowledge = preload("res://ai/core/GameKnowledge.gd")

signal companion_message(message: String)

var low_time_warned: bool = false
var generating: bool = false
var last_kind := ""
var event_version: int = 0
var pending_event: Dictionary = {}
var active_priority: int = 0
var observed_attempt: int = -1
var observed_state: int = -1
var key_version: int = 0

# Gameplay signals
func _ready() -> void:
	GameManager.game_state_changed.connect(_on_state_changed)
	GameManager.pearl_count_changed.connect(_on_pearl_count_changed)
	GameManager.key_collected.connect(_on_key_collected)
	GameManager.gate_opened.connect(_on_gate_opened)
	GameManager.timer_updated.connect(_on_timer_updated)
	GameManager.ability_used.connect(_on_ability_used)
	GameManager.key_expired.connect(_on_key_expired)
	GameManager.tide_hit.connect(_on_tide_hit)
	GameManager.stage_completed.connect(_on_stage_completed)
	GameManager.game_over.connect(_on_game_over)
	print("[OceanEvents] AI Companion ready.")

func _process(_delta: float) -> void:
	if generating or AIService.is_busy or AIService.player_waiting or pending_event.is_empty():
		return
	var event = pending_event.duplicate(true)
	pending_event.clear()
	if not _event_is_valid(event):
		print("[OceanEvents] Pending event is outdated.")
		return
	_generate_message(event)

# Gameplay helpers
func _running_state(state: int) -> bool:
	return state in [GameManager.State.PLAYING, GameManager.State.WAITING_FOR_PARTNER]

func _terminal_event(kind: String) -> bool:
	return kind in ["STAGE_COMPLETED", "GAME_OVER"]

func _opened_gates(snapshot: Dictionary) -> int:
	var opened = 0
	for gate in snapshot.get("gates", []):
		if gate.get("open", false):
			opened += 1
	return opened

func _expected_type(kind: String) -> String:
	match kind:
		"STAGE_STARTED": return "greeting"
		"FIRST_PEARL", "STAGE_COMPLETED": return "celebration"
		"PEARL_PROGRESS", "GAME_OVER": return "encouragement"
		"KEY_EXPIRED", "LOW_TIME", "TIDE_HIT": return "warning"
	return "hint"

# Event validity
func _event_is_valid(event: Dictionary) -> bool:
	if int(event.get("stage", -1)) != GameManager.current_stage:
		return false
	if int(event.get("attempt", -1)) != GameManager.attempt:
		return false

	var kind = str(event.get("kind", ""))
	var data: Dictionary = event.get("data", {})
	var snapshot = GameManager.snapshot()
	var state = int(snapshot.get("state", 0))
	var count = snapshot.get("collected", []).size()
	var opened = _opened_gates(snapshot)

	if kind == "STAGE_COMPLETED":
		return state == GameManager.State.STAGE_CLEAR
	if kind == "GAME_OVER":
		return state == GameManager.State.GAME_OVER
	if not _running_state(state):
		return false

	match kind:
		"STAGE_STARTED": return count == 0
		"FIRST_PEARL": return count > 0 and count < 3
		"PEARL_PROGRESS": return count >= 3 and count < 5
		"PEARLS_COMPLETED": return count == 5
		"KEY_COLLECTED":
			return (
				int(data.get("key_version", -1)) == key_version
				and int(snapshot.get("key_holder", 0)) == int(data.get("player", 0))
				and float(snapshot.get("key_left", 0)) > 0
				and opened == int(data.get("opened", 0))
			)
		"KEY_EXPIRED":
			return (
				int(data.get("key_version", -1)) == key_version
				and int(snapshot.get("key_holder", 0)) == 0
				and opened == int(data.get("opened", 0))
			)
		"GATE_OPENED": return opened == int(data.get("opened", 0))
		"LOW_TIME": return float(snapshot.get("remaining", 0)) > 0
	return true

# Event priority
func _request_message(kind: String, data: Dictionary = {}, priority: int = 1) -> void:
	if not pending_event.is_empty() and priority < int(pending_event.get("priority", 0)):
		return
	var replaces_key = kind in ["KEY_EXPIRED", "GATE_OPENED"] and active_priority == 4
	if generating and (priority > active_priority or replaces_key):
		event_version += 1
		AIService.cancel_dynamic_request()

	pending_event = {
		"kind": kind, "data": data.duplicate(true),
		"priority": priority, "stage": GameManager.current_stage,
		"attempt": GameManager.attempt, "retries": 0
	}

# Current objective
func _objective_facts(snapshot: Dictionary) -> String:
	var remaining = maxi(0, 5 - snapshot.get("collected", []).size())
	var closed = snapshot.get("gates", []).size() - _opened_gates(snapshot)
	if snapshot.get("exit_active", false):
		return "Only task left: both players reach the active exit together."
	if remaining == 0 and closed > 0:
		return "Only gate objectives remain: %d unopened." % closed
	if remaining > 0:
		return "%d pearls remain to be collected." % remaining
	return "The stage is still in progress."

# Facts supplied to NobodyWho
func _build_event_facts(event: Dictionary, snapshot: Dictionary) -> String:
	var kind = str(event.get("kind", ""))
	var data: Dictionary = event.get("data", {})
	var stage = int(snapshot.get("stage", 0))
	var collected = snapshot.get("collected", [])
	var remaining = maxi(0, 5 - collected.size())
	var facts: Array[String] = []

	match kind:
		"STAGE_STARTED":
			facts.append(Knowledge.get_stage_knowledge(stage))
			facts.append("TASK: Welcome both players and mention one important objective.")

		"FIRST_PEARL":
			facts.append("The team collected its first pearl. Current count: %d/5." % collected.size())
			facts.append("Remaining pearls: %d." % remaining)
			facts.append("TASK: Congratulate both players. Do not guess who collected it.")

		"PEARL_PROGRESS":
			facts.append("Collected: %d/5. Remaining: %d." % [collected.size(), remaining])
			facts.append("TASK: Encourage pearl collection. Do not predict hazards or discuss gates and key timers.")
			if stage == 2:
				var gold = 0
				for pearl in Context.GOLD_PEARLS:
					if pearl in collected:
						gold += 1
				if gold < 2:
					facts.append("Both fish must stand still on different gold pearls simultaneously.")

		"PEARLS_COMPLETED":
			facts.append("All five pearls collected. Give directions for the next objective.")
			facts.append(_objective_facts(snapshot))

		"KEY_COLLECTED":
			facts.append(HintEngine.get_hint(snapshot, false))

		"KEY_EXPIRED":
			facts.append("The key expired and returned to its starting position. Stage still running.")
			facts.append("TASK: Mention the expired key and where it returned.")

		"GATE_OPENED":
			var required = Context.required_opener(snapshot)
			if stage == 3 and required in [1, 2]:
				facts.append("First gate opened. One gate remains. Players must swap roles.")
				facts.append("NEXT KEY HOLDER = %s." % Context.fish(required))
				facts.append("NEXT PRESSURE PLATE = %s." % Context.fish(3 - required))
				facts.append("TASK: Tell %s to collect the next key and %s to stay on the plate." % [
					Context.fish(required), Context.fish(3 - required)
				])
				facts.append("Preserve these roles. Do not describe the previous opener or reverse assignments.")
			else:
				facts.append("Opened gates: %d/%d. Stage not won." % [
					_opened_gates(snapshot), snapshot.get("gates", []).size()
				])
				facts.append("Current objective: " + _objective_facts(snapshot))
				facts.append("TASK: Acknowledge gate opening and mention the next objective.")
				facts.append("Both players must eventually reach the active exit. Do not announce victory.")

		"LOW_TIME":
			facts.append("Stage time remaining: %d seconds. Stage still running." % ceili(float(snapshot.get("remaining", 0))))
			facts.append("Current objective: " + _objective_facts(snapshot))
			if remaining > 0:
				facts.append("Pearls stay available throughout the attempt.")
			facts.append("TASK: Warn about the shared deadline. Only stage time runs out.")

		"ABILITY_USED":
			var player = int(data.get("player", 0))
			var ability = "Speed Boost" if player == 1 else "Pearl Radar"
			facts.append("%s activated %s." % [Context.fish(player), ability])
			facts.append("TASK: Acknowledge activation. Do not claim it is still active.")

		"TIDE_HIT":
			facts.append("Red whirlpool affected %s." % Context.fish(int(data.get("player", 0))))
			facts.append("Only that fish was pushed backward. Shared timer lost 2 seconds.")
			facts.append("Include the player, backward push and time penalty.")

		"STAGE_COMPLETED":
			facts.append("Confirmed victory: %s." % Context.STAGE_NAMES.get(stage, "Unknown"))
			facts.append("Completion time: %.1f seconds." % float(data.get("elapsed", 0)))
			facts.append("Both players reached the exit. All objectives completed.")
			facts.append("TASK: Congratulate both players. Do not invent records.")

		"GAME_OVER":
			facts.append(Context.loss_text(snapshot))
			if snapshot.get("caught", 0) in [1, 2]:
				facts.append("Affected player: %s." % Context.fish(snapshot.caught))
			facts.append("TASK: Explain the actual cause, identify the affected player if known and encourage both players.")

		_:
			return ""

	return "\n".join(facts)

# Retry unsuccessful final reactions
func _retry_terminal(event: Dictionary) -> void:
	if not _terminal_event(str(event.get("kind", ""))):
		return
	if int(event.get("retries", 0)) >= 1:
		return
	if not pending_event.is_empty() or not _event_is_valid(event):
		return
	event["retries"] = 1
	pending_event = event.duplicate(true)
	print("[OceanEvents] Retrying final LLM reaction.")

# Generate all reactions using NobodyWho
func _generate_message(event: Dictionary) -> void:
	generating = true
	active_priority = int(event.get("priority", 1))
	var version_before = event_version
	var kind = str(event.get("kind", ""))
	var facts = _build_event_facts(event, GameManager.snapshot())

	if facts.is_empty():
		generating = false
		active_priority = 0
		return

	print("[OceanEvents] Generating LLM reaction: ", kind)
	var response = await AIService.ask(facts, _expected_type(kind), kind in ["KEY_COLLECTED", "GATE_OPENED", "PEARLS_COMPLETED"])
	var response_data = AIService.last_response.duplicate(true)
	generating = false
	active_priority = 0

	if version_before != event_version or not _event_is_valid(event):
		print("[OceanEvents] Outdated response discarded: ", kind)
		return

	var clean = response.strip_edges()
	if clean.is_empty() or response_data.is_empty():
		push_warning("[OceanEvents] LLM response unavailable: " + kind)
		_retry_terminal(event)
		return

	if str(response_data.get("type", "")) != _expected_type(kind):
		push_warning("[OceanEvents] Unexpected response type: " + str(response_data.get("type", "")))
		_retry_terminal(event)
		return

	last_kind = kind
	print("[OceanEvents] Reaction source: NobodyWho LLM")
	print("[Ocean Companion] ", clean)
	companion_message.emit(clean)

# State changes
func _on_state_changed(state: int) -> void:
	var same_attempt = observed_attempt == GameManager.attempt
	var was_running = _running_state(observed_state)
	var now_running = _running_state(state)
	observed_attempt = GameManager.attempt
	observed_state = state

	if same_attempt and was_running and now_running:
		return

	event_version += 1
	pending_event.clear()
	AIService.cancel_dynamic_request()
	if not same_attempt or GameManager.current_stage == 0:
		low_time_warned = false
		last_kind = ""
		key_version += 1

# Gameplay event handlers
func _on_pearl_count_changed(count: int) -> void:
	if count == 0:
		low_time_warned = false
		last_kind = ""
		_request_message("STAGE_STARTED", {}, 1)
	elif count == 1:
		_request_message("FIRST_PEARL", {}, 1)
	elif count == 3:
		_request_message("PEARL_PROGRESS", {}, 2)
	elif count == Constants.PEARLS_REQUIRED:
		_request_message("PEARLS_COMPLETED", {}, 4)

func _key_event_data(player: int = 0) -> Dictionary:
	key_version += 1
	return {
		"player": player,
		"opened": _opened_gates(GameManager.snapshot()),
		"key_version": key_version
	}

func _on_key_collected(player_id: int) -> void:
	_request_message("KEY_COLLECTED", _key_event_data(player_id), 4)

func _on_gate_opened() -> void:
	_request_message("GATE_OPENED", _key_event_data(GameManager.gate_opener), 4)

func _on_key_expired() -> void:
	_request_message("KEY_EXPIRED", _key_event_data(), 4)

func _on_timer_updated(seconds: int) -> void:
	if not GameManager.is_running():
		return
	if seconds > 0 and seconds <= 15 and not low_time_warned:
		low_time_warned = true
		_request_message("LOW_TIME", {}, 3)

func _on_ability_used(player_id: int) -> void:
	_request_message("ABILITY_USED", {"player": player_id}, 2)

func _on_tide_hit(player_id: int, _cell: Vector2i) -> void:
	_request_message("TIDE_HIT", {"player": player_id}, 3)

func _on_stage_completed(_stage: int, elapsed: float) -> void:
	_request_message("STAGE_COMPLETED", {"elapsed": elapsed}, 5)

func _on_game_over(_stage: int) -> void:
	_request_message("GAME_OVER", {}, 5)
