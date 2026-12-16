extends Node
## Background music, composed and synthesised in code at startup on a
## background thread, so the game never stalls. One bright, swung tune in C
## major, ragtime-style, with two minor turns: an F minor at the end of the
## first half and an A minor and E7 four bars from the end. Four arrangements:
##   "menu"     - calliope, organ and walking bass, no drums (title screen)
##   "level"    - calliope lead, organ stabs, walking bass and brushed drums
##   "workshop" - a fourth higher and faster, with an organ lead
##   "midway"   - a tone higher, with a heavier swing
## Usage: Music.play("level")

const RATE := 16000
const NYQUIST := RATE * 0.5

# Chord name -> bass root, semitones from the root to the third, and the three
# notes the organ plays. All MIDI note numbers.
const CHORDS := {
	"C": {"root": 48, "third": 4, "voicing": [55, 60, 64]},
	"C7": {"root": 48, "third": 4, "voicing": [58, 60, 64]},
	"Dm": {"root": 50, "third": 3, "voicing": [57, 62, 65]},
	"D7": {"root": 50, "third": 4, "voicing": [54, 60, 62]},
	"E7": {"root": 40, "third": 4, "voicing": [56, 59, 62]},
	"F": {"root": 41, "third": 4, "voicing": [57, 60, 65]},
	"Fm": {"root": 41, "third": 3, "voicing": [56, 60, 65]},
	"G7": {"root": 43, "third": 4, "voicing": [53, 59, 62]},
	"Am": {"root": 45, "third": 3, "voicing": [57, 60, 64]},
	"A7": {"root": 45, "third": 4, "voicing": [55, 61, 64]},
}
const PROGRESSION := ["C", "A7", "Dm", "G7", "C", "C7", "F", "Fm", "C", "A7", "D7", "G7", "Am", "E7", "Dm", "G7"]
# Melody: [start beat, MIDI note, length in beats], written in straight
# eighths. Off-beat eighths are pushed late when the track is rendered.
const MELODY := [
	[0, 72, 1.5], [1.5, 76, 0.5], [2, 79, 1], [3, 76, 1],
	[4, 73, 1.5], [5.5, 76, 0.5], [6, 79, 1], [7, 81, 1],
	[8, 77, 1.5], [9.5, 76, 0.5], [10, 74, 0.5], [10.5, 77, 0.5], [11, 81, 1],
	[12, 79, 1], [13, 77, 0.5], [13.5, 74, 0.5], [14, 71, 1], [15, 67, 1],
	[16, 72, 1.5], [17.5, 76, 0.5], [18, 79, 1], [19, 84, 1],
	[20, 82, 1.5], [21.5, 79, 0.5], [22, 76, 1], [23, 72, 1],
	[24, 81, 1], [25, 77, 0.5], [25.5, 81, 0.5], [26, 84, 1.5], [27.5, 81, 0.5],
	[28, 80, 1.5], [29.5, 77, 0.5], [30, 72, 2],
	[32, 76, 1], [33, 79, 0.5], [33.5, 76, 0.5], [34, 72, 1], [35, 76, 1],
	[36, 79, 1], [37, 81, 0.5], [37.5, 79, 0.5], [38, 76, 1], [39, 73, 1],
	[40, 74, 1.5], [41.5, 78, 0.5], [42, 81, 1], [43, 84, 1],
	[44, 83, 1], [45, 81, 0.5], [45.5, 79, 0.5], [46, 77, 1], [47, 74, 1],
	[48, 76, 1.5], [49.5, 72, 0.5], [50, 69, 1], [51, 72, 1],
	[52, 71, 1.5], [53.5, 68, 0.5], [54, 71, 1], [55, 74, 1],
	[56, 77, 1], [57, 76, 0.5], [57.5, 74, 0.5], [58, 77, 1], [59, 81, 1],
	[60, 79, 1.5], [61.5, 77, 0.5], [62, 74, 0.5], [62.5, 71, 0.5], [63, 67, 1],
]
# Organ drawbars: weights of harmonics 1 to 4.
const PAD_STOPS := [1.0, 0.4, 0.15, 0.0]
const STAB_STOPS := [1.0, 0.7, 0.4, 0.25]
const LEAD_STOPS := [1.0, 0.5, 0.3, 0.15]
# "swing" is where an off-beat eighth lands, as a fraction of the beat: 0.5 is
# straight and 0.667 a full triplet swing.
const ARRANGEMENTS := {
	"menu": {"bpm": 108.0, "swing": 0.6, "transpose": 0, "lead": "calliope", "lead_vol": 0.09, "drums": false, "comp": "pad"},
	"level": {"bpm": 138.0, "swing": 0.62, "transpose": 0, "lead": "calliope", "lead_vol": 0.13, "drums": true, "comp": "stabs"},
	"workshop": {"bpm": 148.0, "swing": 0.62, "transpose": 5, "lead": "organ", "lead_vol": 0.1, "drums": true, "comp": "stabs"},
	"midway": {"bpm": 128.0, "swing": 0.65, "transpose": 2, "lead": "calliope", "lead_vol": 0.12, "drums": true, "comp": "stabs"},
}

@export var volume_db := -14.0
@export var fade_time := 1.2

var _player: AudioStreamPlayer
var _tracks := {}
var _wanted := ""
var _task_id := -1
var _fade: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player = AudioStreamPlayer.new()
	_player.bus = "Music"
	_player.volume_db = volume_db
	add_child(_player)
	_task_id = WorkerThreadPool.add_task(_generate_all, false, "Compose music")


func _exit_tree() -> void:
	if _task_id != -1:
		WorkerThreadPool.wait_for_task_completion(_task_id)
		_task_id = -1


func play(track: String) -> void:
	_wanted = track
	if _tracks.has(track):
		_start(track)


func stop() -> void:
	_wanted = ""
	_player.stop()


## Briefly lowers the music, e.g. under a fanfare.
func duck(seconds: float = 2.5, amount_db: float = 10.0) -> void:
	if not _player.playing:
		return
	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(_player, "volume_db", volume_db - amount_db, 0.2)
	_fade.tween_interval(seconds)
	_fade.tween_property(_player, "volume_db", volume_db, 1.0)


func _start(track: String) -> void:
	var stream: AudioStream = _tracks[track]
	if _player.stream == stream and _player.playing:
		return
	_player.stream = stream
	_player.volume_db = -40.0
	_player.play()
	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(_player, "volume_db", volume_db, fade_time)


func _generate_all() -> void:
	# In the order ARRANGEMENTS lists them: the menu first, since the title
	# screen asks for it straight away.
	for track: String in ARRANGEMENTS:
		var stream := _compose(ARRANGEMENTS[track])
		_on_track_ready.call_deferred(track, stream)


func _on_track_ready(track: String, stream: AudioStreamWAV) -> void:
	_tracks[track] = stream
	if _wanted == track:
		_start(track)


# --- Composition -----------------------------------------------------------------

var _transpose := 0
var _swing := 0.5


func _compose(arrangement: Dictionary) -> AudioStreamWAV:
	_transpose = arrangement["transpose"]
	_swing = arrangement["swing"]
	var beat := 60.0 / float(arrangement["bpm"])
	var bars := PROGRESSION.size()
	var n := int(bars * 4 * beat * RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7

	var drums: bool = arrangement["drums"]
	var kick := _kick_hit()
	var swish := _swish_hit(rng, 1.6 * beat)
	var slaps := [_slap_hit(rng), _slap_hit(rng)]
	var rides := [_ride_hit(rng), _ride_hit(rng)]

	for bar in bars:
		var chord: Dictionary = CHORDS[PROGRESSION[bar]]
		var next: Dictionary = CHORDS[PROGRESSION[(bar + 1) % bars]]
		var t0 := bar * 4 * beat

		# Walking bass: root, third, fifth, then a half step into the next root,
		# from below on even bars and above on odd ones.
		var root: int = chord["root"]
		var approach: int = int(next["root"]) + (-1 if bar % 2 == 0 else 1)
		var walk := [root, root + int(chord["third"]), root + 7, approach]
		for b in 4:
			_bass(buf, t0 + b * beat, 0.92 * beat, _hz(walk[b]), 0.22 if b == 0 else 0.18)

		var voicing: Array = chord["voicing"]
		if arrangement["comp"] == "pad":
			for note: int in voicing:
				_organ(buf, t0, 4.0 * beat, _hz(note), 0.03, 0.25, PAD_STOPS)
		else:
			for b: float in [1.0, 3.0]:
				for note: int in voicing:
					_organ(buf, t0 + b * beat, 0.4 * beat, _hz(note), 0.045, 0.01, STAB_STOPS)

		if drums:
			# Brushes: kick and a swish on 1 and 3, a slap on 2 and 4, and the
			# ride playing "ding, ding-a ding, ding-a".
			for b in 4:
				var tb := t0 + b * beat
				if b % 2 == 0:
					_mix(buf, tb, kick, 0.28)
					_mix(buf, tb, swish, 0.035)
					_mix(buf, tb, rides[0], 0.035)
				else:
					_mix(buf, tb, slaps[bar % 2], 0.16)
					_mix(buf, tb, rides[1], 0.05)
					_mix(buf, tb + _swing * beat, rides[0], 0.03)

	var lead: String = arrangement["lead"]
	var lead_vol: float = arrangement["lead_vol"]
	for m: Array in MELODY:
		var start := _swung(float(m[0]))
		var length := (_swung(float(m[0]) + float(m[2])) - start) * beat * 0.9
		if lead == "calliope":
			_calliope(buf, start * beat, length, _hz(m[1]), lead_vol, rng)
		else:
			_organ(buf, start * beat, length, _hz(m[1]), lead_vol, 0.01, LEAD_STOPS)

	return _to_wav(buf)


func _hz(midi: int) -> float:
	return 440.0 * pow(2.0, (midi + _transpose - 69) / 12.0)


## Moves an off-beat eighth (x.5) to where the swing puts it.
func _swung(beat: float) -> float:
	var whole := floorf(beat)
	if absf(beat - whole - 0.5) < 0.001:
		return whole + _swing
	return beat


func _to_wav(buf: PackedFloat32Array) -> AudioStreamWAV:
	var n := buf.size()
	var peak := 0.0
	for i in n:
		peak = maxf(peak, absf(buf[i]))
	var gain := 0.9 / peak if peak > 0.9 else 1.0
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		data.encode_s16(i * 2, int(clampf(buf[i] * gain, -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	return w


# Each voice adds into the buffer, wrapping at the end so the loop is seamless.

func _calliope(buf: PackedFloat32Array, start: float, length: float, freq: float, vol: float, rng: RandomNumberGenerator) -> void:
	# Two steam whistles a touch out of tune with each other, plus a little
	# breath. Kept close in tune with a light vibrato: wider, it wobbled.
	var n := buf.size()
	var s0 := int(start * RATE)
	var total := length + 0.06
	var w := TAU * freq / RATE
	var h2 := 0.3 if freq * 2.0 < NYQUIST else 0.0
	var ph := 0.0
	var ph2 := 0.0
	var breath := 0.0
	for i in int(total * RATE):
		var t := float(i) / RATE
		var e := minf(t / 0.03, 1.0) * clampf((total - t) / 0.06, 0.0, 1.0)
		var vib := 1.0 + 0.003 * sin(TAU * 5.5 * t)
		ph += w * vib
		ph2 += w * 1.0025 * vib
		breath = lerpf(breath, rng.randf_range(-1.0, 1.0), 0.4)
		buf[(s0 + i) % n] += (sin(ph) + h2 * sin(2.0 * ph) + 0.45 * sin(ph2) + 0.04 * breath) * e * vol


func _organ(buf: PackedFloat32Array, start: float, length: float, freq: float, vol: float, attack: float, stops: Array) -> void:
	var n := buf.size()
	var s0 := int(start * RATE)
	var total := length + 0.05
	var w := TAU * freq / RATE
	var a2: float = stops[1] if freq * 2.0 < NYQUIST else 0.0
	var a3: float = stops[2] if freq * 3.0 < NYQUIST else 0.0
	var a4: float = stops[3] if freq * 4.0 < NYQUIST else 0.0
	for i in int(total * RATE):
		var t := float(i) / RATE
		var e := clampf(t / attack, 0.0, 1.0) * clampf((total - t) / 0.05, 0.0, 1.0)
		var tremolo := 1.0 + 0.05 * sin(TAU * 5.5 * t)
		var ph := w * i
		buf[(s0 + i) % n] += (sin(ph) + a2 * sin(2.0 * ph) + a3 * sin(3.0 * ph) + a4 * sin(4.0 * ph)) * e * tremolo * vol


func _bass(buf: PackedFloat32Array, start: float, length: float, freq: float, vol: float) -> void:
	# Plucked upright bass.
	var n := buf.size()
	var s0 := int(start * RATE)
	var w := TAU * freq / RATE
	for i in int(length * RATE):
		var t := float(i) / RATE
		var e := minf(t / 0.004, 1.0) * exp(-t * 3.5) * clampf((length - t) / 0.03, 0.0, 1.0)
		var ph := w * i
		buf[(s0 + i) % n] += (sin(ph) + 0.35 * sin(2.0 * ph) + 0.12 * sin(3.0 * ph)) * e * vol


func _mix(buf: PackedFloat32Array, start: float, hit: PackedFloat32Array, vol: float) -> void:
	var n := buf.size()
	var s0 := int(start * RATE)
	for i in hit.size():
		buf[(s0 + i) % n] += hit[i] * vol


# Drum hits are rendered once per track and mixed in wherever they fall.

func _kick_hit() -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(int(0.2 * RATE))
	var phase := 0.0
	for i in s.size():
		var t := float(i) / RATE
		phase += TAU * (50.0 + 70.0 * exp(-t * 30.0)) / RATE
		s[i] = sin(phase) * exp(-t * 16.0)
	return s


func _slap_hit(rng: RandomNumberGenerator) -> PackedFloat32Array:
	# A brush hitting the snare: band-limited noise that dies quickly.
	var s := PackedFloat32Array()
	s.resize(int(0.2 * RATE))
	var fast := 0.0
	var slow := 0.0
	for i in s.size():
		var t := float(i) / RATE
		var x := rng.randf_range(-1.0, 1.0)
		fast = lerpf(fast, x, 0.5)
		slow = lerpf(slow, x, 0.08)
		s[i] = (fast - slow) * exp(-t * 20.0)
	return s


func _swish_hit(rng: RandomNumberGenerator, length: float) -> PackedFloat32Array:
	# A brush swept round the snare head.
	var s := PackedFloat32Array()
	s.resize(int(length * RATE))
	var y := 0.0
	for i in s.size():
		var t := float(i) / RATE
		y = lerpf(y, rng.randf_range(-1.0, 1.0), 0.35)
		s[i] = y * sin(PI * t / length)
	return s


func _ride_hit(rng: RandomNumberGenerator) -> PackedFloat32Array:
	# Ride cymbal: hiss over a ring of clashing, ring-modulated partials.
	var s := PackedFloat32Array()
	s.resize(int(0.5 * RATE))
	var prev := 0.0
	for i in s.size():
		var t := float(i) / RATE
		var x := rng.randf_range(-1.0, 1.0)
		var hiss := x - prev
		prev = x
		var ring := sin(TAU * 3100.0 * t) * sin(TAU * 4770.0 * t) + 0.6 * sin(TAU * 5230.0 * t) * sin(TAU * 1390.0 * t)
		s[i] = (ring * 0.35 + hiss * 0.5) * (exp(-t * 6.0) * 0.7 + exp(-t * 50.0) * 0.3)
	return s
