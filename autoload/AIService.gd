extends Node
## Role 4 can read the authoritative dive without reaching into level scenes.
func get_gameplay_context() -> Dictionary:
	return GameManager.snapshot()
