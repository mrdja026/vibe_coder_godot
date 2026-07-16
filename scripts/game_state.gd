extends Node
## Autoload: owns the stat matrix, the 8-slot day economy, auto-save and permadeath.
## Stages 3, 4 and 6 live here; UI reacts purely through signals.

signal stats_changed
signal slots_changed(slots: int)
signal day_changed(day: int)
signal typing_level_changed(level: int)
signal action_resolved(message: String)
signal launch_unlocked
signal game_over(reason: String)
signal game_won

const SAVE_PATH := "user://savegame.json"
const SLOTS_PER_DAY := 8
const LEVEL_THRESHOLDS := [0.0, 250.0, 500.0, 750.0]  # Q&A, IDE, CLI, Markdown/JSON
const LAUNCH_XP := 1000.0

const COST_COUNSELING := 4
const COST_JOB_HUNT := 4
const COST_BRAINROT := 1

var stats := PlayerStats.new()
var rng := RandomNumberGenerator.new()
var is_game_over := false
var launch_available := false
var loaded_from_save := false  # true when this boot resumed an existing run


func _ready() -> void:
	rng.randomize()
	load_game()


# --- Stat plumbing -----------------------------------------------------------

func typing_level() -> int:
	var level := 1
	for i in LEVEL_THRESHOLDS.size():
		if stats.xp >= LEVEL_THRESHOLDS[i]:
			level = i + 1
	return level


func change_stats(morale_d: float, stress_d: float, fatigue_d: float, xp_d: float = 0.0) -> void:
	if is_game_over:
		return
	var prev_level := typing_level()
	if morale_d > 0.0 and stats.counseling_buff_days > 0:
		morale_d *= 1.5  # 48h counseling multiplier
	stats.morale = clampf(stats.morale + morale_d, 0.0, PlayerStats.MAX_STAT)
	stats.stress = clampf(stats.stress + stress_d, 0.0, PlayerStats.MAX_STAT)
	stats.fatigue = clampf(stats.fatigue + fatigue_d, 0.0, PlayerStats.MAX_STAT)
	stats.xp = clampf(stats.xp + xp_d, 0.0, PlayerStats.MAX_XP)
	stats_changed.emit()
	if typing_level() != prev_level:
		typing_level_changed.emit(typing_level())
	if stats.xp >= LAUNCH_XP and not launch_available and not stats.game_launched:
		launch_available = true
		launch_unlocked.emit()
	_check_fail_state()


func add_xp(amount: float) -> void:
	change_stats(0.0, 0.0, 0.0, amount)


func _check_fail_state() -> void:
	if stats.morale <= 0.0 and stats.fatigue >= 100.0 and not is_game_over:
		trigger_game_over("Burnout complete. Morale flatlined at maximum fatigue.")


func trigger_game_over(reason: String) -> void:
	is_game_over = true
	delete_save()  # permadeath: the run is gone
	game_over.emit(reason)


# --- Slot economy (Stage 4) --------------------------------------------------

func can_afford(cost: int) -> bool:
	return not is_game_over and stats.slots >= cost


func spend_slots(cost: int, allow_day_end := true) -> void:
	stats.slots = maxi(stats.slots - cost, 0)
	slots_changed.emit(stats.slots)
	save_game()  # auto-save after every action slot decision
	if allow_day_end and stats.slots <= 0 and not is_game_over:
		end_day()


func do_counseling() -> void:
	if not can_afford(COST_COUNSELING):
		return
	var success := rng.randf() < 0.7
	if success:
		change_stats(4.0, -35.0, 2.0)
		stats.counseling_buff_days = 2
		action_resolved.emit("Counseling breakthrough. Stress drops hard; morale gains boosted for 48h.")
	else:
		change_stats(-5.0, -10.0, 4.0)
		action_resolved.emit("Session went nowhere. You talked about the weather for an hour.")
	spend_slots(COST_COUNSELING)


func do_job_hunt() -> void:
	if not can_afford(COST_JOB_HUNT) or stats.morale < 60.0:
		return
	var p := 0.15 + stats.morale / 400.0 + stats.xp / 2000.0
	if rng.randf() < p:
		change_stats(35.0, -15.0, 6.0)
		action_resolved.emit("A recruiter replied! No offer yet, but someone KNOWS YOU EXIST.")
	else:
		change_stats(-25.0, 20.0, 8.0)
		action_resolved.emit("Auto-rejected in 4 minutes. The vacancy was reposted an hour later.")
	spend_slots(COST_JOB_HUNT)


func do_brainrot() -> void:
	if not can_afford(COST_BRAINROT):
		return
	var gain := maxf(2.0, 10.0 - 3.0 * stats.brainrot_uses_today)
	stats.brainrot_uses_today += 1
	change_stats(gain, 4.0, 3.0)
	action_resolved.emit("Instant dopamine. You remember none of what you watched.")
	spend_slots(COST_BRAINROT)


func begin_vibe_coding(slot_cost: int) -> void:
	# Slots are committed up-front; day-end is deferred until the session reports
	# back, so stats don't shift mid-typing.
	spend_slots(slot_cost, false)


func finish_vibe_coding(result: Dictionary) -> void:
	var xp_gain: float = result.get("xp_gain", 0.0)
	var flow: bool = result.get("flow", false)
	var success: bool = result.get("success", false)
	var slots_spent: int = result.get("slots_spent", 1)
	var fatigue_gain := 7.0 * slots_spent
	if flow:
		fatigue_gain *= 0.5  # flow state mitigates fatigue
		change_stats(6.0, -5.0, fatigue_gain, xp_gain)
		action_resolved.emit("FLOW STATE. Time dissolved and the code just... happened.")
	elif success:
		change_stats(4.0, 2.0, fatigue_gain, xp_gain)
		action_resolved.emit("It compiles. It even runs. Ship it (to nobody).")
	else:
		change_stats(-3.0, 8.0, fatigue_gain, xp_gain)
		action_resolved.emit("Segfault at line ???. The bug is somewhere. It knows you're looking.")
	save_game()
	if stats.slots <= 0 and not is_game_over:
		end_day()


func end_day() -> void:
	stats.day += 1
	stats.brainrot_uses_today = 0
	if stats.counseling_buff_days > 0:
		stats.counseling_buff_days -= 1
	# Overnight recovery, then fatigue taxes tomorrow's slots.
	change_stats(-2.0, -8.0, -35.0)
	var penalty := clampi(int((stats.fatigue - 30.0) / 15.0), 0, 4)
	stats.slots = SLOTS_PER_DAY - penalty
	slots_changed.emit(stats.slots)
	day_changed.emit(stats.day)
	save_game()


# --- Win sequence (Stage 6) --------------------------------------------------

func launch_game_action() -> void:
	if not launch_available or stats.game_launched:
		return
	stats.game_launched = true
	launch_available = false
	save_game()


func complete_launch_payout() -> void:
	stats.money += 300.0
	stats_changed.emit()
	save_game()


func win() -> void:
	stats.won = true
	game_won.emit()
	delete_save()  # story complete; next boot starts fresh


# --- Persistence (auto-save, no manual reload) ------------------------------

func save_game() -> void:
	if is_game_over or stats.won:
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(stats.to_dict()))


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		stats.from_dict(parsed)
		launch_available = stats.xp >= LAUNCH_XP and not stats.game_launched
		loaded_from_save = true


func delete_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


func new_run() -> void:
	stats = PlayerStats.new()
	is_game_over = false
	launch_available = false
	delete_save()
	stats_changed.emit()
	slots_changed.emit(stats.slots)
	day_changed.emit(stats.day)
	save_game()
