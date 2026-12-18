extends "res://gameplay/Game.gd"

var host := "host" in OS.get_cmdline_user_args()
var failures := 0
var ui = OceanGuideUi

func check(label: String, ok: bool) -> void:
	print("CHECK ", label, " ", ok)
	if not ok:
		failures += 1

func wait_for(condition: Callable) -> void:
	while not condition.call():
		await get_tree().process_frame
	await get_tree().process_frame

func _ready() -> void:
	super()
	OceanEvents.set_process(false)
	get_tree().create_timer(120).timeout.connect(func(): get_tree().quit(99))
	show_lobby()
	_room_progress = 4
	if host:
		check("host", NetworkManager.host_game() == OK)
		await wait_for(func(): return NetworkManager.players.size() == 2)
		NetworkManager.load_online_stage.rpc(4, 1)
		GameManager.key_holder = 1
		GameManager.key_left = 5
		GameManager.request_ability(1)
		for direction in Constants.DIRECTIONS:
			if GameManager.request_move(1, direction):
				break
		ui.toggle_chat()
	else:
		check("join", NetworkManager.join_game("127.0.0.1") == OK)
	await wait_for(func(): return 1 in GameManager.guide_users)
	check("partner notice", host or ui.notice.is_visible_in_tree())
	check("guide pause", not pause_menu.visible and not GameManager.is_running())
	var frozen = GameManager.snapshot()
	await get_tree().create_timer(0.3 if host else 0.15).timeout
	check("frozen simulation", frozen == GameManager.snapshot() and frozen.key_left > 0 and frozen.players["1"].has("target") and frozen.players["1"].ability_left > 0 and not frozen.shark.is_empty())
	if host:
		ui.close_chat()
	await wait_for(GameManager.is_running)
	await wait_for(func(): return GameManager.remaining < frozen.remaining)
	check("resumed", GameManager.tide.age > frozen.tide_age and GameManager.key_left < frozen.key_left)
	if not host:
		ui.toggle_chat()
	await wait_for(func(): return 2 in GameManager.guide_users)
	if host:
		check("guest pause", ui.notice.visible)
		ui.toggle_chat()
	await wait_for(func(): return GameManager.guide_users.size() == 2)
	check("both", ui.panel.visible and ui.message_input.editable)
	ui.add_message("Ocean Guide", "Long message ".repeat(18))
	for size in [Vector2(640,360), Vector2(960,540), Vector2(1280,720), Vector2(1920,1080)]:
		ui.root.size = size
		await get_tree().process_frame
		await get_tree().process_frame
		print("LAYOUT ", size, " ", ui.panel.get_rect())
		check("fits", Rect2(Vector2.ZERO, size).encloses(ui.panel.get_rect()) and ui.message_input.size.x > 90 and ui.chat_scroll.size.y >= 64 and ui.messages_box.size.x <= ui.chat_scroll.size.x)
	if not host:
		ui.message_input.text = "How do we open the gate?"
		var before = GameManager.snapshot()
		await ui.send_message()
		var answer = AIService.last_response.get("message", "").to_lower()
		check("paused inference", "orange" in answer and "plate" in answer and "blue" in answer and GameManager.snapshot() == before)
		ui.close_chat()
	await wait_for(func(): return GameManager.guide_users == [1])
	check("still frozen", not GameManager.is_running())
	if host:
		await get_tree().create_timer(0.2).timeout
		ui.close_chat()
		NetworkManager.send_pause()
	await wait_for(func(): return pause_menu.visible)
	ui.toggle_chat()
	check("manual retained", pause_menu.visible and not ui.panel.visible)
	if host:
		await get_tree().create_timer(0.25).timeout
		NetworkManager.send_pause()
		ui.toggle_chat()
		NetworkManager.load_online_stage.rpc(4, 2)
	await wait_for(func(): return NetworkManager._stage_round == 2)
	check("retry clears pause", GameManager.is_running() and not ui.panel.visible)
	if host:
		await get_tree().create_timer(0.3).timeout
		open_both.rpc()
	await wait_for(func(): return GameManager.guide_users.size() == 2)
	check("simultaneous", ui.panel.visible and not GameManager.is_running())
	if not host:
		await get_tree().create_timer(0.3).timeout
		NetworkManager.leave_game()
	else:
		await wait_for(func(): return GameManager.state == GameManager.State.LOBBY)
	check("disconnect clears pause", GameManager.guide_users.is_empty())
	print("DONE failures ", failures)
	get_tree().quit(failures)

@rpc("authority", "call_local", "reliable")
func open_both() -> void:
	ui.toggle_chat()
