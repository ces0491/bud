extends Node
## Background music, composed and synthesised in code on a background
## thread, one track at a time, so the game never stalls. The web build has no
## threads, so there it's composed on the main thread a few milliseconds a
## frame. The track asked for is composed next, and the rest follow in the
## order listed. A brass band
## playing one bright march-time tune in major: cornet lead, horns on the
## off-beats, tuba on the beat, bass drum, snare and a cymbal at the top of
## each half. The arrangements:
##   "menu"        - flugelhorn lead, held horn chords and tuba, no drums (title)
##   "level"       - cornet lead and the full band
##   "workshop"    - a tone lower and faster, with a trombone lead
##   "midway"      - in F, the cornet an octave down and a glockenspiel doubling it
##   "mirrors"     - in G, flugelhorn and glockenspiel, a little slower
##   "ghost_train" - in A, a low trombone lead with the glockenspiel, more swing
##   "big_wheel"   - in D, cornet over held horn chords and the drums
##   "rigging"     - in E and quick, cornet lead
##   "bigtop"      - the full band at its fastest, glockenspiel on top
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
	"mirrors": {"bpm": 120.0, "bounce": 0.5, "transpose": -5, "lead": "flugel", "octave": 0, "lead_vol": 0.14, "drums": true, "comp": "oompah", "glock": true},
	"ghost_train": {"bpm": 116.0, "bounce": 0.6, "transpose": -3, "lead": "trombone", "octave": -1, "lead_vol": 0.17, "drums": true, "comp": "oompah", "glock": true},
	"big_wheel": {"bpm": 128.0, "bounce": 0.52, "transpose": 2, "lead": "cornet", "octave": 0, "lead_vol": 0.14, "drums": true, "comp": "held", "glock": false},
	"rigging": {"bpm": 144.0, "bounce": 0.52, "transpose": 4, "lead": "cornet", "octave": -1, "lead_vol": 0.15, "drums": true, "comp": "oompah", "glock": false},
	"bigtop": {"bpm": 152.0, "bounce": 0.54, "transpose": 0, "lead": "cornet", "octave": 0, "lead_vol": 0.15, "drums": true, "comp": "oompah", "glock": true},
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
## How long composing may run each frame on the web, in microseconds.
const WEB_SLICE_USEC := 3000
## Samples rendered between checks of the clock.
const CHUNK := 512

@export var volume_db := -14.0
@export var fade_time := 1.2

var _player: AudioStreamPlayer
var _tracks := {}
var _wanted := ""
var _task_id := -1
var _composing := false
## True on the web, where a worker task would run on the main thread and stall
## the game until the track was done.
var _sliced := false
## The track being composed a slice at a time on the web.
var _score: _Score
## Tracks not yet composed.
var _queue: Array[String] = []
var _fade: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player = AudioStreamPlayer.new()
	_player.bus = "Music"
	_player.volume_db = volume_db
	add_child(_player)
	_sliced = OS.has_feature("web")
	set_process(false)
	_queue.assign(ARRANGEMENTS.keys())
	_compose_next()


func _exit_tree() -> void:
	if _task_id != -1:
		WorkerThreadPool.wait_for_task_completion(_task_id)
		_task_id = -1


func play(track: String) -> void:
	_wanted = track
	if _tracks.has(track):
		_start(track)
	else:
		_compose_next()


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


## Starts composing the wanted track if it isn't done yet, or else the next
## in the queue, unless a track is being composed already.
func _compose_next() -> void:
	if _composing or _queue.is_empty():
		return
	var track := _wanted if _queue.has(_wanted) else _queue[0]
	_queue.erase(track)
	_composing = true
	if _sliced:
		_score = _score_for(track)
		set_process(true)
	else:
		_task_id = WorkerThreadPool.add_task(_generate.bind(track), false, "Compose " + track)


## Runs on the worker thread. Only one runs at a time, so the shared tables
## and composition state are safe.
func _generate(track: String) -> void:
	var score := _score_for(track)
	_work(score, 0)
	_on_track_ready.call_deferred(track, score.stream)


## On the web, composes for WEB_SLICE_USEC each frame until the track is done.
func _process(_delta: float) -> void:
	if _score == null:
		set_process(false)
		return
	if _work(_score, Time.get_ticks_usec() + WEB_SLICE_USEC):
		var score := _score
		_score = null
		set_process(false)
		_on_track_ready(score.name, score.stream)


func _on_track_ready(track: String, stream: AudioStreamWAV) -> void:
	if _task_id != -1:
		WorkerThreadPool.wait_for_task_completion(_task_id)
		_task_id = -1
	_composing = false
	_tracks[track] = stream
	if _wanted == track:
		_start(track)
	_compose_next()


# --- Composition -----------------------------------------------------------------

# A track is composed as a list of jobs run in order: the brass wavetables the
# first time, the drum hits, every note, then a pass for the peak level and
# one that writes the WAV. Each job renders CHUNK samples at a time and keeps
# its place, so composing can stop between any two chunks and carry on later.

## A track being composed: its buffer and the jobs that fill it.
class _Score:
	var name := ""
	var buf := PackedFloat32Array()
	var rng := RandomNumberGenerator.new()
	## Drum hit name -> its samples, rendered once and mixed in where it falls.
	var hits := {}
	var jobs: Array[_Job] = []
	var next := 0
	var peak := 0.0
	var gain := 1.0
	var data := PackedByteArray()
	var stream: AudioStreamWAV


## One note, drum hit, wavetable or pass over the buffer.
class _Job:
	## "table", "kick", "snare", "crash", "brass", "glock", "mix", "peak" or "wav".
	var kind := ""
	## The instrument, or the drum hit.
	var name := ""
	var count := 0
	var done := 0
	var opened := false
	## Where in the track the note starts, in samples.
	var s0 := 0
	var freq := 0.0
	var vol := 0.0
	## A brass note's length in seconds, with its tail.
	var length := 0.0
	## A wavetable's brightness step.
	var step := 0
	## Running state carried from one chunk to the next.
	var phase := 0.0
	var x := 0.0
	var y := 0.0
	## A drum hit's or wavetable's own samples.
	var samples := PackedFloat32Array()


var _transpose := 0
var _bounce := 0.5
## Instrument name -> its wavetables, dullest to brightest.
var _tables := {}


## Lays out a track's jobs. _work() renders them.
func _score_for(track: String) -> _Score:
	var arrangement: Dictionary = ARRANGEMENTS[track]
	_transpose = arrangement["transpose"]
	_bounce = arrangement["bounce"]
	var beat := 60.0 / float(arrangement["bpm"])
	var bars := PROGRESSION.size()
	var score := _Score.new()
	score.name = track
	score.buf.resize(int(bars * 4 * beat * RATE))
	score.rng.seed = 7

	if _tables.is_empty():
		for name: String in BRASS:
			_tables[name] = []
			for s in BRIGHT_STEPS:
				var table := _job(score, "table", name)
				table.step = s
				table.count = 1

	var drums: bool = arrangement["drums"]
	if drums:
		_job(score, "kick", "kick")
		_job(score, "snare", "snare_a")
		_job(score, "snare", "snare_b")
		_job(score, "crash", "crash")
	var snares := ["snare_a", "snare_b"]

	for bar in bars:
		var chord: Dictionary = CHORDS[PROGRESSION[bar]]
		var t0 := bar * 4 * beat

		# Tuba: the root on 1 and the fifth on 3. Held chords get a longer note.
		var root: int = chord["root"]
		var held: bool = arrangement["comp"] == "held"
		_brass(score, t0, (1.8 if held else 0.8) * beat, _hz(root), 0.2, "tuba")
		_brass(score, t0 + 2.0 * beat, (1.8 if held else 0.8) * beat, _hz(root + 7), 0.17, "tuba")

		# Horns: "pah" on 2 and 4, or the chord held through the bar.
		var voicing: Array = chord["voicing"]
		for note: int in voicing:
			if held:
				_brass(score, t0, 3.9 * beat, _hz(note), 0.035, "horn")
			else:
				for b: float in [1.0, 3.0]:
					_brass(score, t0 + b * beat, 0.45 * beat, _hz(note), 0.05, "horn")

		if drums:
			# Bass drum on 1 and 3, snare on 2 and 4 with a pickup on the last
			# eighth of every other bar, a roll in the last bar back into the
			# top, and a cymbal at the start of each half.
			for b in 4:
				var tb := t0 + b * beat
				if b % 2 == 0:
					_mix(score, tb, "kick", 0.3)
				else:
					_mix(score, tb, snares[0 if b == 1 else 1], 0.2)
			if bar % 2 == 1:
				_mix(score, t0 + (3.0 + _bounce) * beat, snares[1], 0.1)
			if bar % 8 == 0:
				_mix(score, t0, "crash", 0.09)
			if bar == bars - 1:
				for k in 8:
					_mix(score, t0 + (2.0 + k * 0.25) * beat, snares[k % 2], 0.06 + 0.012 * k)

	var lead: String = arrangement["lead"]
	var lead_vol: float = arrangement["lead_vol"]
	var shift := 12 * int(arrangement["octave"])
	for m: Array in MELODY:
		var start := _bounced(float(m[0]))
		var length := (_bounced(float(m[0]) + float(m[2])) - start) * beat * 0.88
		_brass(score, start * beat, length, _hz(int(m[1]) + shift), lead_vol, lead)
		if arrangement["glock"]:
			var glock := _job(score, "glock")
			glock.s0 = int(start * beat * RATE)
			glock.freq = _hz(int(m[1]) + 12 + shift)
			glock.vol = 0.05

	_job(score, "peak")
	_job(score, "wav")
	return score


func _job(score: _Score, kind: String, name: String = "") -> _Job:
	var job := _Job.new()
	job.kind = kind
	job.name = name
	score.jobs.append(job)
	return job


func _brass(score: _Score, start: float, length: float, freq: float, vol: float, instrument: String) -> void:
	var job := _job(score, "brass", instrument)
	job.s0 = int(start * RATE)
	job.length = length + 0.05
	job.freq = freq
	job.vol = vol


func _mix(score: _Score, start: float, hit: String, vol: float) -> void:
	var job := _job(score, "mix", hit)
	job.s0 = int(start * RATE)
	job.vol = vol


func _hz(midi: int) -> float:
	return 440.0 * pow(2.0, (midi + _transpose - 69) / 12.0)


## Moves an off-beat eighth (x.5) to where the bounce puts it.
func _bounced(beat: float) -> float:
	var whole := floorf(beat)
	if absf(beat - whole - 0.5) < 0.001:
		return whole + _bounce
	return beat


## Renders the score's jobs a chunk at a time until the track is done, or until
## Time.get_ticks_usec() passes the deadline (0 for none). True once it's done.
func _work(score: _Score, deadline: int) -> bool:
	while score.next < score.jobs.size():
		var job := score.jobs[score.next]
		if not job.opened:
			_open(score, job)
			job.opened = true
		var upto := mini(job.done + CHUNK, job.count)
		_render(score, job, job.done, upto)
		job.done = upto
		if job.done >= job.count:
			_close(score, job)
			score.next += 1
		if deadline > 0 and Time.get_ticks_usec() >= deadline:
			break
	return score.next >= score.jobs.size()


func _open(score: _Score, job: _Job) -> void:
	match job.kind:
		"kick":
			job.samples.resize(int(0.3 * RATE))
			job.count = job.samples.size()
		"snare":
			job.samples.resize(int(0.25 * RATE))
			job.count = job.samples.size()
		"crash":
			job.samples.resize(int(1.4 * RATE))
			job.count = job.samples.size()
		"brass":
			job.count = int(job.length * RATE)
		"glock":
			job.count = int(0.6 * RATE)
		"mix":
			job.count = (score.hits[job.name] as PackedFloat32Array).size()
		"peak":
			job.count = score.buf.size()
		"wav":
			job.count = score.buf.size()
			score.gain = 0.9 / score.peak if score.peak > 0.9 else 1.0
			score.data.resize(score.buf.size() * 2)


func _render(score: _Score, job: _Job, i0: int, i1: int) -> void:
	match job.kind:
		"table":
			_render_table(job)
		"kick":
			_render_kick(job, i0, i1)
		"snare":
			_render_snare(score, job, i0, i1)
		"crash":
			_render_crash(score, job, i0, i1)
		"brass":
			_render_brass(score, job, i0, i1)
		"glock":
			_render_glock(score, job, i0, i1)
		"mix":
			_render_mix(score, job, i0, i1)
		"peak":
			var buf := score.buf
			var peak := score.peak
			for i in range(i0, i1):
				peak = maxf(peak, absf(buf[i]))
			score.peak = peak
		"wav":
			var buf := score.buf
			var data := score.data
			var gain := score.gain
			for i in range(i0, i1):
				data.encode_s16(i * 2, int(clampf(buf[i] * gain, -1.0, 1.0) * 32000.0))


func _close(score: _Score, job: _Job) -> void:
	match job.kind:
		"table":
			(_tables[job.name] as Array).append(job.samples)
		"kick", "snare", "crash":
			score.hits[job.name] = job.samples
		"wav":
			var w := AudioStreamWAV.new()
			w.format = AudioStreamWAV.FORMAT_16_BITS
			w.mix_rate = RATE
			w.stereo = false
			w.data = score.data
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_begin = 0
			w.loop_end = score.buf.size()
			score.stream = w


# Each voice adds into the buffer, wrapping at the end so the loop is seamless.

## One cycle of a brass tone at one of BRIGHT_STEPS brightnesses. Brighter
## tables keep more of the upper harmonics, the way a brass note opens up
## as it's blown harder. Each table holds one extra sample so a lookup can
## interpolate without wrapping.
func _render_table(job: _Job) -> void:
	var harmonics: int = BRASS[job.name]["harmonics"]
	var rolloff := lerpf(0.12, 0.85, float(job.step) / (BRIGHT_STEPS - 1))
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
	job.samples = table


func _render_brass(score: _Score, job: _Job, i0: int, i1: int) -> void:
	var buf := score.buf
	var spec: Dictionary = BRASS[job.name]
	var tables: Array = _tables[job.name]
	var bright: float = spec["bright"]
	var attack: float = spec["attack"]
	var n := buf.size()
	var s0 := job.s0
	var total := job.length
	var step := job.freq / RATE
	var vol := job.vol
	var phase := job.phase
	for i in range(i0, i1):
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
	job.phase = phase


func _render_glock(score: _Score, job: _Job, i0: int, i1: int) -> void:
	# A struck bar: the fundamental and two inharmonic partials that die away
	# faster, with a hard attack.
	var buf := score.buf
	var n := buf.size()
	var s0 := job.s0
	var freq := job.freq
	var vol := job.vol
	var p2 := 2.76 if freq * 2.76 < NYQUIST else 0.0
	var p3 := 5.4 if freq * 5.4 < NYQUIST else 0.0
	for i in range(i0, i1):
		var t := float(i) / RATE
		var e := minf(t / 0.002, 1.0)
		var v := sin(TAU * freq * t) * exp(-t * 6.0)
		if p2 > 0.0:
			v += 0.4 * sin(TAU * freq * p2 * t) * exp(-t * 14.0)
		if p3 > 0.0:
			v += 0.2 * sin(TAU * freq * p3 * t) * exp(-t * 30.0)
		buf[(s0 + i) % n] += v * e * vol


func _render_mix(score: _Score, job: _Job, i0: int, i1: int) -> void:
	var buf := score.buf
	var hit: PackedFloat32Array = score.hits[job.name]
	var n := buf.size()
	var s0 := job.s0
	var vol := job.vol
	for i in range(i0, i1):
		buf[(s0 + i) % n] += hit[i] * vol


# Drum hits are rendered once per track and mixed in wherever they fall.

func _render_kick(job: _Job, i0: int, i1: int) -> void:
	# A marching bass drum: a low thud that drops in pitch.
	var s := job.samples
	var phase := job.phase
	for i in range(i0, i1):
		var t := float(i) / RATE
		phase += TAU * (55.0 + 60.0 * exp(-t * 25.0)) / RATE
		s[i] = sin(phase) * exp(-t * 11.0)
	job.phase = phase


func _render_snare(score: _Score, job: _Job, i0: int, i1: int) -> void:
	# A crisp snare: the drum's body as a short tone, and the wires as bright
	# noise that rings on a little longer.
	var s := job.samples
	var rng := score.rng
	var fast := job.x
	var slow := job.y
	for i in range(i0, i1):
		var t := float(i) / RATE
		var x := rng.randf_range(-1.0, 1.0)
		fast = lerpf(fast, x, 0.6)
		slow = lerpf(slow, x, 0.1)
		var body := sin(TAU * 190.0 * t) * exp(-t * 35.0)
		s[i] = 0.5 * body + (fast - slow) * exp(-t * 16.0)
	job.x = fast
	job.y = slow


func _render_crash(score: _Score, job: _Job, i0: int, i1: int) -> void:
	# Clash cymbals: a burst of bright noise over clashing partials, ringing
	# out for over a second.
	var s := job.samples
	var rng := score.rng
	var prev := job.x
	for i in range(i0, i1):
		var t := float(i) / RATE
		var x := rng.randf_range(-1.0, 1.0)
		var hiss := x - prev
		prev = x
		var ring := sin(TAU * 3300.0 * t) * sin(TAU * 4570.0 * t) + 0.6 * sin(TAU * 5830.0 * t) * sin(TAU * 1210.0 * t)
		s[i] = (ring * 0.25 + hiss * 0.6) * (exp(-t * 3.0) * 0.7 + exp(-t * 30.0) * 0.3)
	job.x = prev
