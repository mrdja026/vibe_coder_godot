extends Node
## Autoload: procedural synth via AudioStreamGenerator, mimicking three Strudel patterns.
##  A "The Unemployed Void"    - irregular layered drones, sparse degrade()-style dropouts
##  B "Script Kiddie"          - 120 BPM steady struct() metronome with a bass pulse
##  C "Prompt God Flow State"  - cascading 16th-note pentatonic arpeggios

enum Pattern { NONE, VOID, KIDDIE, FLOW }

const MIX_RATE := 22050.0
const MASTER_VOL := 0.5

var pattern: int = Pattern.NONE
var player: AudioStreamPlayer
var playback: AudioStreamGeneratorPlayback
var rng := RandomNumberGenerator.new()

# Two independent clocks so VOID can layer irregular cycles (.layer() vibe).
var clock_a := 0.0
var clock_b := 0.0
var step_idx := 0

# Active voices: { freq, phase, t, dur, amp, wave } wave: 0 sine, 1 square, 2 noise
var voices: Array[Dictionary] = []

const PENTATONIC := [261.63, 293.66, 329.63, 392.0, 440.0, 523.25, 587.33, 659.26]
const VOID_NOTES := [55.0, 65.41, 73.42, 82.41, 110.0]


func _ready() -> void:
	rng.randomize()
	player = AudioStreamPlayer.new()
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = MIX_RATE
	gen.buffer_length = 0.25
	player.stream = gen
	player.volume_db = -6.0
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


func _process(delta: float) -> void:
	if playback == null:
		return
	_schedule(delta)
	_fill_buffer()


# --- Sequencers --------------------------------------------------------------

func _schedule(delta: float) -> void:
	match pattern:
		Pattern.VOID:
			clock_a += delta
			clock_b += delta
			# Irregular layer 1: low drone notes, heavily degraded (65% dropout).
			if clock_a >= 0.9 + rng.randf_range(-0.25, 0.35):
				clock_a = 0.0
				if rng.randf() < 0.35:
					_spawn(VOID_NOTES[rng.randi() % VOID_NOTES.size()], 2.8, 0.30, 0)
			# Irregular layer 2: rare airy high sine, mostly silence.
			if clock_b >= 2.3 + rng.randf_range(-0.6, 0.9):
				clock_b = 0.0
				if rng.randf() < 0.25:
					_spawn(PENTATONIC[rng.randi() % 4] * 2.0, 1.6, 0.08, 0)
		Pattern.KIDDIE:
			clock_a += delta
			if clock_a >= 0.5:  # 120 BPM quarter notes, rigid .struct()
				clock_a = 0.0
				step_idx += 1
				_spawn(880.0, 0.06, 0.22, 1)          # metronome tick
				if step_idx % 4 == 1:
					_spawn(110.0, 0.35, 0.35, 0)      # bass on the one
				if step_idx % 2 == 0:
					_spawn(0.0, 0.03, 0.10, 2)        # offbeat hat (noise)
		Pattern.FLOW:
			clock_a += delta
			if clock_a >= 0.115:  # ~130 BPM 16th notes
				clock_a = 0.0
				step_idx += 1
				# Cascading scale: climb 8 steps, then restart an octave figure.
				var idx := step_idx % PENTATONIC.size()
				_spawn(PENTATONIC[idx], 0.28, 0.18, 0)
				if step_idx % 4 == 0:
					_spawn(PENTATONIC[idx] * 0.5, 0.5, 0.14, 0)  # sub layer
				if step_idx % 16 == 0:
					_spawn(65.41, 0.9, 0.3, 0)                    # bass anchor


func _spawn(freq: float, dur: float, amp: float, wave: int) -> void:
	if voices.size() > 24:
		return
	voices.append({"freq": freq, "phase": 0.0, "t": 0.0, "dur": dur, "amp": amp, "wave": wave})


# --- Synth -------------------------------------------------------------------

func _fill_buffer() -> void:
	var frames: int = playback.get_frames_available()
	if frames <= 0:
		return
	var dt := 1.0 / MIX_RATE
	for _i in frames:
		var sample := 0.0
		for v in voices:
			var env: float = pow(0.001, v.t / v.dur)  # exponential decay
			match int(v.wave):
				0:
					sample += sin(v.phase * TAU) * v.amp * env
				1:
					sample += (1.0 if fmod(v.phase, 1.0) < 0.5 else -1.0) * v.amp * env
				2:
					sample += rng.randf_range(-1.0, 1.0) * v.amp * env
			v.phase += v.freq * dt
			v.t += dt
		sample = clampf(sample * MASTER_VOL, -1.0, 1.0)
		playback.push_frame(Vector2(sample, sample))
	voices = voices.filter(func(v): return v.t < v.dur)
