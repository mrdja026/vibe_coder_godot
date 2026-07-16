extends Node
## Boots MainGame in a real window and saves screenshots of the intro, the HUD
## with the pixel-art room, an active typing session, and the finale.
## Run: godot --path . res://tests/ScreenshotTest.tscn

func _shot(file: String) -> void:
	get_viewport().get_texture().get_image().save_png("res://" + file)


func _ready() -> void:
	GameState.new_run()
	GameState.loaded_from_save = false  # let the intro play
	var main: Node = load("res://scenes/MainGame.tscn").instantiate()
	add_child(main)

	# 1. Intro: Wayne has slid in, first monologue line is typing out.
	await get_tree().create_timer(4.0).timeout
	_shot("screenshot_intro.png")

	# 2. Skip intro -> full HUD over the room.
	main.intro_skipped = true
	await get_tree().create_timer(1.0).timeout
	_shot("screenshot_hud.png")

	# 3. Typing session with fatigue effects visible.
	var engine: TypingSimEngine = main.get_node(
		"UILayer/MainHUD/CenterWorkspace/WorkspacePanel/TypingSimEngine")
	GameState.stats.fatigue = 70.0
	GameState.begin_vibe_coding(1)
	engine.start_session(1)
	engine.modulate.a = 1.0
	main.get_node("UILayer/MainHUD/BottomActionBar").visible = false
	main.get_node("UILayer/MainHUD/CenterWorkspace/WorkspacePanel/SlotEconomyView").visible = false
	for i in 8:
		var ev := InputEventKey.new()
		ev.pressed = true
		ev.unicode = engine.target.unicode_at(engine.cursor)
		engine._unhandled_key_input(ev)
	await get_tree().create_timer(0.6).timeout
	_shot("screenshot_typing.png")
	engine.active = false
	engine.visible = false
	main.get_node("UILayer/MainHUD/BottomActionBar").visible = true
	main.get_node("UILayer/MainHUD/CenterWorkspace/WorkspacePanel/SlotEconomyView").visible = true

	# 4. Finale: door open, light flooding, family walking in.
	main._finish_win()
	await get_tree().create_timer(5.5).timeout
	_shot("screenshot_finale.png")

	GameState.new_run()
	get_tree().quit(0)
