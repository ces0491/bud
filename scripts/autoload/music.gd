extends Node
## Background music, composed and synthesised in code at startup on a
## background thread, so the game never stalls. A brass band playing one
## bright march-time tune in major: cornet lead, horns on the off-beats, tuba
## on the beat, bass drum, snare and a cymbal at the top of each half. Four
## arrangements:
##   "menu"     - flugelhorn lead, held horn chords and tuba, no drums (title)
##   "level"    - cornet lead and the full band
##   "workshop" - a tone lower and faster, with a trombone lead
##   "midway"   - in F, the cornet an octave down and a glockenspiel doubling it
## Usage: Music.play("level")

const RATE := 16000
const NYQUIST := RATE * 0.5

# Chord name -> tuba root and the three notes the horns play. All MIDI note
# numbers.
const CHORDS := {
	"C": {"root": 36, "voicing": [55, 60, 64]},
	"F": {"root": 41, "voicing": [57, 60, 65]},
	"G7": {"root": 43, "voicing": [53, 59, 62]},
	"A7": {"root": 45, "voicing": [55, 61, 64]},
	"D7": {"root": 38, "voicing": [54, 60, 62]},
}
const PROGRESSION := ["C", "C", "F", "C", "G7", "G7", "C", "C", "F", "F", "C", "A7", "D7", "G7", "C", "G7"]
# Melody: [start beat, MIDI note, length in beats].
const MELODY := [
	[0, 67, 0.5], [0.5, 72, 0.5], [1, 76, 1], [2, 79, 1.5], [3.5, 76, 0.5],
	[4, 79, 1], [5, 81, 0.5], [5.5, 79, 0.5], [6, 76, 1], [7, 72, 1],
	[8, 77, 1], [9, 81, 1], [10, 84, 1.5], [11.5, 81, 0.5],
	[12, 79, 1], [13, 76, 0.5], [13.5, 77, 0.5], [14, 79, 2],
	[16, 74, 1], [17, 77, 1], [18, 79, 1], [19, 83, 1],
	[20, 84, 1.5], [21.5, 83, 0.5], [22, 81, 1], [23, 79, 1],
	[24, 76, 1], [25, 79, 0.5], [25.5, 76, 0.5], [26, 72, 1], [27, 74, 1],
	[28, 76, 2], [30, 72, 1], [31, 67, 1],
	[32, 69, 0.5], [32.5, 72, 0.5], [33, 77, 1], [34, 81, 1.5], [35.5, 79, 0.5],
	[36, 77, 1], [37, 76, 0.5], [37.5, 77, 0.5], [38, 81, 2],
	[40, 79, 1], [41, 84, 1], [42, 79, 1], [43, 76, 1],
	[44, 73, 1], [45, 76, 1], [46, 79, 1], [47, 81, 1],
	[48, 78, 1.5], [49.5, 81, 0.5], [50, 84, 1], [51, 81, 1],
	[52, 79, 1], [53, 77, 0.5], [53.5, 76, 0.5], [54, 74, 1], [55, 71, 1],
	[56, 72, 1], [57, 76, 1], [58, 79, 1], [59, 84, 1],
	[60, 83, 1.5], [61.5, 79, 0.5], [62, 74, 1], [63, 71, 1],
]
# "lead" is the instrument; "octave" moves the melody by whole octaves.
# "comp" is "oompah" (horns on 2 and 4) or "held" (horn chords through the
# bar). "bounce" is where an off-beat eighth lands, as a fraction of the beat:
# 0.5 is straight, a little more gives the band some lift.
const ARRANGEMENTS := {
	"menu": {"bpm": 112.0, "bounce": 0.5, "transpose": 0, "lead": "flugel", "octave": 0, "lead_vol": 0.13, "drums": false, "comp": "held", "glock": false},
	"level": {"bpm": 132.0, "bounce": 0.53, "transpose": 0, "lead": "cornet", "octave": 0, "lead_vol": 0.15, "drums": true, "comp": "oompah", "glock": false},
	"workshop": {"bpm": 140.0, "bounce": 0.5, "transpose": -2, "lead": "trombone", "octave": -1, "lead_vol": 0.17, "drums": true, "comp": "oompah", "glock": false},
	"midway": {"bpm": 126.0, "bounce": 0.55, "transpose": 5, "lead": "cornet", "octave": -1, "lead_vol": 0.14, "drums": true, "comp": "oompah", "glock": true},
}
# Brass tone: how bright each instrument gets once a note has opened up, and
# how many harmonics its wavetables hold (kept under the Nyquist limit for
# its highest notes).
const BRASS := {
	"cornet": {"bright": 0.75, "harmonics": 5, "attack": 0.03},
	"flugel": {"bright": 0.45, "harmonics": 5, "attack": 0.05},
	"trombone": {"bright": 0.8, "harmonics": 8, "attack": 0.04},
	"horn": {"bright": 0.5, "harmonics": 8, "attack": 0.025},
	"tuba": {"bright": 0.55, "harmonics": 10, "attack": 0.02},
}
const TABLE_SIZE := 512
const BRIGHT_STEPS := 8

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
	for name: String in BRASS:
		_tables[name] = _brass_tables(BRASS[name]["harmonics"])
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
var _bounce := 0.5
## Instrument name -> its wavetables, dullest to brightest.
var _tables := {}


func _compose(arrangement: Dictionary) -> AudioStreamWAV:
	_transpose = arrangement["transpose"]
	_bounce = arrangement["bounce"]
	var beat := 60.0 / float(arrangement["bpm"])
	var bars := PROGRESSION.size()
	var n := int(bars * 4 * beat * RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7

	var drums: bool = arrangement["drums"]
	var kick := _kick_hit()
	var snares := [_snare_hit(rng), _snare_hit(rng)]
	var crash := _crash_hit(rng)

	for bar in bars:
		var chord: Dictionary = CHORDS[PROGRESSION[bar]]
		var t0 := bar * 4 * beat

		# Tuba: the root on 1 and the fifth on 3. Held chords get a longer note.
		var root: int = chord["root"]
		var held: bool = arrangement["comp"] == "held"
		_brass(buf, t0, (1.8 if held else 0.8) * beat, _hz(root), 0.2, "tuba")
		_brass(buf, t0 + 2.0 * beat, (1.8 if held else 0.8) * beat, _hz(root + 7), 0.17, "tuba")

		# Horns: "pah" on 2 and 4, or the chord held through the bar.
		var voicing: Array = chord["voicing"]
		for note: int in voicing:
			if held:
				_brass(buf, t0, 3.9 * beat, _hz(note), 0.035, "horn")
			else:
				for b: float in [1.0, 3.0]:
					_brass(buf, t0 + b * beat, 0.45 * beat, _hz(note), 0.05, "horn")

		if drums:
			# Bass drum on 1 and 3, snare on 2 and 4 with a pickup on the last
			# eighth of every other bar, a roll in the last bar back into the
			# top, and a cymbal at the start of each half.
			for b in 4:
				var tb := t0 + b * beat
				if b % 2 == 0:
					_mix(buf, tb, kick, 0.3)
				else:
					_mix(buf, tb, snares[0 if b == 1 else 1], 0.2)
			if bar % 2 == 1:
				_mix(buf, t0 + (3.0 + _bounce) * beat, snares[1], 0.1)
			if bar % 8 == 0:
				_mix(buf, t0, crash, 0.09)
			if bar == bars - 1:
				for k in 8:
					_mix(buf, t0 + (2.0 + k * 0.25) * beat, snares[k % 2], 0.06 + 0.012 * k)

	var lead: String = arrangement["lead"]
	var lead_vol: float = arrangement["lead_vol"]
	var shift := 12 * int(arrangement["octave"])
	for m: Array in MELODY:
		var start := _bounced(float(m[0]))
		var length := (_bounced(float(m[0]) + float(m[2])) - start) * beat * 0.88
		_brass(buf, start * beat, length, _hz(int(m[1]) + shift), lead_vol, lead)
		if arrangement["glock"]:
			_glock(buf, start * beat, _hz(int(m[1]) + 12 + shift), 0.05)

	return _to_wav(buf)


func _hz(midi: int) -> float:
	return 440.0 * pow(2.0, (midi + _transpose - 69) / 12.0)


## Moves an off-beat eighth (x.5) to where the bounce puts it.
func _bounced(beat: float) -> float:
	var whole := floorf(beat)
	if absf(beat - whole - 0.5) < 0.001:
		return whole + _bounce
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

## One cycle of a brass tone at each of BRIGHT_STEPS brightnesses. Brighter
## tables keep more of the upper harmonics, the way a brass note opens up
## as it's blown harder. Each table holds one extra sample so a lookup can
## interpolate without wrapping.
func _brass_tables(harmonics: int) -> Array:
	var tables := []
	for s in BRIGHT_STEPS:
		var rolloff := lerpf(0.12, 0.85, float(s) / (BRIGHT_STEPS - 1))
		var table := PackedFloat32Array()
		table.resize(TABLE_SIZE + 1)
		var peak := 0.0
		for j in TABLE_SIZE + 1:
			var ph := TAU * j / TABLE_SIZE
			var v := 0.0
			for k in range(1, harmonics + 1):
				v += sin(k * ph) * pow(rolloff, k - 1)
			table[j] = v
			peak = maxf(peak, absf(v))
		for j in TABLE_SIZE + 1:
			table[j] /= peak
		tables.append(table)
	return tables


func _brass(buf: PackedFloat32Array, start: float, length: float, freq: float, vol: float, instrument: String) -> void:
	var spec: Dictionary = BRASS[instrument]
	var tables: Array = _tables[instrument]
	var bright: float = spec["bright"]
	var attack: float = spec["attack"]
	var n := buf.size()
	var s0 := int(start * RATE)
	var total := length + 0.05
	var step := freq / RATE
	var phase := 0.0
	for i in int(total * RATE):
		var t := float(i) / RATE
		var e := minf(t / attack, 1.0) * clampf((total - t) / 0.05, 0.0, 1.0)
		# A small push at the front of the note, then the held tone, with a
		# gentle vibrato coming in on long notes.
		var amp := e * (0.85 + 0.15 * exp(-t * 10.0))
		var b := bright * minf(t / (attack * 2.0), 1.0) * (0.75 + 0.25 * e)
		var vib := 1.0 + 0.004 * sin(TAU * 5.0 * t) * clampf((t - 0.2) * 4.0, 0.0, 1.0)
		phase = fmod(phase + step * vib, 1.0)
		var pos := phase * TABLE_SIZE
		var idx := int(pos)
		var frac := pos - idx
		var level := b * (BRIGHT_STEPS - 1)
		var lo := mini(int(level), BRIGHT_STEPS - 2)
		var mix := level - lo
		var a: PackedFloat32Array = tables[lo]
		var c: PackedFloat32Array = tables[lo + 1]
		var dull := lerpf(a[idx], a[idx + 1], frac)
		var shine := lerpf(c[idx], c[idx + 1], frac)
		buf[(s0 + i) % n] += lerpf(dull, shine, mix) * amp * vol


func _glock(buf: PackedFloat32Array, start: float, freq: float, vol: float) -> void:
	# A struck bar: the fundamental and two inharmonic partials that die away
	# faster, with a hard attack.
	var n := buf.size()
	var s0 := int(start * RATE)
	var p2 := 2.76 if freq * 2.76 < NYQUIST else 0.0
	var p3 := 5.4 if freq * 5.4 < NYQUIST else 0.0
	for i in int(0.6 * RATE):
		var t := float(i) / RATE
		var e := minf(t / 0.002, 1.0)
		var v := sin(TAU * freq * t) * exp(-t * 6.0)
		if p2 > 0.0:
			v += 0.4 * sin(TAU * freq * p2 * t) * exp(-t * 14.0)
		if p3 > 0.0:
			v += 0.2 * sin(TAU * freq * p3 * t) * exp(-t * 30.0)
		buf[(s0 + i) % n] += v * e * vol


func _mix(buf: PackedFloat32Array, start: float, hit: PackedFloat32Array, vol: float) -> void:
	var n := buf.size()
	var s0 := int(start * RATE)
	for i in hit.size():
		buf[(s0 + i) % n] += hit[i] * vol


# Drum hits are rendered once per track and mixed in wherever they fall.

func _kick_hit() -> PackedFloat32Array:
	# A marching bass drum: a low thud that drops in pitch.
	var s := PackedFloat32Array()
	s.resize(int(0.3 * RATE))
	var phase := 0.0
	for i in s.size():
		var t := float(i) / RATE
		phase += TAU * (55.0 + 60.0 * exp(-t * 25.0)) / RATE
		s[i] = sin(phase) * exp(-t * 11.0)
	return s


func _snare_hit(rng: RandomNumberGenerator) -> PackedFloat32Array:
	# A crisp snare: the drum's body as a short tone, and the wires as bright
	# noise that rings on a little longer.
	var s := PackedFloat32Array()
	s.resize(int(0.25 * RATE))
	var fast := 0.0
	var slow := 0.0
	for i in s.size():
		var t := float(i) / RATE
		var x := rng.randf_range(-1.0, 1.0)
		fast = lerpf(fast, x, 0.6)
		slow = lerpf(slow, x, 0.1)
		var body := sin(TAU * 190.0 * t) * exp(-t * 35.0)
		s[i] = 0.5 * body + (fast - slow) * exp(-t * 16.0)
	return s


func _crash_hit(rng: RandomNumberGenerator) -> PackedFloat32Array:
	# Clash cymbals: a burst of bright noise over clashing partials, ringing
	# out for over a second.
	var s := PackedFloat32Array()
	s.resize(int(1.4 * RATE))
	var prev := 0.0
	for i in s.size():
		var t := float(i) / RATE
		var x := rng.randf_range(-1.0, 1.0)
		var hiss := x - prev
		prev = x
		var ring := sin(TAU * 3300.0 * t) * sin(TAU * 4570.0 * t) + 0.6 * sin(TAU * 5830.0 * t) * sin(TAU * 1210.0 * t)
		s[i] = (ring * 0.25 + hiss * 0.6) * (exp(-t * 3.0) * 0.7 + exp(-t * 30.0) * 0.3)
	return s
