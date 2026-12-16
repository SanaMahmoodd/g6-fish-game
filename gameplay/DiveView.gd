extends Control
## One authoritative board is rendered once, even in split view.
## Each player sees a personal ring, name, and pickup feedback.
const Crew := preload("res://gameplay/CrewHud.gd")
const Motion := preload("res://gameplay/DiveMotion.gd")
const INK := Color("#07242f")
const CREAM := Color("#fff4db")
var viewer := 1
var dual := false
var _time := 0.0
var _board: SubViewport
var _events: Array[Dictionary] = []
var _warnings: Array[Dictionary] = []
var _frames: Dictionary = {}
var _avatars: Array[Texture2D] = []


func attach(parent: TextureRect, slot: int, split: bool, board: SubViewport) -> void:
	_board = board
	dual = split
	viewer = slot
	parent.texture = board.get_texture()
	for id in Constants.PLAYER_IDS:
		var icon := AtlasTexture.new()
		icon.atlas = preload("res://fish_ui/fish_lobby/assets/reef_fish.png")
		icon.region = Rect2(95,34,830,610) if id == 1 else Rect2(1340,136,710,467)
		_avatars.append(icon)
	parent.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	GameManager.pearl_collected.connect(_collect)
	GameManager.tide_hit.connect(_hit)
	GameManager.key_expired.connect(_expired)


func _hit(_id: int, cell: Vector2i) -> void:
	_warnings.append({"p": Grid.grid_to_local(cell), "age": 0.0, "text": "-2s"})


func _expired() -> void:
	if Grid.key != Constants.NO_CELL:
		_warnings.append({"p": Grid.grid_to_local(Grid.key), "age": 0.0, "text": "Key reset"})


func _collect(_pearl: String, id: int) -> void:
	if id not in Constants.PLAYER_IDS:
		return
	var pos := GameManager.player_position(id)
	_events.append({"p":pos,"who":id,"age":0.0})


func _process(delta: float) -> void:
	if not GameManager.is_running() and GameManager.caught == 0:
		return
	_time += delta
	for entry in _warnings:
		entry.age += delta
	while _warnings.size() and _warnings[0].age > 1.15:
		_warnings.pop_front()
	for entry in _events:
		entry.age += delta
	while _events.size() and _events[0].age > 1.5:
		_events.pop_front()
	if is_visible_in_tree():
		queue_redraw()


func _box(rect: Rect2, fill: Color, rim: Color, r: int) -> void:
	var key := Vector3i(fill.to_rgba32() >> 8,rim.to_rgba32() >> 8,r)
	if not _frames.has(key):
		var frame := StyleBoxFlat.new()
		frame.set_border_width_all(1)
		frame.set_corner_radius_all(r)
		_frames[key] = frame
	var panel: StyleBoxFlat = _frames[key]
	panel.bg_color = fill
	panel.border_color = rim
	draw_style_box(panel,rect)


func _text(pos: Vector2, content: String, pt: int, col: Color) -> void:
	var width := Crew.FONT.get_string_size(content, HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x
	draw_string(Crew.FONT, (pos + Vector2(-width*0.5,pt*0.32)).round(),content,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,col)


func _role_marker(cell: Vector2i, id: int, factor: float) -> void:
	if cell == Constants.NO_CELL or Grid.players.values().has(cell):
		return
	var at := Grid.grid_to_local(cell)*factor
	var color := Crew.accent(id)
	draw_arc(at, 30*factor, 0, TAU, 40, color, 2.2, true)
	var badge := at+Vector2(0, (31 if not dual else 23) * (1 if cell.y > 5 else -1))
	var dim := Vector2(28,18) if dual else Vector2(38,24)
	_box(Rect2(badge-dim/2,dim),INK,color,7)
	draw_texture_rect(_avatars[id-1],Rect2(badge-dim/2+Vector2(3,1),dim-Vector2(6,2)),false)


func _draw() -> void:
	if GameManager.current_stage == 0 or not Grid.players.has(1) or not Grid.players.has(2):
		return
	var factor := size.x/1280.0
	# Keep rings and nameplates attached to the fish during a shark hit.
	var camera := _board.canvas_transform
	camera.origin *= size / Vector2(_board.size)
	draw_set_transform_matrix(camera)
	var pt := 12 if dual else 15
	var positions := [Vector2.ZERO, GameManager.display_position(1)*factor, GameManager.display_position(2)*factor]
	var swap := GameManager.required_opener()
	if swap != 0:
		_role_marker(Grid.key,swap,factor)
		_role_marker(Grid.plate,3-swap,factor)
	if GameManager.caught:
		var p: Vector2 = positions[GameManager.caught]
		var strength := 1.0-smoothstep(0.12,0.66,GameManager.catch_age)
		var flash := Color("#ff9078",strength)
		draw_arc(p,(35.0+64.0*(1.0-strength))*factor,0,TAU,52,flash,2.7,true)
		return
	var own: Vector2 = positions[viewer]
	var radius := (38.5+sin(_time*3)*1.6)*factor
	var color := Crew.accent(viewer)
	draw_circle(own,radius,Color(color,0.09))
	draw_arc(own,radius,0,TAU,56,Color(color,0.84),1.6,true)
	for id in Constants.PLAYER_IDS:
		var p: Vector2 = positions[id]
		var gap: Vector2 = p - positions[3-id]
		var local := id == viewer
		var accent := Crew.accent(id)
		var nameplate := "You" if local else Crew.short_name(id)
		var w := Crew.FONT.get_string_size(nameplate,0,-1,pt).x+14.0
		var below := absf(gap.x)<w*0.7+24.0 and absf(gap.y)<80.0 and (gap.y>3 or (absf(gap.y)<=3 and id==2))
		var y := p.y+(1 if below else -1)*(24 if dual else 33)
		var h := float(pt+6)
		var at := Vector2(clampf(p.x,w/2+2,size.x-w/2-2),clampf(y,h/2+1,size.y-h/2-1))
		_box(Rect2(at-Vector2(w,h)*0.5,Vector2(w,h)),accent if local else INK,INK if local else accent,5)
		_text(at,nameplate,pt,INK if local else CREAM)
		var side := -1 if at.x+w/2+25>size.x else 1
		var tag := at+Vector2((w/2+12)*side,0)
		if GameManager.key_holder == id:
			var ndir := -1 if at.x+w/2+56>size.x else 1
			var mid := at + Vector2((w/2+25)*ndir,0)
			var tint := Color("#ff8678") if GameManager.key_left <= 2.0 else Color("#ffd478")
			_box(Rect2(mid-Vector2(23,10),Vector2(46,20)),INK,tint,6)
			draw_texture_rect(Motion.KEY,Rect2(mid-Vector2(22,10),Vector2(20,20)),false)
			_text(mid+Vector2(9,0),"%ds" % ceili(GameManager.key_left),13,tint)
		if GameManager.current_stage == 2 and not GameManager.is_swimming(id):
			for pearl in GameManager.TWIN_PEARLS:
				if Grid.pearls.get(pearl) == Grid.players[id]:
					var mid := at + Vector2((w/2+20)*side,0)
					_box(Rect2(mid-Vector2(18,10),Vector2(36,20)),INK,Color("#ffda77"),5)
					_text(mid,"1/2",13,Color("#ffda77"))
		if id in GameManager.at_exit:
			draw_circle(tag,4,Crew.MINT)
	# Indicate the valid interaction on the lock, never in the side panel.
	if GameManager.can_unlock(GameManager.key_holder):
		var gate := Grid.grid_to_local(Grid.active_gate) * factor
		var driver: int = NetworkManager.get_local_player_id()
		var active: bool = driver == 0 or driver == GameManager.key_holder
		var half := 10.0 if dual else 14.0
		draw_arc(gate, half+5.0, 0, TAU, 36, Crew.MINT, 2.2, true)
		if active:
			var cap := Rect2(gate-Vector2.ONE*half,Vector2.ONE*half*2.0)
			_box(cap.grow(1.5),INK,INK,5)
			_box(cap,Crew.MINT,CREAM,4)
			_text(gate,"E",15 if dual else 21,INK)
	for event in _events:
		var age: float = event.age
		var id: int = event.who
		var accent := Crew.accent(id)
		var p: Vector2 = event.p*factor
		var fade := 1.0-smoothstep(0.85,1.45,age)
		if age < 0.9:
			for j in 13:
				var a := TAU*j/13.0
				var s := p+Vector2.from_angle(a)*(15.0+54.0*(1.0-pow(1-age,3)))*(0.68+0.12*(j%4))
				var ray := Vector2.from_angle(a+age)*3.0*(1.0-age)
				for v: Vector2 in [ray,ray.orthogonal()]:
					draw_line(s-v,s+v,Color(accent if j%2 else CREAM,1.0-age),1.6,true)
		if id == viewer and fade>0:
			var at := Vector2(clampf(p.x+(-1 if p.x>120 else 1)*(81 if dual else 100),55,size.x-55),clampf(p.y-24*smoothstep(0,1.1,age),18,size.y-18))
			_box(Rect2(at-Vector2(50,14),Vector2(100,28)),Color(INK,fade),Color(accent,fade),8)
			draw_texture_rect(Motion.PEARL,Rect2(at-Vector2(47,13),Vector2(26,26)),false,Color(1,1,1,fade))
			_text(at+Vector2(11,0),"+1 Pearl",pt,Color(CREAM,fade))
		elif id != viewer and fade>0 and not (GameManager.current_stage == 2 and _events.size() >= 2):
			var txt := Crew.short_name(id)+" collected a pearl!"
			var w := Crew.FONT.get_string_size(txt,0,-1,pt).x+54
			var x := size.x-w-10 if own.x < w+12 and own.y < 65 else 10.0
			_box(Rect2(x,9,w,31),Color(INK,fade*0.96),Color(accent,fade),9)
			draw_texture_rect(_avatars[id-1],Rect2(x+5,13,31,22),false,Color(1,1,1,fade))
			_text(Vector2(x+w/2+12,24),txt,pt,Color(CREAM,fade))

	for warning in _warnings:
		var lift := 25.0*smoothstep(0,1.15,warning.age)
		var mid: Vector2 = warning.p*factor - Vector2(0,25+lift)
		mid.y = clampf(mid.y,14,size.y-14)
		var alarm_color := Color("#ff8b80") if warning.text == "-2s" else Color("#ffd478")
		var width := 50 if warning.text == "-2s" else 99
		_box(Rect2(mid-Vector2(width*0.5,12),Vector2(width,24)),INK,alarm_color,6)
		_text(mid,warning.text,pt,alarm_color)
