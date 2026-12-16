extends Marker2D
## Attached to the existing player start marker in the live instance of a stage.

var player_id: int
var _fish: Sprite2D
var _stroke: AnimationPlayer
var _tag: Label
var _turn: Tween


func bind(id: int) -> void:
	player_id = id
	_fish = get_node("Fish")
	# Fit the whole viewport inside a tile, even while turning at a corner.
	_fish.scale = Vector2.ONE * (Grid.tile_size.x * 0.98 / _fish.texture.get_width())
	z_index = 2
	_tag = get_node("PlayerLabel")
	_tag.hide() # Personal nameplates are drawn independently by DiveView.
	_stroke = get_node("Fish/Water/Heading/Model/AnimationPlayer")
	GameManager.player_move_started.connect(_face)
	_stroke.speed_scale = 0.4
	set_process(true)


func _process(_delta: float) -> void:
	if not Grid.players.has(player_id):
		return
	global_position = Grid.local_to_world(GameManager.display_position(player_id))
	if GameManager.caught == player_id:
		var age := GameManager.catch_age
		if GameManager.cause == "hook":
			rotation = -0.45 * smoothstep(0,0.2,age) + sin(age*37.0)*0.12
		else:
			modulate.a = 1.0 - smoothstep(0.10,0.56,age)
			scale = Vector2.ONE * (1.0 - smoothstep(0.12,0.56,age)*0.75)
	var swimming := GameManager.is_swimming(player_id)
	var active := GameManager.is_running()
	var stroke_speed := 2.1 if player_id == 1 and GameManager.ability_active(1) else 1.3
	_stroke.speed_scale = (stroke_speed if swimming else 0.4) if active else 0.0


func _face(id: int, direction: Vector2i) -> void:
	if id != player_id:
		return
	_fish.flip_h = false
	var heading := get_node("Fish/Water/Heading") as Node3D
	var yaw := PI if direction == Vector2i.LEFT else 0.0
	var pitch := -float(direction.y)*1.18
	var target := Vector3(0,yaw,pitch)
	if heading.rotation.is_equal_approx(target):
		return
	if _turn:
		_turn.kill()
	_turn = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_turn.tween_property(heading, "rotation", target, 0.111)
