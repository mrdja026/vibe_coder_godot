@tool
class_name VibrateEffect
extends RichTextEffect
## [vibrate amp=X] - per-character jitter on highlighted syntax chars.
## Amplitude is driven by Fatigue (0..4px, Stage 7 spec cap).

var bbcode := "vibrate"


func _process_custom_fx(char_fx: CharFXTransform) -> bool:
	var amp: float = str(char_fx.env.get("amp", "0")).to_float()
	if amp <= 0.0:
		return true
	amp = minf(amp, 4.0)
	var t := char_fx.elapsed_time
	var seed_val := float(char_fx.range.x)
	char_fx.offset += Vector2(
		sin(t * 47.0 + seed_val * 1.7),
		cos(t * 59.0 + seed_val * 2.3)
	) * amp
	return true
