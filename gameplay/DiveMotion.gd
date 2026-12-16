extends Node2D
## Decorative movement for the stage briefing and the team summary.
const Crew := preload("res://gameplay/CrewHud.gd")
const BUBBLE := preload("res://fish_ui/fish_menu/assets/bubble.png")
const TITLES := ["Sunlit Shoals", "Kelp Crossing", "Moonlit Grotto", "Fangtooth Trench"]
const KEY := preload("res://fish_ui/stages/art/shell_key.svg")
const PAD := preload("res://fish_ui/stages/art/pressure_pad.svg")
const EXIT := preload("res://fish_ui/fish_hud/assets/exit_beacon.svg")
const PEARL := preload("res://fish_ui/fish_hud/assets/pearl.svg")
const SUMMARY := "Center/Card/Summary/"
var intro := false
var elapsed := 0.0
var moving := true
var actors: Array[Sprite2D] = []
var won := false
const MOOD := preload("res://gameplay/reef_mood.gdshader")
var faces: Array[ShaderMaterial] = []
var tears: Node2D


static func icon(widget: Control, id: int) -> void:
	widget.draw.connect(func() -> void:
		var r := widget.size.x * 0.465
		var at := widget.size / 2.0
		var c := Crew.accent(id)
		widget.draw_circle(at, r, Color("#082835"), true, -1, true)
		widget.draw_arc(at, r, 0, TAU, 50, c, maxf(1.0,r * 0.055), true)
		if id == 1:
			var path := PackedVector2Array()
			for v: Vector2 in [Vector2(2,-24),Vector2(-16,3),Vector2(-4,3),Vector2(-10,24),Vector2(18,-6),Vector2(5,-6),Vector2(13,-24)]:
				path.append(at + r * v / 36.0)
			widget.draw_colored_polygon(path,c)
			widget.draw_line(at + Vector2(-0.62,-0.24)*r, at + Vector2(-0.34,-0.24)*r, c, 1.5, true)
		else:
			for d: float in [0.32, 0.61]:
				widget.draw_arc(at, d*r, 0, TAU, 40, c, 1.1, true)
			widget.draw_line(at, at + Vector2(0.45,-0.45)*r, c, 1.6, true)
			widget.draw_circle(at + Vector2(-0.26,0.21)*r, r*0.105,c)
			widget.draw_circle(at + Vector2(0.14,-0.4)*r, r*0.097,Color.WHITE)
	)


static func place_guide(root: Node, left: float, y: float) -> void:
	# Leave the companion entirely optional for the standalone playtest.
	var guide := root.get_node_or_null("/root/OceanGuideUi")
	if guide and guide.get("toggle_button") is Button:
		var btn: Button = guide.toggle_button
		btn.offset_left = left - 1152
		btn.offset_top = y
		btn.offset_right = left - 1152 + 158
		btn.offset_bottom = y + 42


func setup(stage_id: int, animate: bool, victory := false) -> void:
	moving = animate
	won = victory
	var root := get_parent()
	intro = root.has_node("Goal")
	var title: String = TITLES[stage_id - 1]
	for id in Constants.PLAYER_IDS:
		var fish: Sprite2D = root.get_node("Fish%d" % id)
		actors.append(fish)
		fish.scale *= (0.955 if intro else 0.93) if id == 1 else (1.21 if intro else 1.16)
		if not intro:
			_expression(fish,id)
		if not moving:
			fish.get_node("Water/Heading/Model/AnimationPlayer").speed_scale = 0.0
		var card: Panel = root.get_node(("P%d" if intro else SUMMARY + "Crew/P%d") % id)
		icon(card.get_node("Power"), id)
		var label: Label = card.get_node("Nickname")
		label.text = NetworkManager.diver_name(id)
		label.tooltip_text = label.text
		if label.get_theme_font("font").get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.get_theme_font_size("font_size")).x > label.size.x:
			label.add_theme_font_size_override("font_size", 23 if intro else 18)
		if intro:
			_reveal(card, 0.3 + id * 0.12)
		else:
			var badge := card.get_node("Avatar") as TextureRect
			badge.texture = fish.texture
			badge.position = Vector2(13,1)
			badge.size = Vector2(69,69)
			_summary(card, id)
			_reveal(card, 0.6 + id * 0.13)
	if intro:
		root.get_node("Stage").text = "%s CO-OP   /   STAGE %02d OF 04" % ["ONLINE" if NetworkManager.is_online_game() else "LOCAL", stage_id]
		root.get_node("Title").text = title
		var brief := ["", "Cross on green. Hold both golden pearls at the same time.",
			"Press E at the gate within 7s of taking the key. Swap roles for gate two.",
			"5s per key. Press E at the gate. Three shark bites end the dive."]
		if stage_id > 1:
			root.get_node("Goal").text = brief[stage_id - 1]
		_reveal(root.get_node("Goal"), 0.14)
	else:
		place_guide(root, 965, 32)
		if not won:
			tears = Node2D.new()
			tears.name = "Tears"
			root.add_child(tears)
			tears.draw.connect(_draw_tears)
			root.get_node("Veil").color = Color(0.016,0.097,0.214,0.61)
		var summary := root.get_node(SUMMARY.trim_suffix("/"))
		summary.get_node("Reason").text = "%s   /   STAGE %02d" % [title.to_upper(),stage_id] if won else "TIME IS UP   /   " + title.to_upper()
		var main_card: Panel = root.get_node("Center/Card")
		var material := ShaderMaterial.new()
		material.shader = preload("res://gameplay/result_panel.gdshader")
		main_card.material = material
		_reveal(main_card,0.0)
		_reveal(summary.get_node("Stats"),0.37)
		_reveal(summary.get_node("SharedTime"),0.37)
		for button in ["Again","Lobby"]:
			_reveal(summary.get_node(button),0.95)
		for i in 5:
			var pearl: TextureRect = summary.get_node("Pearls/Pearl%d" % (i+1))
			pearl.pivot_offset = pearl.size / 2.0
			if moving:
				pearl.scale = Vector2.ZERO
				var tw := pearl.create_tween()
				tw.tween_interval(0.14 + i*0.095)
				tw.tween_property(pearl, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_process(0.0)
	set_process(moving)


func _expression(fish: Sprite2D, id: int) -> void:
	# Only the result instance receives a new material. The shared GLB keeps its
	# original skin, pose and fin animation for the next round.
	var model := fish.get_node("Water/Heading/Model/Swimmer") as MeshInstance3D
	var material := ShaderMaterial.new()
	material.shader = MOOD
	var base := model.get_active_material(0) as StandardMaterial3D
	material.set_shader_parameter("scales", base.albedo_texture)
	material.set_shader_parameter("gold", id == 1)
	material.set_shader_parameter("joyful", won)
	model.material_override = material
	faces.append(material)
	fish.get_node("Water/Heading/Model/AnimationPlayer").speed_scale = 1.65 if won else 0.48


func _summary(card: Panel, id: int) -> void:
	var n := GameManager.personal_count(id)
	card.get_node("Count").text = str(n)
	card.get_node("Unit").text = "pearl" if n == 1 else "pearls"
	card.get_node("Status").text = "x%d" % GameManager.ability_uses[id]
	var badge: TextureRect = card.get_node("Badge")
	var role: Label = card.get_node("Role")
	if GameManager.gate_owners.size() > 1:
		var keys := GameManager.gate_owners.values().count(id)
		badge.texture = KEY if keys > 0 else PAD
		role.text = ["Held both switches", "Opened one gate", "Opened both gates"][keys]
	elif GameManager.gate_opener != 0:
		badge.texture = KEY if GameManager.gate_opener == id else PAD
		role.text = "Unlocked the gate" if GameManager.gate_opener == id else "Held the switch"
	elif GameManager.key_holder == id:
		badge.texture = KEY
		role.text = "Found the shell key"
	elif GameManager.plate_holder == id:
		badge.texture = PAD
		role.text = "Held the switch"
	elif GameManager.at_exit.has(id):
		badge.texture = EXIT
		role.text = "Reached the exit"
	else:
		badge.texture = PEARL
		role.text = "Searched the reef"


func _reveal(item: Control, delay: float) -> void:
	if not moving:
		return
	var y := item.position.y
	item.position.y += 12
	item.modulate.a = 0
	var show_up := item.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	show_up.tween_interval(delay)
	show_up.tween_property(item, "position:y", y, 0.43)
	show_up.parallel().tween_property(item, "modulate:a", 1.0, 0.43)


func _process(delta: float) -> void:
	elapsed += delta
	var t := elapsed if moving else 1.5
	var approach := pow(maxf(0.0, 1.0 - t), 3.0)
	for i in actors.size():
		var s := 1.0 if i == 0 else -1.0
		var fish := actors[i]
		fish.position.x = (321 + 510*i if intro else 127 + 898*i) + s * (16*sin(1.12*t+i)-110*approach)
		fish.position.y = (301 + 11*sin(1.82*t+i*1.8)) if intro else (277+29*sin(t+i*2))
		fish.rotation = s * 0.075 * sin(1.8*t + i*3)
		if not intro:
			var phase := t*4.0 + i*1.3
			if won:
				var hop := pow(0.5+0.5*sin(phase),1.45)
				fish.position.y = 302 - 61*hop + 12*approach
				fish.rotation = s*(-0.10 - 0.18*cos(phase))
			else:
				fish.position.y = 324 - 73*pow(maxf(0.0,1.0-t*0.79),2) + 7*sin(1.9*t+i)
				fish.rotation = s*(0.265 + 0.036*sin(t*2.45+i))
			fish.position.x = 122 + 908*i + s*(7*sin(1.76*t+i)-100*approach)
			faces[i].set_shader_parameter("beat", phase if won else phase*0.62)
	if is_instance_valid(tears):
		tears.queue_redraw()
	if intro:
		var pearl: TextureRect = get_parent().get_node("Pearl")
		pearl.position.y = 276.0 + sin(t*2.65)*4.0
	queue_redraw()


func _draw() -> void:
	if intro:
		for y in range(0,648,3):
			var opacity := 0.7*smoothstep(245,635,y) + 0.55*(1.0-smoothstep(0,160,y))
			draw_rect(Rect2(0,y,1152,3),Color(0.01,0.12,0.17,opacity))
	for i in range(55):
		var x := fposmod(457*i,1152) + 14*sin(0.67*elapsed+i)
		var y := 675-fposmod(239*i + (13+i%29)*elapsed,724)
		var d := 6.0 + (i%12)
		if i%3 == 0:
			draw_texture_rect(BUBBLE,Rect2(x,y,d,d),false,Color(1,1,1,0.44))
		elif not intro and won and (x<232 or x>920):
			var p := Vector2(x,648.0-fposmod(y+110*elapsed,680))
			var l := Vector2(3+i%5,0).rotated(elapsed+i)
			var m := l.orthogonal()
			draw_colored_polygon(PackedVector2Array([p-l,p-m*0.22,p+l,p+m*0.22]),Color("#ffedaa"))
			draw_colored_polygon(PackedVector2Array([p-m,p-l*0.22,p+m,p+l*0.22]),Color("#ffedaa"))
		else:
			draw_circle(Vector2(x,y),0.8+0.35*(i%4),Color(0.78,1.0,1.0,0.35))
	for i in actors.size():
		if not intro and won:
			for k in 3:
				var f := fposmod(elapsed*0.71+0.32*k+0.28*i,1.0)
				var pos := actors[i].position + Vector2(51*(k-1)+sin(5*f)*6, -68-68*f)
				var size := (9+4*(k%2))*sin(PI*f)
				_heart(pos,size,Color("#ff9478") if k != 1 else Color("#ffdbc4"))
		for j in 12:
			var f := fposmod(elapsed + 0.321*j,1)
			var q := actors[i].position + Vector2((1 if i else -1)*(79+90*f),20*sin(j*8+f*5)-28*f)
			draw_texture_rect(BUBBLE,Rect2(q,Vector2.ONE*(4+j%6)),false,Color(1,1,1,sin(PI*f)*0.75))

func _heart(pos: Vector2, r: float, col: Color) -> void:
	if r < 0.35:
		return
	var points := PackedVector2Array()
	for j in 44:
		var a := TAU*j/44
		var u := sin(a)
		points.append(pos + r*Vector2(u*u*u,(-13*cos(a)+5*cos(2*a)+2*cos(3*a)+cos(4*a))/16.0))
	draw_colored_polygon(points,col)
	draw_circle(pos+Vector2(-0.45,-0.33)*r,0.15*r,Color("#fffbdb"))


func _draw_tears() -> void:
	for i in actors.size():
		var a := actors[i]
		var eye := Vector2(52,9) if i==0 else Vector2(-49,-2)
		var f := fposmod(elapsed*0.82+0.41*i,1.0) if moving else 0.18
		var pos := a.position + eye.rotated(a.rotation) + Vector2((-4 if i==0 else 4)*f, 4+f*f*106)
		var size := (0.44+0.60*smoothstep(0.0,0.52,f))*(1.-smoothstep(0.78,1.,f))
		_tear(pos,size)


func _tear(pos: Vector2, r: float) -> void:
	if r < 0.05:
		return
	var points := PackedVector2Array([pos+Vector2(0,-13)*r])
	for j in 23:
		points.append(pos + Vector2.from_angle(-0.57 + 4.28*j/22)*r*6.8)
	tears.draw_colored_polygon(points,Color("#55cffa"))
	points.append(points[0])
	tears.draw_polyline(points,Color("#c0ffff"),1.35,true)
	tears.draw_circle(pos+Vector2(-2,-2)*r,2*r,Color.WHITE)
