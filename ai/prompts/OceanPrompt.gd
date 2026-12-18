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
	elif contains_any(q, ["gate", "key", "plate", "role"]):
		facts = rules if stage < 3 else Knowledge.GATE_RULES + rules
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
	elif contains_any(q, ["required", "how to win", "how do we win", "victory", "win the", "finish the level", "finish the stage"]):
		facts = Knowledge.OBJECTIVES + rules
	else:
		facts = Knowledge.OBJECTIVES + rules + context

	return format_prompt(question, facts, "answer")

static func gate_plan(question: String, snapshot: Dictionary, stage: int) -> Dictionary:
	if stage < 3:
		return {}
	var q = question.to_lower()
	var same = stage == snapshot.stage
	var closed = 0
	for gate in snapshot.get("gates", []):
		if not gate.open:
			closed += 1
	var gate = contains_any(q.replace("keyboard", ""), ["gate", "door", "unlock", "key", "plate", "role", "press e"])
	if contains_any(q, ["how do we win", "how to win", "victory", "win the", "finish the level", "finish the stage"]) and not contains_any(q, ["open", "unlock"]):
		return {}
	var next = contains_any(q, ["hint", "do next", "what now", "next step", "what should", "who should", "swap", "switch"])
	if not gate and not (next and same and closed > 0 and not contains_any(q, ["shark", "hook", "puffer", "whirlpool", "ability"])):
		return {}
	var seconds = 5 if stage == 4 else 7
	var facts = "One gate." if stage == 4 else "Two gates. Swap roles for gate two."
	facts += " Each key lasts %d seconds." % seconds
	var colors = ["Nobody", "Orange", "Blue"]
	var key = int(snapshot.get("key_holder", 0)) if same and snapshot.get("key_left", 0) > 0 else 0
	var plate = int(snapshot.get("plate_holder", 0)) if same else 0
	var required = preload("res://ai/core/GameContext.gd").required_opener(snapshot) if same else 0
	if same:
		facts += " Gates remaining: %d." % closed
	var countdown = contains_any(q, ["time left", "time remaining", "long left", "long is left", "long do i have", "long do we have"])
	var lifetime = not countdown and contains_any(q, ["how long", "duration"])
	if countdown or lifetime or contains_any(q, ["expir", "how many gates", "who has", "who holds", "who is holding", "currently holding", "who is on"]):
		if q.contains("expir"):
			facts += " The expired key returns to its starting position."
		if same and not lifetime:
			facts += " Key holder: %s. Plate: %s. Key time left: %.1f seconds." % [
				colors[key], colors[plate], snapshot.get("key_left", 0)]
		return {"prompt": format_prompt(question, facts, "answer"), "duration": seconds if lifetime else 0}
	if same and not closed and next:
		return {}
	var holder = required if required else key
	if not holder and plate:
		holder = 3 - plate
	var actor = colors[holder] if holder else "the key holder"
	var partner = colors[3-holder] if holder else "one player"
	var action = "holds the key and" if holder else ""
	if holder and key != holder:
		action = "collects the key and"
	facts = "Gate teamwork: %s stays still on the pressure plate while only %s %s presses E beside the gate within %d seconds." % [
		partner, actor, action, seconds]
	if stage == 3 and not holder:
		facts += " Two gates. First opener stays on the second plate. Swap roles."
	var task = "How do we open the gate? Give both roles and time limit in one sentence."
	if holder:
		task += " Include key, E and plate."
	return {"prompt": format_prompt(task, facts, "hint" if next else "answer"), "holder": holder, "duration": seconds}

static func valid_gate(message: String, plan: Dictionary) -> bool:
	var m = message.to_lower().replace("five", "5").replace("seven", "7").replace("-", " ")
	if "pearl" in m or "don't" in m or " not " in m:
		return false
	if plan.duration and (("%d second" % plan.duration) not in m or ("%d second" % (12 - plan.duration)) in m):
		return false
	if not plan.has("holder"):
		return true
	var presses = RegEx.create_from_string("\\bpress(?:es|ing)?\\s+['\"\\[]?e\\b").search_all(m)
	if not contains_any(m, ["beside", "next to", "near", "at the gate", "by the gate", "adjacent"]):
		return false
	if "both" in m or presses.size() != 1 or "plate" not in m or "key" not in m or "gate" not in m:
		return false
	if not plan.holder:
		var actor = maxi(m.find("key holder"), m.find("keyholder"))
		return actor >= 0 and actor < presses[0].get_start() and not (actor < m.find("plate") and m.find("plate") < presses[0].get_start())
	var roles = RegEx.create_from_string("orange|blue").search_all(m)
	if roles.size() != 2 or roles[0].get_string() == roles[1].get_string():
		return false
	var split = roles[1].get_start()
	var first = roles[0].get_string() == ["", "orange", "blue"][plan.holder]
	return (m.find("key") < split) == first and (presses[0].get_start() < split) == first and (m.find("plate") >= split) == first
