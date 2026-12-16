extends Node2D
## Board-local effects are shared by both views and never participate in collisions.
const MINT := Color("#85ffdc")
const BLUE := Color("#86efff")
const GOLD := Color("#ffbd65")
const BUBBLE := preload("res://fish_ui/fish_menu/assets/bubble.png")
var _trail: Array[Vector2] = []
var motion := true
var t := 0.0
var _gate_time := -10.0
var _opened := Constants.NO_CELL
var _sonar := Vector2.ZERO
var _impact := Vector2.ZERO
var _bite_at := -1.0


func _ready() -> void:
	GameManager.gate_opened.connect(_open)
	GameManager.ability_used.connect(_power)
	GameManager.player_respawned.connect(_hit)


func _hit(_id: int) -> void:
	if GameManager.current_stage == 4 and GameManager.shark:
		_impact = GameManager.shark.position
		_bite_at = t
		queue_redraw()


func _open() -> void:
	_gate_time = t
	_opened = GameManager.gate_owners.keys().back()


func _power(id: int) -> void:
	if id == 2:
		_sonar = GameManager.player_position(id)


func _process(delta: float) -> void:
	if not GameManager.is_running():
		return
	t += delta
	if motion and GameManager.ability_active(1):
		var p := GameManager.player_position(1)
		if not _trail.is_empty() and _trail.back().distance_to(p)>64:
			_trail.clear()
		if _trail.is_empty() or _trail.back().distance_to(p)>4:
			_trail.append(p)
			if _trail.size()>18:
				_trail.pop_front()
		elif not GameManager.is_swimming(1):
			_trail.pop_front()
	else:
		_trail.clear()
	queue_redraw()


func _glow(at: Vector2, radius: float, color: Color) -> void:
	for j in range(12,0,-1):
		draw_circle(at,radius*(j/12.0),Color(color,0.075*(1-j/13.0)))


# The spiral and check mark remain distinct even without color or motion.
func _vortex(cell: Vector2i) -> void:
	var tide := GameManager.tide
	var p := Grid.grid_to_local(cell)
	var phase := tide.phase(cell)
	var hot := phase >= tide.calm
	var closing := not hot and tide.calm - phase < tide.WARNING
	var tint := Color("#ff786f") if hot else (Color("#ffd077") if closing else MINT)
	var fraction := (tide.period - phase) / (tide.period - tide.calm) if hot else (tide.calm - phase) / tide.calm
	_glow(p, 45, tint)
	draw_circle(p, 27.0, Color("#072537e0"), true, -1.0, true)
	draw_circle(p, 22.5, Color("#661e43cb") if hot else Color("#0b594e96"), true, -1.0, true)
	draw_arc(p, 25.5, 0, TAU, 45, Color(tint,0.28), 3.2, true)
	draw_arc(p, 25.5, -PI/2.0, -PI/2.0 + TAU*fraction, 45, tint, 4.0, true)
	if hot:
		var spin := tide.age * 3.6 if motion else 0.0
		for i in 3:
			var curve := PackedVector2Array()
			for n in 14:
				var u := float(n)/13.0
				curve.append(p + Vector2.from_angle(spin+i*TAU/3.0+u*2.65) * (20.0-u*16.0))
			draw_polyline(curve, Color("#ffc0a3") if i == 1 else tint, 3.8, true)
			draw_circle(curve[0], 2.8, Color("#ffecc9"), true, -1, true)
	elif closing:
		draw_line(p+Vector2(0,-12),p+Vector2(0,3),tint,6,true)
		draw_circle(p+Vector2(0,10),3.4,tint)
	else:
		draw_polyline(PackedVector2Array([p+Vector2(-12,0),p+Vector2(-3,9),p+Vector2(13,-10)]),tint,5.5,true)


func _twins() -> void:
	for pearl in GameManager.TWIN_PEARLS:
		if not Grid.pearls.has(pearl):
			continue
		var cell: Vector2i = Grid.pearls[pearl]
		var p := Grid.grid_to_local(cell)
		var occupied := Grid.players.values().has(cell)
		var color := MINT if occupied else Color("#ffda77")
		var radius := 31.0 + (2.0 * sin(t*4.5) if motion else 0.0)
		_glow(p, 50, color)
		draw_circle(p,24, Color("#ffad35c9"),true,-1,true)
		draw_arc(p,radius,0,TAU,48,color,3.4,true)
		for i in 4:
			var at := p + Vector2.from_angle(i*PI/2 + PI/4) * radius
			draw_circle(at,5.0,color,true,-1,true)
			draw_circle(at,2.0,Color.WHITE,true,-1,true)


func _draw() -> void:
	if not GameManager.current_stage or not Grid.players.has(1):
		return
	if motion:
		for i in 34:
			var q := Vector2((i*439)%1280 + sin(i+t)*10, fposmod(i*211 - t*(9.0+i%13),704))
			if i%4 == 0:
				draw_texture_rect(BUBBLE,Rect2(q,Vector2.ONE*(12+i%13)),false,Color(1,1,1,0.48))
			else:
				draw_circle(q, 1.2+i%3*0.7,Color(0.8,1,0.99,0.25+sin(i+t*2)*0.16))
	for cell in GameManager.tide.vents:
		_vortex(cell)
	if GameManager.current_stage == 2:
		_twins()
	for i in _trail.size():
		var a := (i+1.0)/_trail.size()
		draw_circle(_trail[i],3.4*a,Color(GOLD,0.8*a))
		for j in 2:
			var offset := Vector2.from_angle(i*2.3+j*PI+t*1.5)*15
			draw_circle(_trail[i]+offset,2.55,Color(GOLD,0.78*a))
	if GameManager.ability_active(1):
		_glow(GameManager.player_position(1),72,GOLD)
	if GameManager.exit_active():
		var door := Grid.grid_to_local(Grid.exit)
		_glow(door,95,MINT)
		var a := fposmod(t*1.3,1) if motion else 0.15
		draw_arc(door,31+a*33,0,TAU,45,Color(MINT,1-a),3,true)
	for cell in Grid.gate_cells:
		var gate := Grid.grid_to_local(cell)
		if Grid.gate_cells[cell]:
			for j in [-31,31]:
				draw_line(gate+Vector2(-20,j),gate+Vector2(20,j),MINT,4.2,true)
			if motion and cell == _opened and t-_gate_time<0.78:
				var f := (t-_gate_time)/0.78
				draw_arc(gate,32+62*f,0,TAU,44,Color(GOLD,1-f),3,true)
				for i in 18:
					draw_circle(gate+Vector2.from_angle(i*TAU/18.0)*(18+72*f),4*(1-f),GOLD)
		elif cell == Grid.active_gate:
			if Grid.key != Constants.NO_CELL:
				_glow(Grid.grid_to_local(Grid.key),59,GOLD)
			if GameManager.plate_holder == 0:
				_glow(Grid.grid_to_local(Grid.plate),54,BLUE)
				continue
			var pad := Grid.grid_to_local(Grid.plate)
			_glow(pad,68,MINT)
			draw_arc(pad,36,0,TAU,45,MINT,2.6,true)
	if motion and t-_bite_at < 0.48:
		_splash((t-_bite_at)/0.48)
	if not GameManager.ability_active(2):
		return
	var time := GameManager.RECHARGE_SECONDS + GameManager.ACTIVE_SECONDS - GameManager.ability_left[2]
	if motion:
		for i in 3:
			var r := (time-i*0.57)*440.0
			if r > 0 and r < 1000:
				var strength := 0.85*(1-r/1000)
				draw_arc(_sonar,r,0,TAU,130,Color(BLUE,strength),3.1,true)
				for j in 9:
					draw_arc(_sonar,r*(1-0.034*j),0,TAU,96,Color(BLUE,strength*(9-j)*0.044),maxf(1,0.035*r),true)
	for cell in Grid.pearls.values():
		var point := Grid.grid_to_local(cell)
		var size := 34.0 + (sin(time * 6.0)*2.0 if motion else 0.0)
		_glow(point,87,BLUE)
		draw_arc(point,size,0,TAU,48,Color("#baffff"),3,true)
		for i in 4:
			var spot := point + Vector2.from_angle((time*1.66 if motion else 0.0)+i*PI*0.5)*41
			draw_line(spot+Vector2.UP*5,spot+Vector2.DOWN*5,Color.WHITE,2.2)
			draw_line(spot+Vector2.LEFT*4,spot+Vector2.RIGHT*4,Color.WHITE,2.2)

func _splash(f: float) -> void:
	var fade := (1.0-f)*(1.0-f)
	var water := Color("#b4f6ff", fade)
	draw_arc(_impact, 16+66*(1.0-fade), 0, TAU, 48, water, 4.0, true)
	for i in 14:
		var ray := Vector2.from_angle(i*TAU/14+0.14)
		var center := _impact+ray*(14+(1.0-fade)*(45+i%4*11))+Vector2.UP*24*f
		if i%2==0:
			draw_line(center-ray*10*fade,center+ray*9*fade,Color("#ffe7a6",fade),4,true)
		else:
			draw_circle(center,3+i%4,water,false,2,true)
