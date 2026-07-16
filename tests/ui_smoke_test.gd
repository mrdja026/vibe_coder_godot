extends Node
## Headless UI smoke test: boots MainGame, runs a full typing session with
## synthetic key events, and checks the gray-state overlay reacts to morale.
## Run: godot --headless --path . res://tests/UISmokeTest.tscn

var session_result := {}
var failures: Array[String] = []


func check(cond: bool, label: String) -> void:
	if not cond:
		failures.append(label)


func _ready() -> void:
	GameState.new_run()
	GameState.loaded_from_save = true  # bypass the intro cutscene in tests
	var main: Node = load("res://scenes/MainGame.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame

	var engine: TypingSimEngine = main.get_node(
		"UILayer/MainHUD/CenterWorkspace/WorkspacePanel/TypingSimEngine")
	engine.session_finished.connect(func(r): session_result = r)

	# --- Full typing session, all keys correct ---
	GameState.begin_vibe_coding(1)
	engine.start_session(1)
	check(engine.active, "typing session becomes active")
	check(engine.visible, "typing engine becomes visible")
	var text: String = engine.target
	check(text.length() > 10, "a prompt block was loaded")
	for i in text.length():
		var ev := InputEventKey.new()
		ev.pressed = true
		ev.unicode = text.unicode_at(i)
		engine._unhandled_key_input(ev)
	await get_tree().process_frame
	check(not session_result.is_empty(), "session_finished emitted")
	if not session_result.is_empty():
		check(session_result.accuracy >= 0.99, "perfect input scores ~100%% accuracy (got %.2f)" % session_result.accuracy)
		check(session_result.bugs == 0, "no bugs on perfect input")
		check(session_result.xp_gain > 0.0, "positive XP gain")
	GameState.finish_vibe_coding(session_result)
	check(GameState.stats.xp > 0.0, "XP landed in GameState")

	# --- Wrong key on a highlighted char injects a bug ---
	session_result = {}
	GameState.begin_vibe_coding(1)
	engine.start_session(1)
	var target: String = engine.target
	var bad := InputEventKey.new()
	bad.pressed = true
	# pick a wrong unicode (anything that isn't the expected first char)
	bad.unicode = (target.unicode_at(0) + 1)
	engine._unhandled_key_input(bad)
	check(engine.errors == 1, "wrong key counts as error")

	# --- Gray state overlay follows morale ---
	var overlay: ColorRect = main.get_node("FXLayer/GrayStateOverlay")
	GameState.stats.morale = 10.0
	GameState.change_stats(0.0, 0.0, 0.0)
	check(overlay.visible, "gray overlay ON at low morale")
	GameState.stats.morale = 80.0
	GameState.change_stats(0.0, 0.0, 0.0)
	check(not overlay.visible, "gray overlay OFF at healthy morale")

	GameState.new_run()

	if failures.is_empty():
		print("UI SMOKE TEST: ALL PASSED")
		get_tree().quit(0)
	else:
		for f in failures:
			print("UI SMOKE TEST FAIL: " + f)
		get_tree().quit(1)
