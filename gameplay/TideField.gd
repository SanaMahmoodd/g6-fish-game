extends RefCounted
## Timing comes from simulated game time, independent of the team's time penalties.
const LOSS := 2.0
const WARNING := 0.55
const FIELDS := [
	{},
	{},
	{Vector2i(5,2): 2.1, Vector2i(6,8): 4.0, Vector2i(9,5): 0.8,
		Vector2i(14,2): 3.1, Vector2i(14,8): 1.0},
	{Vector2i(4,4): 0.3, Vector2i(4,6): 2.5, Vector2i(8,3): 1.4,
		Vector2i(10,8): 3.7, Vector2i(12,6): 1.2, Vector2i(16,2): 2.4, Vector2i(16,8): 0.3},
	{Vector2i(4,1): 3.1, Vector2i(3,4): 1.6, Vector2i(3,8): 0.7,
		Vector2i(14,1): 2.5, Vector2i(14,9): 0.6, Vector2i(18,3): 2.3}
]
var vents: Dictionary = {}
var age := 0.0
var period := 4.6
var calm := 2.35
var hits := {1: 0, 2: 0}
var last_hit := {1: Vector2i(-1,-1), 2: Vector2i(-1,-1)}
var entry: Dictionary[int, Vector2i] = {}


func reset(stage: int) -> void:
	vents = FIELDS[stage]
	age = 0.0
	period = 4.6 if stage < 3 else (4.2 if stage == 3 else 3.8)
	calm = 2.35 if stage < 3 else (1.9 if stage == 3 else 1.55)
	entry.clear()
	for id in [1,2]:
		hits[id] = 0
		last_hit[id] = Vector2i(-1,-1)


func phase(cell: Vector2i, ahead := 0.0) -> float:
	return fposmod(age + ahead + float(vents[cell]), period)


func pulling(cell: Vector2i, ahead := 0.0) -> bool:
	return vents.has(cell) and phase(cell, ahead) >= calm


func advance(delta: float) -> void:
	age += delta
	# Holding a direction into the same red pulse never drains the clock twice.
	for id in [1,2]:
		if last_hit[id] != Vector2i(-1,-1) and not pulling(last_hit[id]):
			last_hit[id] = Vector2i(-1,-1)
