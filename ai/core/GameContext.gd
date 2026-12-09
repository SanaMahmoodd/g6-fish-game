extends RefCounted

const STAGE_NAMES = {
	1: "Sunlit Shoals",
	2: "Kelp Crossing",
	3: "Moonlit Grotto",
	4: "Fangtooth Trench"
}

const STATE_NAMES = {
	0: "Main Menu",
	1: "Lobby",
	2: "Waiting Room",
	3: "Stage Selection",
	4: "Playing",
	5: "Paused",
	6: "Waiting for Partner",
	7: "Stage Clear",
	8: "Game Over"
}


static func build(snapshot: Dictionary) -> String:
	var stage = int(snapshot.get("stage", 0))
	var state = int(snapshot.get("state", 0))

	var state_name = STATE_NAMES.get(state, "Unknown")

	var lines: Array[String] = []

	lines.append("Game state: %s." % state_name)

	if stage == 0:
		lines.append("No stage has started yet.")
		lines.append("The game timer is inactive.")
		return "\n".join(lines)

	var stage_name = STAGE_NAMES.get(stage, "Unknown")

	var collected = snapshot.get("collected", [])
	var remaining = ceil(snapshot.get("remaining", 0))
	var key_holder = snapshot.get("key_holder", 0)
	var plate_holder = snapshot.get("plate_holder", 0)
	var gates = snapshot.get("gates", [])
	var at_exit = snapshot.get("at_exit", [])

	lines.append("Current stage: %s." % stage_name)

	lines.append(
		"Collected pearls: %d out of 5." % collected.size()
	)

	lines.append(
		"Remaining time: %d seconds." % int(remaining)
	)

	if key_holder == 0:
		lines.append("No player currently holds the shell key.")
	else:
		lines.append(
			"Player %d holds the shell key." % key_holder
		)

	if plate_holder == 0:
		lines.append("No player is on the pressure plate.")
	else:
		lines.append(
			"Player %d is on the pressure plate." % plate_holder
		)

	var closed_gates = 0

	for gate in gates:
		if not gate.get("open", false):
			closed_gates += 1

	lines.append("Closed gates: %d." % closed_gates)

	if snapshot.get("exit_active", false):
		lines.append("The exit is active.")
	else:
		lines.append("The exit is not active yet.")

	lines.append(
		"Players at the exit: %d out of 2." % at_exit.size()
	)

	if not snapshot.get("shark", {}).is_empty():
		lines.append("A shark is present in this stage.")

	return "\n".join(lines)
