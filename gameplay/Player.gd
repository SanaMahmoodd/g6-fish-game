extends Marker2D
## Attached to the existing player start marker in the live instance of a stage.

var player_id: int
var _fish: Sprite2D
var _stroke: AnimationPlayer


func bind(id: int) -> void:
	player_id = id
	_fish = get_node("Fish")
	_stroke = get_node("Fish/Water/Heading/Model/AnimationPlayer")
	GameManager.player_move_started.connect(_face)
	_stroke.speed_scale = 0.4
	set_process(true)


func _process(_delta: float) -> void:
	if not Grid.players.has(player_id):
		return
	global_position = Grid.local_to_world(GameManager.player_position(player_id))
	var swimming := GameManager.is_swimming(player_id)
	var active := GameManager.is_running()
	_stroke.speed_scale = (1.3 if swimming else 0.4) if active else 0.0


func _face(id: int, direction: Vector2i) -> void:
	if id != player_id:
		return
	_fish.flip_h = false
	var heading := get_node("Fish/Water/Heading") as Node3D
	if direction == Vector2i.LEFT:
		# Turn around instead of rolling over, so the fish stays upright.
		heading.rotation = Vector3(0, PI, 0)
	else:
		heading.rotation = Vector3(0, 0, -Vector2(direction).angle())
