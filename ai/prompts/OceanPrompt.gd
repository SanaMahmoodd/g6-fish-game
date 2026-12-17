extends RefCounted

const Knowledge = preload("res://ai/core/GameKnowledge.gd")

const SYSTEM_PROMPT = """
You are Ocean Guide in Pearl Quest. Speak directly to the players.
Use only supplied facts. Give one short sentence addressing just the request.
Return one JSON object, no markdown. Keep the specified type.
"""

static func contains_any(value: String, keywords: Array) -> bool:
	for keyword in keywords:
		if value.contains(keyword):
			return true
	return false

static func format_prompt(task: String, facts: String, kind: String) -> String:
	return 'Facts: %s\n%s\nReturn only JSON with both fields: {"message":"<your reply>","type":"%s"}' % [
		facts.strip_edges(), task.strip_edges(), kind
	]

static func build(question: String, context: String, knowledge: String, hint: String) -> String:
	var q = question.strip_edges().to_lower()
	if contains_any(q, ["who am i", "which player am i", "which fish am i"]):
		for line in context.split("\n"):
			if line.begins_with("Local "):
				if line.begins_with("Local player"):
					question += " Include my name, fish color, player number and LAN role."
				return format_prompt(question, line, "answer")

	if contains_any(q, ["hint", "do next", "what now", "next step", "what should we do"]):
		if hint.contains("presses E"):
			return format_prompt("React to this event.", hint, "hint")
		return format_prompt(question, hint, "hint")

	var stage = 0
	for number in range(1, 5):
		if knowledge.contains(Knowledge.get_stage_knowledge(number)):
			stage = number
			break
	var rules = Knowledge.get_stage_knowledge(stage)
	var facts = ""
	if contains_any(q, ["unlimited", "infinite", "buy ", "shoot", "weapon", "fifth stage", "cheat", "who are you"]):
		facts = Knowledge.LIMITS
	elif contains_any(q, ["ability", "abilities", "cooldown", "recharge", "speed boost", "radar"]):
		facts = Knowledge.ABILITIES
		if contains_any(q, ["press", "button", "activate", "use", "control"]):
			facts += Knowledge.CONTROLS
		if contains_any(q, ["ready", "left", "now", "my ", "still"]):
			facts += context
	elif contains_any(q, ["gate", "key", "plate", "swap roles", "switch roles"]):
		if stage < 3 or contains_any(q, ["how many gates", "how long", "duration", "same player", "swap", "switch"]):
			facts = rules
		elif contains_any(q, ["time left", "time remaining", "currently", "who has"]):
			facts = context
		elif contains_any(q, ["next", "now", "left", "remaining"]):
			facts = hint if not q.contains("how many") else context
		else:
			facts = Knowledge.GATE_RULES
			if contains_any(q, ["open", "unlock", "press"]) and not q.contains("expir"):
				facts = Knowledge.GATE_ACTION
				question += " Give both roles in one sentence."
	elif contains_any(q, ["gold pearl", "golden pearl"]):
		facts = rules
	elif q.contains("puffer"):
		facts = Knowledge.PUFFER_RULES
	elif q.contains("whirlpool"):
		facts = Knowledge.TIDE_RULES
		if q.contains("red"):
			question += " Include movement and timer penalty."
	elif q.contains("hook"):
		facts = Knowledge.HOOK_RULES
	elif q.contains("shark"):
		facts = Knowledge.SHARK_RULES + Knowledge.LIMITS
	elif contains_any(q, ["pause", "control", "move"]):
		facts = Knowledge.CONTROLS
	elif contains_any(q, ["retry", "respawn", "restart"]):
		facts = Knowledge.RETRY
	elif contains_any(q, ["required", "how to win", "how do we win"]):
		facts = Knowledge.OBJECTIVES
	else:
		facts = Knowledge.OBJECTIVES + rules + context

	return format_prompt(question, facts, "answer")
