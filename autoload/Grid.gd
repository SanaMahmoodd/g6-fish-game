extends Node

var bounds := Rect2i()
var tile_size := Vector2i.ZERO
var players: Dictionary[int, Vector2i] = {}
var starts: Dictionary[int, Vector2i] = {}
var pearls: Dictionary[String, Vector2i] = {}
var gate_cells: Dictionary[Vector2i, bool] = {}
var plate := Constants.NO_CELL
var key := Constants.NO_CELL
var exit := Constants.NO_CELL
var enemy := Constants.NO_CELL

var _terrain: Dictionary[Vector2i, int] = {}
var _map: TileMapLayer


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
	players.clear()
	starts.clear()
	pearls.clear()
	gate_cells.clear()
	plate = Constants.NO_CELL
	key = Constants.NO_CELL
	exit = Constants.NO_CELL
	enemy = Constants.NO_CELL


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


func get_neighbors(cell: Vector2i) -> Array[Vector2i]:
	var neighbors: Array[Vector2i] = []
	for direction in Constants.DIRECTIONS:
		var next := cell + direction
		if is_walkable(next):
			neighbors.append(next)
	return neighbors
