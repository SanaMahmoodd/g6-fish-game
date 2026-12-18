extends Node
signal view_changed
const Motion := preload("res://gameplay/DiveMotion.gd")
const Crew := preload("res://gameplay/CrewHud.gd")
const View := preload("res://gameplay/DiveView.gd")
const TWIN := preload("res://fish_ui/fish_hud/twin_view.tscn")
var stage: Control
var surface: SubViewport
var large: Panel
var main_view: View
var twins: Control
var hud: Crew
var mode := 0
var switcher: Button
var animate := true
const SHAKE_SECONDS := 0.32
var impact_age := 1.0
var _guide_panel: PanelContainer
var _team_pearl: TextureRect
var _normal_layout: Dictionary[Control, Transform2D] = {}


func build(root: Control, crew: Crew, motion: bool) -> SubViewport:
	stage = root
	hud = crew
	animate = motion
	large = stage.get_node("Board")
	var map: Node2D = large.get_node("Map")
	# The artist can keep placing markers directly in stage_0N.tscn.
	# Convert each authored rectangle into native board units once.
	var authored := map.global_transform.affine_inverse()
	large.name = "FullView"
	surface = SubViewport.new()
	surface.name = "Board"
	surface.size = Vector2i(1280,704)
	surface.disable_3d = true
	surface.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	stage.add_child(surface)
	map.reparent(surface,false)
	map.transform = Transform2D.IDENTITY
	for key in ["Gate","KeyToken","ExitBeacon","PressurePad","Gate2","KeyToken2","PressurePad2","Shark"]:
		var item := stage.get_node_or_null(key)
		if item is Control:
			var point: Vector2 = authored * (item.global_position + item.size/2.0)
			var dims := {"Gate":82,"KeyToken":63,"ExitBeacon":70,"PressurePad":70}
			item.reparent(surface,false)
			item.size = Vector2.ONE * dims[key.trim_suffix("2")]
			item.position = point - item.size*0.5
		elif item is Sprite2D:
			var tr: Transform2D = authored * item.global_transform
			item.reparent(surface,false)
			item.transform = tr
	large.position = Vector2(32,143)
	large.size = Vector2(780,435)
	var sea := TextureRect.new()
	sea.name = "Sea"
	sea.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sea.position = Vector2(6,6)
	sea.size = Vector2(768,423)
	large.add_child(sea)
	main_view = View.new()
	main_view.attach(sea,1,false,surface)
	_header()
	if NetworkManager.get_local_player_id() == 0:
		_make_pair()
	return surface


func _header() -> void:
	stage.get_node("StageNumber").position = Vector2(35,51)
	stage.get_node("Title").position = Vector2(32,68)
	var title: Label = stage.get_node("Title")
	if Crew.FONT.get_string_size(title.text,0,-1,42).x > 323:
		title.add_theme_font_size_override("font_size",36)
	var clock: Panel = stage.get_node("SharedClock")
	clock.position = Vector2(884,66)
	clock.size = Vector2(162,44)
	clock.get_node("Time").add_theme_color_override("font_color",Color("#fff4db"))
	clock.get_node("Time").add_theme_font_size_override("font_size",27)
	var pause: Button = stage.get_node("Pause")
	pause.text = ""
	pause.icon = preload("res://fish_ui/fish_hud/assets/pause.svg")
	pause.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause.tooltip_text = "Pause   Esc"
	pause.theme_type_variation = &"PlayButton"
	pause.focus_mode = Control.FOCUS_NONE
	pause.position = Vector2(1062,66)
	pause.size = Vector2(54,44)
	stage.get_node("Stages").hide()


func _make_pair() -> void:
	twins = TWIN.instantiate()
	stage.add_child(twins)
	for id in Constants.PLAYER_IDS:
		var card: Panel = twins.get_node("P%d" % id)
		var label: Label = card.get_node("Nickname")
		label.text = NetworkManager.diver_name(id)
		label.tooltip_text = label.text
		var w := Crew.FONT.get_string_size(label.text,0,-1,27).x
		if w>201:
			label.add_theme_font_size_override("font_size",19)
			w = Crew.FONT.get_string_size(label.text,0,-1,19).x
		card.get_node("Tag").position.x = minf(300,94+w)
		Motion.icon(card.get_node("Skill/Icon"),id)
		card.get_node("Activate").pressed.connect(NetworkManager.send_ability.bind(id))
		var map := View.new()
		map.attach(card.get_node("Sea"),id,true,surface)
	switcher = Button.new()
	switcher.name = "ChangeView"
	switcher.text = "View   V"
	switcher.focus_mode = Control.FOCUS_NONE
	switcher.position = Vector2(368,67)
	switcher.size = Vector2(95,42)
	switcher.add_theme_font_size_override("font_size",16)
	switcher.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	switcher.tooltip_text = "Change view   V\n1   Orange     2   Blue     3   Split"
	switcher.pressed.connect(cycle)
	stage.add_child(switcher)


func begin() -> void:
	set_view(NetworkManager.get_local_player_id())
	_bind_guide()
	if animate and twins:
		_sweep()


# Reserve space for the chat without rescaling the physics board or the timer.
func _bind_guide() -> void:
	var guide := stage.get_node_or_null("/root/OceanGuideUi")
	if not guide or not (guide.get("panel") is PanelContainer):
		return
	_guide_panel = guide.get("panel")
	_guide_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_guide_panel.position = Vector2(784, 139)
	_guide_panel.size = Vector2(334, 484)
	_remember(large)
	if not twins:
		var total: Label = hud.view.get_node("Target")
		_remember(total)
		_team_pearl = TextureRect.new()
		_team_pearl.texture = preload("res://fish_ui/fish_hud/assets/pearl.svg")
		_team_pearl.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_team_pearl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_team_pearl.size = Vector2(40, 40)
		_team_pearl.position = Vector2(366, 68)
		stage.add_child(_team_pearl)
	for id in Constants.PLAYER_IDS:
		_remember(hud.view.get_node("P%d" % id))
		_remember(hud.view.get_node("Skill%d" % id))
		if twins:
			_remember(twins.get_node("P%d" % id))
	_guide_panel.visibility_changed.connect(_layout_guide)
	_layout_guide()


func _remember(item: Control) -> void:
	_normal_layout[item] = item.get_transform()


func _layout_guide() -> void:
	if not is_inside_tree() or not is_instance_valid(hud.view):
		return
	var opened := _guide_panel.is_visible_in_tree()
	var info := hud.view
	info.self_modulate.a = 0.0 if opened else 1.0
	for field in ["Heading", "Ping", "Divider", "Team", "Target", "Abilities", "Slot0", "Slot1", "Slot2", "Slot3", "Slot4"]:
		info.get_node(field).visible = not opened
	if _team_pearl:
		_team_pearl.visible = opened
		if opened:
			var total: Label = info.get_node("Target")
			total.show()
			total.position = Vector2(402, 71) - info.position
	if not opened:
		for item in _normal_layout:
			item.position = _normal_layout[item].origin
			item.scale = _normal_layout[item].get_scale()
		return
	large.position = Vector2(32, 139)
	large.scale = Vector2.ONE * 0.94
	for id in Constants.PLAYER_IDS:
		# The live player cards and the active skill remain usable under the map.
		var player: Control = info.get_node("P%d" % id)
		player.position = Vector2(32 + (id - 1) * 248, 558) - info.position
		player.scale = Vector2.ONE * 0.92
		var power: Control = info.get_node("Skill%d" % id)
		power.position = Vector2(528, 554) - info.position
		power.scale = Vector2.ONE * 0.92
		if twins:
			var card: Control = twins.get_node("P%d" % id)
			card.position = Vector2(32 + (id - 1) * 373, 227) - twins.position
			card.scale = Vector2.ONE * 0.68


func _input(event: InputEvent) -> void:
	if not twins or not GameManager.is_running() or get_viewport().gui_get_focus_owner() is LineEdit:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_V: cycle()
			KEY_1: set_view(1)
			KEY_2: set_view(2)
			KEY_3: set_view(0)
			_: return
		get_viewport().set_input_as_handled()


func cycle() -> void:
	if GameManager.is_running():
		set_view((mode+1)%3)


func set_view(id: int) -> void:
	if id < 0 or id > 2 or (not twins and id != NetworkManager.get_local_player_id()):
		return
	var changed := mode != id
	mode = id
	if twins:
		twins.visible = id == 0
		if not stage.has_node("/root/OceanGuideUi"):
			switcher.position.x = 528
	large.visible = id != 0
	hud.view.visible = id != 0
	main_view.viewer = maxi(1,id)
	hud.personalize(id)
	hud.refresh()
	Motion.place_guide(stage,479,67)
	refresh()
	if changed and twins:
		view_changed.emit()
		if animate:
			_sweep()


func _sweep() -> void:
	var fly := Control.new()
	fly.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(fly)
	var motion := fly.create_tween().set_parallel()
	for i in 22:
		var bubble := Sprite2D.new()
		bubble.texture = preload("res://fish_ui/fish_menu/assets/bubble.png")
		bubble.scale = Vector2.ONE*(35.0+13.0*(i%5))/bubble.texture.get_width()
		bubble.modulate.a = 0.36
		bubble.position = Vector2((i*443)%1148,680+(i*69)%360)
		fly.add_child(bubble)
		motion.tween_property(bubble,"position:y",-138,0.45+(i%4)*0.04)
		motion.tween_property(bubble,"modulate:a",0.0,0.53)
	motion.chain().tween_callback(fly.queue_free)


func refresh() -> void:
	if not twins:
		return
	var n := GameManager.collected.size()
	twins.get_node("Total").text = "%d / 5" % n
	twins.get_node("Total").add_theme_color_override("font_color",Crew.MINT if n==5 else Color("#ffd587"))
	for id in Constants.PLAYER_IDS:
		var card: Panel = twins.get_node("P%d" % id)
		var c := GameManager.personal_count(id)
		card.get_node("Count").text = "%d pearl%s" % [c,"" if c == 1 else "s"]
		card.get_node("Exit").text = "%d / 2" % GameManager.at_exit.size()
	update_powers()


func update_powers() -> void:
	if not twins or mode:
		return
	for id in Constants.PLAYER_IDS:
		var card: Panel = twins.get_node("P%d" % id)
		var original: Button = hud.view.get_node("Skill%d" % id)
		card.get_node("Activate").disabled = original.disabled
		card.get_node("Skill/Cap/Key").text = original.get_node("Cap/Key").text
		card.get_node("Skill/Cap").modulate = Crew.accent(id) if GameManager.ability_active(id) else Color.WHITE
		var bar: ColorRect = card.get_node("Skill/Bar")
		bar.visible = GameManager.ability_left[id] > 0.0
		bar.size.x = original.get_node("Bar").size.x * 278.0/208.0

# Shake the one shared rendering, without moving the world, input or text.
# Overscan keeps the sides of the viewport covered, even on the first kick.
func bite() -> void:
	impact_age = 0.0
	_apply_impact()


func _process(delta: float) -> void:
	if impact_age >= 0.60:
		return
	impact_age = minf(0.60, impact_age + delta)
	_apply_impact()


func _apply_impact() -> void:
	var t := clampf(impact_age / SHAKE_SECONDS, 0.0, 1.0)
	if not animate or t >= 1.0 or GameManager.cause != "shark":
		surface.canvas_transform = Transform2D.IDENTITY
	else:
		var force := (1.0-t)*(1.0-t)
		var kick := Vector2(12.0*cos(t*TAU*4.1), 7.5*sin(t*TAU*3.3+0.7))*force
		var zoom := 1.0 + 0.034*force
		var center := Vector2(surface.size)*0.5
		surface.canvas_transform = Transform2D(0.0, Vector2.ONE*zoom, 0.0, kick+center*(1.0-zoom))
	var clock: Label = stage.get_node("SharedClock/Time")
	clock.add_theme_color_override("font_color", Color("#ff987f").lerp(
		Color("#fff4db"), smoothstep(0.10, 0.60, impact_age)))
