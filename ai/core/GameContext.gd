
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

const GOLD_PEARLS = ["Pearl3", "Pearl4"]

static func fish(id: int) -> String:
	if id not in [1, 2]:
		return "Unknown player"
	var color = "Orange" if id == 1 else "Blue"
	var nickname = NetworkManager.diver_name(id).replace("\n", " ").replace("\r", " ").left(20)
	if nickname == color or nickname.is_empty():
		return "%s (Player %d)" % [color, id]
	return "%s (%s, Player %d)" % [nickname, color, id]

static func loss_text(snapshot: Dictionary) -> String:
	var caught = int(snapshot.get("caught", 0))
	var who = fish(caught)
	match str(snapshot.get("loss", "")):
		"shark":
			return "The shark caught %s. Both players lost." % who
		"hook":
			return "A hook caught %s. Both players lost." % who
		"puffer":
			return "%s touched an inflated pufferfish. Both players lost." % who
		"timeout":
			return "Time ran out. Both players lost."
	return "Both players lost. The cause is unknown."

static func required_opener(snapshot: Dictionary) -> int:
	if int(snapshot.get("stage", 0)) != 3:
		return 0
	var opened = 0
	for gate in snapshot.get("gates", []):
		if gate.get("open", false):
			opened += 1
	var previous = int(snapshot.get("gate_opener", 0))
	return 3 - previous if opened == 1 and previous in [1, 2] else 0

static func ability_status(record: Dictionary) -> String:
	if not record.has("ability_left"):
		return "unknown"
	var left = float(record["ability_left"])
	if left > 15.0:
		return "active for %.1f more seconds" % (left - 15.0)
	if left > 0.0:
		return "recharging for %.1f more seconds" % left
	return "ready"

static func build(snapshot: Dictionary) -> String:
	var stage = int(snapshot.get("stage", 0))
	var state = int(snapshot.get("state", 0))
	var lines: Array[String] = ["State: %s." % STATE_NAMES.get(state, "Unknown")]

	if stage == 0:
		lines.append("No active stage.")
		return "\n".join(lines)

	var collected = snapshot.get("collected", [])
	var owners = snapshot.get("pearl_owners", {})
	var players = snapshot.get("players", {})
	var local_slot = NetworkManager.get_local_player_id()

	lines.append("Stage: %d - %s." % [stage, STAGE_NAMES.get(stage, "Unknown")])
	lines.append("Time remaining: %.1f seconds." % float(snapshot.get("remaining", 0)))
	lines.append("Pearls collected: %d/5. Remaining: %d." % [collected.size(), maxi(0, 5 - collected.size())])

	if local_slot == 0:
		lines.append("Local co-op shares one keyboard. Impossible to identify the asker. Ask which fish they control.")
	else:
		lines.append("Local player: %s (cooperative LAN %s)." % [fish(local_slot), "host" if local_slot == 1 else "guest"])

	for id in [1, 2]:
		var record: Dictionary = players.get(str(id), {})
		var ability = "Speed Boost" if id == 1 else "Pearl Radar"
		lines.append("%s: %s %s; personal pearls: %d; whirlpool hits: %d." % [
			fish(id), ability, ability_status(record),
			owners.values().count(id), int(record.get("hits", 0))
		])

	if stage == 2:
		var gold = 0
		for pearl in GOLD_PEARLS:
			if pearl in collected:
				gold += 1
		lines.append("Golden pearls: %d/2 collected." % gold)
		lines.append("Regular pearls remaining: %d." % maxi(0, 3 - (collected.size() - gold)))

		if stage == GameManager.current_stage and int(snapshot.get("attempt", -1)) == GameManager.attempt:
			for pearl in GOLD_PEARLS:
				if Grid.pearls.has(pearl):
					var cell: Vector2i = Grid.pearls[pearl]
					for id in [1, 2]:
						var record: Dictionary = players.get(str(id), {})
						if record.get("cell", []) == [cell.x, cell.y] and not record.has("target"):
							lines.append("%s is waiting on a golden pearl." % fish(id))

	if stage >= 3:
		var gates = snapshot.get("gates", [])
		var key = int(snapshot.get("key_holder", 0)) if snapshot.get("key_left", 0) > 0 else 0
		var plate = int(snapshot.get("plate_holder", 0))
		var opened = 0

		lines.append("Total gates in this stage: %d." % gates.size())
		lines.append("Key holder: %s." % (fish(key) if key else "Nobody"))
		lines.append("Key time remaining: %.1f seconds." % float(snapshot.get("key_left", 0)))
		lines.append("Player currently on plate: %s." % (fish(plate) if plate else "Nobody"))

		for gate in gates:
			if gate.get("open", false):
				opened += 1
				lines.append("Opened gate owner: %s." % fish(int(gate.get("opener", 0))))

		lines.append("Gates opened: %d. Gates remaining: %d." % [opened, gates.size() - opened])

		var required = required_opener(snapshot)
		if required:
			lines.append("Required next key holder: %s." % fish(required))
			lines.append("Required next plate holder: %s." % fish(3 - required))

		if key in [1, 2]:
			lines.append("Only %s may press E for the current key." % fish(key))

	lines.append("Exit active: %s." % str(snapshot.get("exit_active", false)))
	lines.append("Players at exit: %s." % str(snapshot.get("at_exit", [])))

	if state == GameManager.State.GAME_OVER:
		lines.append("Actual loss cause: %s." % str(snapshot.get("loss", "unknown")))
		lines.append("Caught player: %s." % (fish(int(snapshot.get("caught", 0))) if int(snapshot.get("caught", 0)) else "None"))
		lines.append("Result facts: " + loss_text(snapshot))

	elif state == GameManager.State.STAGE_CLEAR:
		lines.append("Result: Victory. All objectives are completed.")

	return "\n".join(lines)
