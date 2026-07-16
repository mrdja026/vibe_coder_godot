extends Node
## Headless test of the Stage 6 win sequence: launch dashboard -> $300 payout
## -> recruiter message -> exit door -> palette swap + won flag.
## Run: godot --headless --path . res://tests/WinFlowTest.tscn

var failures: Array[String] = []


func check(cond: bool, label: String) -> void:
	if not cond:
		failures.append(label)


func _press_first_button(node: Node) -> bool:
	if node is Button:
		node.pressed.emit()
		return true
	for child in node.get_children():
		if _press_first_button(child):
			return true
	return false


func _ready() -> void:
	GameState.new_run()
	GameState.loaded_from_save = true  # bypass the intro cutscene in tests
	var main: Node = load("res://scenes/MainGame.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame

	GameState.add_xp(1000.0)
	check(GameState.launch_available, "launch available at 1000 XP")
	var launch_btn: Button = main.get_node("UILayer/MainHUD/BottomActionBar/ActionLaunchBtn")
	check(launch_btn.visible, "launch button appeared")

	main._start_launch_sequence()
	check(GameState.stats.game_launched, "launch flag set")
	await get_tree().create_timer(19.5).timeout  # 16 dashboard ticks + payout beat
	check(is_equal_approx(GameState.stats.money, 300.0), "$300 payout landed (got %.0f)" % GameState.stats.money)

	# Recruiter message should now be on screen; press its reply button.
	check(_press_first_button(main.overlay_root), "recruiter message had a button")
	await get_tree().process_frame
	check(main.win_ready, "exit door activated after recruiter message")

	var closed_tex: Texture2D = main.exit_door.texture
	var click := InputEventMouseButton.new()
	click.pressed = true
	click.button_index = MOUSE_BUTTON_LEFT
	main._on_exit_door_input(click)
	await get_tree().process_frame
	check(GameState.stats.won, "won flag set after walking out")
	check(not FileAccess.file_exists(GameState.SAVE_PATH), "save cleared after win")
	check(main.exit_door.texture != closed_tex, "door swapped to open on win")
	check(main.finale_nodes.size() > 0, "finale light effects spawned")

	GameState.new_run()

	if failures.is_empty():
		print("WIN FLOW TEST: ALL PASSED")
		get_tree().quit(0)
	else:
		for f in failures:
			print("WIN FLOW TEST FAIL: " + f)
		get_tree().quit(1)
