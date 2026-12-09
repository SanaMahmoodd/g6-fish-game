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
var sending: bool = false


func _ready() -> void:
	layer = 20
	build_interface()
	OceanEvents.companion_message.connect(_on_companion_message)
	add_message("Ocean Guide", "Welcome, little swimmers! I'm here to help you.")
	print("[OceanGuideUI] Chat interface ready.")


func _process(_delta: float) -> void:
	var active = GameManager.is_running()

	var finished = GameManager.state in [
		GameManager.State.STAGE_CLEAR,
		GameManager.State.GAME_OVER
	]

	root.visible = active or finished

	if not active:
		message_input.release_focus()

	if not active and not finished:
		panel.hide()

	message_input.editable = active
	send_button.disabled = sending or AIService.is_busy or not active

	if sending:
		status_label.text = "Ocean Guide is thinking..."
		status_label.add_theme_color_override("font_color", ORANGE)
	elif AIService.is_busy:
		status_label.text = "Preparing a message..."
		status_label.add_theme_color_override("font_color", MINT)
	else:
		status_label.text = "Ready to help"
		status_label.add_theme_color_override("font_color", MINT)


# Create reusable panel and bubble styles.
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


# Build the complete chat interface.
func build_interface() -> void:
	root = Control.new()
	root.name = "OceanGuideRoot"
	root.theme = GAME_THEME
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Ocean Guide button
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

	# Aligned with All stages and Pause
	toggle_button.offset_left = -440
	toggle_button.offset_top = 42
	toggle_button.offset_right = -274
	toggle_button.offset_bottom = 84
	toggle_button.pressed.connect(toggle_chat)

	# Main chat panel
	panel = PanelContainer.new()
	root.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	panel.offset_left = -404
	panel.offset_top = 108
	panel.offset_right = -24
	panel.offset_bottom = 558

	var panel_style = make_style(DARK, BORDER, 19, 14)
	panel_style.shadow_color = Color(0.02, 0.14, 0.17, 0.45)
	panel_style.shadow_size = 8
	panel_style.shadow_offset = Vector2(0, 5)
	panel.add_theme_stylebox_override("panel", panel_style)

	# Vertical layout
	var layout = VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	panel.add_child(layout)

	# Header
	var header = HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	layout.add_child(header)

	var pearl = TextureRect.new()
	pearl.texture = PEARL_ICON
	pearl.custom_minimum_size = Vector2(38, 38)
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
	title.add_theme_font_size_override("font_size", 23)
	title.add_theme_color_override("font_color", CREAM)
	title_layout.add_child(title)

	var subtitle = Label.new()
	subtitle.text = "Your underwater companion"
	subtitle.add_theme_font_size_override("font_size", 12)
	subtitle.add_theme_color_override("font_color", MINT)
	title_layout.add_child(subtitle)

	close_button = Button.new()
	close_button.text = "X"
	close_button.custom_minimum_size = Vector2(38, 36)
	close_button.focus_mode = Control.FOCUS_NONE
	header.add_child(close_button)
	close_button.pressed.connect(close_chat)

	layout.add_child(HSeparator.new())

	# Scrollable chat messages
	chat_scroll = ScrollContainer.new()
	chat_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	chat_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	chat_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chat_scroll.custom_minimum_size = Vector2(0, 220)
	layout.add_child(chat_scroll)

	messages_box = VBoxContainer.new()
	messages_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	messages_box.add_theme_constant_override("separation", 10)
	chat_scroll.add_child(messages_box)

	# Status indicator
	layout.add_child(HSeparator.new())

	status_label = Label.new()
	status_label.text = "Ready to help"
	status_label.add_theme_font_size_override("font_size", 13)
	status_label.add_theme_color_override("font_color", MINT)
	layout.add_child(status_label)

	# Input row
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

	# Send button
	send_button = Button.new()
	send_button.text = "Send"
	send_button.theme_type_variation = &"PlayButton"
	send_button.focus_mode = Control.FOCUS_NONE
	send_button.custom_minimum_size = Vector2(80, 40)
	send_button.add_theme_font_size_override("font_size", 17)
	input_row.add_child(send_button)

	send_button.pressed.connect(send_message)
	message_input.text_submitted.connect(_on_text_submitted)

	panel.hide()
	root.hide()


# Open or close the chat.
func toggle_chat() -> void:
	if panel.visible:
		close_chat()
	else:
		panel.show()
		scroll_to_bottom()


func close_chat() -> void:
	panel.hide()
	message_input.release_focus()


# Add a player or AI message.
func add_message(sender: String, message: String) -> void:
	var is_player = sender == "You"
	var row = HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	if is_player:
		row.alignment = BoxContainer.ALIGNMENT_END
	else:
		row.alignment = BoxContainer.ALIGNMENT_BEGIN

	messages_box.add_child(row)

	# Message bubble
	var bubble = PanelContainer.new()
	var bubble_color = ORANGE if is_player else AI_BUBBLE
	var bubble_border = ORANGE if is_player else BORDER

	bubble.add_theme_stylebox_override(
		"panel", make_style(bubble_color, bubble_border, 13, 10)
	)
	row.add_child(bubble)

	var content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 5)
	bubble.add_child(content)

	# Sender name
	var sender_label = Label.new()
	sender_label.text = sender
	sender_label.add_theme_font_override("font", TITLE_FONT)
	sender_label.add_theme_font_size_override("font_size", 13)
	sender_label.add_theme_color_override("font_color", USER_TEXT if is_player else MINT)
	content.add_child(sender_label)

	# Message body
	var body = Label.new()
	body.text = message
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size.x = clampf(float(message.length()) * 7.0, 95.0, 260.0)
	body.add_theme_font_size_override("font_size", 15)
	body.add_theme_color_override("font_color", USER_TEXT if is_player else CREAM)
	content.add_child(body)

	# Limit conversation history
	while messages_box.get_child_count() > MAX_MESSAGES:
		var oldest = messages_box.get_child(0)
		messages_box.remove_child(oldest)
		oldest.queue_free()

	scroll_to_bottom()


# Automatically scroll to the latest message.
func scroll_to_bottom() -> void:
	await get_tree().process_frame
	await get_tree().process_frame

	if is_instance_valid(chat_scroll):
		chat_scroll.scroll_vertical = int(chat_scroll.get_v_scroll_bar().max_value)


# Receive automatic AI companion messages.
func _on_companion_message(message: String) -> void:
	add_message("Ocean Guide", message)

	if GameManager.state in [
		GameManager.State.STAGE_CLEAR,
		GameManager.State.GAME_OVER
	]:
		panel.show()
		scroll_to_bottom()


# Submit a question using Enter.
func _on_text_submitted(_text: String) -> void:
	send_message()


# Send a question to the AI service.
func send_message() -> void:
	if sending or AIService.is_busy:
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

	var response = await AIService.ask(question)

	add_message("Ocean Guide", response)

	sending = false
	send_button.disabled = false
	status_label.text = "Ready to help"
