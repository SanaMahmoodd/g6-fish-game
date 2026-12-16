extends Node

var bounds := Rect2i()
var tile_size := Vector2i.ZERO
var players: Dictionary[int, Vector2i] = {}
var starts: Dictionary[int, Vector2i] = {}
var pearls: Dictionary[String, Vector2i] = {}
var gate_cells: Dictionary[Vector2i, bool] = {}
# Authored in encounter order. Only the current key and switch can be used.
var gate_keys: Dictionary[Vector2i, Vector2i] = {}
var gate_plates: Dictionary[Vector2i, Vector2i] = {}
var active_gate := Constants.NO_CELL
var plate := Constants.NO_CELL
var key := Constants.NO_CELL
var exit := Constants.NO_CELL
var enemy := Constants.NO_CELL

var _terrain: Dictionary[Vector2i, int] = {}
var _map: TileMapLayer
# Some sand tiles touch along a painted ridge, even though both centers are water.
var _banks: Dictionary[Vector2i, Array] = {}


func initialize_grid(layer: TileMapLayer) -> void:
	reset_grid()
	_map = layer
	bounds = layer.get_used_rect()
	tile_size = layer.tile_set.tile_size
	for cell in layer.get_used_cells():
		_terrain[cell] = Constants.Cell.WATER


func reset_grid() -> void:
	_map = null
	bounds = Rect2i()
	tile_size = Vector2i.ZERO
	_terrain.clear()
	_banks.clear()
	players.clear()
	starts.clear()
	pearls.clear()
	gate_cells.clear()
	gate_keys.clear()
	gate_plates.clear()
	active_gate = Constants.NO_CELL
	plate = Constants.NO_CELL
	key = Constants.NO_CELL
	exit = Constants.NO_CELL
	enemy = Constants.NO_CELL


func add_gate(cell: Vector2i, token: Vector2i, pad: Vector2i) -> void:
	gate_cells[cell] = false
	gate_keys[cell] = token
	gate_plates[cell] = pad
	if active_gate == Constants.NO_CELL:
		select_next_gate()


func select_next_gate() -> void:
	active_gate = Constants.NO_CELL
	key = Constants.NO_CELL
	plate = Constants.NO_CELL
	for cell in gate_cells:
		if not gate_cells[cell]:
			active_gate = cell
			key = gate_keys[cell]
			plate = gate_plates[cell]
			return


func beside_active_gate(cell: Vector2i) -> bool:
	return (active_gate != Constants.NO_CELL and active_gate - cell in Constants.DIRECTIONS
		and is_walkable(cell) and not _banks.get(cell, []).has(active_gate))


func world_to_grid(world: Vector2) -> Vector2i:
	return _map.local_to_map(_map.to_local(world))


func grid_to_world(cell: Vector2i) -> Vector2:
	return local_to_world(grid_to_local(cell))


func local_to_world(point: Vector2) -> Vector2:
	return _map.to_global(point)


func grid_to_local(cell: Vector2i) -> Vector2:
	return _map.map_to_local(cell)


func local_to_grid(point: Vector2) -> Vector2i:
	return _map.local_to_map(point)


func is_inside_grid(cell: Vector2i) -> bool:
	return bounds.has_point(cell)


func is_walkable(cell: Vector2i) -> bool:
	return (_terrain.get(cell, Constants.Cell.WALL) == Constants.Cell.WATER
		and gate_cells.get(cell, true))


func get_cell_type(cell: Vector2i) -> int:
	if gate_cells.has(cell):
		return Constants.Cell.GATE
	if cell == plate and is_inside_grid(cell):
		return Constants.Cell.PLATE
	if cell == key and is_inside_grid(cell):
		return Constants.Cell.KEY
	if cell == exit and is_inside_grid(cell):
		return Constants.Cell.EXIT
	if pearls.values().has(cell):
		return Constants.Cell.PEARL
	return _terrain.get(cell, Constants.Cell.WALL)


func set_cell_type(cell: Vector2i, terrain: int) -> void:
	if is_inside_grid(cell):
		_terrain[cell] = terrain


func close_edge(a: Vector2i, b: Vector2i) -> void:
	for cell in [a, b]:
		if not _banks.has(cell):
			_banks[cell] = []
	_banks[a].append(b)
	_banks[b].append(a)


func can_step(origin: Vector2i, target: Vector2i) -> bool:
	return (target - origin in Constants.DIRECTIONS and is_walkable(origin)
		and is_walkable(target) and not _banks.get(origin, []).has(target))


func get_neighbors(cell: Vector2i) -> Array[Vector2i]:
	var neighbors: Array[Vector2i] = []
	for direction in Constants.DIRECTIONS:
		var next := cell + direction
		if can_step(cell, next):
			neighbors.append(next)
	return neighbors
