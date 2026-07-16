extends Node
## Headless smoke test for GameState: slot economy, day cycle, save file,
## typing-level thresholds, launch unlock and permadeath.
## Run: godot --headless --path . res://tests/LogicTest.tscn

var failures: Array[String] = []


func check(cond: bool, label: String) -> void:
	if not cond:
		failures.append(label)


func _ready() -> void:
	GameState.new_run()
	check(GameState.stats.slots == 8, "fresh run has 8 slots")
	check(GameState.stats.day == 1, "fresh run starts day 1")
	check(GameState.typing_level() == 1, "level 1 at 0 XP")

	GameState.do_counseling()
	check(GameState.stats.slots == 4, "counseling costs 4 slots (got %d)" % GameState.stats.slots)

	GameState.do_brainrot()
	check(GameState.stats.slots == 3, "brainrot costs 1 slot (got %d)" % GameState.stats.slots)

	GameState.begin_vibe_coding(3)
	check(GameState.stats.slots == 0, "vibe coding committed 3 slots")
	check(GameState.stats.day == 1, "day end deferred during typing session")

	GameState.finish_vibe_coding({"xp_gain": 100.0, "success": true, "flow": false, "slots_spent": 3})
	check(GameState.stats.day == 2, "day rolled over after session (day %d)" % GameState.stats.day)
	check(GameState.stats.slots >= 4 and GameState.stats.slots <= 8, "next-day slots in 4..8 range")
	check(GameState.stats.xp >= 99.0, "session XP banked (xp %.0f)" % GameState.stats.xp)
	check(FileAccess.file_exists(GameState.SAVE_PATH), "auto-save file written")

	GameState.add_xp(200.0)  # -> ~300
	check(GameState.typing_level() == 2, "level 2 at 250+ XP (lvl %d)" % GameState.typing_level())
	GameState.add_xp(700.0)  # -> 1000 cap
	check(GameState.typing_level() == 4, "level 4 at 750+ XP")
	check(GameState.launch_available, "launch unlocked at 1000 XP")

	# Persistence round-trip. (Saves are tied to slot decisions, so flush first.)
	GameState.save_game()
	var saved_xp := GameState.stats.xp
	GameState.stats = PlayerStats.new()
	GameState.load_game()
	check(is_equal_approx(GameState.stats.xp, saved_xp), "save/load round-trip keeps XP")

	# Permadeath: morale <= 0 AND fatigue >= 100.
	GameState.stats.morale = 1.0
	GameState.stats.fatigue = 100.0
	GameState.change_stats(-5.0, 0.0, 0.0)
	check(GameState.is_game_over, "fail state triggers at morale 0 + fatigue 100")
	check(not FileAccess.file_exists(GameState.SAVE_PATH), "permadeath deleted the save")

	GameState.new_run()  # leave a clean slate for real play

	if failures.is_empty():
		print("LOGIC TEST: ALL PASSED")
		get_tree().quit(0)
	else:
		for f in failures:
			print("LOGIC TEST FAIL: " + f)
		get_tree().quit(1)
