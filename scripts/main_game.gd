extends Node2D
## MainGame root: wires the HUD to GameState signals, runs the four action
## buttons, the brain-rot recursion prompt, the launch-day dashboard and the
## win/lose sequences. All overlays are built in code; the .tscn holds the
## Stage 2 structural tree.

const COL_BG := Color("#1a1c2e")
const COL_BG_DARK := Color("#121216")
const COL_PANEL := Color("#3a3f58")
const COL_TEXT := Color("#8a8fc4")
const COL_BRIGHT := Color("#f4f4f4")
const COL_RED := Color("#ff455e")
const COL_WIN_BG := Color("#2e8b6d")
const COL_WIN_DOOR := Color("#ffd866")

@onready var room_bg: ColorRect = $EnvironmentalLayer/RoomBackground
@onready var exit_door: ColorRect = $EnvironmentalLayer/ExitDoor
@onready var wayne: ColorRect = $CharacterLayer/WayneHelper
@onready var family: ColorRect = $CharacterLayer/FamilyNPC
@onready var speech_label: Label = $CharacterLayer/SpeechLabel
@onready var main_hud: Control = $UILayer/MainHUD
@onready var morale_bar: ProgressBar = $UILayer/MainHUD/TopStatusBar/MoraleBar
@onready var stress_bar: ProgressBar = $UILayer/MainHUD/TopStatusBar/StressBar
@onready var fatigue_bar: ProgressBar = $UILayer/MainHUD/TopStatusBar/FatigueBar
@onready var day_label: Label = $UILayer/MainHUD/TopStatusBar/DayLabel
@onready var workspace_panel: PanelContainer = $UILayer/MainHUD/CenterWorkspace/WorkspacePanel
@onready var slot_view: GridContainer = $UILayer/MainHUD/CenterWorkspace/WorkspacePanel/SlotEconomyView
@onready var typing_engine: TypingSimEngine = $UILayer/MainHUD/CenterWorkspace/WorkspacePanel/TypingSimEngine
@onready var action_bar: HBoxContainer = $UILayer/MainHUD/BottomActionBar
@onready var therapy_btn: Button = $UILayer/MainHUD/BottomActionBar/ActionTherapyBtn
@onready var job_btn: Button = $UILayer/MainHUD/BottomActionBar/ActionJobSearchBtn
@onready var brainrot_btn: Button = $UILayer/MainHUD/BottomActionBar/ActionBrainRotBtn
@onready var vibe_btn: Button = $UILayer/MainHUD/BottomActionBar/ActionVibeCodeBtn
@onready var launch_btn: Button = $UILayer/MainHUD/BottomActionBar/ActionLaunchBtn
@onready var ui_layer: CanvasLayer = $UILayer
@onready var gray_overlay: ColorRect = $FXLayer/GrayStateOverlay

var slot_cells: Array[ColorRect] = []
var overlay_root: Control
var win_ready := false
var brainrot_dialog: ConfirmationDialog
var speech_timer: Timer


func _ready() -> void:
	_apply_theme()
	_build_slot_view()
	_build_overlay_root()
	_build_brainrot_dialog()
	speech_timer = Timer.new()
	speech_timer.one_shot = true
	speech_timer.timeout.connect(func(): speech_label.text = "")
	add_child(speech_timer)

	GameState.stats_changed.connect(_refresh_all)
	GameState.slots_changed.connect(func(_s): _refresh_all())
	GameState.day_changed.connect(_on_day_changed)
	GameState.action_resolved.connect(_wayne_say)
	GameState.launch_unlocked.connect(_on_launch_unlocked)
	GameState.game_over.connect(_on_game_over)
	GameState.typing_level_changed.connect(func(lvl):
		_wayne_say("Typing format upgraded. You now think in %s." %
			["Q&A prompts", "IDE snippets", "CLI scripts", "raw JSON"][lvl - 1]))

	therapy_btn.pressed.connect(func(): GameState.do_counseling())
	job_btn.pressed.connect(func(): GameState.do_job_hunt())
	brainrot_btn.pressed.connect(_on_brainrot_pressed)
	vibe_btn.pressed.connect(_show_slot_choice)
	launch_btn.pressed.connect(_start_launch_sequence)
	typing_engine.session_finished.connect(_on_typing_finished)
	exit_door.gui_input.connect(_on_exit_door_input)
	for b: Button in [therapy_btn, job_btn, brainrot_btn, vibe_btn, launch_btn]:
		b.focus_mode = Control.FOCUS_NONE

	launch_btn.visible = GameState.launch_available
	_refresh_all()
	_wayne_say("Wayne: Day %d of funemployment. Eight slots. Spend them like they matter." % GameState.stats.day)


# --- Theme & placeholder art (Stage 9) ---------------------------------------

func _apply_theme() -> void:
	var theme := Theme.new()
	var font := load("res://assets/fonts/m5x7.ttf") as FontFile
	if font:
		theme.default_font = font
		theme.default_font_size = 16
	main_hud.theme = theme
	if font:
		speech_label.add_theme_font_override("font", font)
		speech_label.add_theme_font_size_override("font_size", 16)
	speech_label.add_theme_color_override("font_color", COL_BRIGHT)
	# 9-slice StyleBoxTexture from a generated 12x12 border tile, 4px margins
	# (4x4 pixel grid alignment).
	var img := Image.create(12, 12, false, Image.FORMAT_RGBA8)
	img.fill(COL_BG)
	for i in 12:
		for edge in [0, 1, 10, 11]:
			img.set_pixel(i, edge, COL_PANEL)
			img.set_pixel(edge, i, COL_PANEL)
	var sb := StyleBoxTexture.new()
	sb.texture = ImageTexture.create_from_image(img)
	sb.set_texture_margin_all(4.0)
	sb.set_content_margin_all(4.0)
	workspace_panel.add_theme_stylebox_override("panel", sb)
	for bar: ProgressBar in [morale_bar, stress_bar, fatigue_bar]:
		bar.show_percentage = false
		bar.max_value = 100.0
	_style_bar(morale_bar, Color("#5a8f5a"))
	_style_bar(stress_bar, COL_RED)
	_style_bar(fatigue_bar, Color("#c48a3f"))


func _style_bar(bar: ProgressBar, fill_color: Color) -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = COL_BG_DARK
	bg.set_content_margin_all(2.0)
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill_color
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)
	var tag := Label.new()
	tag.text = {morale_bar: "MORALE", stress_bar: "STRESS", fatigue_bar: "FATIGUE"}[bar]
	tag.set_anchors_preset(Control.PRESET_FULL_RECT)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tag.add_theme_color_override("font_color", COL_BRIGHT)
	tag.add_theme_font_size_override("font_size", 16)
	bar.add_child(tag)


func _build_slot_view() -> void:
	for i in GameState.SLOTS_PER_DAY:
		var cell := ColorRect.new()
		cell.custom_minimum_size = Vector2(32, 32)  # 4x4 grid aligned
		cell.color = COL_TEXT
		slot_view.add_child(cell)
		slot_cells.append(cell)


func _build_overlay_root() -> void:
	overlay_root = Control.new()
	overlay_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(overlay_root)


func _build_brainrot_dialog() -> void:
	brainrot_dialog = ConfirmationDialog.new()
	brainrot_dialog.title = "The Algorithm"
	brainrot_dialog.dialog_text = "One more turn? The next video is DEFINITELY the good one."
	brainrot_dialog.ok_button_text = "One more (1 slot)"
	brainrot_dialog.cancel_button_text = "Log off"
	brainrot_dialog.confirmed.connect(_on_brainrot_pressed)
	add_child(brainrot_dialog)


# --- HUD refresh --------------------------------------------------------------

func _refresh_all() -> void:
	var s: PlayerStats = GameState.stats
	morale_bar.value = s.morale
	stress_bar.value = s.stress
	fatigue_bar.value = s.fatigue
	day_label.text = "DAY %d | SLOTS %d | XP %d/1000 | $%.0f" % [s.day, s.slots, int(s.xp), s.money]
	for i in slot_cells.size():
		slot_cells[i].color = COL_TEXT if i < s.slots else COL_PANEL

	therapy_btn.disabled = not GameState.can_afford(GameState.COST_COUNSELING)
	job_btn.disabled = not GameState.can_afford(GameState.COST_JOB_HUNT) or s.morale < 60.0
	brainrot_btn.disabled = not GameState.can_afford(GameState.COST_BRAINROT)
	vibe_btn.disabled = not GameState.can_afford(1) or s.morale < 15.0
	job_btn.tooltip_text = "Needs Morale 60+ and 4 slots." if job_btn.disabled else "Roll the dice on LinkedIn."
	launch_btn.visible = GameState.launch_available or launch_btn.visible

	# Low dopamine grays the world out (Stage 7 gray-state shader).
	gray_overlay.visible = s.morale < 25.0 and not GameState.stats.won
	if not typing_engine.active:
		_pick_ambient_audio()


func _pick_ambient_audio() -> void:
	if GameState.stats.won:
		AudioManager.set_pattern(AudioManager.Pattern.FLOW)
	elif GameState.stats.morale < 25.0:
		AudioManager.set_pattern(AudioManager.Pattern.VOID)
	else:
		AudioManager.set_pattern(AudioManager.Pattern.KIDDIE)


func _on_day_changed(day: int) -> void:
	var slots := GameState.stats.slots
	if slots < GameState.SLOTS_PER_DAY:
		_wayne_say("Wayne: Day %d. Fatigue ate %d of your slots. Sleep is a mechanic, you know." %
			[day, GameState.SLOTS_PER_DAY - slots])
	else:
		_wayne_say("Wayne: Day %d. Fresh eight. Statistically, today could be the day." % day)


func _wayne_say(text: String) -> void:
	speech_label.text = text
	speech_timer.start(5.0)


# --- Actions ------------------------------------------------------------------

func _on_brainrot_pressed() -> void:
	GameState.do_brainrot()
	if GameState.can_afford(GameState.COST_BRAINROT) and not GameState.is_game_over:
		brainrot_dialog.popup_centered.call_deferred()


func _show_slot_choice() -> void:
	var panel := _make_overlay_panel("VIBE CODING SESSION")
	var vbox: VBoxContainer = panel.get_child(0)
	var info := Label.new()
	info.text = "How deep does the flow go? (level %d prompts)" % GameState.typing_level()
	vbox.add_child(info)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	vbox.add_child(row)
	for n in [1, 2, 3]:
		var b := Button.new()
		b.text = "%d slot%s" % [n, "" if n == 1 else "s"]
		b.focus_mode = Control.FOCUS_NONE
		b.disabled = not GameState.can_afford(n)
		b.pressed.connect(func():
			panel.queue_free()
			_start_typing(n))
		row.add_child(b)
	var cancel := Button.new()
	cancel.text = "Actually, no."
	cancel.focus_mode = Control.FOCUS_NONE
	cancel.pressed.connect(func(): panel.queue_free())
	vbox.add_child(cancel)


func _start_typing(slot_cost: int) -> void:
	GameState.begin_vibe_coding(slot_cost)
	action_bar.visible = false
	slot_view.visible = false
	typing_engine.start_session(slot_cost)


func _on_typing_finished(result: Dictionary) -> void:
	GameState.finish_vibe_coding(result)
	action_bar.visible = true
	slot_view.visible = true
	_pick_ambient_audio()


# --- Launch day & win sequence (Stage 6) --------------------------------------

func _on_launch_unlocked() -> void:
	launch_btn.visible = true
	_wayne_say("Wayne: 1000 XP. The game is... done? LAUNCH IT. What's the worst that could happen?")


func _start_launch_sequence() -> void:
	launch_btn.visible = false
	GameState.launch_game_action()
	action_bar.visible = false
	var panel := _make_overlay_panel("LAUNCH DAY — LIVE SALES DASHBOARD")
	var vbox: VBoxContainer = panel.get_child(0)
	var dash := RichTextLabel.new()
	dash.bbcode_enabled = true
	dash.custom_minimum_size = Vector2(520, 260)
	vbox.add_child(dash)
	_run_dashboard(panel, dash)


func _run_dashboard(panel: PanelContainer, dash: RichTextLabel) -> void:
	# Accelerated 24-hour cycle: 16 ticks of 90 sim-minutes each.
	var sales := 0
	var wishlists := 3
	var refunds := 0
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for tick in 16:
		var hour := int(float(tick + 1) * 1.5)
		sales += rng.randi_range(0, 3) if tick > 4 else 0
		wishlists += rng.randi_range(0, 2)
		refunds += 1 if (sales > 3 and rng.randf() < 0.2) else 0
		dash.text = (
			"[b]my-game v0.0.2[/b] — hour %02d:00 of launch day\n\n" % (hour % 24) +
			"Sales: [color=#8a8fc4]%d[/color]\n" % sales +
			"Wishlists: %d\n" % wishlists +
			"Refunds: [color=#ff455e]%d[/color]\n" % refunds +
			"Reviews: 1 (\"it's a game\", 3/5)\n\n" +
			"[i]refreshing dashboard obsessively...[/i]"
		)
		await get_tree().create_timer(1.0).timeout
	GameState.complete_launch_payout()
	dash.text += "\n\n[b]PAYOUT: [color=#f4f4f4]$300.00[/color][/b] (before taxes, engine cut, and therapy debt)"
	await get_tree().create_timer(2.5).timeout
	panel.queue_free()
	_show_recruiter_message()


func _show_recruiter_message() -> void:
	var panel := _make_overlay_panel("NEW MESSAGE — LinkedIn")
	var vbox: VBoxContainer = panel.get_child(0)
	var msg := Label.new()
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg.custom_minimum_size = Vector2(500, 0)
	msg.text = ("Hi! I came across your launched title — shipping a real product solo is EXACTLY\n" +
		"the profile we need. Senior Gameplay Engineer, remote, actual salary.\n\nWhen can you start?")
	vbox.add_child(msg)
	var ok := Button.new()
	ok.text = "...actual salary?"
	ok.focus_mode = Control.FOCUS_NONE
	ok.pressed.connect(func():
		panel.queue_free()
		_activate_exit_door())
	vbox.add_child(ok)


func _activate_exit_door() -> void:
	win_ready = true
	exit_door.color = COL_WIN_DOOR
	action_bar.visible = true
	_wayne_say("Wayne: The door works now. It always worked. Go touch the grass, champion.")


func _on_exit_door_input(event: InputEvent) -> void:
	if not win_ready:
		return
	var mb := event as InputEventMouseButton
	if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		_finish_win()


func _finish_win() -> void:
	win_ready = false
	GameState.win()
	# Palette swap: the dark cyberpunk room becomes vibrant (Stage 10).
	room_bg.color = COL_WIN_BG
	family.color = Color("#f2c14e")
	wayne.color = Color("#4ad6c0")
	gray_overlay.visible = false
	AudioManager.set_pattern(AudioManager.Pattern.FLOW)
	var panel := _make_overlay_panel("THE END")
	var vbox: VBoxContainer = panel.get_child(0)
	var text := Label.new()
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(500, 0)
	text.text = ("Wayne: You typed your way out. The $300 didn't save you — the routine did.\n" +
		"Morale, stress, fatigue: turns out those were the real resources all along.\n\n" +
		"You step through the door. The sun renders at full saturation.")
	vbox.add_child(text)
	var again := Button.new()
	again.text = "NEW GAME +anxiety"
	again.focus_mode = Control.FOCUS_NONE
	again.pressed.connect(func():
		panel.queue_free()
		_restart_run())
	vbox.add_child(again)


# --- Game over (permadeath) ---------------------------------------------------

func _on_game_over(reason: String) -> void:
	action_bar.visible = false
	gray_overlay.visible = true
	AudioManager.set_pattern(AudioManager.Pattern.VOID)
	var panel := _make_overlay_panel("GAME OVER")
	var vbox: VBoxContainer = panel.get_child(0)
	var text := Label.new()
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(480, 0)
	text.text = reason + "\n\nThe save file has been deleted. That's what permadeath means."
	vbox.add_child(text)
	var btn := Button.new()
	btn.text = "Wake up on Day 1"
	btn.focus_mode = Control.FOCUS_NONE
	btn.pressed.connect(func():
		panel.queue_free()
		_restart_run())
	vbox.add_child(btn)


func _restart_run() -> void:
	GameState.new_run()
	win_ready = false
	room_bg.color = COL_BG_DARK
	exit_door.color = Color("#2a2d45")
	wayne.color = Color("#3f7fb0")
	family.color = Color("#7a5fa0")
	launch_btn.visible = false
	action_bar.visible = true
	gray_overlay.visible = false
	_refresh_all()
	_wayne_say("Wayne: Day 1. Again. The room hasn't changed. Have you?")


# --- Overlay helper -----------------------------------------------------------

func _make_overlay_panel(title: String) -> PanelContainer:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = COL_BG
	sb.border_color = COL_PANEL
	sb.set_border_width_all(4)
	sb.set_content_margin_all(16.0)
	panel.add_theme_stylebox_override("panel", sb)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)
	var head := Label.new()
	head.text = title
	head.add_theme_color_override("font_color", COL_BRIGHT)
	vbox.add_child(head)
	overlay_root.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	return panel
