extends Node2D
## MainGame root: wires the HUD to GameState signals, runs the action buttons,
## the intro/finale cutscenes, the family morale event, day transitions and the
## win/lose sequences. Overlays are built in code; the .tscn holds the
## structural tree and the RoomBuilder composes the pixel-art room.

# --- Warm lo-fi palette ---
const COL_BG := Color("#2b2633")        # plum-brown room dark
const COL_PANEL_BG := Color("#3d3548")  # soft mauve panels
const COL_PANEL_EDGE := Color("#5a4f68")
const COL_TEXT := Color("#e8e0d0")      # warm cream
const COL_TEXT_DIM := Color("#a794a8")
const COL_AMBER := Color("#e8b878")     # lamp amber accent
const COL_RED := Color("#e86a6a")       # softened red
const COL_MORALE := Color("#8fae7a")    # sage
const COL_STRESS := Color("#d9856a")    # terracotta
const COL_FATIGUE := Color("#c9a86a")   # sand
const COL_SUN := Color("#ffd98a")       # win sunlight

const TINT_DUSK := Color(1.0, 0.92, 0.85)
const TINT_SUNLIT := Color(1.0, 0.99, 0.94)

const INTRO_LINES := [
	"Oi. Down here. In the wall. Don't ask how - the rent's cheaper between the bricks.",
	"Name's Wayne. Think of me as your motivational infrastructure.",
	"Now listen: life ain't about ups and downs, mate. It's about slots. Eight of 'em, every single day.",
	"Spend 'em typing, spend 'em crying, spend 'em watching videos of other people living. Your call.",
	"Right. Hat on. Day one. Let's get you employed - or at least interestingly unemployed.",
]

@onready var world_tint: CanvasModulate = $WorldTint
@onready var room_bg: RoomBuilder = $EnvironmentalLayer/RoomBackground
@onready var exit_door: TextureRect = $EnvironmentalLayer/ExitDoor
@onready var wayne: Node2D = $CharacterLayer/WayneHelper
@onready var family: Node2D = $CharacterLayer/FamilyNPC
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
@onready var fx_layer: CanvasLayer = $FXLayer
@onready var gray_overlay: ColorRect = $FXLayer/GrayStateOverlay

var slot_cells: Array[ColorRect] = []
var overlay_root: Control
var win_ready := false
var intro_running := false
var intro_skipped := false
var brainrot_dialog: ConfirmationDialog
var speech_timer: Timer
var day_rng := RandomNumberGenerator.new()
var finale_nodes: Array[Node] = []  # glow/beam cleanup on restart


func _ready() -> void:
	day_rng.randomize()
	_apply_theme()
	_build_slot_view()
	_build_overlay_root()
	_build_brainrot_dialog()
	_build_vignette()
	_build_characters()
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
	_maybe_play_intro.call_deferred()


# --- Theme & placeholder art -------------------------------------------------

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
	speech_label.add_theme_color_override("font_color", COL_TEXT)
	speech_label.add_theme_color_override("font_shadow_color", Color(COL_BG, 0.8))
	speech_label.add_theme_constant_override("shadow_offset_y", 2)

	# 9-slice StyleBoxTexture from a generated 12x12 border tile, 4px margins.
	var img := Image.create(12, 12, false, Image.FORMAT_RGBA8)
	img.fill(Color(COL_PANEL_BG, 0.96))
	for i in 12:
		for edge in [0, 1, 10, 11]:
			img.set_pixel(i, edge, COL_PANEL_EDGE)
			img.set_pixel(edge, i, COL_PANEL_EDGE)
	var sb := StyleBoxTexture.new()
	sb.texture = ImageTexture.create_from_image(img)
	sb.set_texture_margin_all(4.0)
	sb.set_content_margin_all(4.0)
	workspace_panel.add_theme_stylebox_override("panel", sb)
	for bar: ProgressBar in [morale_bar, stress_bar, fatigue_bar]:
		bar.show_percentage = false
		bar.max_value = 100.0
	_style_bar(morale_bar, COL_MORALE)
	_style_bar(stress_bar, COL_STRESS)
	_style_bar(fatigue_bar, COL_FATIGUE)
	day_label.add_theme_color_override("font_color", COL_TEXT)


func _style_bar(bar: ProgressBar, fill_color: Color) -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = COL_BG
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
	tag.add_theme_color_override("font_color", COL_TEXT)
	tag.add_theme_color_override("font_shadow_color", Color("#2b2633"))
	tag.add_theme_constant_override("shadow_offset_y", 2)
	tag.add_theme_font_size_override("font_size", 16)
	bar.add_child(tag)


func _build_slot_view() -> void:
	for i in GameState.SLOTS_PER_DAY:
		var cell := ColorRect.new()
		cell.custom_minimum_size = Vector2(32, 32)
		cell.color = COL_AMBER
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


func _build_vignette() -> void:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	grad.colors = PackedColorArray([Color(COL_BG, 0.0), Color(COL_BG, 0.0), Color(COL_BG, 0.4)])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 512
	tex.height = 384
	var vign := TextureRect.new()
	vign.texture = tex
	vign.set_anchors_preset(Control.PRESET_FULL_RECT)
	vign.stretch_mode = TextureRect.STRETCH_SCALE
	vign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx_layer.add_child(vign)
	fx_layer.move_child(vign, 0)


func _build_characters() -> void:
	RoomBuilder.make_person(wayne, RoomBuilder.WAYNE_BODY, RoomBuilder.WAYNE_SHIRT, RoomBuilder.WAYNE_HAIR)
	RoomBuilder.make_person(family, RoomBuilder.WIFE_BODY, RoomBuilder.WIFE_SHIRT, RoomBuilder.WIFE_HAIR)
	var cat := RoomBuilder.make_cat(family)
	cat.position = Vector2(60, 12)
	exit_door.texture = RoomBuilder.atlas(RoomBuilder.RPG, RoomBuilder.DOOR_CLOSED)


# --- HUD refresh ---------------------------------------------------------------

func _refresh_all() -> void:
	var s: PlayerStats = GameState.stats
	morale_bar.value = s.morale
	stress_bar.value = s.stress
	fatigue_bar.value = s.fatigue
	day_label.text = "DAY %d | SLOTS %d | XP %d/1000 | $%.0f" % [s.day, s.slots, int(s.xp), s.money]
	for i in slot_cells.size():
		slot_cells[i].color = COL_AMBER if i < s.slots else COL_PANEL_EDGE

	therapy_btn.disabled = not GameState.can_afford(GameState.COST_COUNSELING)
	job_btn.disabled = not GameState.can_afford(GameState.COST_JOB_HUNT) or s.morale < 60.0
	brainrot_btn.disabled = not GameState.can_afford(GameState.COST_BRAINROT)
	vibe_btn.disabled = not GameState.can_afford(1) or s.morale < 15.0
	job_btn.tooltip_text = "Needs Morale 60+ and 4 slots." if job_btn.disabled else "Roll the dice on LinkedIn."
	launch_btn.visible = GameState.launch_available or launch_btn.visible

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


func _wayne_say(text: String) -> void:
	speech_label.visible_characters = -1
	speech_label.text = text
	speech_timer.start(6.0)


# --- Intro cutscene ------------------------------------------------------------

func _maybe_play_intro() -> void:
	if GameState.loaded_from_save or GameState.stats.day > 1 or GameState.stats.xp > 0.0:
		Fx.fade_in(0.8)
		return
	_run_intro()


func _run_intro() -> void:
	intro_running = true
	intro_skipped = false
	Fx.snap_dark()
	main_hud.visible = false
	var skip_btn := Button.new()
	skip_btn.text = "SKIP >>"
	skip_btn.focus_mode = Control.FOCUS_NONE
	skip_btn.anchor_left = 1.0
	skip_btn.anchor_right = 1.0
	skip_btn.anchor_top = 1.0
	skip_btn.anchor_bottom = 1.0
	skip_btn.offset_left = -120
	skip_btn.offset_top = -48
	skip_btn.offset_right = -16
	skip_btn.offset_bottom = -16
	skip_btn.pressed.connect(func(): intro_skipped = true)
	ui_layer.add_child(skip_btn)

	wayne.position.x = -120.0
	await Fx.fade_in(1.4)
	var slide := create_tween()
	slide.tween_property(wayne, "position:x", 64.0, 1.4).set_trans(Tween.TRANS_SINE)
	await slide.finished
	for line in INTRO_LINES:
		if intro_skipped:
			break
		await _say_typewriter(line)
		await _wait_or_skip(1.3)
	wayne.position.x = 64.0
	speech_label.text = ""
	skip_btn.queue_free()
	main_hud.visible = true
	intro_running = false
	_wayne_say("Wayne: Day %d of funemployment. Eight slots. Spend them like they matter." % GameState.stats.day)


func _say_typewriter(text: String) -> void:
	speech_label.text = text
	speech_label.visible_characters = 0
	while speech_label.visible_characters < text.length():
		if intro_skipped:
			speech_label.visible_characters = -1
			return
		speech_label.visible_characters += 2
		await get_tree().process_frame


func _wait_or_skip(secs: float) -> void:
	var t := 0.0
	while t < secs and not intro_skipped:
		await get_tree().process_frame
		t += get_process_delta_time()


func _unhandled_input(event: InputEvent) -> void:
	if intro_running and (event is InputEventKey or event is InputEventMouseButton) and event.is_pressed():
		intro_skipped = true


# --- Day cycle & family event ---------------------------------------------------

func _on_day_changed(day: int) -> void:
	_day_transition(day)


func _day_transition(day: int) -> void:
	await Fx.day_card("DAY %d" % day)
	if GameState.is_game_over or GameState.stats.won:
		return
	if day >= 3 and day_rng.randf() < 0.25:
		_family_visit()
	elif GameState.stats.slots < GameState.SLOTS_PER_DAY:
		_wayne_say("Wayne: Fatigue ate %d of your slots. Sleep is a mechanic, you know." %
			[GameState.SLOTS_PER_DAY - GameState.stats.slots])
	else:
		_wayne_say("Wayne: Fresh eight. Statistically, today could be the day.")


## ADR: family interactions are high-tier morale recovery events.
func _family_visit() -> void:
	family.visible = true
	family.modulate.a = 0.0
	family.position = Vector2(132, 200)
	var t := create_tween()
	t.set_parallel(true)
	t.tween_property(family, "modulate:a", 1.0, 0.8)
	t.tween_property(family, "position", Vector2(112, 384), 1.6).set_trans(Tween.TRANS_SINE)
	GameState.change_stats(15.0, -6.0, 0.0)
	_wayne_say("Coffee delivered. The cat judges your architecture in silence. (+15 morale)")
	await get_tree().create_timer(6.0).timeout
	if GameState.stats.won:
		return  # finale owns the family sprites now
	var out := create_tween()
	out.tween_property(family, "modulate:a", 0.0, 0.8)
	await out.finished
	family.visible = false


# --- Actions ---------------------------------------------------------------------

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
	var t := create_tween()
	t.set_parallel(true)
	t.tween_property(action_bar, "modulate:a", 0.0, 0.3)
	t.tween_property(slot_view, "modulate:a", 0.0, 0.3)
	await t.finished
	action_bar.visible = false
	slot_view.visible = false
	typing_engine.modulate.a = 0.0
	typing_engine.start_session(slot_cost)
	create_tween().tween_property(typing_engine, "modulate:a", 1.0, 0.35)


func _on_typing_finished(result: Dictionary) -> void:
	GameState.finish_vibe_coding(result)
	action_bar.visible = true
	slot_view.visible = true
	action_bar.modulate.a = 0.0
	slot_view.modulate.a = 0.0
	var t := create_tween()
	t.set_parallel(true)
	t.tween_property(action_bar, "modulate:a", 1.0, 0.4)
	t.tween_property(slot_view, "modulate:a", 1.0, 0.4)
	_pick_ambient_audio()


# --- Launch day & win sequence ----------------------------------------------------

func _on_launch_unlocked() -> void:
	launch_btn.visible = true
	_wayne_say("Wayne: 1000 XP. The game is... done? LAUNCH IT. What's the worst that could happen?")


func _start_launch_sequence() -> void:
	launch_btn.visible = false
	GameState.launch_game_action()
	action_bar.visible = false
	var panel := _make_overlay_panel("LAUNCH DAY - LIVE SALES DASHBOARD")
	var vbox: VBoxContainer = panel.get_child(0)
	var dash := RichTextLabel.new()
	dash.bbcode_enabled = true
	dash.custom_minimum_size = Vector2(520, 260)
	vbox.add_child(dash)
	_run_dashboard(panel, dash)


func _run_dashboard(panel: PanelContainer, dash: RichTextLabel) -> void:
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
			"[b]my-game v0.0.2[/b] - hour %02d:00 of launch day\n\n" % (hour % 24) +
			"Sales: [color=#e8b878]%d[/color]\n" % sales +
			"Wishlists: %d\n" % wishlists +
			"Refunds: [color=#e86a6a]%d[/color]\n" % refunds +
			"Reviews: 1 (\"it's a game\", 3/5)\n\n" +
			"[i]refreshing dashboard obsessively...[/i]"
		)
		await get_tree().create_timer(1.0).timeout
	GameState.complete_launch_payout()
	dash.text += "\n\n[b]PAYOUT: [color=#e8e0d0]$300.00[/color][/b] (before taxes, engine cut, and therapy debt)"
	await get_tree().create_timer(2.5).timeout
	panel.queue_free()
	_show_recruiter_message()


func _show_recruiter_message() -> void:
	var panel := _make_overlay_panel("NEW MESSAGE - LinkedIn")
	var vbox: VBoxContainer = panel.get_child(0)
	var msg := Label.new()
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg.custom_minimum_size = Vector2(500, 0)
	msg.text = ("Hi! I came across your launched title - shipping a real product solo is EXACTLY\n" +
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
	action_bar.visible = true
	var pulse := create_tween().set_loops()
	pulse.tween_property(exit_door, "modulate", Color(1.4, 1.3, 1.0), 0.8)
	pulse.tween_property(exit_door, "modulate", Color(1, 1, 1), 0.8)
	exit_door.set_meta("pulse_tween", pulse)
	_wayne_say("Wayne: The door works now. It always worked. Go touch the grass, champion.")


func _on_exit_door_input(event: InputEvent) -> void:
	if not win_ready:
		return
	var mb := event as InputEventMouseButton
	if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		_finish_win()


## Non-interactive finale (ADR): the door opens, light floods the room,
## the cat and wife walk in, Wayne concludes. No player input.
func _finish_win() -> void:
	win_ready = false
	GameState.win()
	if exit_door.has_meta("pulse_tween"):
		(exit_door.get_meta("pulse_tween") as Tween).kill()
		exit_door.modulate = Color(1, 1, 1)
	main_hud.visible = false
	gray_overlay.visible = false
	AudioManager.set_pattern(AudioManager.Pattern.FLOW)

	# The door opens - swap to the empty arch and pour light through it.
	exit_door.texture = RoomBuilder.atlas(RoomBuilder.RPG, RoomBuilder.DOOR_OPEN)
	var glow := RoomBuilder.make_glow(220.0, COL_SUN)
	glow.position = Vector2(160, 176)
	glow.scale = Vector2(0.2, 0.2)
	$EnvironmentalLayer.add_child(glow)
	finale_nodes.append(glow)
	var sun := ColorRect.new()
	sun.color = Color(COL_SUN, 0.0)
	sun.set_anchors_preset(Control.PRESET_FULL_RECT)
	sun.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	sun.material = add_mat
	fx_layer.add_child(sun)
	finale_nodes.append(sun)

	var t := create_tween()
	t.set_parallel(true)
	t.tween_property(glow, "scale", Vector2(3.0, 3.0), 3.0).set_trans(Tween.TRANS_SINE)
	t.tween_property(sun, "color:a", 0.15, 3.0)
	t.tween_property(world_tint, "color", TINT_SUNLIT, 3.0)
	await t.finished

	# Cat first, then wife, in through the open door.
	family.visible = true
	family.modulate.a = 0.0
	family.position = Vector2(132, 160)
	var walk := create_tween()
	walk.set_parallel(true)
	walk.tween_property(family, "modulate:a", 1.0, 1.0)
	walk.tween_property(family, "position", Vector2(112, 396), 3.5).set_trans(Tween.TRANS_SINE)
	await walk.finished
	_wayne_say("Wayne: See? Not ups and downs, mate. Doors. It was always doors.")
	await get_tree().create_timer(3.5).timeout
	await Fx.day_card("THE  END")
	_show_win_panel()


func _show_win_panel() -> void:
	var panel := _make_overlay_panel("OUTSIDE")
	var vbox: VBoxContainer = panel.get_child(0)
	var text := Label.new()
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(500, 0)
	text.text = ("You typed your way out. The $300 didn't save you - the routine did.\n" +
		"Morale, stress, fatigue: those were the real resources all along.\n\n" +
		"The sun renders at full saturation. The cat approves.")
	vbox.add_child(text)
	var again := Button.new()
	again.text = "NEW GAME +anxiety"
	again.focus_mode = Control.FOCUS_NONE
	again.pressed.connect(func():
		panel.queue_free()
		_restart_run())
	vbox.add_child(again)


# --- Game over (permadeath) -------------------------------------------------------

func _on_game_over(reason: String) -> void:
	_game_over_sequence(reason)


func _game_over_sequence(reason: String) -> void:
	action_bar.visible = false
	gray_overlay.visible = true
	AudioManager.set_pattern(AudioManager.Pattern.VOID)
	await Fx.fade_out(1.2)
	gray_overlay.visible = false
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
	for n in finale_nodes:
		if is_instance_valid(n):
			n.queue_free()
	finale_nodes.clear()
	exit_door.texture = RoomBuilder.atlas(RoomBuilder.RPG, RoomBuilder.DOOR_CLOSED)
	exit_door.modulate = Color(1, 1, 1)
	world_tint.color = TINT_DUSK
	family.visible = false
	launch_btn.visible = false
	main_hud.visible = true
	action_bar.visible = true
	gray_overlay.visible = false
	_refresh_all()
	Fx.fade_in(0.8)
	_wayne_say("Wayne: Day 1. Again. The room hasn't changed. Have you?")


# --- Overlay helper -----------------------------------------------------------------

func _make_overlay_panel(title: String) -> PanelContainer:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(COL_PANEL_BG, 0.98)
	sb.border_color = COL_AMBER
	sb.set_border_width_all(4)
	sb.set_content_margin_all(16.0)
	panel.add_theme_stylebox_override("panel", sb)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)
	var head := Label.new()
	head.text = title
	head.add_theme_color_override("font_color", COL_AMBER)
	vbox.add_child(head)
	overlay_root.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	return panel
