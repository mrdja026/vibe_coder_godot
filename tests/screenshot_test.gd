extends Node
## Boots MainGame in a real window, waits a moment, saves screenshots of the
## HUD and of an active typing session, then quits.
## Run: godot --path . res://tests/ScreenshotTest.tscn

func _ready() -> void:
	GameState.new_run()
	var main: Node = load("res://scenes/MainGame.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(1.0).timeout
	get_viewport().get_texture().get_image().save_png("res://screenshot_hud.png")

	var engine: TypingSimEngine = main.get_node(
		"UILayer/MainHUD/CenterWorkspace/WorkspacePanel/TypingSimEngine")
	GameState.stats.fatigue = 70.0  # show off vibrate + distortion shader
	GameState.begin_vibe_coding(1)
	engine.start_session(1)
	main.get_node("UILayer/MainHUD/BottomActionBar").visible = false
	main.get_node("UILayer/MainHUD/CenterWorkspace/WorkspacePanel/SlotEconomyView").visible = false
	# Type a few chars so the done/cursor/highlight colors all appear.
	for i in 8:
		var ev := InputEventKey.new()
		ev.pressed = true
		ev.unicode = engine.target.unicode_at(engine.cursor)
		engine._unhandled_key_input(ev)
	await get_tree().create_timer(0.6).timeout
	get_viewport().get_texture().get_image().save_png("res://screenshot_typing.png")

	GameState.new_run()
	get_tree().quit(0)
