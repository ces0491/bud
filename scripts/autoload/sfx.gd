extends Node
## Cheerful little sound effects synthesised in code (no audio files needed).
## Usage: Sfx.play("jump")

const RATE := 22050

@export var volume_db := -6.0

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_players.append(p)
	_streams["jump"] = _sweep(320.0, 680.0, 0.13, 0.45)
	_streams["air_jump"] = _sweep(560.0, 1150.0, 0.16, 0.4)
	_streams["land"] = _thump()
	_streams["gear"] = _notes([1318.5, 1975.5], [0.07, 0.32], 0.4)
	_streams["boing"] = _boing()
	_streams["swap"] = _notes([1046.5, 1318.5, 1568.0, 2093.0], [0.05, 0.05, 0.05, 0.22], 0.32)
	_streams["bark"] = _bark()
	_streams["whoosh"] = _whoosh()
	_streams["pop"] = _sweep(900.0, 320.0, 0.09, 0.4)
	_streams["click"] = _notes([1568.0], [0.07], 0.3)
	_streams["cheer"] = _notes([1046.5, 1318.5, 1568.0, 2093.0, 1568.0, 2093.0],
			[0.08, 0.08, 0.08, 0.14, 0.08, 0.45], 0.36)
	_streams["fanfare"] = _notes([523.25, 659.25, 783.99, 1046.5, 0.0, 783.99, 1046.5, 1318.5, 1568.0],
			[0.12, 0.12, 0.12, 0.3, 0.06, 0.12, 0.12, 0.12, 0.8], 0.42)
	_streams["switch"] = _notes([783.99, 1046.5, 1318.5], [0.08, 0.08, 0.3], 0.38)
	_streams["reveal"] = _notes([1318.5, 1568.0, 2093.0, 2637.0], [0.05, 0.05, 0.05, 0.3], 0.3)
	_streams["sniff"] = _sniff()


func play(sound_name: String, pitch: float = 1.0, volume_offset_db: float = 0.0, variation: float = 0.05) -> void:
	if not _streams.has(sound_name):
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[sound_name]
	p.pitch_scale = pitch * (1.0 + randf_range(-variation, variation))
	p.volume_db = volume_db + volume_offset_db
	p.play()


# --- Synthesis --------------------------------------------------------------------

func _env(t: float, duration: float, attack: float = 0.005) -> float:
	var a := clampf(t / attack, 0.0, 1.0)
	var d := 1.0 - clampf(t / duration, 0.0, 1.0)
	return a * d * d


func _sweep(f0: float, f1: float, duration: float, vol: float) -> AudioStreamWAV:
	var n := int(duration * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		phase += TAU * lerpf(f0, f1, t / duration) / RATE
		s[i] = (sin(phase) + 0.25 * sin(phase * 3.0)) * _env(t, duration) * vol
	return _to_wav(s)


func _notes(freqs: Array, durations: Array, vol: float) -> AudioStreamWAV:
	var s := PackedFloat32Array()
	for k in freqs.size():
		var f: float = freqs[k]
		var duration: float = durations[k]
		if f <= 0.0:
			for i in int(duration * RATE):
				s.append(0.0)
			continue
		for i in int(duration * RATE):
			var t := float(i) / RATE
			var ph := TAU * f * t
			s.append((sin(ph) + 0.35 * sin(ph * 2.0) + 0.1 * sin(ph * 3.0)) * _env(t, duration, 0.003) * vol)
	return _to_wav(s)


func _thump() -> AudioStreamWAV:
	var duration := 0.12
	var n := int(duration * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var phase := 0.0
	var noise := 0.0
	for i in n:
		var t := float(i) / RATE
		phase += TAU * lerpf(150.0, 50.0, t / duration) / RATE
		noise = lerpf(noise, randf_range(-1.0, 1.0), 0.2)
		s[i] = (sin(phase) * 0.8 + noise * 0.5) * _env(t, duration, 0.002) * 0.5
	return _to_wav(s)


func _boing() -> AudioStreamWAV:
	var duration := 0.42
	var n := int(duration * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var f := 180.0 + 380.0 * (t / duration) + sin(t * TAU * 14.0) * 60.0
		phase += TAU * f / RATE
		s[i] = (sin(phase) + 0.2 * sin(phase * 2.0)) * _env(t, duration) * 0.5
	return _to_wav(s)


func _bark() -> AudioStreamWAV:
	# Robot-pup "bip-bwoop!"
	var s := PackedFloat32Array()
	var phase := 0.0
	var parts := [[880.0, 880.0, 0.05], [0.0, 0.0, 0.03], [620.0, 1040.0, 0.1]]
	for part: Array in parts:
		var f0: float = part[0]
		var f1: float = part[1]
		var duration: float = part[2]
		for i in int(duration * RATE):
			var t := float(i) / RATE
			if f0 <= 0.0:
				s.append(0.0)
				continue
			phase += TAU * lerpf(f0, f1, t / duration) / RATE
			var square := signf(sin(phase)) * 0.35 + sin(phase) * 0.65
			s.append(square * _env(t, duration, 0.004) * 0.35)
	return _to_wav(s)


func _whoosh() -> AudioStreamWAV:
	var duration := 0.3
	var n := int(duration * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var y := 0.0
	for i in n:
		var t := float(i) / RATE
		var k := 0.05 + 0.25 * sin(PI * t / duration)
		y += (randf_range(-1.0, 1.0) - y) * k
		s[i] = y * sin(PI * t / duration) * 0.5
	return _to_wav(s)


func _sniff() -> AudioStreamWAV:
	# Two quick robot-pup snuffles.
	var s := PackedFloat32Array()
	var y := 0.0
	for burst in 2:
		var duration := 0.09
		for i in int(duration * RATE):
			var t := float(i) / RATE
			y += (randf_range(-1.0, 1.0) - y) * 0.35
			var e := sin(PI * t / duration)
			s.append(y * e * 0.5 + sin(TAU * 260.0 * t) * e * 0.08)
		for i in int(0.05 * RATE):
			s.append(0.0)
	return _to_wav(s)


func _to_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w
