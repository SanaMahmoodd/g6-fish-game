extends RefCounted
## All positions and warning phases are functions of the room's simulation clock.
## A falling line is decorative until the hook reaches the marked water tile.
const HOOKS := [
	{}, {},
	{Vector2i(7,3): 0.0, Vector2i(12,7): 3.0},
	{Vector2i(4,2): 4.5, Vector2i(11,3): 1.5, Vector2i(18,4): 3.0},
	{Vector2i(2,2): 3.6, Vector2i(5,5): 0.5, Vector2i(16,9): 2.1}
]
const PUFFERS := [Vector2i.ZERO,Vector2i.ZERO,Vector2i.ZERO,Vector2i(9,5),Vector2i(15,1)]
const WARNING := 1.5
const DROP := 0.34
const RISE := 0.48
const HOOK_RADIUS := 28.0
const PUFFER_RADIUS := 41.0
const CATCH_SECONDS := 1.05

var hooks: Dictionary = {}
var cycle := 6.0
var hold := 1.8
var puffer_start := Vector2i.ZERO
var puff_cycle := 5.4


func setup(stage: int) -> void:
	hooks = HOOKS[stage]
	cycle = [6.0,6.0,6.0,5.5,5.0][stage]
	hold = 2.0 if stage == 4 else 1.8
	puff_cycle = 4.6 if stage == 4 else 5.4
	puffer_start = PUFFERS[stage]


func hook_phase(cell: Vector2i, age: float) -> float:
	return fposmod(age + float(hooks[cell]), cycle)


func hook_down(phase: float) -> bool:
	return phase >= WARNING and phase < WARNING + hold


func puff_phase(age: float) -> float:
	return fposmod(age, puff_cycle)


func spiky(age: float) -> bool:
	return puff_phase(age) >= puff_cycle - 2.0


func puffer_position(age: float) -> Vector2:
	var center := Grid.grid_to_local(puffer_start + Vector2i.RIGHT)
	return center - Vector2(cos(age * TAU / puff_cycle) * Grid.tile_size.x, 0)


func _touches(a: Vector2, b: Vector2, radius: float) -> bool:
	var nearest := Geometry2D.get_closest_point_to_segment(Vector2.ZERO, a, b)
	return nearest.length_squared() <= radius * radius


func contact(a: Vector2, b: Vector2, before: float, now: float) -> Dictionary:
	# Check the moving fish against the moving hazard even during a speed boost.
	for cell: Vector2i in hooks:
		if hook_down(hook_phase(cell,now)):
			var target := Grid.grid_to_local(cell)
			if _touches(a-target,b-target,HOOK_RADIUS):
				return {"kind":"hook","cell":cell}
	if puffer_start != Vector2i.ZERO and spiky(now):
		if _touches(a-puffer_position(before),b-puffer_position(now),PUFFER_RADIUS):
			return {"kind":"puffer"}
	return {}
