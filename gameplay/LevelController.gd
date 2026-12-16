extends Node
## Reads the Role 1 map markers and presents the authoritative dive in that scene.

const PlayerView = preload("res://gameplay/Player.gd")
const Patrol = preload("res://gameplay/Shark.gd")
const STAGES: Array[PackedScene] = [
	preload("res://fish_ui/stages/stage_01.tscn"),
	preload("res://fish_ui/stages/stage_02.tscn"),
	preload("res://fish_ui/stages/stage_03.tscn"),
	preload("res://fish_ui/stages/stage_04.tscn"),
]
# Stage 4 uses a full-board atlas illustration. Its water runs are marked with dots.
const TRENCH_TERRAIN := [
	"####################",
	"##......##.........#",
	"##.####.##.#######.#",
	"#...##..##...#.....#",
	"#.#.##.#####.#.###.#",
	"#.#................#",
	"#.#####.##.###.###.#",
	"#...#...##...#.....#",
	"###.#.######.#####.#",
	"##......##.........#",
	"####################",
]

@export var stage_durations := PackedFloat32Array([
	Constants.DEFAULT_DURATION, Constants.DEFAULT_DURATION,
	Constants.DEFAULT_DURATION, Constants.DEFAULT_DURATION,
])
@export var trench_patrol: Array[Vector2i] = [Vector2i(11, 5), Vector2i(17, 5)]
@export var shark_speed := 125.0
@export var shark_penalty_seconds := 3.0

var stage: Control
var _map: Node2D
var _shark: Sprite2D
var _pearl_views: Dictionary[String, Node2D] = {}
var _route_hint := ""
var _caught := 0
var _penalty_message_until := 0.0
var _hud_connections: Array[Signal]


func build(stage_id: int) -> Control:
	stage = STAGES[stage_id - 1].instantiate()
	return stage


func start(stage_id: int) -> void:
	_map = stage.get_node("Board/Map")
	_shark = stage.get_node_or_null("Shark")
	_route_hint = _label("Info/Routes").text
	_label("Info/Target").add_theme_font_size_override("font_size", 16)
	Grid.initialize_grid(_map.get_node("Seabed"))
	_load_terrain(stage_id)
	_load_markers()

	var patrol: Patrol
	if _shark and trench_patrol.size() >= 2:
		var points := PackedVector2Array()
		for cell in trench_patrol:
			points.append(Grid.grid_to_local(cell))
		patrol = Patrol.new(points, shark_speed, float(Grid.tile_size.x) * 0.41, shark_penalty_seconds)
		var initial_cell := Grid.world_to_grid(_shark.global_position)
		var initial := Grid.grid_to_local(initial_cell)
		if patrol.points.size() >= 2 and Geometry2D.get_closest_point_to_segment(
			initial, patrol.points[0], patrol.points[1]).is_equal_approx(initial):
			patrol.position = initial
	GameManager.pearl_collected.connect(_pearl_collected)
	_hud_connections = [GameManager.pearl_count_changed, GameManager.exit_progress_changed,
		GameManager.timer_updated, GameManager.pressure_plate_activated, GameManager.key_collected,
		GameManager.gate_opened]
	for event in _hud_connections:
		event.connect(_refresh_hud)
	GameManager.player_respawned.connect(_respawned)
	GameManager.begin_stage(stage_id, stage_durations[stage_id - 1], patrol)
	_refresh_hud()


func _exit_tree() -> void:
	for event in _hud_connections:
		event.disconnect(_refresh_hud)
	if GameManager.pearl_collected.is_connected(_pearl_collected):
		GameManager.pearl_collected.disconnect(_pearl_collected)
		GameManager.player_respawned.disconnect(_respawned)


func _load_terrain(stage_id: int) -> void:
	var seabed := _map.get_node("Seabed") as TileMapLayer
	for cell in seabed.get_used_cells():
		var wall := seabed.get_cell_atlas_coords(cell).y == 1
		if stage_id == 4:
			wall = TRENCH_TERRAIN[cell.y][cell.x] == "#"
		if wall:
			Grid.set_cell_type(cell, Constants.Cell.WALL)
	var reef := _map.get_node("ReefDetails") as TileMapLayer
	for cell in reef.get_used_cells():
		var tile := reef.get_cell_atlas_coords(cell)
		var solid := tile.x == 5 or (stage_id == 2 and tile.x <= 3)
		if solid and Grid.is_walkable(cell):
			Grid.set_cell_type(cell, Constants.Cell.OBSTACLE)
	for child in stage.get_children():
		if child is TextureRect and child.name.begins_with("Coral"):
			var cell := _control_cell(child)
			if Grid.is_walkable(cell):
				Grid.set_cell_type(cell, Constants.Cell.OBSTACLE)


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
	Grid.exit = _control_cell(stage.get_node("ExitBeacon"))
	if stage.has_node("Gate"):
		Grid.gate_cells[_control_cell(stage.get_node("Gate"))] = false
		Grid.plate = _control_cell(stage.get_node("PressurePad"))
		Grid.key = _control_cell(stage.get_node("KeyToken"))


func _process(_delta: float) -> void:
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


func _pearl_collected(pearl_id: String, _player_id: int) -> void:
	var view := _pearl_views[pearl_id]
	var animation := view.create_tween().set_parallel()
	animation.tween_property(view, "scale", view.scale * 1.6, 0.18)
	animation.tween_property(view, "modulate:a", 0.0, 0.18)
	animation.chain().tween_callback(view.hide)


func _respawned(player_id: int) -> void:
	_caught = player_id
	_penalty_message_until = GameManager.remaining - 3.5
	_refresh_hud()


func _refresh_hud(_value: Variant = null) -> void:
	var count := GameManager.collected.size()
	var crew := GameManager.at_exit.size()
	_label("Info/Target").text = "Team pearls: %d/%d" % [count, Constants.PEARLS_REQUIRED]
	_label("Info/Crew").text = "Crew at exit: %d/2" % crew
	_label("SharedClock/Time").text = GameManager.time_text()
	var my_id := NetworkManager.get_local_player_id()  # 0 in local mode
	for player_id in Constants.PLAYER_IDS:
		var control := "WASD" if player_id == 1 else "Arrows"
		if my_id != 0:
			control = "You" if player_id == my_id else "Partner"
		var status := "At exit" if player_id in GameManager.at_exit else control
		_label("Info/P%d" % player_id).text = "P%d · %s" % [player_id, status]
	(stage.get_node("ExitBeacon") as Control).modulate.a = 1.0 if GameManager.exit_active() else 0.45
	var hint := _route_hint
	if stage.has_node("Gate"):
		var gate_closed := Grid.gate_cells.values().has(false)
		(stage.get_node("Gate") as Control).modulate.a = 1.0 if gate_closed else 0.22
		(stage.get_node("KeyToken") as Control).visible = Grid.key != Constants.NO_CELL
		(stage.get_node("PressurePad") as Control).modulate.a = 1.0 if GameManager.plate_holder != 0 else 0.65
		if not gate_closed:
			hint = "Gate open. Watch the shark in the crossing." if _shark else "Gate open for both divers."
		elif my_id != 0 and GameManager.key_holder == my_id:
			hint = "You have the key. When your partner is on the plate, press E at the gate."
		elif my_id != 0 and GameManager.key_holder != 0:
			hint = "Your partner has the key. Sit on the pressure plate until the gate opens."
		elif GameManager.key_holder != 0:
			hint = "P%d has the key. Partner: hold the plate. Key holder: press E at the gate." % GameManager.key_holder
		else:
			hint = "Find the shell key. Have the other fish hold the pressure plate."
	if _caught != 0 and GameManager.remaining > _penalty_message_until:
		hint = "Shark sent P%d back. %s seconds lost." % [_caught, str(shark_penalty_seconds)]
	if crew == 1:
		hint = "Waiting for your partner."
	_label("Info/Routes").text = hint
