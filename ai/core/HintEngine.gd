
extends RefCounted

const Context = preload("res://ai/core/GameContext.gd")

static func get_hint(snapshot: Dictionary, include_timer := true) -> String:
	var stage = int(snapshot.get("stage", 0))
	var state = int(snapshot.get("state", 0))
	var remaining = float(snapshot.get("remaining", 0))
	var collected = snapshot.get("collected", [])
	var at_exit = snapshot.get("at_exit", [])
	var key = int(snapshot.get("key_holder", 0))
	if float(snapshot.get("key_left", 0)) <= 0:
		key = 0
	var players = snapshot.get("players", {})

	if stage == 0:
		return "Choose an unlocked stage."
	if state == GameManager.State.GAME_OVER:
		return Context.loss_text(snapshot)
	if state == GameManager.State.STAGE_CLEAR:
		return "Stage completed. No remaining objectives."
	if state == GameManager.State.PAUSED and snapshot.get("guide_users", []).is_empty():
		return "Game paused. Resume when ready."

	var closed = false
	for gate in snapshot.get("gates", []):
		if not gate.get("open", false):
			closed = true

	var hint = ""

	if snapshot.get("exit_active", false):
		if at_exit.size() == 1:
			hint = "%s must join the partner at the exit." % Context.fish(3 - int(at_exit[0]))
		else:
			hint = "Both fish must reach the active exit."
		hint += " All five pearls collected. No pearls remain."

	elif closed:
		var required = Context.required_opener(snapshot)

		if key == 0:
			if required:
				hint = "%s collects the next key; %s stays on the plate." % [
					Context.fish(required), Context.fish(3 - required)
				]
			else:
				hint = "One fish stands on the pressure plate while the other collects the key."
			if include_timer:
				hint += " The key lasts %d seconds." % (5 if stage == 4 else 7)

		else:
			hint = "Give commands naming both players and the E action.\nRequired roles: %s must stay on the pressure plate while only %s presses E beside the gate." % [
				Context.fish(3 - key), Context.fish(key)
			]

		if include_timer and key != 0:
			hint += " Key time left: %.1f seconds." % float(snapshot.get("key_left", 0))

	elif stage == 2 and (not collected.has("Pearl3") or not collected.has("Pearl4")):
		var gold = 0
		for pearl in Context.GOLD_PEARLS:
			if pearl in collected:
				gold += 1
		var regular_remaining = maxi(0, 3 - (collected.size() - gold))

		if regular_remaining > 0:
			hint = "Regular pearls remaining: %d. " % regular_remaining
		else:
			hint = "All regular pearls collected. "

		hint += "Both fish must stand still on separate gold pearls at the same time."

	elif collected.size() < 5:
		hint = "Remaining pearls: %d." % (5 - collected.size())
		var blue: Dictionary = players.get("2", {})
		if blue.has("ability_left") and float(blue["ability_left"]) <= 0:
			hint += " Blue can activate Pearl Radar."
	else:
		hint = "All pearls collected. Complete remaining objectives."

	if remaining > 0 and remaining <= 15:
		hint = "Time is running low! " + hint

	return hint
