extends Node

const HintEngine = preload("res://ai/core/HintEngine.gd")
signal companion_message(message: String)

var low_time_warned: bool = false
var generating: bool = false
var last_message: String = ""
var event_version: int = 0

var pending_event: String = ""
var pending_priority: int = 0
var pending_stage: int = 0
var pending_attempt: int = 0
var pending_state: int = 0


# Connect Gameplay Events
func _ready() -> void:
	GameManager.game_state_changed.connect(_on_state_changed)
	GameManager.pearl_count_changed.connect(_on_pearl_count_changed)
	GameManager.key_collected.connect(_on_key_collected)
	GameManager.gate_opened.connect(_on_gate_opened)
	GameManager.timer_updated.connect(_on_timer_updated)
	GameManager.player_respawned.connect(_on_player_respawned)
	GameManager.stage_completed.connect(_on_stage_completed)
	GameManager.game_over.connect(_on_game_over)
	print("[OceanEvents] AI Companion ready.")


# Process Pending Events
func _process(_delta: float) -> void:
	if generating or AIService.is_busy:
		return
	if pending_event.is_empty():
		return
	if GameManager.current_stage != pending_stage:
		_clear_pending()
		return
	if GameManager.attempt != pending_attempt:
		_clear_pending()
		return
	if GameManager.state != pending_state:
		_clear_pending()
		return

	var event_description = pending_event
	_clear_pending()
	_generate_message(event_description)


func _clear_pending() -> void:
	pending_event = ""
	pending_priority = 0


# Display Companion Message
func _announce(message: String) -> void:
	var clean_message = message.strip_edges()
	if clean_message.is_empty():
		return
	if clean_message == last_message:
		return

	last_message = clean_message
	print("[Ocean Companion - LLM] ", clean_message)
	companion_message.emit(clean_message)


# Event Priority Management
func _request_message(event_description: String, priority: int = 1) -> void:
	# Higher-priority pending events take precedence.
	if not pending_event.is_empty():
		if priority < pending_priority:
			return

	event_version += 1
	pending_event = event_description
	pending_priority = priority
	pending_stage = GameManager.current_stage
	pending_attempt = GameManager.attempt
	pending_state = GameManager.state


# Generate LLM Reaction
func _generate_message(event_description: String) -> void:
	generating = true
	var request_version = event_version
	var stage_before = GameManager.current_stage
	var attempt_before = GameManager.attempt
	var state_before = GameManager.state

	var prompt = """
A gameplay event just happened.

EVENT FACTS:
%s

Respond directly to this event.
Use only the supplied facts.
Include essential gameplay information.
Do not invent objectives, items or player actions.
Write a natural response of at most 20 words.
Return the required JSON object.
""" % event_description

	print("[OceanEvents] Generating LLM reaction...")
	var response = await AIService.ask(prompt)
	generating = false

	# Discard outdated responses.
	if request_version != event_version:
		print("[OceanEvents] Outdated response discarded.")
		return
	if GameManager.current_stage != stage_before:
		return
	if GameManager.attempt != attempt_before:
		return
	if GameManager.state != state_before:
		return

	var clean_response = response.strip_edges()
	if clean_response.is_empty():
		return
	if clean_response in [
		"Ocean Guide is unavailable.",
		"Unable to generate an answer.",
		"Please wait for the current answer.",
		"Please wait before asking again."
	]:
		push_warning("[OceanEvents] LLM unavailable.")
		return

	_announce(clean_response)


# Game State
func _on_state_changed(_state: int) -> void:
	event_version += 1
	_clear_pending()
	if GameManager.current_stage == 0:
		low_time_warned = false
		last_message = ""


# Pearl Collection Events
func _on_pearl_count_changed(count: int) -> void:
	if count == 0:
		low_time_warned = false
		last_message = ""
		_request_message("""
EVENT: STAGE_STARTED
Stage number: %d.
The stage has just started.
Welcome both players.
Response type: greeting.
""" % GameManager.current_stage, 1)

	elif count == 1:
		_request_message("""
EVENT: FIRST_PEARL
Collected pearls: 1 out of 5.
Remaining pearls: 4.
Celebrate collecting the first pearl.
Encourage further progress.
Response type: celebration.
""", 1)

	elif count == 3:
		_request_message("""
EVENT: PEARL_PROGRESS
Collected pearls: 3 out of 5.
Remaining pearls: exactly 2.
Encourage collecting the remaining two pearls.
Do not instruct players to exit yet.
Response type: encouragement.
""", 1)

	elif count == Constants.PEARLS_REQUIRED:
		if GameManager.exit_active():
			_request_message("""
EVENT: EXIT_READY
Collected pearls: 5 out of 5.
Remaining pearls: 0.
The exit is active.
Both players must reach the exit together.
Do not ask them to collect more pearls.
Response type: hint.
""", 3)
		else:
			_request_message("""
EVENT: PEARLS_COMPLETED
All five pearls are collected.
Remaining pearls: 0.
The exit is not active.
Remaining gate objectives must be completed.
Do not ask players to collect more pearls.
Response type: hint.
""", 3)


# Key Collection Event
func _on_key_collected(player_id: int) -> void:
	var partner_id = 2 if player_id == 1 else 1
	_request_message("""
EVENT: KEY_COLLECTED
Player %d already collected the shell key.
Player %d must stay on the pressure plate.
Player %d must approach the gate and press E.
Mention both player numbers and their correct roles.
Do not ask anyone to collect the key again.
Response type: hint.
""" % [player_id, partner_id, player_id], 3)


# Gate Opened Event
func _on_gate_opened() -> void:
	_request_message("""
EVENT: GATE_OPENED
The players successfully opened a gate.
Their cooperation succeeded.
Congratulate both players for opening the gate.
Do not ask them to prepare the pressure plate.
Do not ask them to open the same gate again.
Response type: celebration.
""", 3)


# Low Time Warning
func _on_timer_updated(seconds: int) -> void:
	if not GameManager.is_running():
		return
	if seconds > 0 and seconds <= 15:
		if low_time_warned:
			return
		low_time_warned = true
		var snapshot = GameManager.snapshot()
		var hint = HintEngine.get_hint(snapshot)
		_request_message("""
EVENT: LOW_TIME
Less than 16 seconds remain.
The team is running out of time.
Verified next objective:
%s
Give an urgent warning using the verified objective.
Response type: warning.
""" % hint, 4)


# Shark Collision Event
func _on_player_respawned(player_id: int) -> void:
	_request_message("""
EVENT: SHARK_COLLISION
Player %d was caught by the shark.
The player has already respawned.
The team lost 3 seconds.
Mention the affected player and the 3-second penalty.
Encourage avoiding the shark.
Do not invent clues or shark locations.
Response type: warning.
""" % player_id, 4)


# Stage Victory
func _on_stage_completed(stage: int, elapsed: float) -> void:
	_request_message("""
EVENT: STAGE_COMPLETED
RESULT: VICTORY
Stage %d is successfully completed.
Completion time: %.1f seconds.
All objectives are finished.
Congratulate both players on their victory.
Do not provide further gameplay objectives.
Do not ask them to collect pearls.
Response type: celebration.
""" % [stage, elapsed], 5)


# Game Over
func _on_game_over(stage: int) -> void:
	_request_message("""
EVENT: GAME_OVER
RESULT: DEFEAT
Stage %d has ended.
Remaining time: 0 seconds.
The players lost because time ran out.
The current attempt is finished.
Comfort both players and encourage a new attempt.
Do not celebrate victory.
Do not instruct them to continue the finished attempt.
Response type: encouragement.
""" % stage, 5)
