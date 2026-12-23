extends Node
## Sound effects synthesised in code (no audio files needed).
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
	# Brass flourishes in C major, the key the band plays the levels in.
	_streams["cheer"] = _notes([1046.5, 1318.51, 1567.98, 1318.51, 1567.98, 2093.0],
			[0.07, 0.07, 0.07, 0.1, 0.07, 0.4], 0.32, true)
	_streams["fanfare"] = _notes([783.99, 1046.5, 1318.51, 1567.98, 0.0, 1318.51, 1567.98, 2093.0],
			[0.11, 0.11, 0.11, 0.26, 0.05, 0.12, 0.12, 0.8], 0.36, true)
	_streams["switch"] = _notes([783.99, 1046.5, 1318.5], [0.08, 0.08, 0.3], 0.38)
	_streams["reveal"] = _notes([1318.5, 1568.0, 2093.0, 2637.0], [0.05, 0.05, 0.05, 0.3], 0.3)
	_streams["scan"] = _scan()
	_streams["smash"] = _smash()
	_streams["bell"] = _bell()
	# A part of Bud's coming back: the brass climbing to the top of C major.
	_streams["part"] = _notes([523.25, 659.25, 783.99, 1046.5, 0.0, 1318.51, 1567.98],
			[0.09, 0.09, 0.09, 0.14, 0.04, 0.12, 0.7], 0.34, true)
	_streams["broadcast"] = _tannoy()
	_streams["plug"] = _zap(true)
	_streams["unplug"] = _zap(false)
	_streams["hurt"] = _bonk()
	_streams["drop"] = _notes([1975.5, 1567.98, 1318.51], [0.05, 0.05, 0.2], 0.3)
	_streams["hiss"] = _hiss(0.7, 0.6, 0.18)
	_streams["steam"] = _hiss(1.2, 0.02, 0.45)
	_streams["crackle"] = _crackle()
	_streams["arc"] = _arc()
	_streams["gust"] = _gust()
	_streams["checkpoint"] = _notes([1046.5, 1567.98, 2093.0], [0.07, 0.07, 0.45], 0.3)
	_streams["clank"] = _clank()
	_streams["swing"] = _swing()
	_streams["punch"] = _punch()
	_streams["lift"] = _lift()
	_streams["hum"] = _hum()
	_streams["bigbark"] = _big_bark()
	_streams["fold"] = _fold()
	_streams["glass"] = _glass()
	_streams["boo"] = _boo()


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

## Plays a sound made somewhere in the level, quieter with distance from
## the camera and not at all past `reach` metres, so hazards across the
## level don't fill the mix.
func play_at(sound_name: String, pos: Vector3, reach: float = 22.0, pitch: float = 1.0, variation: float = 0.05) -> void:
	var cam := get_viewport().get_camera_3d()
	var d := 0.0 if cam == null else cam.global_position.distance_to(pos)
	if d > reach:
		return
	play(sound_name, pitch, -14.0 * d / reach, variation)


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


## A run of notes; a frequency of 0 is a rest. `brass` gives a fuller,
## horn-like tone with a softer attack.
func _notes(freqs: Array, durations: Array, vol: float, brass: bool = false) -> AudioStreamWAV:
	var s := PackedFloat32Array()
	var attack := 0.012 if brass else 0.003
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
			var v := sin(ph) + 0.35 * sin(ph * 2.0) + 0.1 * sin(ph * 3.0)
			if brass:
				# Vibrato that comes in after the attack, as phase modulation.
				ph += 0.6 * sin(TAU * 5.5 * t) * minf(t / 0.15, 1.0)
				v = sin(ph) + 0.6 * sin(ph * 2.0) + 0.45 * sin(ph * 3.0) + 0.3 * sin(ph * 4.0) + 0.18 * sin(ph * 5.0)
				v *= 0.55
			s.append(v * _env(t, duration, attack) * vol)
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
	# The carnival drum: a deep hit whose head rings upward as it throws you.
	var duration := 0.5
	var n := int(duration * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var body := 0.0
	var head := 0.0
	for i in n:
		var t := float(i) / RATE
		body += TAU * (70.0 + 60.0 * exp(-t * 20.0)) / RATE
		head += TAU * (150.0 + 330.0 * t / duration) / RATE
		var slap := randf_range(-1.0, 1.0) * exp(-t * 60.0) * 0.25
		s[i] = (sin(body) * exp(-t * 9.0) * 0.7 + sin(head) * _env(t, duration) * 0.35 + slap) * 0.6
	return _to_wav(s)


func _bark() -> AudioStreamWAV:
	# Robot-pup "bip-bwoop"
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


func _scan() -> AudioStreamWAV:
	# A radar ping from Bud's dish, with two fainter echoes over a rising sweep.
	var duration := 0.75
	var n := int(duration * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var sweep := 0.0
	for i in n:
		var t := float(i) / RATE
		var v := 0.0
		for echo in 3:
			var te := t - echo * 0.16
			if te < 0.0:
				continue
			var e := minf(te / 0.004, 1.0) * exp(-te * 14.0) * pow(0.42, echo)
			v += (sin(TAU * 1250.0 * te) + 0.2 * sin(TAU * 2500.0 * te)) * e
		if t < 0.25:
			sweep += TAU * lerpf(300.0, 900.0, t / 0.25) / RATE
			v += sin(sweep) * sin(PI * t / 0.25) * 0.15
		s[i] = v * 0.4
	return _to_wav(s)


func _smash() -> AudioStreamWAV:
	# Wood splintering: a low thump under a burst of crunch and crackle.
	var duration := 0.45
	var n := int(duration * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var phase := 0.0
	var crunch := 0.0
	var crack := 0.0
	for i in n:
		var t := float(i) / RATE
		phase += TAU * lerpf(120.0, 45.0, t / duration) / RATE
		crunch = lerpf(crunch, randf_range(-1.0, 1.0), 0.5)
		crack *= 0.8
		if randf() < 0.012 * exp(-t * 6.0):
			crack = randf_range(-1.0, 1.0)
		s[i] = (sin(phase) * exp(-t * 18.0) * 0.7 + crunch * exp(-t * 9.0) * 0.5 + crack * 0.6) * 0.6
	return _to_wav(s)


func _bell() -> AudioStreamWAV:
	# The high-striker bell: a bright strike over slowly fading partials.
	var duration := 1.6
	var n := int(duration * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var f := 1180.0
	# [frequency ratio, level, decay rate] for each partial.
	var partials := [[0.5, 0.3, 1.5], [1.0, 1.0, 2.5], [1.19, 0.5, 3.0], [1.5, 0.3, 4.0],
			[2.0, 0.6, 3.5], [2.74, 0.25, 6.0], [3.76, 0.15, 8.0]]
	for i in n:
		var t := float(i) / RATE
		var v := randf_range(-1.0, 1.0) * exp(-t * 80.0) * 0.3
		for p: Array in partials:
			v += sin(TAU * f * float(p[0]) * t) * float(p[1]) * exp(-t * float(p[2]))
		s[i] = v * minf(t / 0.002, 1.0) * 0.22
	return _to_wav(s)


func _tannoy() -> AudioStreamWAV:
	# The fair's PA cutting in: a crackle, then a two-note chime through a
	# tinny horn speaker over mains hum.
	var duration := 1.0
	var n := int(duration * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var hiss := 0.0
	for i in n:
		var t := float(i) / RATE
		var v := 0.0
		if t < 0.1:
			hiss = lerpf(hiss, randf_range(-1.0, 1.0), 0.7)
			v += hiss * (1.0 - t / 0.1) * 0.5
		for note: Array in [[0.08, 659.25], [0.42, 523.25]]:
			var tn: float = t - float(note[0])
			if tn < 0.0:
				continue
			var ph := TAU * float(note[1]) * tn
			# Odd harmonics and a hard clip give the horn-speaker honk.
			var tone := clampf((sin(ph) + 0.5 * sin(ph * 3.0) + 0.25 * sin(ph * 5.0)) * 1.4, -1.0, 1.0)
			v += tone * minf(tn / 0.006, 1.0) * exp(-tn * 4.5) * 0.45
		v += sin(TAU * 100.0 * t) * 0.04 * minf(t / 0.05, 1.0) * (1.0 - t / duration)
		s[i] = v * 0.5
	return _to_wav(s)


func _zap(plugging_in: bool) -> AudioStreamWAV:
	# Bud's plug going in (a clunk, then a rising buzz) or coming out (a pop
	# and the buzz dying away).
	var duration := 0.45 if plugging_in else 0.3
	var n := int(duration * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var phase := 0.0
	var thump := 0.0
	var crack := 0.0
	for i in n:
		var t := float(i) / RATE
		var u := t / duration
		var f := lerpf(70.0, 150.0, u) if plugging_in else lerpf(150.0, 45.0, u)
		phase += TAU * f / RATE
		thump += TAU * lerpf(110.0, 50.0, u) / RATE
		# A buzzy saw from a few harmonics.
		var buzz := 0.0
		for h in range(1, 7):
			buzz += sin(phase * h) / h
		var level := (minf(t / 0.03, 1.0) * (1.0 - u * 0.6)) if plugging_in else (1.0 - u) * (1.0 - u)
		crack *= 0.75
		if randf() < 0.01:
			crack = randf_range(-1.0, 1.0)
		var v := buzz * level * 0.35 + crack * 0.35 * (1.0 - u)
		v += sin(thump) * exp(-t * 30.0) * (0.8 if plugging_in else 0.4)
		s[i] = v * 0.55
	return _to_wav(s)


func _bonk() -> AudioStreamWAV:
	# A cartoon knock: a hollow thud, then a slide whistle dropping away.
	var duration := 0.4
	var n := int(duration * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var thud := 0.0
	var whistle := 0.0
	for i in n:
		var t := float(i) / RATE
		thud += TAU * lerpf(260.0, 90.0, minf(t / 0.08, 1.0)) / RATE
		whistle += TAU * lerpf(1400.0, 500.0, t / duration) / RATE
		var v := sin(thud) * exp(-t * 28.0) * 0.9
		v += sin(whistle) * minf(t / 0.03, 1.0) * (1.0 - t / duration) * 0.35
		s[i] = v * 0.6
	return _to_wav(s)


func _hiss(duration: float, attack: float, vol: float) -> AudioStreamWAV:
	# Steam: noise with the lows taken out, swelling in over `attack` seconds
	# and dying away.
	var n := int(duration * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var low := 0.0
	for i in n:
		var t := float(i) / RATE
		var x := randf_range(-1.0, 1.0)
		low = lerpf(low, x, 0.08)
		var level := minf(t / maxf(attack, 0.001), 1.0) * clampf((duration - t) / (duration * 0.5), 0.0, 1.0)
		s[i] = (x - low) * level * vol
	return _to_wav(s)


func _crackle() -> AudioStreamWAV:
	# A coil charging: a hum rising in pitch under snaps that come faster.
	var duration := 0.9
	var n := int(duration * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var phase := 0.0
	var snap := 0.0
	for i in n:
		var t := float(i) / RATE
		var u := t / duration
		phase += TAU * lerpf(90.0, 240.0, u) / RATE
		snap *= 0.7
		if randf() < 0.002 + 0.02 * u:
			snap = randf_range(-1.0, 1.0)
		var hum := (sin(phase) + 0.5 * sin(phase * 2.0) + 0.3 * sin(phase * 3.0)) * 0.12 * u
		s[i] = (hum + snap * 0.5) * 0.6
	return _to_wav(s)


func _arc() -> AudioStreamWAV:
	# The discharge: a hard crack, then a buzzing arc that fizzles out.
	var duration := 0.6
	var n := int(duration * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var phase := 0.0
	var noise := 0.0
	for i in n:
		var t := float(i) / RATE
		phase += TAU * 120.0 / RATE
		noise = lerpf(noise, randf_range(-1.0, 1.0), 0.6)
		var buzz := 0.0
		for h in range(1, 9):
			buzz += sin(phase * h) / h
		var v := noise * exp(-t * 40.0) * 0.9
		v += buzz * 0.3 * exp(-t * 4.0) * (0.6 + 0.4 * sin(TAU * 31.0 * t))
		s[i] = v * 0.55
	return _to_wav(s)


func _gust() -> AudioStreamWAV:
	# Wind rising and falling: low rumble and a whistle in filtered noise.
	var duration := 2.0
	var n := int(duration * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var low := 0.0
	var band := 0.0
	var whistle := 0.0
	for i in n:
		var t := float(i) / RATE
		var x := randf_range(-1.0, 1.0)
		low = lerpf(low, x, 0.02)
		band = lerpf(band, x, 0.15)
		whistle += TAU * (620.0 + 90.0 * sin(TAU * 0.8 * t)) / RATE
		var level := sin(PI * t / duration)
		s[i] = (low * 2.5 + (band - low) * 0.6 + sin(whistle) * 0.04) * level * 0.45
	return _to_wav(s)


func _clank() -> AudioStreamWAV:
	# A tin toy coming apart: a clang of clashing partials, then rattling.
	var duration := 0.7
	var n := int(duration * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var rattle := 0.0
	for i in n:
		var t := float(i) / RATE
		var v := 0.0
		for p: Array in [[523.0, 1.0, 9.0], [1187.0, 0.6, 12.0], [1760.0, 0.4, 16.0], [2531.0, 0.3, 20.0]]:
			v += sin(TAU * float(p[0]) * t) * float(p[1]) * exp(-t * float(p[2]))
		rattle *= 0.6
		if randf() < 0.004 * exp(-t * 3.0):
			rattle = randf_range(-1.0, 1.0)
		s[i] = (v * 0.3 + rattle * 0.5) * minf(t / 0.002, 1.0) * 0.6
	return _to_wav(s)


func _swing() -> AudioStreamWAV:
	# A fist cutting the air: noise that brightens and swells as it goes.
	var duration := 0.18
	var n := int(duration * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var y := 0.0
	for i in n:
		var t := float(i) / RATE
		var u := t / duration
		y = lerpf(y, randf_range(-1.0, 1.0), lerpf(0.06, 0.55, u))
		s[i] = y * pow(sin(PI * u), 1.5) * 0.55
	return _to_wav(s)


func _punch() -> AudioStreamWAV:
	# The gauntlet landing: a deep thump that drops in pitch, a crack at the
	# front, and the brass ringing under it.
	var duration := 0.5
	var n := int(duration * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var phase := 0.0
	var crack := 0.0
	for i in n:
		var t := float(i) / RATE
		phase += TAU * (46.0 + 130.0 * exp(-t * 26.0)) / RATE
		var thump := sin(phase) * exp(-t * 12.0)
		crack = lerpf(crack, randf_range(-1.0, 1.0), 0.75)
		var snap := crack * exp(-t * 55.0)
		var ring := 0.0
		for q: Array in [[392.0, 1.0, 9.0], [943.0, 0.5, 13.0], [1489.0, 0.35, 17.0]]:
			ring += sin(TAU * float(q[0]) * t) * float(q[1]) * exp(-t * float(q[2]))
		s[i] = (thump * 0.85 + snap * 0.55 + ring * 0.12) * minf(t / 0.0015, 1.0)
	return _to_wav(s)


func _lift() -> AudioStreamWAV:
	# The clamp closing on Bud's lunchbox: a ratchet of clicks and a clunk.
	var duration := 0.32
	var n := int(duration * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / RATE
		var v := 0.0
		for k in 4:
			var tk := t - k * 0.045
			if tk >= 0.0:
				v += sin(TAU * (2100.0 - k * 180.0) * tk) * exp(-tk * 160.0) * 0.5
		var tc := t - 0.2
		if tc >= 0.0:
			v += sin(TAU * 140.0 * tc) * exp(-tc * 28.0) + sin(TAU * 610.0 * tc) * exp(-tc * 30.0) * 0.4
		s[i] = v * 0.4
	return _to_wav(s)


func _hum() -> AudioStreamWAV:
	# The magnet: a short burst of buzzing mains hum, looped by playing it
	# again while it pulls.
	var duration := 0.16
	var n := int(duration * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / RATE
		var ph := TAU * 110.0 * t
		var v := signf(sin(ph)) * 0.25 + sin(ph * 2.0) * 0.5 + sin(ph * 3.0) * 0.25
		s[i] = v * sin(PI * t / duration) * 0.3
	return _to_wav(s)


func _big_bark() -> AudioStreamWAV:
	# Bud's bark through his horn speaker: two loud, square-edged "woofs"
	# that drop in pitch, with the horn's buzz on top.
	var s := PackedFloat32Array()
	var phase := 0.0
	for part: Array in [[520.0, 300.0, 0.13], [0.0, 0.0, 0.05], [560.0, 260.0, 0.2]]:
		var f0: float = part[0]
		var f1: float = part[1]
		var duration: float = part[2]
		for i in int(duration * RATE):
			var t := float(i) / RATE
			if f0 <= 0.0:
				s.append(0.0)
				continue
			phase += TAU * lerpf(f0, f1, sqrt(t / duration)) / RATE
			var v := signf(sin(phase)) * 0.5 + sin(phase) * 0.4 + signf(sin(phase * 3.0)) * 0.15
			s.append(v * _env(t, duration, 0.006) * 0.45)
	return _to_wav(s)


func _fold() -> AudioStreamWAV:
	# A plywood panel swinging on its hinge: a creak, then a flat clap as it
	# lands.
	var duration := 0.55
	var n := int(duration * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var creak := 0.0
	var clap := 0.0
	for i in n:
		var t := float(i) / RATE
		var v := 0.0
		if t < 0.38:
			creak += TAU * (240.0 + 140.0 * sin(TAU * 7.0 * t)) / RATE
			v += signf(sin(creak)) * sin(PI * t / 0.38) * 0.18
		var tc := t - 0.38
		if tc >= 0.0:
			clap = lerpf(clap, randf_range(-1.0, 1.0), 0.6)
			v += (clap * 0.7 + sin(TAU * 95.0 * tc)) * exp(-tc * 30.0)
		s[i] = v * 0.5
	return _to_wav(s)


func _glass() -> AudioStreamWAV:
	# A pane going: a sharp crack, then a shower of high tinkles.
	var duration := 0.9
	var n := int(duration * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var tinkles: Array[Vector3] = []  # start time, frequency, level
	for k in 26:
		tinkles.append(Vector3(randf() * 0.7 * randf(), randf_range(2400.0, 6200.0), randf_range(0.2, 0.6)))
	for i in n:
		var t := float(i) / RATE
		var v := randf_range(-1.0, 1.0) * exp(-t * 45.0) * 0.9
		for tk in tinkles:
			var u := t - tk.x
			if u >= 0.0:
				v += sin(TAU * tk.y * u) * tk.z * exp(-u * 30.0)
		s[i] = v * 0.3
	return _to_wav(s)


func _boo() -> AudioStreamWAV:
	# A pop-up ghost: a spring twang and a wobbly "woo" that slides down.
	var duration := 0.7
	var n := int(duration * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var twang := 0.0
	var woo := 0.0
	for i in n:
		var t := float(i) / RATE
		twang += TAU * (180.0 + 260.0 * exp(-t * 10.0)) / RATE
		var v := sin(twang) * exp(-t * 7.0) * 0.4
		var tw := t - 0.08
		if tw >= 0.0:
			woo += TAU * (lerpf(520.0, 300.0, tw / (duration - 0.08)) + 18.0 * sin(TAU * 6.0 * tw)) / RATE
			v += (sin(woo) + 0.3 * sin(woo * 2.0)) * sin(PI * tw / (duration - 0.08)) * 0.35
		s[i] = v * 0.5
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
