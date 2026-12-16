extends RefCounted
## Both the live stage and the results show the same two room slots.
const GOLD := Color("#ffb66b")
const BLUE := Color("#86dafa")
const MINT := Color("#86ebcd")
const FONT := preload("res://fish_ui/fish_menu/assets/PearlQuest.ttf")
const ABILITIES := {1: "Speed Boost", 2: "Pearl Radar"}
var view: Panel
var me: int
var _skills: Array[Button] = []
var _slots: Array[StyleBoxFlat] = []



static func accent(id: int) -> Color:
	return GOLD if id == 1 else BLUE


static func setup_card(card: Panel, id: int, viewer := 0) -> void:
	var mine: bool = viewer == id
	var color := accent(id)
	var style := card.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	style.bg_color = Color("#0c303b")
	style.border_color = Color("#386169")
	if mine:
		style.bg_color = Color("#0b303b").lerp(color, 0.10)
		style.border_color = color
	card.add_theme_stylebox_override("panel", style)
	card.get_node("Orange").visible = id == 1
	card.get_node("Blue").visible = id == 2
	var label: Label = card.get_node("Nickname")
	label.text = NetworkManager.diver_name(id)
	label.tooltip_text = label.text
	label.add_theme_color_override("font_color", color)
	label.size.x = 75 if mine else 113
	if label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x > label.size.x:
		label.add_theme_font_size_override("font_size", 15)
	var tag: Panel = card.get_node("Tag")
	tag.visible = mine
	var chip := tag.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	chip.bg_color = color
	chip.border_color = color
	tag.add_theme_stylebox_override("panel", chip)


func personalize(id: int) -> void:
	me = id
	for slot in Constants.PLAYER_IDS:
		setup_card(view.get_node("P%d" % slot),slot,id)
		view.get_node("Skill%d" % slot).visible = id == slot


func bind(panel: Panel) -> void:
	view = panel
	view.position = Vector2(833,143)
	view.size = Vector2(284,435)
	view.get_node("Heading").position = Vector2(19,13)
	view.get_node("Ping").position = Vector2(196,13)
	view.get_node("Abilities").text = "YOUR ABILITY"
	view.get_node("Abilities").position = Vector2(19,314)
	view.get_node("Divider").size.x = 246
	view.get_node("Divider").position = Vector2(19,217)
	view.get_node("Target").position = Vector2(200,227)
	view.get_node("Target").size.x = 62
	view.get_node("Team").position = Vector2(23,227)
	for i in 5:
		view.get_node("Slot%d" % i).position = Vector2(26 + 50*i,268)
	for id in Constants.PLAYER_IDS:
		var card: Panel = view.get_node("P%d" % id)
		card.position = Vector2(13,59+(id-1)*75)
		card.size.x = 258
		card.get_node("Tag").position.x = 146
		card.get_node("Count").position.x = 232
		card.get_node("Gem").position.x = 196
		card.get_node("Gem").size = Vector2(38,38)
		card.get_node("Status").size.x = 136
		var skill: Button = view.get_node("Skill%d" % id)
		skill.position = Vector2(13,343)
		skill.size = Vector2(258,76)
		skill.get_node("Name").position = Vector2(63,10)
		skill.get_node("Name").size.x = 124
		skill.get_node("Name").add_theme_font_size_override("font_size",17)
		skill.get_node("State").position = Vector2(63,36)
		skill.get_node("Cap").position = Vector2(193,25)
		skill.get_node("Bar").position = Vector2(23,68)
		skill.tooltip_text = ("Double your swimming speed" if id == 1 else "Highlight uncollected pearls") + " for 3s. Recharges in 15s."
		skill.pressed.connect(NetworkManager.send_ability.bind(id))
		skill.draw.connect(_draw_icon.bind(skill, id))
		_skills.append(skill)
	for i in Constants.PEARLS_REQUIRED:
		var slot := view.get_node("Slot%d" % i) as Panel
		var ring := slot.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
		slot.add_theme_stylebox_override("panel", ring)
		_slots.append(ring)


func _draw_icon(button: Button, id: int) -> void:
	button.draw_set_transform(Vector2(6,9))
	var center := Vector2(24,29)
	var ink := accent(id)
	button.draw_circle(center, 16, Color("#082731"))
	button.draw_arc(center, 16, 0, TAU, 40, ink, 1.2, true)
	if id == 1:
		button.draw_colored_polygon(PackedVector2Array([Vector2(25, 18), Vector2(17, 30),
			Vector2(23, 30), Vector2(20, 40), Vector2(32, 26), Vector2(26, 26), Vector2(30, 18)]), ink)
	else:
		button.draw_arc(center, 10, 0, TAU, 32, ink, 1.3, true)
		button.draw_line(center, center + Vector2(9,-8), ink, 1.8, true)
		for offset in [Vector2(4,-4), Vector2(-5,3)]:
			button.draw_circle(center + offset, 2, ink)


func update_skills() -> void:
	for button in _skills:
		var id := 1 if button.name == &"Skill1" else 2
		var left := GameManager.ability_left[id]
		var on := GameManager.ability_active(id)
		var done := id == 2 and Grid.pearls.is_empty() and not on
		button.disabled = left > 0.0 or done or not GameManager.is_running()
		var state := "Ready"
		var key := "M" if not NetworkManager.is_online_game() and id == 2 else "SPACE"
		var progress := 1.0
		if done:
			key = "OK"
			state = "All collected"
		elif on:
			key = "ON"
			state = "Double speed" if id == 1 else "Pearls lit"
			progress = (left - GameManager.RECHARGE_SECONDS) / GameManager.ACTIVE_SECONDS
		elif left > 0:
			key = "%ds" % ceili(left)
			state = "Recharging"
			progress = 1.0 - left / GameManager.RECHARGE_SECONDS
		button.get_node("Cap/Key").text = key
		button.get_node("State").text = state
		button.get_node("Bar").size.x = 208.0 * progress
		button.get_node("Bar").visible = on or left > 0.0
		button.get_node("Cap").modulate.a = 0.81 if done or (not on and left > 0) else 1.0


func refresh() -> void:
	var total := GameManager.collected.size()
	view.get_node("Target").text = "%d/%d" % [total, Constants.PEARLS_REQUIRED]
	view.get_node("Crew").text = "At exit    %d / 2" % GameManager.at_exit.size()
	for i in total:
		var owner := GameManager.pearl_owners[GameManager.collected[i]]
		_slots[i].border_color = accent(owner)
		_slots[i].set_border_width_all(2)
		view.get_node("Slot%d/Gem" % i).modulate.a = 1.0
	for id in Constants.PLAYER_IDS:
		var card: Panel = view.get_node("P%d" % id)
		card.get_node("Count").text = str(GameManager.personal_count(id))
		var status := "Swimming"
		if GameManager.at_exit.has(id):
			status = "At exit"
		elif GameManager.key_holder == id:
			status = "Key holder"
		elif GameManager.plate_holder == id and Grid.gate_cells.values().has(false):
			status = "On switch"
		elif GameManager.ability_active(id):
			status = ABILITIES[id]
		elif me == 0:
			status = "WASD" if id == 1 else "Arrow keys"
		card.get_node("Status").text = status
	update_skills()


func pickup(id: int) -> void:
	if id not in Constants.PLAYER_IDS:
		return
	var count: Label = view.get_node("P%d/Count" % id)
	count.pivot_offset = count.size * 0.5
	var pulse := count.create_tween()
	pulse.tween_property(count, "scale", Vector2.ONE * 1.3, 0.10)
	pulse.tween_property(count, "scale", Vector2.ONE, 0.17)


static func short_name(id: int) -> String:
	var nickname: String = NetworkManager.diver_name(id)
	return nickname if nickname.length() <= 10 else nickname.left(9) + "…"
