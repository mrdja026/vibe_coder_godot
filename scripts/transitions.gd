extends CanvasLayer
## Autoload "Fx": screen fades and the day title card. All methods are awaitable.

const FADE_COLOR := Color("#241f2b")  # warm near-black, not pure black

var rect: ColorRect
var title_label: Label


func _ready() -> void:
	layer = 20
	rect = ColorRect.new()
	rect.color = Color(FADE_COLOR, 0.0)
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)

	title_label = Label.new()
	title_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_label.add_theme_color_override("font_color", Color("#e8e0d0"))
	var font := load("res://assets/fonts/m5x7.ttf") as FontFile
	if font:
		title_label.add_theme_font_override("font", font)
	title_label.add_theme_font_size_override("font_size", 48)
	title_label.modulate.a = 0.0
	rect.add_child(title_label)


func fade_out(dur := 0.5) -> void:
	rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var t := create_tween()
	t.tween_property(rect, "color:a", 1.0, dur)
	await t.finished


func fade_in(dur := 0.5) -> void:
	var t := create_tween()
	t.tween_property(rect, "color:a", 0.0, dur)
	await t.finished
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE


## Quick dip to the title card ("DAY 3"), hold a beat, and back.
func day_card(text: String) -> void:
	title_label.text = text
	await fade_out(0.4)
	var t := create_tween()
	t.tween_property(title_label, "modulate:a", 1.0, 0.3)
	t.tween_interval(0.9)
	t.tween_property(title_label, "modulate:a", 0.0, 0.3)
	await t.finished
	await fade_in(0.4)


## Set the screen instantly dark (used before the intro reveal).
func snap_dark() -> void:
	rect.color.a = 1.0
	rect.mouse_filter = Control.MOUSE_FILTER_STOP
