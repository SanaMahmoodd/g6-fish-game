extends CanvasLayer

const GAME_THEME = preload("res://fish_ui/fish_menu/menu_theme.tres")
const TITLE_FONT = preload("res://fish_ui/fish_menu/assets/PearlQuest.ttf")
const PEARL_ICON = preload("res://fish_ui/fish_hud/assets/pearl.svg")

const CREAM = Color("#fff2d8")
const MINT = Color("#c3e9d5")
const ORANGE = Color("#ffbd7e")
const DARK = Color("#0b333d")
const BORDER = Color("#639792")
const AI_BUBBLE = Color("#224e54")
const USER_TEXT = Color("#153d40")
const MAX_MESSAGES = 40

var root: Control
var panel: PanelContainer
var toggle_button: Button
var close_button: Button
var send_button: Button
var chat_scroll: ScrollContainer
var messages_box: VBoxContainer
var message_input: LineEdit
var status_label: Label
var result_panel: PanelContainer
var result_label: Label
var result_attempt: int = -1
var result_dismissed: bool = false
var notice: Label
var chat_attempt := -1
var sending: bool = false
var key_rows: Array[Control] = []
var key_version := -1

func _ready() -> void:
	layer = 20
	build_interface()
	GameManager.game_state_changed.connect(_on_state_changed)
	OceanEvents.companion_message.connect(_on_companion_message)
	print("[OceanGuideUI] Chat interface ready.")

func _on_state_changed(_state: int) -> void:
	if panel.visible and (chat_attempt != GameManager.attempt or GameManager.current_stage == 0):
		close_chat()

func _process(_delta: float) -> void:
	if key_version != OceanEvents.key_version or GameManager.key_left <= 0:
		for row in key_rows:
			if is_instance_valid(row):
				row.hide()
				row.queue_free()
		key_rows.clear()
		key_version = OceanEvents.key_version

	var users = GameManager.guide_users
	var active = GameManager.is_running() or not users.is_empty()
	var confirmed = NetworkManager.get_local_player_id() in users
	notice.visible = not users.is_empty() and not panel.visible
	if panel.visible and (not active or chat_attempt != GameManager.attempt):
		close_chat()
	var finished = GameManager.state in [
		GameManager.State.STAGE_CLEAR,
		GameManager.State.GAME_OVER
	]
	root.visible = active or finished
	toggle_button.visible = active
	if not finished:
		result_panel.hide()
		result_dismissed = false
		result_attempt = -1
	elif result_attempt != GameManager.attempt:
		result_panel.hide()
	message_input.editable = active
	send_button.disabled = sending or not confirmed

	if sending:
		status_label.text = "Ocean Guide is thinking..."
		status_label.add_theme_color_override("font_color", ORANGE)
	elif AIService.is_busy:
		status_label.text = "Preparing a message..."
		status_label.add_theme_color_override("font_color", MINT)
	else:
		status_label.text = "Ready to help"
		status_label.add_theme_color_override("font_color", MINT)

func make_style(background: Color, border_color: Color, radius: int, margin: float) -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border_color
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = margin
	style.content_margin_right = margin
	style.content_margin_top = margin
	style.content_margin_bottom = margin
	return style

func build_interface() -> void:
	root = Control.new()
	root.name = "OceanGuideRoot"
	root.theme = GAME_THEME
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	build_result_panel()

	toggle_button = Button.new()
	toggle_button.text = "Ocean Guide"
	toggle_button.icon = PEARL_ICON
	toggle_button.expand_icon = true
	toggle_button.add_theme_constant_override("icon_max_width", 24)
	toggle_button.add_theme_font_size_override("font_size", 16)
	toggle_button.focus_mode = Control.FOCUS_NONE
	toggle_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	root.add_child(toggle_button)
	toggle_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	toggle_button.offset_left = -700
	toggle_button.offset_top = 42
	toggle_button.offset_right = -534
	toggle_button.offset_bottom = 84
	toggle_button.pressed.connect(toggle_chat)

	panel = PanelContainer.new()
	root.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	notice = Label.new()
	notice.text = "Your partner is using Ocean Guide."
	notice.add_theme_stylebox_override("normal", make_style(DARK, BORDER, 12, 8))
	notice.add_theme_color_override("font_color", CREAM)
	root.add_child(notice)
	notice.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	notice.position.y = 110
	root.resized.connect(_layout_chat)

	var panel_style = make_style(DARK, BORDER, 19, 8)
	panel_style.shadow_color = Color(0.02, 0.14, 0.17, 0.45)
	panel_style.shadow_size = 8
	panel_style.shadow_offset = Vector2(0, 5)
	panel.add_theme_stylebox_override("panel", panel_style)

	var layout = VBoxContainer.new()
	layout.add_theme_constant_override("separation", 5)
	panel.add_child(layout)

	var header = HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	layout.add_child(header)
	var pearl = TextureRect.new()
	pearl.texture = PEARL_ICON
	pearl.custom_minimum_size = Vector2(30, 30)
	pearl.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pearl.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	header.add_child(pearl)

	var title_layout = VBoxContainer.new()
	title_layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_layout.add_theme_constant_override("separation", 0)
	header.add_child(title_layout)
	var title = Label.new()
	title.text = "Ocean Guide"
	title.add_theme_font_override("font", TITLE_FONT)
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", CREAM)
	title_layout.add_child(title)
	var subtitle = Label.new()
	subtitle.clip_text = true
	subtitle.text = "Your underwater companion"
	subtitle.add_theme_font_size_override("font_size", 12)
	subtitle.add_theme_color_override("font_color", MINT)
	title_layout.add_child(subtitle)

	close_button = Button.new()
	close_button.text = "X"
	close_button.custom_minimum_size = Vector2(32, 32)
	close_button.focus_mode = Control.FOCUS_NONE
	header.add_child(close_button)
	close_button.pressed.connect(close_chat)
	layout.add_child(HSeparator.new())

	chat_scroll = ScrollContainer.new()
	chat_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	chat_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	chat_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chat_scroll.custom_minimum_size = Vector2(0, 64)
	layout.add_child(chat_scroll)
	messages_box = VBoxContainer.new()
	messages_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	messages_box.add_theme_constant_override("separation", 10)
	chat_scroll.add_child(messages_box)
	layout.add_child(HSeparator.new())

	status_label = Label.new()
	status_label.text = "Ready to help"
	status_label.clip_text = true
	status_label.add_theme_font_size_override("font_size", 13)
	status_label.add_theme_color_override("font_color", MINT)
	layout.add_child(status_label)

	var input_row = HBoxContainer.new()
	input_row.add_theme_constant_override("separation", 8)
	layout.add_child(input_row)
	message_input = LineEdit.new()
	message_input.placeholder_text = "Ask Ocean Guide..."
	message_input.max_length = 200
	message_input.custom_minimum_size = Vector2(0, 40)
	message_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	message_input.add_theme_color_override("font_color", CREAM)
	message_input.add_theme_color_override("font_placeholder_color", MINT)
	message_input.add_theme_color_override("caret_color", ORANGE)
	message_input.add_theme_stylebox_override(
		"normal", make_style(Color("#09282e"), BORDER, 12, 10)
	)
	message_input.add_theme_stylebox_override(
		"focus", make_style(Color(0, 0, 0, 0), ORANGE, 12, 0)
	)
	input_row.add_child(message_input)

	send_button = Button.new()
	send_button.text = "Send"
	send_button.theme_type_variation = &"PlayButton"
	send_button.focus_mode = Control.FOCUS_NONE
	send_button.custom_minimum_size = Vector2(64, 40)
	send_button.add_theme_font_size_override("font_size", 15)
	input_row.add_child(send_button)
	send_button.pressed.connect(send_message)
	message_input.text_submitted.connect(_on_text_submitted)
	_layout_chat()
	panel.hide()
	root.hide()

func _layout_chat() -> void:
	var area = root.size
	if area.x <= 0 or area.y <= 0 or not is_instance_valid(messages_box):
		return
	toggle_button.position.x = maxf(8, area.x - 700)
	var margin = clampf(area.x * 0.025, 12, 32)
	var width = minf(clampf(area.x * 0.25, 260, 340), area.x - margin * 2)
	var height = minf(clampf(area.y * 0.51, 240, 380), area.y - 24)
	var top = minf(clampf(area.y * 0.22, 70, 160), area.y - height - 12)
	for row in messages_box.get_children():
		var body = row.find_child("MessageBody", true, false)
		if is_instance_valid(body):
			body.custom_minimum_size.x = message_width(body.text, width)
	panel.offset_left = -margin - width
	panel.offset_right = -margin
	panel.offset_top = top
	panel.offset_bottom = top + height

func message_width(message: String, width: float) -> float:
	return clampf(message.length() * 7.0, 80.0, maxf(80.0, width - 66.0))

func toggle_chat() -> void:
	if panel.visible:
		close_chat()
	elif GameManager.is_running() or not GameManager.guide_users.is_empty():
		chat_attempt = GameManager.attempt
		_layout_chat()
		panel.show()
		NetworkManager.send_guide(true)
		message_input.grab_focus()
		scroll_to_bottom()

func close_chat() -> void:
	if not panel.visible:
		return
	panel.hide()
	if sending:
		AIService.cancel_request()
	if chat_attempt == GameManager.attempt and (GameManager.is_running() or not GameManager.guide_users.is_empty()):
		NetworkManager.send_guide(false)
	message_input.release_focus()

func add_message(sender: String, message: String, key_bound := false) -> void:
	var is_player = sender == "You"
	var row = HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.alignment = BoxContainer.ALIGNMENT_END if is_player else BoxContainer.ALIGNMENT_BEGIN
	messages_box.add_child(row)
	if key_bound:
		key_version = OceanEvents.key_version
		key_rows.append(row)

	var bubble = PanelContainer.new()
	var bubble_color = ORANGE if is_player else AI_BUBBLE
	var bubble_border = ORANGE if is_player else BORDER
	bubble.add_theme_stylebox_override(
		"panel", make_style(bubble_color, bubble_border, 13, 8)
	)
	row.add_child(bubble)

	var content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 5)
	bubble.add_child(content)
	var sender_label = Label.new()
	sender_label.text = sender
	sender_label.add_theme_font_override("font", TITLE_FONT)
	sender_label.add_theme_font_size_override("font_size", 13)
	sender_label.add_theme_color_override("font_color", USER_TEXT if is_player else MINT)
	content.add_child(sender_label)

	var body = Label.new()
	body.name = "MessageBody"
	body.text = message
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size.x = message_width(message, panel.size.x)
	body.add_theme_font_size_override("font_size", 15)
	body.add_theme_color_override("font_color", USER_TEXT if is_player else CREAM)
	content.add_child(body)

	while messages_box.get_child_count() > MAX_MESSAGES:
		var oldest = messages_box.get_child(0)
		messages_box.remove_child(oldest)
		oldest.queue_free()
	scroll_to_bottom()

func scroll_to_bottom() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(chat_scroll):
		chat_scroll.scroll_vertical = int(chat_scroll.get_v_scroll_bar().max_value)

func _on_companion_message(message: String) -> void:
	if GameManager.state in [
		GameManager.State.STAGE_CLEAR,
		GameManager.State.GAME_OVER
	]:
		if result_attempt != GameManager.attempt:
			result_dismissed = false
		result_attempt = GameManager.attempt
		result_label.text = message
		result_panel.visible = not result_dismissed
		panel.hide()
	else:
		add_message("Ocean Guide", message, OceanEvents.last_kind == "KEY_COLLECTED")

func build_result_panel() -> void:
	result_panel = PanelContainer.new()
	root.add_child(result_panel)
	result_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	result_panel.offset_left = -340
	result_panel.offset_right = 340
	result_panel.offset_top = -76
	result_panel.offset_bottom = -12
	result_panel.add_theme_stylebox_override(
		"panel", make_style(DARK, BORDER, 14, 9)
	)
	var bar = HBoxContainer.new()
	result_panel.add_child(bar)
	var title = Label.new()
	title.text = "Ocean Guide"
	title.add_theme_color_override("font_color", MINT)
	bar.add_child(title)
	result_label = Label.new()
	result_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_label.add_theme_color_override("font_color", CREAM)
	result_label.add_theme_font_size_override("font_size", 15)
	bar.add_child(result_label)

	var dismiss = Button.new()
	dismiss.text = "X"
	dismiss.focus_mode = Control.FOCUS_NONE
	dismiss.pressed.connect(func():
		result_dismissed = true
		result_panel.hide()
	)
	bar.add_child(dismiss)
	result_panel.hide()

func _on_text_submitted(_text: String) -> void:
	send_message()

func send_message() -> void:
	if sending or not panel.visible or NetworkManager.get_local_player_id() not in GameManager.guide_users:
		return

	var question = message_input.text.strip_edges()
	if question.is_empty():
		return
	sending = true
	add_message("You", question)
	message_input.clear()
	message_input.release_focus()
	send_button.disabled = true
	status_label.text = "Ocean Guide is thinking..."

	var version = OceanEvents.key_version
	var held = GameManager.key_left > 0
	var response = await AIService.ask(question)
	if panel.visible and chat_attempt == GameManager.attempt and not response.is_empty():
		if AIService.last_response.get("message") != response:
			add_message("System", response)
		else:
			var key_hint = held and AIService.OceanPrompt.contains_any(
				response.to_lower(), ["key", "gate", "plate", "press e"]
			)
			if not key_hint or (version == OceanEvents.key_version and GameManager.key_left > 0):
				add_message("Ocean Guide", response, key_hint)
	sending = false
