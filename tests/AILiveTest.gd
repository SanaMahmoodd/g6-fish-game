
extends Node

const GameContext = preload("res://ai/core/GameContext.gd")
const HintEngine = preload("res://ai/core/HintEngine.gd")

var testing: bool = false


func _ready() -> void:
	print("[AILiveTest] Ready. Press H during gameplay.")


func _input(event: InputEvent) -> void:
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return

	if event is InputEventKey:
		if event.pressed and not event.echo:
			if event.keycode == KEY_H:
				if not testing:
					run_test()


func run_test() -> void:
	if not GameManager.is_running():
		print("[AILiveTest] Start a stage first.")
		return

	testing = true

	print("========== LIVE GAMEPLAY AI TEST ==========")

	var snapshot = AIService.get_gameplay_context()

	var context = GameContext.build(snapshot)
	var hint = HintEngine.get_hint(snapshot)

	print("[Live Game Context]")
	print(context)

	print("[Verified Hint]")
	print(hint)

	var question = "What should we do next?"

	print("[Player] ", question)

	var timer_before = GameManager.remaining
	var start_time = Time.get_ticks_msec()

	var response = await AIService.ask(question)

	var elapsed = Time.get_ticks_msec() - start_time
	var timer_after = GameManager.remaining

	print("[Ocean Guide] ", response)
	print("[Response Time] ", elapsed, " ms")

	print("[Game Timer Before] ", timer_before)
	print("[Game Timer After] ", timer_after)
	print("[Game Time Passed] ", timer_before - timer_after)

	print("========== TEST COMPLETED ==========")

	testing = false
