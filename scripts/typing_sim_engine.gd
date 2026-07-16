class_name TypingSimEngine
extends Control
## Stage 5: Vibe Coding typing mini-game.
## Highlighted syntax chars (#ff455e) score quality; misses on them inject bugs.
## Fatigue shortens the block timer (text "speeds up"), blurs/warps the label
## (shader) and vibrates the highlighted chars (RichTextEffect), capped at 4px.

signal session_finished(result: Dictionary)

const HIGHLIGHT := "#e86a6a"
const DIM_DONE := "#8fae7a"
const NORMAL := "#a794a8"
const CURSOR_BG := "#5a4f68"
const SYNTAX_CHARS := "{}();=<>+-*/#\"'&|!.,:"

const LEVEL_BANKS := [
	[  # Level 1: unstructured prompts (50% random highlight)
		"make me an app that fixes my life please and thank you",
		"write code that makes money while i sleep. no bugs. thanks",
		"just vibe it into existence, something like uber but for naps",
		"dear ai please build my dream game, one sentence, no refunds",
	],
	[  # Level 2: StackOverflow snippets
		"for (int i = 0; i < n; i++) { total += prices.at(i); }",
		"try { risky(); } catch (e) { console.log('this never happens'); }",
		"if (user != null && user.isActive()) { return user.getName(); }",
		"while (!done) { retry(); attempts++; if (attempts > 3) break; }",
	],
	[  # Level 3: natural language scripts
		"when the player presses jump, check grounded; if so, apply impulse and play the boing sound.",
		"every morning at nine, fetch listings, filter remote roles, email me the top five.",
		"if morale drops below twenty, dim the lights and queue the sad synth playlist.",
	],
	[  # Level 4: markdown / JSON blocks
		"{ \"name\": \"my-game\", \"price\": 2.99, \"sales\": 0, \"reviews\": null }",
		"# patch notes v0.0.2 - fixed the bug where hope was undefined",
		"{ \"wishlist\": 3, \"refunds\": 1, \"dream\": true, \"budget\": -450.0 }",
	],
]

var active := false
var level := 1
var slots_spent := 1
var blocks: Array[String] = []
var block_idx := 0
var target := ""
var highlight_mask: Array[bool] = []
var cursor := 0
var hits := 0
var errors := 0
var bugs := 0
var highlight_hits := 0
var highlight_total := 0
var start_msec := 0
var block_deadline := 0.0
var block_clock := 0.0
var used_auto := false
var rng := RandomNumberGenerator.new()

@onready var prompt_display: RichTextLabel = $PromptDisplay
@onready var input_catch: LineEdit = $InputCatch

var hud_label: Label
var auto_button: Button
var end_panel: PanelContainer
var end_label: RichTextLabel


func _ready() -> void:
	rng.randomize()
	visible = false
	prompt_display.bbcode_enabled = true
	prompt_display.install_effect(VibrateEffect.new())
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/fatigue_distortion.gdshader")
	prompt_display.material = mat
	_build_session_ui()


func _build_session_ui() -> void:
	hud_label = Label.new()
	hud_label.position = Vector2(8, 4)
	hud_label.add_theme_color_override("font_color", Color("#e8e0d0"))
	add_child(hud_label)

	auto_button = Button.new()
	auto_button.text = "AUTO-GEN IT (50% XP)"
	auto_button.focus_mode = Control.FOCUS_NONE
	auto_button.visible = false
	auto_button.anchor_left = 1.0
	auto_button.anchor_right = 1.0
	auto_button.offset_left = -200
	auto_button.offset_right = -8
	auto_button.offset_top = 4
	auto_button.offset_bottom = 32
	auto_button.pressed.connect(_on_auto_pressed)
	add_child(auto_button)

	end_panel = PanelContainer.new()
	end_panel.visible = false
	end_panel.set_anchors_preset(Control.PRESET_CENTER)
	end_panel.custom_minimum_size = Vector2(480, 280)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	end_panel.add_child(vbox)
	end_label = RichTextLabel.new()
	end_label.bbcode_enabled = true
	end_label.fit_content = true
	end_label.custom_minimum_size = Vector2(460, 200)
	vbox.add_child(end_label)
	var cont := Button.new()
	cont.text = "CLOSE EDITOR"
	cont.focus_mode = Control.FOCUS_NONE
	cont.pressed.connect(_on_end_closed)
	vbox.add_child(cont)
	add_child(end_panel)


# --- Session lifecycle -------------------------------------------------------

func start_session(slot_cost: int) -> void:
	level = GameState.typing_level()
	slots_spent = slot_cost
	var bank: Array = LEVEL_BANKS[level - 1]
	blocks.clear()
	for i in slot_cost:
		blocks.append(bank[rng.randi() % bank.size()])
	block_idx = 0
	hits = 0
	errors = 0
	bugs = 0
	highlight_hits = 0
	highlight_total = 0
	used_auto = false
	active = true
	visible = true
	end_panel.visible = false
	auto_button.visible = (level >= 4)
	start_msec = Time.get_ticks_msec()
	_load_block()
	AudioManager.set_pattern(
		AudioManager.Pattern.FLOW if GameState.stats.stress < 40.0 else AudioManager.Pattern.KIDDIE
	)


func _load_block() -> void:
	target = blocks[block_idx]
	cursor = 0
	highlight_mask = _pick_highlights(target)
	for h in highlight_mask:
		if h:
			highlight_total += 1
	# Fatigue "speeds the text up": less time per char as fatigue climbs.
	var fatigue: float = GameState.stats.fatigue
	block_deadline = target.length() * 0.55 * (1.25 - 0.5 * fatigue / 100.0)
	block_clock = 0.0
	_refresh_display()


func _pick_highlights(text: String) -> Array[bool]:
	var mask: Array[bool] = []
	mask.resize(text.length())
	for i in text.length():
		var c := text[i]
		if c == " ":
			mask[i] = false
		elif level == 1:
			mask[i] = rng.randf() < 0.5  # Level 1: 50% of chars highlighted
		else:
			mask[i] = SYNTAX_CHARS.contains(c)
	return mask


func _process(delta: float) -> void:
	if not active or end_panel.visible:
		return
	block_clock += delta
	var mat := prompt_display.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("fatigue", GameState.stats.fatigue / 100.0)
	_refresh_hud()
	if block_clock >= block_deadline:
		# Timed out: every remaining highlighted char ships as a bug.
		var new_bugs := 0
		for i in range(cursor, target.length()):
			if highlight_mask[i]:
				new_bugs += 1
		bugs += new_bugs
		GameState.add_xp(-2.0 * new_bugs)
		_advance_block()


func _unhandled_key_input(event: InputEvent) -> void:
	if not active or end_panel.visible:
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or key.unicode == 0:
		return
	get_viewport().set_input_as_handled()
	var typed := char(key.unicode)
	var expected := target[cursor]
	if typed == expected:
		hits += 1
		if highlight_mask[cursor]:
			highlight_hits += 1
			GameState.change_stats(0.3, 0.0, 0.0)  # micro-morale bonus
		cursor += 1
		if cursor >= target.length():
			_advance_block()
		else:
			_refresh_display()
	else:
		errors += 1
		if highlight_mask[cursor]:
			bugs += 1
			GameState.add_xp(-2.0)
		_refresh_display()


func _advance_block() -> void:
	block_idx += 1
	if block_idx >= blocks.size():
		_finish_session()
	else:
		_load_block()


func _on_auto_pressed() -> void:
	used_auto = true
	_finish_session()


# --- Scoring (Stage 5 success formula) ---------------------------------------

func _finish_session() -> void:
	active = false
	var minutes := maxf(float(Time.get_ticks_msec() - start_msec) / 60000.0, 0.01)
	var gross_wpm := (float(hits) / 5.0) / minutes
	var net_wpm := maxf(gross_wpm - float(bugs) / minutes, 0.0)
	var accuracy := float(hits) / maxf(float(hits + errors), 1.0)
	var stress: float = GameState.stats.stress

	var base_success := 0.5
	var p: float = clampf(base_success + net_wpm / 200.0 - stress / 100.0, 0.05, 0.95)
	var success := rng.randf() < p
	var flow := accuracy > 0.9 and stress < 40.0 and not used_auto

	var quality_mult := 1.0 + (float(highlight_hits) / maxf(float(highlight_total), 1.0)) * 0.5
	var xp_gain := 40.0 * slots_spent * quality_mult
	if used_auto:
		xp_gain *= 0.5   # Level 4 auto-generation penalty
		success = true
		flow = false
	elif not success:
		xp_gain *= 0.5
	xp_gain = maxf(xp_gain, 5.0)  # bug penalties were already applied live, per miss

	_show_end_screen(net_wpm, accuracy, xp_gain, success, flow)
	session_finished.emit({
		"xp_gain": xp_gain, "success": success, "flow": flow,
		"slots_spent": slots_spent, "wpm": net_wpm, "accuracy": accuracy, "bugs": bugs,
	})


func _show_end_screen(net_wpm: float, accuracy: float, xp_gain: float, success: bool, flow: bool) -> void:
	var verdict := "FLOW STATE ACHIEVED" if flow else ("BUILD SUCCEEDED" if success else "BUILD FAILED")
	var wpm_text := "n/a (AI did it)" if used_auto else "%.1f" % net_wpm
	end_label.text = (
		"[center][b]-- COMMIT REPORT --[/b][/center]\n\n" +
		"Verdict: [color=%s]%s[/color]\n" % [("#e8b878" if success else HIGHLIGHT), verdict] +
		"Net WPM: %s\n" % wpm_text +
		"Accuracy: %.0f%%\n" % (accuracy * 100.0) +
		"Bugs shipped: %d\n" % bugs +
		"XP earned: %.0f\n\n" % xp_gain +
		"[color=%s]Payment received: $0.00[/color]\n" % HIGHLIGHT +
		"[i]Exposure is the real currency. Surely.[/i]"
	)
	end_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	end_panel.visible = true


func _on_end_closed() -> void:
	visible = false


# --- Rendering ---------------------------------------------------------------

func _refresh_hud() -> void:
	var time_left := maxf(block_deadline - block_clock, 0.0)
	var minutes := maxf(float(Time.get_ticks_msec() - start_msec) / 60000.0, 0.01)
	var wpm := (float(hits) / 5.0) / minutes
	hud_label.text = "LVL %d  |  block %d/%d  |  %.1fs  |  %.0f wpm  |  bugs %d" % [
		level, block_idx + 1, blocks.size(), time_left, wpm, bugs
	]


func _refresh_display() -> void:
	var vibrate_amp: float = GameState.stats.fatigue / 100.0 * 4.0
	var out := ""
	for i in target.length():
		var c := target[i]
		if c == "[":
			c = "[lb]"
		if i < cursor:
			out += "[color=%s]%s[/color]" % [DIM_DONE, c]
		elif i == cursor:
			out += "[bgcolor=%s][color=#e8e0d0]%s[/color][/bgcolor]" % [CURSOR_BG, c]
		elif highlight_mask[i]:
			if vibrate_amp > 0.2:
				out += "[vibrate amp=%.2f][color=%s]%s[/color][/vibrate]" % [vibrate_amp, HIGHLIGHT, c]
			else:
				out += "[color=%s]%s[/color]" % [HIGHLIGHT, c]
		else:
			out += "[color=%s]%s[/color]" % [NORMAL, c]
	prompt_display.text = out
