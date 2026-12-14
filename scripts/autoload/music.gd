extends Node
## Cheerful background music, composed and synthesised in code at startup
## (on a background thread, so the game never stalls). Two arrangements:
##   "menu"  - gentle, no drums (character creator)
##   "level" - full band with light drums
## Usage: Music.play("level")

const RATE := 16000
const BPM := 112.0

# Chord name -> [bass, chord tone 1, 2, 3] as MIDI note numbers.
const CHORD_NOTES := {
	"C": [48, 60, 64, 67],
	"G": [43, 59, 62, 67],
	"Am": [45, 57, 60, 64],
	"F": [41, 57, 60, 65],
	"Em": [40, 59, 64, 67],
}
const PROGRESSION := ["C", "G", "Am", "F", "C", "G", "F", "G", "Am", "F", "C", "G", "Am", "F", "G", "G"]
# Melody: [start beat, MIDI note, length in beats].
const MELODY := [
	[0, 76, 1], [1, 79, 1], [2, 84, 1.5], [3.5, 83, 0.5],
	[4, 79, 1], [5, 74, 1], [6, 79, 2],
	[8, 76, 1], [9, 72, 1], [10, 76, 1], [11, 79, 1],
	[12, 77, 1.5], [13.5, 76, 0.5], [14, 74, 2],
	[16, 76, 1], [17, 79, 1], [18, 84, 1.5], [19.5, 86, 0.5],
	[20, 86, 1], [21, 83, 1], [22, 79, 2],
	[24, 81, 1], [25, 77, 1], [26, 81, 1], [27, 84, 1],
	[28, 83, 1.5], [29.5, 81, 0.5], [30, 79, 2],
	[32, 72, 0.5], [32.5, 76, 0.5], [33, 81, 1], [34, 79, 1], [35, 76, 1],
	[36, 77, 1], [37, 81, 1], [38, 84, 2],
	[40, 84, 0.5], [40.5, 83, 0.5], [41, 79, 1], [42, 76, 1], [43, 79, 1],
	[44, 74, 1.5], [45.5, 76, 0.5], [46, 79, 2],
	[48, 76, 1], [49, 81, 1], [50, 84, 1], [51, 81, 1],
	[52, 77, 1.5], [53.5, 81, 0.5], [54, 84, 2],
	[56, 86, 1], [57, 83, 1], [58, 79, 1], [59, 74, 1],
	[60, 79, 1.5], [61.5, 81, 0.5], [62, 83, 2],
]
const ARP_PATTERN := [1, 2, 3, 2, 1, 2, 3, 2]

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
	var menu := _compose(false)
	_on_track_ready.call_deferred("menu", menu)
	var level := _compose(true)
	_on_track_ready.call_deferred("level", level)
	var workshop := _compose(true, 2, 124.0, [1, 3, 2, 3, 1, 3, 2, 1])
	_on_track_ready.call_deferred("workshop", workshop)


func _on_track_ready(track: String, stream: AudioStreamWAV) -> void:
	_tracks[track] = stream
	if _wanted == track:
		_start(track)


# --- Composition -----------------------------------------------------------------

var _transpose := 0


func _compose(full_band: bool, transpose: int = 0, bpm: float = BPM, arp: Array = ARP_PATTERN) -> AudioStreamWAV:
	_transpose = transpose
	var beat := 60.0 / bpm
	var n := int(PROGRESSION.size() * 4 * beat * RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7

	for bar in PROGRESSION.size():
		var chord: Array = CHORD_NOTES[PROGRESSION[bar]]
		var t0 := bar * 4 * beat
		for i in range(1, 4):
			_pad(buf, t0, 4.0 * beat, _hz(chord[i]), 0.05 if full_band else 0.07)
		var root: int = chord[0]
		_bass(buf, t0, 0.9 * beat, _hz(root), 0.24)
		_bass(buf, t0 + 1.5 * beat, 0.4 * beat, _hz(root + 12), 0.12)
		_bass(buf, t0 + 2.0 * beat, 0.9 * beat, _hz(root), 0.2)
		_bass(buf, t0 + 3.0 * beat, 0.9 * beat, _hz(root + 7), 0.16)
		for e in 8:
			var note: int = chord[arp[e]] + 12
			var vol := 0.08 if e % 2 == 0 else 0.055
			if not full_band:
				vol *= 0.8
			_pluck(buf, t0 + e * beat * 0.5, _hz(note), vol)
		if full_band:
			for b in 4:
				var tb := t0 + b * beat
				if b % 2 == 0:
					_kick(buf, tb, 0.32)
				else:
					_clap(buf, tb, 0.1, rng)
				_hat(buf, tb + beat * 0.5, 0.05, rng)

	for m: Array in MELODY:
		var start: float = m[0]
		var length: float = m[2]
		_bell(buf, start * beat, length * beat, _hz(m[1]), 0.16 if full_band else 0.13)

	# Normalise.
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


func _hz(midi: int) -> float:
	return 440.0 * pow(2.0, (midi + _transpose - 69) / 12.0)


# Each voice adds into the buffer, wrapping at the end so the loop is seamless.

func _pad(buf: PackedFloat32Array, start: float, length: float, freq: float, vol: float) -> void:
	var n := buf.size()
	var s0 := int(start * RATE)
	var count := int(length * RATE)
	var w := TAU * freq / RATE
	var w2 := w * 1.004
	for i in count:
		var t := float(i) / RATE
		var e := clampf(t / 0.4, 0.0, 1.0) * clampf((length - t) / 0.4, 0.0, 1.0)
		buf[(s0 + i) % n] += (sin(w * i) + sin(w2 * i) * 0.6) * e * vol


func _bass(buf: PackedFloat32Array, start: float, length: float, freq: float, vol: float) -> void:
	var n := buf.size()
	var s0 := int(start * RATE)
	var count := int(length * RATE)
	var w := TAU * freq / RATE
	for i in count:
		var t := float(i) / RATE
		var e := minf(t / 0.005, 1.0) * exp(-t * 3.0) * clampf((length - t) / 0.03, 0.0, 1.0)
		buf[(s0 + i) % n] += (sin(w * i) + 0.3 * sin(2.0 * w * i)) * e * vol


func _pluck(buf: PackedFloat32Array, start: float, freq: float, vol: float) -> void:
	var n := buf.size()
	var s0 := int(start * RATE)
	var count := int(0.6 * RATE)
	var w := TAU * freq / RATE
	for i in count:
		var t := float(i) / RATE
		var e := minf(t / 0.003, 1.0) * exp(-t * 7.0)
		buf[(s0 + i) % n] += (sin(w * i) + 0.25 * sin(4.0 * w * i) * exp(-t * 40.0)) * e * vol


func _bell(buf: PackedFloat32Array, start: float, length: float, freq: float, vol: float) -> void:
	var n := buf.size()
	var s0 := int(start * RATE)
	var total := length + 0.35
	var count := int(total * RATE)
	var w := TAU * freq / RATE
	for i in count:
		var t := float(i) / RATE
		var e := minf(t / 0.01, 1.0) * exp(-t * 2.2) * clampf((total - t) / 0.35, 0.0, 1.0)
		var vib := 1.0 + 0.003 * sin(TAU * 5.0 * t)
		var ph := w * i * vib
		buf[(s0 + i) % n] += (sin(ph) + 0.3 * sin(2.0 * ph) + 0.12 * sin(3.0 * ph)) * e * vol


func _kick(buf: PackedFloat32Array, start: float, vol: float) -> void:
	var n := buf.size()
	var s0 := int(start * RATE)
	var phase := 0.0
	for i in int(0.18 * RATE):
		var t := float(i) / RATE
		phase += TAU * (45.0 + 90.0 * exp(-t * 25.0)) / RATE
		buf[(s0 + i) % n] += sin(phase) * exp(-t * 14.0) * vol


func _clap(buf: PackedFloat32Array, start: float, vol: float, rng: RandomNumberGenerator) -> void:
	var n := buf.size()
	var s0 := int(start * RATE)
	var y := 0.0
	for i in int(0.12 * RATE):
		var t := float(i) / RATE
		y = lerpf(y, rng.randf_range(-1.0, 1.0), 0.6)
		buf[(s0 + i) % n] += y * exp(-t * 30.0) * vol


func _hat(buf: PackedFloat32Array, start: float, vol: float, rng: RandomNumberGenerator) -> void:
	var n := buf.size()
	var s0 := int(start * RATE)
	var prev := 0.0
	for i in int(0.035 * RATE):
		var t := float(i) / RATE
		var x := rng.randf_range(-1.0, 1.0)
		buf[(s0 + i) % n] += (x - prev) * exp(-t * 110.0) * vol
		prev = x
