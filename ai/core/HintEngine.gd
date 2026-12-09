
extends RefCounted


static func get_hint(snapshot: Dictionary) -> String:
	var stage = int(snapshot.get("stage", 0))
	var state = int(snapshot.get("state", 0))
	var remaining = float(snapshot.get("remaining", 0))

	var collected = snapshot.get("collected", [])
	var at_exit = snapshot.get("at_exit", [])
	var gates = snapshot.get("gates", [])

	var key_holder = int(snapshot.get("key_holder", 0))
	var plate_holder = int(snapshot.get("plate_holder", 0))

	var pearls_left = maxi(
		0,
		Constants.PEARLS_REQUIRED - collected.size()
	)

	# No active stage
	if stage == 0:
		return "Choose a stage to begin your adventure."

	# Stage completed
	if state == GameManager.State.STAGE_CLEAR:
		return "Excellent teamwork! Both players completed the stage."

	# Game over
	if state == GameManager.State.GAME_OVER:
		return "Try again, divide the tasks and manage your time together."

	# Paused game
	if state == GameManager.State.PAUSED:
		return "Resume the game when both players are ready."

	# Detect closed gates
	var gate_closed: bool = false

	for gate in gates:
		if not gate.get("open", false):
			gate_closed = true
			break

	var hint: String = ""

	# Waiting for the other player
	if at_exit.size() == 1 and snapshot.get("exit_active", false):
		hint = "Player %d is at the exit. The other player must join them." % at_exit[0]

	# Gate cooperation
	elif gate_closed:

		if key_holder == 0:
			hint = "Find and collect the shell key."

		elif plate_holder == 0 or plate_holder == key_holder:
			var partner_id = 2 if key_holder == 1 else 1

			hint = "Player %d has the key. Player %d must hold the pressure plate." % [
				key_holder,
				partner_id
			]

		else:
			hint = "Player %d must stay on the plate while Player %d approaches and opens the gate." % [
				plate_holder,
				key_holder
			]

	# Collect remaining pearls
	elif pearls_left > 0:
		hint = "Collect the remaining %d pearls together." % pearls_left

	# All objectives completed
	elif snapshot.get("exit_active", false):
		hint = "The exit is active. Both players must reach it together."

	else:
		hint = "Work together to complete the remaining objectives."

	# Shark warning
	if not snapshot.get("shark", {}).is_empty():
		hint += " Watch the shark and time your movement carefully."

	# Low time warning
	if remaining <= 15.0:
		hint = "Only %d seconds left! " % ceili(remaining) + hint

	return hint
