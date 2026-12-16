extends Node2D
## Board-space artwork. Both local views share this single rendering.
const DARK := Color("#142534")
const CREAM := Color("#fff6d9")
const RED := Color("#ff594e")
const GOLD := Color("#ffcb55")
const BUBBLE := preload("res://fish_ui/fish_menu/assets/bubble.png")
var motion := true


func _process(_delta: float) -> void:
	if GameManager.is_running() or GameManager.caught:
		queue_redraw()


func _disc(c: Vector2, r: float, fill: Color, edge := DARK, w := 2.5) -> void:
	draw_circle(c,r,fill,true,-1,true)
	draw_arc(c,r,0,TAU,40,edge,w,true)


func _fin(points: PackedVector2Array, color: Color, edge := DARK) -> void:
	draw_colored_polygon(points,color)
	points.append(points[0])
	draw_polyline(points,edge,2.4,true)


func _draw() -> void:
	var danger := GameManager.danger
	var age := GameManager.tide.age
	for cell: Vector2i in danger.hooks:
		_hook(cell,danger.hook_phase(cell,age))
	if danger.puffer_start != Vector2i.ZERO:
		_puffer(age)
	if GameManager.caught:
		_spray(GameManager.display_position(GameManager.caught),GameManager.catch_age)


func _hook(cell: Vector2i, phase: float) -> void:
	var d := GameManager.danger
	var p := Grid.grid_to_local(cell)
	var snagged := GameManager.cause == "hook" and GameManager.snag == cell
	if phase >= d.WARNING + d.hold + d.RISE and not snagged:
		return
	var hot := d.hook_down(phase)
	var warning := phase < d.WARNING
	if (warning or hot) and not snagged:
		var pulse := sin(phase*12.0)*2.5 if motion else 0.0
		var radius := 28.0 + pulse
		draw_circle(p+Vector2(0,6),radius+5,Color("#14152463"),true,-1,true)
		_disc(p,radius,Color("#832137bc"),Color("#ff7666"),3.5)
		for i in 4:
			var u := Vector2.from_angle(i*PI/2.0)
			draw_line(p+u*(radius+2),p+u*(radius+8),CREAM,2.2,true)
		if warning:
			draw_arc(p, radius-4,-PI/2,-PI/2+TAU*phase/d.WARNING,54,CREAM,3.4,true)
			draw_line(p+Vector2(0,-13),p+Vector2(0,2),CREAM,6,true)
			draw_circle(p+Vector2(0,11),3.7,CREAM,true,-1,true)
	if phase < d.WARNING - d.DROP:
		return
	var depth := smoothstep(d.WARNING - d.DROP,d.WARNING,phase)
	if phase >= d.WARNING + d.hold:
		depth = 1.0 - smoothstep(d.WARNING+d.hold,d.WARNING+d.hold+d.RISE,phase)
	if snagged:
		depth = 1.0-GameManager.catch_lift()
	var tip := Vector2(p.x,lerpf(-78.0,p.y,depth))
	var sway := 2.6*sin(phase*4.8) if motion and not snagged else 0.0
	tip.x += sway
	var head := tip-Vector2(10,27)
	var cord := PackedVector2Array([Vector2(head.x-sway*2,0),head])
	draw_polyline(cord,Color("#1524339b"),4.8,true)
	draw_polyline(cord,Color("#ffe5acdc"),1.9,true)
	# Coral and ivory float, brass eye, silver bend and barb.
	var bob := head-Vector2(0,24)
	_disc(bob,10,RED)
	draw_line(bob+Vector2(-9,1),bob+Vector2(9,1),CREAM,5,true)
	draw_circle(bob+Vector2(-4,-5),2.0,CREAM)
	_disc(head,6.5,GOLD,DARK,3.5)
	draw_circle(head,3.2,DARK)
	var bend := PackedVector2Array([head+Vector2(0,5)])
	for i in 20:
		var u := PI - PI * i / 19.0
		bend.append(tip + Vector2(4,4) + Vector2.from_angle(u)*14)
	bend.append(tip+Vector2(18,-10))
	draw_polyline(bend,DARK,11,true)
	draw_polyline(bend,Color("#79b6ca"),6.5,true)
	draw_polyline(bend,CREAM,3.0,true)
	_fin(PackedVector2Array([tip+Vector2(9,-3),tip+Vector2(18,-16),tip+Vector2(23,0)]),CREAM)


func _puffer(age: float) -> void:
	var d := GameManager.danger
	var center := d.puffer_position(age)
	var phase := d.puff_phase(age)
	var left := d.puff_cycle-phase
	var hot := d.spiky(age)
	var primed := left <= 3.0 and not hot
	var face := 1.0 if phase < d.puff_cycle/2.0 else -1.0
	var puff := minf(smoothstep(0.0,0.32,phase),1.0-smoothstep(d.puff_cycle-2.9,d.puff_cycle-1.95,phase))
	puff = 1.0-puff
	var r := lerpf(16,27,puff)
	var wiggle := sin(age*12.0) if motion else 0.0
	var body := Color("#ee624b") if hot else GOLD
	if hot or primed:
		var c := RED if hot else GOLD
		draw_circle(center,d.PUFFER_RADIUS,Color(c,0.17),true,-1,true)
		draw_arc(center,d.PUFFER_RADIUS,-PI/2,-PI/2+TAU*(left/2 if hot else 3-left),52,c,3.1,true)
		if primed:
			_disc(center-Vector2(0,44),11.0,DARK,GOLD)
			draw_line(center-Vector2(0,51),center-Vector2(0,43),GOLD,3,true)
			draw_circle(center-Vector2(0,38),1.8,GOLD)
	draw_set_transform(center,0,Vector2(face,1))
	var a := Vector2(-r+2,1)
	_fin(PackedVector2Array([a,a+Vector2(-17,-12+wiggle*3),a+Vector2(-14,1+wiggle),a+Vector2(-17,13+wiggle*3)]),Color("#f18547"))
	if hot:
		for i in 13:
			var u := Vector2.from_angle(TAU*i/13.0)
			var v := u.orthogonal()
			_fin(PackedVector2Array([u*(r-4)+v*6,u*40,u*(r-4)-v*6]),Color("#fff2bf"))
	_disc(Vector2.ZERO,r,body,DARK,3.2)
	draw_arc(Vector2.ZERO,r-5,0.22,PI-0.20,36,Color("#ffda8d"),7,true)
	draw_arc(Vector2.ZERO,r-3,PI+0.30,PI+1.74,24,CREAM,2.5,true)
	for point in [Vector2(-0.43,-0.49),Vector2(-0.70,-0.12),Vector2(-0.1,-0.69)]:
		draw_circle(point*r,2.1,Color("#9e4332"),true,-1,true)
	var eye := Vector2(0.37,-0.16)*r
	_disc(eye,r*0.38,CREAM,DARK,2.3)
	draw_circle(eye+Vector2(2,0),r*0.21,DARK,true,-1,true)
	draw_circle(eye+Vector2(3,-2),1.6,Color.WHITE)
	if hot:
		draw_line(eye+Vector2(-9,-11),eye+Vector2(10,-5),DARK,4,true)
	var fin := Vector2(-0.15,0.13)*r
	_fin(PackedVector2Array([fin,fin+Vector2(-10,wiggle*3-1),fin+Vector2(-7,7+wiggle*2)]),Color("#e07632"))
	_disc(Vector2(0.91,0.27)*r,4.0,Color("#ff9c6d"),DARK,2)
	draw_set_transform(Vector2.ZERO)


func _spray(p: Vector2, age: float) -> void:
	if not motion or age>0.72:
		return
	for i in 17:
		var u := Vector2.from_angle(TAU*i/17.0)
		var pt := p+u*(age*(92+17*(i%6)))-Vector2(0,64*age*age)
		var r := 6.0+float(i%3)*4.0
		draw_texture_rect(BUBBLE,Rect2(pt-Vector2.ONE*r,Vector2.ONE*r*2),false,Color(1,1,1,1.0-age/0.72))
