
extends Node2D

const Context = preload("res://ai/core/GameContext.gd")
const Hints = preload("res://ai/core/HintEngine.gd")
const Knowledge = preload("res://ai/core/GameKnowledge.gd")
const Prompt = preload("res://ai/prompts/OceanPrompt.gd")

var failures = 0
var total = 0

func check(label: String, passed: bool) -> void:
	total += 1
	print("[AI V6 Test] ", "PASS" if passed else "FAIL", " | ", label)
	if not passed:
		failures += 1

func _ready() -> void:
	var s = {
		"stage": 1,
		"state": GameManager.State.PLAYING,
		"remaining": 60.0,
		"collected": [],
		"players": {
			"1": {"ability_left": 0.0},
			"2": {"ability_left": 0.0}
		},
		"gates": [],
		"at_exit": [],
		"exit_active": false
	}

	# Stage 1 and abilities
	check("Radar ready", Hints.get_hint(s).contains("Pearl Radar"))
	s["players"]["2"]["ability_left"] = 10.0
	check("Radar recharge", not Hints.get_hint(s).contains("Pearl Radar"))
	check("Active ability", Context.ability_status({"ability_left": 17.0}).contains("active"))
	check("Ability recharge", Context.ability_status({"ability_left": 10.0}).contains("recharging"))

	# Stage 2
	s["stage"] = 2
	s["collected"] = ["Pearl0", "Pearl1", "Pearl2"]
	check("Golden pearl teamwork", Hints.get_hint(s).contains("separate gold pearls"))
	check("No regular pearls left", Hints.get_hint(s).contains("All regular pearls collected"))
	check("No gate instructions in stage 2",
		not Knowledge.get_knowledge(2).to_lower().contains("only the key holder presses e"))

	# Stage 3
	s["stage"] = 3
	s["gates"] = [
		{"open": true, "opener": 1},
		{"open": false}
	]
	s["gate_opener"] = 1
	check("Role switching", Context.required_opener(s) == 2)
	check("Stage 3 key duration", Hints.get_hint(s).contains("7 seconds"))
	check("Two gates", Knowledge.get_stage_knowledge(3).to_lower().contains("two gates"))

	s["key_holder"] = 2
	s["plate_holder"] = 1
	s["key_left"] = 4.0
	check("Gate roles and timer",
		Hints.get_hint(s).contains("presses E") and Hints.get_hint(s).contains("4.0"))

	# Stage 4
	s["stage"] = 4
	s["key_holder"] = 0
	s["gates"] = [{"open": false}]
	check("Stage 4 key duration", Hints.get_hint(s).contains("5 seconds"))

	# Active exit
	s["collected"] = ["Pearl0", "Pearl1", "Pearl2", "Pearl3", "Pearl4"]
	s["gates"] = [{"open": true}]
	s["exit_active"] = true
	check("No remaining pearls", Hints.get_hint(s).contains("No pearls remain"))
	check("Exit objective", Hints.get_hint(s).contains("active exit"))

	# Low time
	s["remaining"] = 10.0
	check("Low time warning", Hints.get_hint(s).contains("Time is running low"))
	check("Low time is not defeat", not Hints.get_hint(s).contains("Time ran out"))

	# Loss causes
	s["state"] = GameManager.State.GAME_OVER
	for cause in ["shark", "hook", "puffer"]:
		s["loss"] = cause
		s["caught"] = 2
		check("Defeat " + cause,
			Context.loss_text(s).contains(cause if cause != "puffer" else "pufferfish")
			and Context.loss_text(s).contains("Blue")
			and not Context.loss_text(s).contains("Time ran out"))

	s["loss"] = "timeout"
	s["caught"] = 0
	check("True timeout", Context.loss_text(s).contains("Time ran out"))
	s["loss"] = ""
	check("Unknown cause", Context.loss_text(s).contains("unknown"))

	# Updated V6 knowledge
	var general = Knowledge.GENERAL_RULES.to_lower()
	var shark = Knowledge.SHARK_RULES.to_lower()
	var tide = Knowledge.TIDE_RULES.to_lower()

	check("Current shark rules",
		shark.contains("cannot respawn")
		and shark.contains("retry")
		and shark.contains("immediate game over"))

	check("Cooldown distinction",
		general.contains("3 seconds")
		and general.contains("15-second recharge")
		and general.contains("after the active period ends"))

	check("Whirlpool affected fish",
		tide.contains("only the affected fish")
		and tide.contains("2 seconds")
		and tide.contains("other fish is not pushed"))

	# Prompt validation
	var test_prompt = Prompt.build(
		"How long does the key last?",
		"Stage 4.",
		Knowledge.get_knowledge(4),
		"Rules question."
	)
	check("Prompt contains stage facts", test_prompt.contains("5 seconds"))
	check("Prompt contains user question", test_prompt.contains("How long does the key last?"))

	print("[AI V6 Test] Passed: ", total - failures, "/", total)
	print("[AI V6 Test] Failures: ", failures)
