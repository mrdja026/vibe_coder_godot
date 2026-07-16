extends Node
## Autoload: calm lo-fi procedural synth via AudioStreamGenerator, three
## Strudel-inspired patterns with smooth crossfades between them.
##  A "The Unemployed Void"    - slow warm chord pads, sparse degrade dropouts
##  B "Script Kiddie"          - soft 80 BPM brushed pulse (was a hard metronome)
##  C "Prompt God Flow State"  - gentle rippling pentatonic arpeggio

enum Pattern { NONE, VOID, KIDDIE, FLOW }

const MIX_RATE := 22050.0
const MASTER_VOL := 0.45
const CROSSFADE_SECS := 2.5

var pattern: int = Pattern.NONE
var pattern_gains := {Pattern.VOID: 0.0, Pattern.KIDDIE: 0.0, Pattern.FLOW: 0.0}
var player: AudioStreamPlayer
var playback: AudioStreamGeneratorPlayback
var rng := RandomNumberGenerator.new()

var clock_a := 0.0
var clock_b := 0.0
var step_idx := 0

# Voice: { freq, phase, t, attack, dur, amp, wave, pat }
# wave: 0 sine, 1 square, 2 noise, 3 triangle
var voices: Array[Dictionary] = []

# C major pentatonic, mellow register
const PENTATONIC := [261.63, 293.66, 329.63, 392.0, 440.0, 523.25]
const RIPPLE_STEPS := [0, 1, 2, 3, 4, 3, 2, 1]
# Warm pad roots (C2/G2/A2/F2-ish) with a maj7 feel
const PAD_ROOTS := [65.41, 98.0, 110.0, 87.31]
const PAD_INTERVALS := [1.0, 1.25, 1.5, 1.875]


func _ready() -> void:
	rng.randomize()
	player = AudioStreamPlayer.new()
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = MIX_RATE
	gen.buffer_length = 0.25
	player.stream = gen
	player.volume_db = -12.0
	add_child(player)
	player.play()
	playback = player.get_stream_playback()


func set_pattern(p: int) -> void:
	if p == pattern:
		return
	pattern = p
	step_idx = 0
	clock_a = 0.0
	clock_b = 0.0
	# Gains crossfade toward their targets in _process; old voices ring out.


func _process(delta: float) -> void:
	if playback == null:
		return
	for key in pattern_gains:
		var target := 1.0 if key == pattern else 0.0
		pattern_gains[key] = move_toward(pattern_gains[key], target, delta / CROSSFADE_SECS)
	_schedule(delta)
	_fill_buffer()


# --- Sequencers ----------------------------------------------------------------

func _schedule(delta: float) -> void:
	match pattern:
		Pattern.VOID:
			clock_a += delta
			clock_b += delta
			# Layer 1: warm maj7 pad every ~7s, degraded 40% of the time.
			if clock_a >= 6.5 + rng.randf_range(-1.0, 1.5):
				clock_a = 0.0
				if rng.randf() < 0.6:
					var root: float = PAD_ROOTS[rng.randi() % PAD_ROOTS.size()]
					for interval in PAD_INTERVALS:
						_spawn(root * 2.0 * interval, 6.0, 0.07, 0, 2.2)
			# Layer 2: rare distant sparkle.
			if clock_b >= 3.1 + rng.randf_range(-0.8, 1.2):
				clock_b = 0.0
				if rng.randf() < 0.3:
					_spawn(PENTATONIC[rng.randi() % 4] * 2.0, 3.0, 0.03, 0, 0.8)
				# Faint vinyl-ish crackle.
				if rng.randf() < 0.5:
					_spawn(0.0, 0.15, 0.012, 2, 0.0)
		Pattern.KIDDIE:
			clock_a += delta
			if clock_a >= 0.75:  # 80 BPM quarter notes
				clock_a = 0.0
				step_idx += 1
				var beat := step_idx % 4
				if beat == 1 or beat == 3:
					_spawn(82.41 if beat == 1 else 98.0, 0.9, 0.20, 3, 0.02)  # soft bass
				else:
					_spawn(0.0, 0.10, 0.035, 2, 0.01)                          # brushed hat
				if step_idx % 8 == 1:
					# Warm detuned chord stab, rhodes-ish.
					for f in [261.63, 329.63, 392.0]:
						_spawn(f, 1.4, 0.045, 0, 0.06)
						_spawn(f * 1.004, 1.4, 0.035, 0, 0.06)
		Pattern.FLOW:
			clock_a += delta
			if clock_a >= 0.333:  # ~90 BPM 8th notes
				clock_a = 0.0
				step_idx += 1
				var idx: int = RIPPLE_STEPS[step_idx % RIPPLE_STEPS.size()]
				_spawn(PENTATONIC[idx], 1.5, 0.09, 0, 0.02)
				if step_idx % 8 == 0:
					_spawn(65.41, 2.6, 0.12, 3, 0.05)   # sub anchor
				if step_idx % 16 == 4:
					_spawn(PENTATONIC[idx] * 2.0, 2.0, 0.035, 0, 0.4)  # soft echo up top


func _spawn(freq: float, dur: float, amp: float, wave: int, attack := 0.01) -> void:
	if voices.size() > 28:
		return
	voices.append({
		"freq": freq, "phase": 0.0, "t": 0.0, "attack": maxf(attack, 0.005),
		"dur": dur, "amp": amp, "wave": wave, "pat": pattern,
	})


# --- Synth -----------------------------------------------------------------------

func _fill_buffer() -> void:
	var frames: int = playback.get_frames_available()
	if frames <= 0:
		return
	var dt := 1.0 / MIX_RATE
	for _i in frames:
		var sample := 0.0
		for v in voices:
			var pat_gain: float = pattern_gains.get(v.pat, 1.0)
			if pat_gain <= 0.001:
				v.t += dt  # keep aging silent voices so they still expire
				continue
			var env: float
			if v.t < v.attack:
				env = v.t / v.attack
			else:
				env = pow(0.001, (v.t - v.attack) / v.dur)
			var wave_val := 0.0
			match int(v.wave):
				0:
					wave_val = sin(v.phase * TAU)
				1:
					wave_val = 1.0 if fmod(v.phase, 1.0) < 0.5 else -1.0
				2:
					wave_val = rng.randf_range(-1.0, 1.0)
				3:
					wave_val = abs(4.0 * (v.phase - floor(v.phase)) - 2.0) - 1.0
			sample += wave_val * v.amp * env * pat_gain
			v.phase += v.freq * dt
			v.t += dt
		sample = clampf(sample * MASTER_VOL, -1.0, 1.0)
		playback.push_frame(Vector2(sample, sample))
	voices = voices.filter(func(v): return v.t < v.attack + v.dur)
