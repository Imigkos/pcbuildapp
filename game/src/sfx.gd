class_name Sfx
extends Node
## Every sound is made in code when the app starts. No recordings.

const RATE := 22050
var _clips := {}
var _players: Array[AudioStreamPlayer] = []
var _hum: AudioStreamPlayer
var _next := 0


func _ready() -> void:
	_clips = {
		"click": _make(0.09, [[3200, 0.5, 90], [1300, 0.25, 70]], 0.5, 160),
		"snap": _make(0.16, [[420, 0.55, 38], [2300, 0.35, 90], [160, 0.4, 26]], 0.7, 90),
		"thunk": _make(0.28, [[95, 0.8, 16], [210, 0.35, 28]], 0.35, 60),
		"pick": _make(0.07, [[700, 0.2, 60]], 0.18, 80),
		"no": _make(0.16, [[150, 0.5, 22], [112, 0.4, 18]], 0.08, 60),
		"peel": _make(0.06, [[2100, 0.05, 60]], 0.4, 50),
		"start": _make(0.5, [[880, 0.25, 7], [1320, 0.12, 9]], 0.0, 60),
		"beep": _make(0.16, [[1050, 0.35, 6]], 0.0, 60),
		"cut": _make(0.22, [[70, 0.8, 18], [900, 0.4, 60]], 0.6, 120), # the power goes: a relay drops out
		"rattle": _make(0.07, [[310, 0.10, 60], [175, 0.14, 45]], 0.10, 70), # a fan's worn bearing
		"tick": _make(0.03, [[2600, 0.25, 190]], 0.25, 260),
	}
	for i in 5:
		var q := AudioStreamPlayer.new(); add_child(q); _players.append(q)
	_hum = AudioStreamPlayer.new(); _hum.stream = _air(); _hum.volume_db = -60; add_child(_hum)


func _wav(data: PackedByteArray) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = RATE; w.data = data
	return w


func _make(secs: float, tones: Array, noise: float, noise_fall: float) -> AudioStreamWAV:
	var n := int(secs * RATE); var d := PackedByteArray(); d.resize(n * 2)
	for i in n:
		var t := float(i) / RATE
		var s := randf_range(-1, 1) * noise * exp(-t * noise_fall)
		for q in tones: s += sin(TAU * q[0] * t) * q[1] * exp(-t * q[2])
		d.encode_s16(i * 2, int(clampf(s, -1, 1) * 26000))
	return _wav(d)


## Fan noise: soft rushing air with a faint motor note, two seconds, looped.
func _air() -> AudioStreamWAV:
	var n := RATE * 2; var d := PackedByteArray(); d.resize(n * 2)
	var a := 0.0; var b := 0.0; var fade := RATE / 5
	var raw := PackedFloat32Array(); raw.resize(n + fade)
	for i in n + fade:
		a += (randf_range(-1, 1) - a) * 0.09; b += (a - b) * 0.2
		raw[i] = b * 2.2 + sin(TAU * 118 * i / RATE) * 0.03 + sin(TAU * 236 * i / RATE) * 0.014
	for i in n:
		var s := raw[i]
		if i < fade: s = lerpf(raw[n + i], raw[i], float(i) / fade)
		d.encode_s16(i * 2, int(clampf(s, -1, 1) * 22000))
	var w := _wav(d); w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_end = n
	return w


func play(clip: String, buzz := 0, strength := 0.5) -> void:
	var q := _players[_next]; _next = (_next + 1) % _players.size()
	q.stream = _clips[clip]; q.pitch_scale = randf_range(0.96, 1.04); q.play()
	if buzz > 0: Input.vibrate_handheld(buzz, strength)


func hum(level: float) -> void:
	if level > 0.01 and not _hum.playing: _hum.play()
	_hum.volume_db = linear_to_db(maxf(level, 0.001)) - 6
	_hum.pitch_scale = 0.55 + 0.45 * level
	if level <= 0.01: _hum.stop()
