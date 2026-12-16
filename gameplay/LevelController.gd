extends Node
## Reads the Role 1 map markers and presents the authoritative dive in that scene.

const Crew := preload("res://gameplay/CrewHud.gd")
const Effects := preload("res://gameplay/SwimEffects.gd")
const PlayerView = preload("res://gameplay/Player.gd")
const Patrol = preload("res://gameplay/Shark.gd")
const STAGES: Array[PackedScene] = [
	preload("res://fish_ui/stages/stage_01.tscn"),
	preload("res://fish_ui/stages/stage_02.tscn"),
	preload("res://fish_ui/stages/stage_03.tscn"),
	preload("res://fish_ui/stages/stage_04.tscn"),
]
@export var stage_durations := PackedFloat32Array([
	Constants.DEFAULT_DURATION, Constants.DEFAULT_DURATION,
	Constants.DEFAULT_DURATION, Constants.DEFAULT_DURATION,
])
@export var trench_patrol: Array[Vector2i] = [Vector2i(11, 5), Vector2i(17, 5)]
@export var shark_speed := 125.0

var animate := true
var display := preload("res://gameplay/DiveDisplay.gd").new()
var board: SubViewport
var stage: Control
var _map: Node2D
var _shark: Sprite2D
var _puzzles: Array[Dictionary] = []
var _pearl_views: Dictionary[String, Node2D] = {}
var hud := Crew.new()
var _hud_connections: Array[Signal]
var _powers_active := Vector2i.ZERO


func build(stage_id: int) -> Control:
	stage = STAGES[stage_id - 1].instantiate()
	return stage


func start(stage_id: int) -> void:
	add_child(display)
	board = display.build(stage,hud,animate)
	_map = board.get_node("Map")
	_shark = board.get_node_or_null("Shark")
	hud.bind(stage.get_node("Info"))
	var fx := Effects.new()
	fx.motion = animate
	_map.add_child(fx)
	_map.move_child(fx, _map.get_node("PlayerStarts").get_index())
	Grid.initialize_grid(_map.get_node("Seabed"))
	_load_terrain(stage_id)
	_load_markers()

	var patrol: Patrol
	if _shark and trench_patrol.size() >= 2:
		var points := PackedVector2Array()
		for cell in trench_patrol:
			points.append(Grid.grid_to_local(cell))
		patrol = Patrol.new(points, shark_speed, float(Grid.tile_size.x) * 0.55)
		var initial_cell := Grid.world_to_grid(_shark.global_position)
		var initial := Grid.grid_to_local(initial_cell)
		if patrol.points.size() >= 2 and Geometry2D.get_closest_point_to_segment(
			initial, patrol.points[0], patrol.points[1]).is_equal_approx(initial):
			patrol.position = initial
	GameManager.pearl_collected.connect(_pearl_collected)
	_hud_connections = [GameManager.pearl_count_changed, GameManager.exit_progress_changed,
		GameManager.timer_updated, GameManager.pressure_plate_activated, GameManager.key_collected,
		GameManager.gate_opened, GameManager.key_expired, GameManager.ability_used, GameManager.game_state_changed]
	for event in _hud_connections:
		event.connect(_refresh_hud)
	GameManager.begin_stage(stage_id, stage_durations[stage_id - 1], patrol)
	if stage_id > 1:
		var danger_view := preload("res://gameplay/DangerView.gd").new()
		danger_view.name = "ReefDanger"
		danger_view.motion = animate
		danger_view.z_index = 1
		_map.add_child(danger_view)
	display.begin()
	_refresh_hud()


func _exit_tree() -> void:
	for event in _hud_connections:
		event.disconnect(_refresh_hud)
	if GameManager.pearl_collected.is_connected(_pearl_collected):
		GameManager.pearl_collected.disconnect(_pearl_collected)


func _load_terrain(stage_id: int) -> void:
	var bed := _map.get_node("Seabed") as TileMapLayer
	var details := _map.get_node("ReefDetails") as TileMapLayer
	for cell in bed.get_used_cells():
		var tile := bed.get_cell_tile_data(cell)
		# Use the painted surface, including the full-board trench atlas.
		# Unknown or missing ground never grants passage.
		if not tile or tile.get_custom_data("surface") != "sand":
			Grid.set_cell_type(cell, Constants.Cell.WALL)
			continue
		# The first three biomes use corner terrains. A ridge across both
		# corners closes an edge, even when the next tile is another pool.
		if stage_id < 4 and tile.terrain_set != -1:
			var tl := tile.get_terrain_peering_bit(TileSet.CELL_NEIGHBOR_TOP_LEFT_CORNER) == 1
			var tr := tile.get_terrain_peering_bit(TileSet.CELL_NEIGHBOR_TOP_RIGHT_CORNER) == 1
			var bl := tile.get_terrain_peering_bit(TileSet.CELL_NEIGHBOR_BOTTOM_LEFT_CORNER) == 1
			var br := tile.get_terrain_peering_bit(TileSet.CELL_NEIGHBOR_BOTTOM_RIGHT_CORNER) == 1
			if tl and tr and bl and br:
				# A sealed decorative pool, cut off on all four sides.
				Grid.set_cell_type(cell, Constants.Cell.WALL)
				continue
			if tr and br:
				Grid.close_edge(cell, cell + Vector2i.RIGHT)
			if bl and br:
				Grid.close_edge(cell, cell + Vector2i.DOWN)
	for cell in details.get_used_cells():
		var detail := details.get_cell_tile_data(cell)
		if detail and detail.get_custom_data("surface") == "pebbles" and Grid.is_walkable(cell):
			Grid.set_cell_type(cell, Constants.Cell.OBSTACLE)
	if stage_id < 4:
		_draw_shoreline(bed, stage_id)


func _draw_shoreline(bed: TileMapLayer, stage_id: int) -> void:
	# A tiny texture built once per level. G/B mark closed seams between
	# water cells, A distinguishes pebbles. The trench already has exact banks.
	var lanes := Image.create(Grid.bounds.size.x, Grid.bounds.size.y, false, Image.FORMAT_RGBA8)
	for cell in bed.get_used_cells():
		var stone := Grid.get_cell_type(cell) == Constants.Cell.OBSTACLE
		var closed_right := Grid.is_walkable(cell + Vector2i.RIGHT) and not Grid.can_step(cell, cell + Vector2i.RIGHT)
		var closed_left := Grid.is_walkable(cell + Vector2i.LEFT) and not Grid.can_step(cell, cell + Vector2i.LEFT)
		lanes.set_pixelv(cell - Grid.bounds.position, Color(
			float(Grid.is_walkable(cell) or stone), float(closed_right and Grid.is_walkable(cell)),
			float(closed_left and Grid.is_walkable(cell)), float(not stone)))
	var shoreline := ShaderMaterial.new()
	shoreline.shader = preload("res://gameplay/reef_edges.gdshader")
	shoreline.set_shader_parameter("lanes", ImageTexture.create_from_image(lanes))
	shoreline.set_shader_parameter("board_origin", bed.global_position)
	shoreline.set_shader_parameter("step_size", bed.global_scale * Vector2(Grid.tile_size))
	shoreline.set_shader_parameter("rim", [Color("#faebae"), Color("#ffd690"), Color("#c6d3ff")][stage_id-1])
	bed.material = shoreline


func _load_markers() -> void:
	for player_id in Constants.PLAYER_IDS:
		var marker := _map.get_node("PlayerStarts/Player%d" % player_id) as Marker2D
		var cell := Grid.world_to_grid(marker.global_position)
		Grid.starts[player_id] = cell
		Grid.players[player_id] = cell
		marker.set_script(PlayerView)
		marker.bind(player_id)
	for marker: Marker2D in _map.get_node("PearlPositions").get_children():
		var pearl_id := String(marker.name)
		Grid.pearls[pearl_id] = Grid.world_to_grid(marker.global_position)
		_pearl_views[pearl_id] = marker.get_node("Pearl")
		if stage.name == "Stage2" and pearl_id in GameManager.TWIN_PEARLS:
			_pearl_views[pearl_id].self_modulate = Color("#ffcc53")
	Grid.exit = _control_cell(board.get_node("ExitBeacon"))
	for suffix in ["", "2"]:
		var door := board.get_node_or_null("Gate" + suffix) as TextureRect
		if door == null:
			continue
		var pad := board.get_node("PressurePad" + suffix) as TextureRect
		var token := board.get_node("KeyToken" + suffix) as TextureRect
		var cell := _control_cell(door)
		Grid.add_gate(cell, _control_cell(token), _control_cell(pad))
		_puzzles.append({"cell": cell, "door": door, "pad": pad, "token": token})


func _process(_delta: float) -> void:
	var flags := Vector2i(int(GameManager.ability_active(1)), int(GameManager.ability_active(2)))
	if flags != _powers_active:
		_powers_active = flags
		_refresh_hud()
	else:
		hud.update_skills()
		display.update_powers()
	if _shark and GameManager.shark and GameManager.current_stage == 4:
		_shark.global_position = Grid.local_to_world(GameManager.shark.position)
		var heading := GameManager.shark.heading
		var shark_view := _shark.get_node("Water/Heading") as Node3D
		if heading.x < 0.0:
			# Turn around instead of rolling over, so the shark stays upright.
			shark_view.rotation = Vector3(0, PI, 0)
		else:
			shark_view.rotation = Vector3(0, 0, heading.angle())
		var stroke := _shark.get_node("Water/Heading/Model/AnimationPlayer") as AnimationPlayer
		stroke.speed_scale = 1.0 if GameManager.is_running() else 0.0


func _control_cell(control: Control) -> Vector2i:
	return Grid.world_to_grid(control.get_global_transform() * (control.size * 0.5))


func _label(path: String) -> Label:
	return stage.get_node(path)


func _pearl_collected(pearl_id: String, player_id: int) -> void:
	hud.pickup(player_id)
	var view := _pearl_views[pearl_id]
	var animation := view.create_tween().set_parallel()
	animation.tween_property(view, "scale", view.scale * 1.6, 0.18)
	animation.tween_property(view, "modulate:a", 0.0, 0.18)
	animation.chain().tween_callback(view.hide)


func _refresh_hud(_value: Variant = null) -> void:
	if not GameManager.current_stage:
		return
	hud.refresh()
	_label("SharedClock/Time").text = GameManager.time_text()
	(board.get_node("ExitBeacon") as Control).modulate.a = 1.0 if GameManager.exit_active() else 0.45
	for puzzle in _puzzles:
		var active: bool = puzzle.cell == Grid.active_gate
		puzzle.door.visible = not Grid.gate_cells[puzzle.cell]
		puzzle.door.modulate = Color.WHITE if active else Color("#98a6cf")
		puzzle.token.visible = active and Grid.key != Constants.NO_CELL
		puzzle.pad.visible = active
		puzzle.pad.modulate.a = 1.0 if GameManager.plate_holder != 0 else 0.82
	display.refresh()
