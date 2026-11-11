extends Node
## 효과음 자동 로드. 모든 소리는 실행 시 코드로 합성합니다 (외부 오디오 파일 없음).

var sounds := {}
var players: Array = []
var hum: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	sounds.key = _wav(0.022, func(t): return signf(sin(TAU * 900.0 * t)) * 0.10 * (1.0 - t / 0.022))
	sounds.stamp = _wav(0.3, func(t):
		var thump := sin(TAU * (95.0 - 140.0 * t) * t) * exp(-t * 14.0)
		var noise := randf_range(-1.0, 1.0) * exp(-t * 38.0) * 0.45
		return (thump + noise) * 0.9)
	sounds.siren = _wav(1.7, func(t):
		var env := clampf(t / 0.1, 0.0, 1.0) * clampf((1.7 - t) / 0.3, 0.0, 1.0)
		return sin(TAU * 520.0 * t + 14.0 * sin(TAU * 1.2 * t)) * 0.16 * env)
	sounds.blip = _wav(0.09, func(t): return sin(TAU * (660.0 + 900.0 * t) * t) * 0.16 * (1.0 - t / 0.09))
	sounds.hover = _wav(0.03, func(t): return sin(TAU * 1800.0 * t) * 0.07 * (1.0 - t / 0.03))
	sounds.confirm = _wav(0.12, func(t):
		var f := 880.0 if t < 0.05 else 1320.0
		return signf(sin(TAU * f * t)) * 0.05 * (1.0 - t / 0.12))
	sounds.error = _wav(0.22, func(t): return signf(sin(TAU * 140.0 * t)) * 0.10 * (1.0 - t / 0.22))
	sounds.coin = _wav(0.34, func(t):
		var t2 := maxf(0.0, t - 0.08)
		var a := sin(TAU * 2350.0 * t) * exp(-t * 30.0)
		var b := sin(TAU * 3140.0 * t2) * exp(-t2 * 16.0) if t > 0.08 else 0.0
		return (a + b) * 0.08)
	sounds.beep = _wav(0.08, func(t): return sin(TAU * 1046.0 * t) * 0.12 * (1.0 - t / 0.08))
	sounds.paper = _wav(0.25, func(t):
		var env := sin(PI * t / 0.25)
		return randf_range(-1.0, 1.0) * env * env * 0.10)
	sounds.static = _wav(0.5, func(t):
		var crackle := randf_range(-1.0, 1.0) * (0.55 + 0.45 * signf(sin(TAU * 31.0 * t)))
		return crackle * 0.16 * clampf((0.5 - t) / 0.2, 0.0, 1.0))
	sounds.power = _wav(1.2, func(t):
		var thunk := sin(TAU * 60.0 * t) * exp(-t * 9.0) * 0.6
		var whine := sin(TAU * (9000.0 + 6000.0 * minf(t, 0.4)) * t) * 0.025 * clampf(t / 0.2, 0.0, 1.0) * clampf((1.2 - t) / 0.5, 0.0, 1.0)
		var buzz := randf_range(-1.0, 1.0) * exp(-t * 5.0) * 0.12
		return thunk + whine + buzz)
	sounds.power_off = _wav(0.5, func(t):
		return sin(TAU * (400.0 - 700.0 * t) * t) * 0.18 * (1.0 - t / 0.5) + randf_range(-1.0, 1.0) * exp(-t * 10.0) * 0.1)
	sounds.chime = _wav(0.9, func(t):
		var a := sin(TAU * 523.25 * t) * exp(-t * 4.0)
		var b := sin(TAU * 659.25 * t) * exp(-maxf(t - 0.12, 0.0) * 4.0) * (1.0 if t > 0.12 else 0.0)
		var c := sin(TAU * 783.99 * t) * exp(-maxf(t - 0.24, 0.0) * 4.0) * (1.0 if t > 0.24 else 0.0)
		return (a + b + c) * 0.08)
	# 브라운관 험 (반복)
	var hum_wav := _wav(1.0, func(t):
		return sin(TAU * 60.0 * t) * 0.03 + sin(TAU * 120.0 * t) * 0.015 + randf_range(-1.0, 1.0) * 0.004)
	hum_wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	hum_wav.loop_begin = 0
	hum_wav.loop_end = 22050
	hum = AudioStreamPlayer.new()
	hum.stream = hum_wav
	hum.volume_db = -18.0
	add_child(hum)
	hum.play()


func _wav(seconds: float, gen: Callable) -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * seconds)
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in n:
		var v: float = clampf(gen.call(float(i) / rate), -1.0, 1.0)
		bytes.encode_s16(i * 2, int(v * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = bytes
	return w


func play(name: String, vol_db := 0.0, pitch := 1.0) -> void:
	if not sounds.has(name):
		return
	for p in players:
		if not p.playing:
			p.stream = sounds[name]
			p.volume_db = vol_db
			p.pitch_scale = pitch
			p.play()
			return
