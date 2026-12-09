
extends Node2D

const HintEngine = preload("res://ai/core/HintEngine.gd")


func _ready() -> void:
	print("========== SMART HINT TEST ==========")

	var snapshot = {
		"stage": 3,
		"state": GameManager.State.PLAYING,
		"remaining": 35.0,
		"collected": ["p1", "p2", "p3"],
		"key_holder": 0,
		"plate_holder": 0,
		"gates": [{"open": false}],
		"at_exit": [],
		"exit_active": false,
		"shark": {}
	}

	print("[Test 1] No shell key:")
	print(HintEngine.get_hint(snapshot))

	snapshot["key_holder"] = 1

	print("[Test 2] Player 1 has the key:")
	print(HintEngine.get_hint(snapshot))

	snapshot["plate_holder"] = 2

	print("[Test 3] Player 2 holds the plate:")
	print(HintEngine.get_hint(snapshot))

	snapshot["gates"] = [{"open": true}]
	snapshot["key_holder"] = 0

	print("[Test 4] Gate opened:")
	print(HintEngine.get_hint(snapshot))

	snapshot["collected"] = ["p1", "p2", "p3", "p4", "p5"]
	snapshot["exit_active"] = true

	print("[Test 5] All pearls collected:")
	print(HintEngine.get_hint(snapshot))

	snapshot["at_exit"] = [1]

	print("[Test 6] Waiting for partner:")
	print(HintEngine.get_hint(snapshot))

	snapshot["remaining"] = 10.0

	print("[Test 7] Low time:")
	print(HintEngine.get_hint(snapshot))

	print("========== TEST COMPLETED ==========")
