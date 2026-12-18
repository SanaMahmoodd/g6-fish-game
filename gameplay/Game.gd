extends Node
## Runtime navigation for Role 1's original scenes.

const Intro := preload("res://fish_ui/fish_hud/dive_intro.tscn")
const Motion := preload("res://gameplay/DiveMotion.gd")
const Crew := preload("res://gameplay/CrewHud.gd")
const Menu := preload("res://fish_ui/fish_menu/main_menu.tscn")
const HowTo := preload("res://fish_ui/fish_menu/how_to_play.tscn")
const Lobby := preload("res://fish_ui/fish_lobby/lobby.tscn")
const Selector := preload("res://fish_ui/stages/stage_select.tscn")
const Pause := preload("res://fish_ui/fish_hud/pause.tscn")
const Clear := preload("res://fish_ui/fish_hud/pearl_result.tscn")
const Over := preload("res://fish_ui/fish_hud/game_over.tscn")
const Level := preload("res://gameplay/LevelController.gd")
const StageBook := preload("res://gameplay/StageBook.gd")
const Save := preload("res://gameplay/SaveManager.gd")

const COLUMN := "Stage/Column/"
const FORM := COLUMN + "Card/Form/"
const ROOM := COLUMN + "Card/Room/"
const FOOTER := COLUMN + "Footer/"
const PAUSE_ACTIONS := "Center/Card/Actions/"
const SUMMARY := "Center/Card/Summary/"
const SETTINGS := "Shade/Modal/SettingsPage/"

var save := Save.new()
var _room_progress := 0
var _just_opened := 0
var _record_note := ""
var screen: Control
var level: Level
var pause_menu: Control


func _ready() -> void:
	save.load_from_disk()
	_apply_audio()
	GameManager.game_state_changed.connect(_state_changed)
	NetworkManager.players_updated.connect(_update_network_players)
	NetworkManager.guest_left.connect(_on_guest_left)
	NetworkManager.session_ended.connect(_on_session_ended)
	multiplayer.peer_connected.connect(_network_player_connected)
	multiplayer.connected_to_server.connect(_network_player_connected.bind(1))
	GameManager.pearl_collected.connect(_on_pearl)
	GameManager.ability_used.connect(_on_ability)
	GameManager.key_collected.connect(_on_key)
	GameManager.gate_opened.connect(_on_gate)
	GameManager.key_expired.connect(_sound.bind("Fizzle"))
	GameManager.tide_hit.connect(_on_tide_hit)
	GameManager.stage_completed.connect(_on_clear)
	GameManager.game_over.connect(_on_over)
	show_main_menu()


func _replace(view: Control) -> void:
	if is_instance_valid(screen):
		$Screens.remove_child(screen)
		screen.queue_free()
	level = null
	pause_menu = null
	screen = view
	$Screens.add_child(screen)
	for node in screen.find_children("*", "Label", true, false):
		(node as Label).text_direction = Control.TEXT_DIRECTION_LTR


func _button(path: String) -> BaseButton:
	return screen.get_node(path)


func _label(path: String) -> Label:
	return screen.get_node(path)


func _bind(button: BaseButton, action: Callable) -> void:
	button.pressed.connect(action)


func _remove_preview_connections(button: BaseButton) -> void:
	for connection in button.pressed.get_connections():
		button.pressed.disconnect(connection.callable)


func _sound(cue: String) -> void:
	($Sound.get_node(cue) as AudioStreamPlayer).play()


func _wire_clicks(root: Node) -> void:
	for node in root.find_children("*", "BaseButton", true, false):
		var button := node as BaseButton
		button.pressed.connect(_sound.bind("Touch"))


func show_main_menu() -> void:
	GameManager.navigate(GameManager.State.MAIN_MENU)
	_replace(Menu.instantiate())
	_bind(_button("Home/Play"), show_lobby)
	_bind(_button("Home/HowTo"), _show_help)
	_wire_settings()
	var quit := _button("ExitConfirmation/Center/Card/Content/Actions/Leave")
	_remove_preview_connections(quit)
	_bind(quit, _quit_game)
	_wire_clicks(screen)
	_button("Home/Play").grab_focus()


func _quit_game() -> void:
	stop_audio()
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().quit()


func stop_audio() -> void:
	for child in $Sound.get_children():
		if child is AudioStreamPlayer:
			child.stop()


func _show_help() -> void:
	_replace(HowTo.instantiate())
	for path in ["Steps/Crew/Menu", "Steps/Reefs/Menu", "Steps/Exit/Finish"]:
		_bind(_button(path), show_main_menu)
	_wire_clicks(screen)
	_button("Steps/Crew/Next").grab_focus()


func _wire_settings() -> void:
	for setting in ["music", "effects"]:
		var controls := ["Music", "MusicRow/MusicValue"] if setting == "music" else ["Volume", "VolumeRow/VolumeValue"]
		var value := save.volume(setting, 55.0 if setting == "music" else 65.0)
		for path: String in controls:
			var input := screen.get_node(SETTINGS + path) as Range
			input.set_value_no_signal(value)
			input.value_changed.connect(_change_volume.bind(setting))
	var motion := _button(SETTINGS + "MotionRow/MotionToggle")
	motion.button_pressed = save.motion_enabled()
	motion.toggled.connect(func(enabled: bool) -> void: save.set_setting("motion", enabled))


func _change_volume(value: float, setting: String) -> void:
	save.set_setting(setting, value)
	_apply_audio()


func _apply_audio() -> void:
	($Sound/Music as AudioStreamPlayer).volume_linear = save.volume("music", 55.0) / 100.0
	for cue in ["Touch", "Pearl", "Stage", "Complete", "End", "Boost", "Sonar", "View", "Key", "Chomp", "Tide", "Fizzle", "Reel", "Puff"]:
		($Sound.get_node(cue) as AudioStreamPlayer).volume_linear = save.volume("effects", 65.0) / 100.0



func show_lobby() -> void:
	_just_opened = 0
	GameManager.navigate(GameManager.State.LOBBY)
	_replace(Lobby.instantiate())
	_label(COLUMN + "Eyebrow/Mode").text = "MULTIPLAYER"
	_label(COLUMN + "Intro").text = "Host or join a game."

	var host := _button(FORM + "Choose/Host")
	var join := _button(FORM + "Choose/Join")
	var leave := _button(FOOTER + "LeaveRoom")

	for button in [host, join, leave, _button(FORM + "EnterRoom")]:
		_remove_preview_connections(button)

	host.text = "Host Game"
	join.text = "Join Game"
	join.disabled = false

	(screen.get_node(FORM + "CodeBlock") as Control).show()
	_label(FORM + "CodeBlock/CodeLabel").text = "Room code"

	var address := screen.get_node(FORM + "CodeBlock/Code") as LineEdit
	address.max_length = 0
	address.text = ""
	address.placeholder_text = "Enter the host's code to join"

	_button(FORM + "EnterRoom").hide()

	var local_button := Button.new()
	local_button.name = "PlayLocally"
	local_button.text = "Play locally"
	screen.get_node(COLUMN + "Card/Form").add_child(local_button)

	_bind(local_button, _show_waiting_room)
	_bind(host, _host_online_game)
	_bind(join, _join_online_game)
	_bind(leave, _leave_network_lobby)
	_bind(_button(FOOTER + "Back"), show_main_menu)
	_bind(_button(ROOM + "StartGame"), _start_multiplayer)

	_button(ROOM + "Ready").toggled.connect(_set_ready)
	_wire_clicks(screen)
	host.grab_focus()


func _host_online_game() -> void:
	var nickname := screen.get_node(FORM + "Nickname") as LineEdit
	NetworkManager.player_name = nickname.text.strip_edges()
	if NetworkManager.player_name.is_empty():
		NetworkManager.player_name = "Host"

	var error: Error = NetworkManager.host_game()

	if error == OK:
		_lock_network_lobby()
		_show_room_code("Send this code to your partner.")
	else:
		_label(COLUMN + "Intro").text = "Hosting failed: %s" % error


func _join_online_game() -> void:
	var nickname := screen.get_node(FORM + "Nickname") as LineEdit
	NetworkManager.player_name = nickname.text.strip_edges()
	if NetworkManager.player_name.is_empty():
		NetworkManager.player_name = "Guest"

	var field := screen.get_node(FORM + "CodeBlock/Code") as LineEdit
	var address: String = NetworkManager.read_room_code(field.text)
	if address.is_empty():
		_label(COLUMN + "Intro").text = "That room code is not valid. Check it and try again."
		return

	var error: Error = NetworkManager.join_game(address, field.text)

	if error == OK:
		_label(COLUMN + "Intro").text = "Connecting to host..."
		_lock_network_lobby()
	else:
		_label(COLUMN + "Intro").text = "Connection failed: %s" % error



func _lock_network_lobby() -> void:
	_button(FORM + "Choose/Host").disabled = true
	_button(FORM + "Choose/Join").disabled = true
	_button(FOOTER + "Back").hide()
	_button(FOOTER + "LeaveRoom").show()

	for child in screen.get_node(COLUMN + "Card/Form").get_children():
		if child is Button:
			child.disabled = true


# Host only: show the code, or the IP address if no code could be made.
func _show_room_code(message: String) -> void:
	var address: String = NetworkManager.lan_address
	var field := screen.get_node(FORM + "CodeBlock/Code") as LineEdit
	field.add_theme_stylebox_override("read_only", field.get_theme_stylebox("normal"))
	field.add_theme_color_override("font_uneditable_color", Color("#ffc38d"))
	field.editable = false
	field.text = address if NetworkManager.room_code.is_empty() else NetworkManager.room_code
	_label(FORM + "CodeBlock/CodeLabel").text = "Your room code (IP %s)" % address
	_label(COLUMN + "Intro").text = message


func _leave_network_lobby() -> void:
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		NetworkManager.leave_game()
	show_lobby()



func _show_waiting_room() -> void:
	GameManager.navigate(GameManager.State.WAITING_ROOM)
	_label(COLUMN + "Title").text = "Waiting room"
	_label(COLUMN + "Intro").text = "Confirm both divers are ready."
	(screen.get_node(COLUMN + "Card/Form") as Control).hide()
	(screen.get_node(COLUMN + "Card/Room") as Control).show()
	_button(FOOTER + "Back").hide()
	_button(FOOTER + "LeaveRoom").show()
	_label(ROOM + "Invite/CodeColumn/RoomCodeLabel").text = "DIVE MODE"
	_label(ROOM + "Invite/CodeColumn/InviteCode").text = "Local"
	var nickname := (screen.get_node(FORM + "Nickname") as LineEdit).text.strip_edges()
	NetworkManager.local_names[1] = nickname if not nickname.is_empty() else "Orange"
	NetworkManager.local_names[2] = "Blue"
	_label(ROOM + "ListScroll/Roster/Player").text = "%s · WASD  /  Space" % Crew.short_name(1)
	_label(ROOM + "ListScroll/Roster/Player").add_theme_color_override("font_color", Crew.GOLD)
	_label(ROOM + "ListScroll/Roster/Role").hide()
	var roster := screen.get_node(ROOM + "ListScroll/Roster")
	var second := LineEdit.new()
	second.name = "BlueName"
	second.max_length = 20
	second.placeholder_text = "Blue player's name  ·  Arrows / M"
	var first := screen.get_node(FORM + "Nickname") as LineEdit
	for state in ["normal", "focus"]:
		second.add_theme_stylebox_override(state, first.get_theme_stylebox(state))
	second.add_theme_color_override("font_color", Crew.BLUE)
	second.add_theme_font_size_override("font_size", 16)
	second.custom_minimum_size.y = 35
	second.text_changed.connect(_set_blue_name)
	second.text_submitted.connect(second.release_focus.unbind(1))
	roster.add_child(second)
	var ready := _button(ROOM + "Ready")
	ready.show()
	ready.set_pressed_no_signal(false)
	_set_ready(false)
	ready.grab_focus()


func _set_blue_name(value: String) -> void:
	var nickname := value.strip_edges()
	NetworkManager.local_names[2] = nickname if not nickname.is_empty() else "Blue"


func _leave_waiting_room() -> void:
	_just_opened = 0
	GameManager.navigate(GameManager.State.LOBBY)
	_label(COLUMN + "Title").text = "Reef Lobby"
	_label(COLUMN + "Intro").text = "Two divers share one keyboard."
	(screen.get_node(COLUMN + "Card/Room") as Control).hide()
	(screen.get_node(COLUMN + "Card/Form") as Control).show()
	_button(FOOTER + "LeaveRoom").hide()
	_button(FOOTER + "Back").show()
	_button(FORM + "Choose/Host").grab_focus()


func _set_ready(ready: bool) -> void:
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		NetworkManager.set_player_ready(ready)
	else:
		_button(ROOM + "StartGame").disabled = not ready


func show_stage_selection(host_book: Dictionary = {}) -> void:
	GameManager.navigate(GameManager.State.STAGE_SELECTION)
	_replace(Selector.instantiate())
	var book := host_book if NetworkManager.is_online_game() else save.campaign()
	_room_progress = book.cleared
	StageBook.render(screen, book, _is_guest(), save.motion_enabled())
	if _just_opened == _room_progress + 1 and _just_opened <= Level.STAGES.size():
		StageBook.reveal(screen.get_node("Card%d" % _just_opened),save.motion_enabled())
	_just_opened = 0

	if _is_guest():
		_label("Section").text = "ONLINE CO-OP   /   HOST IS CHOOSING"
	elif NetworkManager.is_online_game():
		_label("Section").text = "ONLINE CO-OP   /   YOU CHOOSE"
	else:
		_label("Section").text = "LOCAL CO-OP   /   TWO DIVERS"

	_bind(_button("Back"), _leave_network_lobby)
	for stage_id in range(1, Level.STAGES.size() + 1):
		var card := "Card%d/" % stage_id
		var button := _button(card + "Open")
		_bind(button, _preview_stage.bind(stage_id))
	_wire_clicks(screen)

	if not _is_guest():
		_button("Card%d/Open" % mini(_room_progress + 1, Level.STAGES.size())).grab_focus()


func _allowed(id: int) -> bool:
	if NetworkManager.is_online_game():
		return id >= 1 and id <= mini(Level.STAGES.size(), _room_progress + 1)
	return save.can_enter(id)


func _preview_stage(id: int) -> void:
	if not _allowed(id):
		return
	if NetworkManager.is_online_game():
		if multiplayer.is_server():
			NetworkManager.show_briefing.rpc(id)
	else:
		show_briefing(id)


func show_briefing(id: int) -> void:
	if not _allowed(id):
		return
	# Only the host starts the shared clock. A skipped or abandoned briefing
	# loses its child Timer along with the rest of the outgoing screen.
	_replace(Intro.instantiate())
	_sound("View")
	var mist := screen.get_node("Mist")
	mist.set_script(Motion)
	mist.setup(id, save.motion_enabled())
	var skip := _button("Skip")
	if _is_guest():
		skip.hide()
		return
	var timer := Timer.new()
	timer.one_shot = true
	screen.add_child(timer)
	var proceed := func() -> void:
		timer.stop()
		select_stage(id)
	timer.timeout.connect(proceed)
	_bind(skip, proceed)
	skip.grab_focus()
	timer.start(5.3)


func start_stage(stage_id: int) -> void:
	if not _allowed(stage_id):
		return
	var next_level := Level.new()
	var view := next_level.build(stage_id)
	view.add_child(next_level)
	_replace(view)
	level = next_level

	if NetworkManager.is_online_game():
		_add_network_status()

	pause_menu = Pause.instantiate()
	screen.add_child(pause_menu)
	pause_menu.hide()
	var resume := pause_menu.get_node(PAUSE_ACTIONS + "Continue") as Button
	var leave := pause_menu.get_node(PAUSE_ACTIONS + "Leave") as Button
	_bind(resume, NetworkManager.send_pause)
	_bind(leave, _leave_network_lobby)
	var restart := resume.duplicate(0) as Button
	restart.name = "Restart"
	restart.text = "Restart stage"
	leave.get_parent().add_child(restart)
	leave.get_parent().move_child(restart, leave.get_index())
	_bind(restart, select_stage.bind(stage_id))
	if not _is_guest():
		var stages := leave.duplicate(0) as Button
		stages.name = "AllStages"
		stages.text = "All stages"
		leave.get_parent().add_child(stages)
		leave.get_parent().move_child(stages, leave.get_index())
		_bind(stages, _open_stage_selection)
	_bind(_button("Pause"), NetworkManager.send_pause)
	_bind(_button("Stages"), _open_stage_selection)
	if _is_guest():
		_button("Stages").hide()
		restart.hide()
	_wire_clicks(screen)
	level.animate = save.motion_enabled()
	level.display.view_changed.connect(_sound.bind("View"))
	level.start(stage_id)
	# The pause sheet must cover both layouts and receive pointer events first.
	screen.move_child(pause_menu, -1)
	_sound("Stage")


func _state_changed(state: int) -> void:
	if pause_menu:
		pause_menu.visible = state == GameManager.State.PAUSED and GameManager.guide_users.is_empty()
		_button("Pause").disabled = state == GameManager.State.PAUSED
		_button("Stages").disabled = state == GameManager.State.PAUSED
		if pause_menu.visible:
			(pause_menu.get_node(PAUSE_ACTIONS + "Continue") as Button).grab_focus()
		else:
			var focus := get_viewport().gui_get_focus_owner()
			if focus and pause_menu.is_ancestor_of(focus):
				focus.release_focus()


func _on_ability(id: int) -> void:
	_sound("Boost" if id == 1 else "Sonar")


func _on_key(_id: int) -> void:
	_sound("Key")


func _on_pearl(_id: String, _player_id: int) -> void:
	_sound("Pearl")


func _on_gate() -> void:
	_sound("Stage")


func _on_tide_hit(_id: int, _cell: Vector2i) -> void:
	_sound("Tide")


func _on_clear(stage_id: int, elapsed: float) -> void:
	var old_best := save.best_time(stage_id)
	var first_clear := stage_id == _room_progress + 1
	if first_clear:
		_just_opened = stage_id + 1
		_room_progress = stage_id
		if NetworkManager.is_online_game() and multiplayer.is_server():
			NetworkManager.partner_cleared = maxi(NetworkManager.partner_cleared,stage_id)
	save.record_clear(stage_id, elapsed, GameManager.personal_count(1), GameManager.personal_count(2))
	if not save.last_save_ok:
		_record_note = "SAVE FAILED"
	elif first_clear:
		_record_note = "STAGE %02d UNLOCKED" % (stage_id + 1) if stage_id < Level.STAGES.size() else "ALL 4 STAGES CLEAR!"
	elif old_best < 0.0 or elapsed < old_best:
		_record_note = "NEW BEST!"
	else:
		_record_note = "BEST  " + StageBook.clock(save.best_time(stage_id))
	_sound("Complete")
	_show_result.call_deferred(true, GameManager.attempt)


func _on_over(_stage_id: int) -> void:
	var round_id := GameManager.attempt
	if GameManager.caught != 0 and is_instance_valid(level):
		_button("Pause").disabled = true
		if level.display.switcher:
			level.display.switcher.disabled = true
		match GameManager.cause:
			"hook": _sound("Reel")
			"puffer": _sound("Puff")
			"shark":
				_sound("Chomp")
				level.display.bite()
		var delay := GameManager.danger.CATCH_SECONDS if GameManager.cause == "hook" else 0.75
		await get_tree().create_timer(delay).timeout
		if GameManager.attempt != round_id or GameManager.state != GameManager.State.GAME_OVER:
			return
	_sound("End")
	_show_result.call_deferred(false, round_id)


func _show_result(won: bool, completed_attempt: int) -> void:
	var expected := GameManager.State.STAGE_CLEAR if won else GameManager.State.GAME_OVER
	if GameManager.attempt != completed_attempt or GameManager.state != expected:
		return
	_replace((Clear if won else Over).instantiate())
	var mist := screen.get_node("Mist")
	mist.set_script(Motion)
	mist.setup(GameManager.current_stage, save.motion_enabled(), won)
	_label(SUMMARY + "Stats/Score/Values/Value").text = "%d / 2" % GameManager.at_exit.size()
	_label(SUMMARY + "Stats/Count/Values/Value").text = "%d / 5" % GameManager.collected.size()
	_label(SUMMARY + "SharedTime").text = GameManager.time_text()
	for pearl_i in range(1, Constants.PEARLS_REQUIRED + 1):
		var pearl := screen.get_node(SUMMARY + "Pearls/Pearl%d" % pearl_i) as TextureRect
		pearl.modulate.a = 1.0 if pearl_i <= GameManager.collected.size() else 0.24
	if won:
		_label(SUMMARY + "Reason").text = "STAGE %02d    /    %s    /    %s" % [
			GameManager.current_stage, StageBook.clock(GameManager.duration - GameManager.remaining), _record_note]
		_bind(_button(SUMMARY + "Again"), _open_stage_selection)
	else:
		if GameManager.caught:
			var who := Crew.short_name(GameManager.caught)
			var reasons := {"hook": "%s got hooked!", "puffer": "%s hit the spikes!", "shark": "The shark caught %s!"}
			_label(SUMMARY + "Reason").text = reasons[GameManager.cause] % who
		_button(SUMMARY + "Again").text = "Retry stage %02d" % GameManager.current_stage
		_bind(_button(SUMMARY + "Again"), select_stage.bind(GameManager.current_stage))
	_bind(_button(SUMMARY + "Lobby"), _leave_network_lobby)
	_wire_clicks(screen)
	var again := _button(SUMMARY + "Again") as Button
	if _is_guest():
		again.text = "Waiting for host"
		again.disabled = true
	else:
		again.grab_focus()


func _network_player_connected(_id: int) -> void:
	print("Lobby connection detected!")
	if screen.has_node(COLUMN + "Intro"):
		_label(COLUMN + "Intro").text = "Connected! Both players are in the room."



func _update_network_players() -> void:
	if not is_instance_valid(screen):
		return

	if not screen.has_node(ROOM + "ListScroll/Roster"):
		return

	if NetworkManager.players.size() != 2:
		return

	screen.get_node(FORM.trim_suffix("/")).hide()
	screen.get_node(ROOM.trim_suffix("/")).show()

	_label(COLUMN + "Title").text = "Waiting room"
	_label(COLUMN + "Intro").text = "Both players connected!"
	_label(ROOM + "Invite/CodeColumn/InviteCode").text = (
		"LAN" if NetworkManager.room_code.is_empty() else NetworkManager.room_code)

	var roster = screen.get_node(ROOM + "ListScroll/Roster")

	for child in roster.get_children():
		roster.remove_child(child)
		child.queue_free()

	for id in NetworkManager.players:
		var player_label := Label.new()
		var role = "Host" if id == 1 else "Guest"
		player_label.add_theme_color_override("font_color", Crew.GOLD if id == 1 else Crew.BLUE)
		var status = "Ready" if NetworkManager.ready_players.get(id, false) else "Not ready"

		player_label.text = str(NetworkManager.players[id]) + " - " + role + " - " + status

		roster.add_child(player_label)

	_button(ROOM + "StartGame").visible = multiplayer.is_server()
	_button(ROOM + "StartGame").disabled = not NetworkManager.all_players_ready()
	_button(ROOM + "Ready").show()
func _start_multiplayer() -> void:
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		NetworkManager.start_online_game()
	else:
		show_stage_selection()

func select_stage(stage_id: int) -> void:
	if not _allowed(stage_id):
		return
	if NetworkManager.is_online_game():
		if multiplayer.is_server():
			NetworkManager.select_online_stage(stage_id)
	else:
		start_stage(stage_id)


func _is_guest() -> bool:
	return NetworkManager.is_online_game() and not multiplayer.is_server()


func _open_stage_selection() -> void:
	if not NetworkManager.is_online_game():
		show_stage_selection()
	elif multiplayer.is_server():
		NetworkManager.send_stage_selection()


# Host only: the guest left, so go back to the lobby and keep hosting.
func _on_guest_left() -> void:
	show_lobby()
	_lock_network_lobby()
	_show_room_code("Your partner left. Waiting for a new guest...")


# Guest only: the host left or could not be reached.
func _on_session_ended(message: String) -> void:
	show_lobby()
	_label(COLUMN + "Intro").text = message


# Online only. Keep the ping in the crew header.
func _add_network_status() -> void:
	var status := _label("Info/Ping")
	_update_ping(status)
	var timer := Timer.new()
	timer.wait_time = 0.5
	timer.autostart = true
	timer.timeout.connect(_update_ping.bind(status))
	status.add_child(timer)


func _update_ping(status: Label) -> void:
	var ping: int = NetworkManager.get_ping()
	if ping >= 0:
		status.text = "%d ms" % ping
