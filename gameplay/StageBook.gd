extends RefCounted
## The cards always represent the active room's progress.
const FONT := preload("res://fish_ui/fish_menu/assets/PearlQuest.ttf")
const GEM := preload("res://fish_ui/fish_hud/assets/pearl.svg")
const MINT := Color("#88edc3")
const GOLD := Color("#ffbd7c")
const BLUE := Color("#85dcff")
const FOAM := Color("#fff2d9")
const INK := Color("#082832")
const FAINT := Color("#9cbcc0")


static func clock(seconds: float) -> String:
	var value := roundi(seconds * 100.0)
	return "%02d:%02d.%02d" % [floori(value / 6000.0), floori(value / 100.0) % 60, value % 100]


static func _caption(parent: Control, id: String, rect: Rect2, words: String, pt: int, ink: Color) -> Label:
	var item := Label.new()
	item.name = id
	item.position = rect.position
	item.size = rect.size
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.add_theme_font_override("font", FONT)
	item.add_theme_font_size_override("font_size", pt)
	item.add_theme_color_override("font_color", ink)
	item.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	item.text = words
	parent.add_child(item)
	return item


static func _panel(parent: Control, id: String, rect: Rect2, fill: Color, rim: Color, rounding: int) -> Panel:
	var panel := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = rim
	style.set_border_width_all(1)
	style.set_corner_radius_all(rounding)
	panel.add_theme_stylebox_override("panel", style)
	panel.name = id
	panel.position = rect.position
	panel.size = rect.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(panel)
	return panel


static func _lock(card: Panel) -> void:
	var glass := _panel(card, "Lock", Rect2(8,8,241,155), Color("#031d30a4"), Color("#19434d"), 4)
	glass.draw.connect(func() -> void:
		var c := Vector2(120,77)
		glass.draw_circle(c,34,Color("#092733d9"),true,-1,true)
		glass.draw_arc(c,33,0,TAU,64,Color("#98bfc5"),1.4,true)
		glass.draw_arc(c-Vector2(0,6),10,PI,TAU,25,FOAM,4,true)
		for side in [-1,1]:
			glass.draw_line(c+Vector2(side*10,-6), c+Vector2(side*10,1),FOAM,4,true)
		var body := StyleBoxFlat.new()
		body.bg_color = FOAM
		body.set_corner_radius_all(4)
		glass.draw_style_box(body,Rect2(c+Vector2(-15,-3),Vector2(30,20)))
		glass.draw_circle(c+Vector2(0,4),3.3,INK,true,-1,true)
		glass.draw_line(c+Vector2(0,5), c+Vector2(0,12),INK,3,true)
	)


static func _latest(card: Panel, data: Dictionary) -> void:
	var banner := _panel(card,"Latest",Rect2(14,121,229,36),Color("#051f2df2"),Color("#47777c"),8)
	_caption(banner,"Time",Rect2(10,0,140,36),"Last  " + clock(data.last),14,FOAM)
	if data.orange >= 0:
		_caption(banner,"Orange",Rect2(156,0,20,36),str(data.orange),17,GOLD)
		_caption(banner,"Blue",Rect2(201,0,20,36),str(data.blue),17,BLUE)
		banner.draw.connect(func() -> void:
			for x in [144,189]:
				var col := GOLD if x == 144 else BLUE
				banner.draw_circle(Vector2(x,18),5,col,true,-1,true)
				banner.draw_colored_polygon(PackedVector2Array([Vector2(x-3,18),Vector2(x-10,14),Vector2(x-10,22)]),col)
				banner.draw_circle(Vector2(x+2,17),1.2,INK)
		)


static func render(root: Control, book: Dictionary, guest: bool, moving: bool) -> void:
	var count: int = book.cleared
	var progress := _caption(root,"Progress",Rect2(637,62,270,39),"%d / 4  cleared" % count,17,MINT)
	progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	progress.draw.connect(func() -> void:
		for j in 4:
			var c := Vector2(20 + 31*j,19)
			if j < count:
				progress.draw_texture_rect(GEM,Rect2(c-Vector2(19,19),Vector2(38,38)),false)
			else:
				progress.draw_circle(c,8,Color("#122f37"),true,-1,true)
				progress.draw_arc(c,8,0,TAU,32,Color("#6b999d"),1.6,true)
	)
	for id in range(1,5):
		var card := root.get_node("Card%d" % id) as Panel
		var button := card.get_node("Open") as Button
		var done := id <= count
		var locked := id > count + 1
		var score: Dictionary = book.scores[id - 1]
		var color := MINT if done else (FAINT if locked else GOLD)
		var frame := card.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
		var muted := Color("#325563")
		frame.border_color = muted if locked else color
		frame.bg_color = Color("#102f3b") if locked else Color("#0f3e46")
		frame.set_border_width_all(1 if locked else 2)
		card.add_theme_stylebox_override("panel", frame)
		var index := card.get_node("Index") as Label
		index.text = "STAGE %02d" % id
		index.add_theme_color_override("font_color",color)
		button.disabled = locked or guest
		button.focus_mode = Control.FOCUS_NONE if button.disabled else Control.FOCUS_ALL
		var disabled := StyleBoxFlat.new()
		disabled.set_corner_radius_all(11)
		disabled.bg_color = Color("#1a414e")
		button.add_theme_stylebox_override("disabled", disabled)
		button.add_theme_color_override("font_disabled_color",Color("#abc9cd"))
		if locked:
			_lock(card)
			card.get_node("Name").add_theme_color_override("font_color",Color("#c3d8dc"))
			button.text = "Locked"
			card.get_node("Route").text = "Clear stage %02d first" % (id-1)
			button.mouse_default_cursor_shape = Control.CURSOR_ARROW
		elif done:
			button.text = "Cleared" if guest else "Replay"
			button.theme_type_variation = &""
			if score.best >= 0.0:
				_latest(card,score)
				var best := card.get_node("Route") as Label
				best.text = "Best   " + clock(score.best)
				best.add_theme_font_override("font",FONT)
				best.add_theme_font_size_override("font_size",18)
				best.add_theme_color_override("font_color",FOAM)
			var ribbon := _panel(card,"Cleared",Rect2(15,15,107,29),INK,MINT,8)
			_caption(ribbon,"Title",Rect2(30,0,77,29),"CLEARED",13,MINT)
			ribbon.draw.connect(func() -> void:
				ribbon.draw_polyline(PackedVector2Array([Vector2(9,14),Vector2(14,19),Vector2(23,10)]),MINT,2.6,true)
			)
		else:
			button.text = "Available" if guest else "Dive in"
			if moving:
				var tween := card.create_tween().set_trans(Tween.TRANS_SINE)
				card.position.y += 8
				tween.tween_property(card, "position:y", 168.0, 0.35)
			else:
				card.position.y = 168



static func reveal(card: Panel, moving: bool) -> void:
	var ribbon := _panel(card,"Unlock",Rect2(15,15,129,30),INK,GOLD,8)
	var label := _caption(ribbon,"Title",Rect2(0,0,129,30),"UNLOCKED!",15,GOLD)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if not moving:
		return
	_lock(card)
	var glass := card.get_node("Lock") as Panel
	glass.name = "Opening"
	glass.pivot_offset = glass.size * 0.5
	ribbon.modulate.a = 0.0
	var tween := card.create_tween()
	tween.tween_property(glass,"scale",Vector2.ONE * 1.04,0.17)
	tween.set_parallel(true)
	tween.tween_property(glass,"modulate:a",0.0,0.28)
	tween.tween_property(glass,"scale",Vector2.ONE * 0.84,0.28)
	tween.tween_property(ribbon,"modulate:a",1.0,0.27).set_delay(0.18)
	tween.chain().tween_callback(glass.queue_free)
