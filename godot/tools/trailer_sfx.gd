extends Node
## 홍보 영상 전용 효과음. 실제 녹음은 tools/trailer_audio/ (Kenney CC0), 바람 소리 등 일부만 코드로 합성.
## 잔향 버스 "TrailerFX" 로도 보냄.

const RATE := 44100
var sounds := {}
var fx_bus := "Master"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# 잔향 버스
	var i := AudioServer.bus_count
	AudioServer.add_bus(i)
	AudioServer.set_bus_name(i, "TrailerFX")
	AudioServer.set_bus_send(i, "Master")
	var rev := AudioEffectReverb.new()
	rev.room_size = 0.75
	rev.damping = 0.45
	rev.wet = 0.38
	rev.dry = 0.9
	AudioServer.add_bus_effect(i, rev)
	fx_bus = "TrailerFX"
	# 마스터에 리미터: 도장 · 로고 충격음이 겹쳐도 찢어지지 않게
	var lim := AudioEffectHardLimiter.new()
	lim.pre_gain_db = -3.0
	lim.ceiling_db = -1.0
	AudioServer.add_bus_effect(0, lim)
	_build()


func _wav(seconds: float, f: Callable) -> AudioStreamWAV:
	var n := int(seconds * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	for k in n:
		var v := clampf(f.call(float(k) / RATE), -1.0, 1.0)
		data.encode_s16(k * 2, int(v * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w


func _build() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2089
	# 묵직한 저음 충격 (도장 · 로고): 90→32Hz 하강 + 짧은 잡음 타격
	var lp := [0.0]
	sounds.boom = _wav(1.4, func(t: float) -> float:
		var f: float = 32.0 + 58.0 * exp(-t * 7.0)
		var body: float = sin(TAU * f * t + 3.0 * exp(-t * 10.0)) * exp(-t * 2.6)
		lp[0] += (rng.randf_range(-1, 1) - lp[0]) * 0.25
		var hit: float = lp[0] * exp(-t * 38.0) * 1.4
		return (body * 0.95 + hit) * 0.9)
	# 둔탁한 짧은 저음 (잔액 마이너스 · 정정 직후)
	sounds.thud = _wav(0.6, func(t: float) -> float:
		return sin(TAU * (60.0 + 40.0 * exp(-t * 12.0)) * t) * exp(-t * 7.0) * 0.85)
	# 기계식 타자기 딸깍 (잡음 클릭 + 금속성 울림)
	var hp := [0.0, 0.0]
	sounds.clack = _wav(0.07, func(t: float) -> float:
		var nz: float = rng.randf_range(-1, 1)
		var hi: float = nz - hp[0]
		hp[0] = nz
		var click: float = hi * exp(-t * 160.0) * 0.9
		var ring: float = sin(TAU * 1850.0 * t) * exp(-t * 90.0) * 0.25
		var thump: float = sin(TAU * 140.0 * t) * exp(-t * 60.0) * 0.35
		return click + ring + thump)
	# 타자기 줄 끝 종 (띵)
	sounds.ding = _wav(1.3, func(t: float) -> float:
		var e: float = exp(-t * 3.2)
		return (sin(TAU * 2093.0 * t) * 0.5 + sin(TAU * 5274.0 * t) * 0.18 + sin(TAU * 4186.0 * t) * 0.12) * e * 0.55)
	# 휙 (서류가 날아옴): 잡음을 부풀렸다 줄임, 저역 통과가 점점 열림
	var wl := [0.0]
	sounds.whoosh = _wav(0.55, func(t: float) -> float:
		var env: float = sin(PI * clampf(t / 0.55, 0.0, 1.0))
		var a: float = 0.05 + 0.35 * clampf(t / 0.4, 0.0, 1.0)
		wl[0] += (rng.randf_range(-1, 1) - wl[0]) * a
		return wl[0] * env * 1.1)
	# 라이저 (긴장감 상승): 상승하는 톤 + 잡음, 점점 커지다 뚝
	var rl := [0.0]
	sounds.riser = _wav(1.2, func(t: float) -> float:
		var p: float = t / 1.2
		var f: float = 180.0 + 1100.0 * p * p
		rl[0] += (rng.randf_range(-1, 1) - rl[0]) * (0.1 + 0.6 * p)
		var tone: float = sin(TAU * f * t) * 0.35 + sin(TAU * f * 1.5 * t) * 0.15
		return (tone + rl[0] * 0.6) * p * p * 0.8)
	# 디지털 끊김 (비트가 깨지는 소리)
	sounds.stutter = _wav(0.5, func(t: float) -> float:
		var seg := int(t / 0.035)
		var f: float = [220.0, 880.0, 110.0, 1320.0, 440.0, 660.0, 165.0, 990.0][seg % 8]
		var on: float = 1.0 if (seg % 3) != 2 else 0.0
		var sq: float = 1.0 if sin(TAU * f * t) > 0.0 else -1.0
		return floor(sq * 4.0) / 4.0 * on * 0.32)
	# 휴대폰 진동 두 번
	sounds.buzz = _wav(0.75, func(t: float) -> float:
		var on: float = 1.0 if (t < 0.25 or (t > 0.4 and t < 0.65)) else 0.0
		var sq: float = sin(TAU * 172.0 * t) + 0.5 * sin(TAU * 344.0 * t + 0.3)
		return sq * on * (0.6 + 0.4 * sin(TAU * 30.0 * t)) * 0.4)
	# 알림음 (두 음)
	sounds.ping = _wav(0.6, func(t: float) -> float:
		var f: float = 1318.5 if t < 0.12 else 1975.5
		var tt: float = t if t < 0.12 else t - 0.12
		return sin(TAU * f * t) * exp(-tt * 9.0) * 0.4)
	# 도트 프린터 한 줄 (빠른 딸깍딸깍 + 모터음)
	sounds.printer = _wav(0.26, func(t: float) -> float:
		var tick: float = 1.0 if fmod(t, 0.018) < 0.004 else 0.0
		var motor: float = sin(TAU * 95.0 * t) * 0.12
		return (rng.randf_range(-1, 1) * tick * 0.5 + motor) * (1.0 - t / 0.26 * 0.3))
	# 기계음 (눈동자가 움직임)
	sounds.servo = _wav(0.7, func(t: float) -> float:
		var f: float = 300.0 + 140.0 * sin(PI * t / 0.7)
		var env: float = sin(PI * t / 0.7)
		return (sin(TAU * f * t) * 0.5 + sin(TAU * f * 2.01 * t) * 0.2) * env * 0.18)
	# 멀리서 울리는 공습경보 (고발): 톱니파가 천천히 올라갔다 내려옴 + 느린 떨림, 저역 통과로 먹먹하게
	var sl := [0.0, 0.0]
	sounds.airraid = _wav(2.6, func(t: float) -> float:
		var up: float = clampf(t / 0.9, 0.0, 1.0)
		var down: float = clampf((t - 1.7) / 0.9, 0.0, 1.0)
		var f: float = 260.0 + 300.0 * (up * up * (3.0 - 2.0 * up)) - 220.0 * down
		f *= 1.0 + 0.012 * sin(TAU * 5.5 * t)
		sl[1] += f / RATE
		var ph: float = fmod(sl[1], 1.0)
		var saw: float = ph * 2.0 - 1.0
		var tone: float = saw * 0.5 + sin(TAU * sl[1]) * 0.5 + sin(TAU * sl[1] * 2.0) * 0.15
		sl[0] += (tone - sl[0]) * 0.12
		var env: float = clampf(t / 0.25, 0.0, 1.0) * (1.0 - down * 0.9)
		return sl[0] * env * 0.7)
	# 전자음 한 음 (엔딩 칸)
	sounds.note = _wav(0.5, func(t: float) -> float:
		return (sin(TAU * 880.0 * t) * 0.6 + sin(TAU * 1760.0 * t) * 0.2) * exp(-t * 6.0) * 0.4)


## tools/trailer_audio/<이름>.ogg 를 읽어 둠
func _sample(name: String) -> AudioStream:
	if not sounds.has(name):
		sounds[name] = load("res://tools/trailer_audio/%s.ogg" % name)
	return sounds[name]


## 소리를 서서히 키우거나 줄임 (라이저 · 잡음 깔기). seconds 뒤에 멈춤
func swell(name: String, from_db: float, to_db: float, seconds: float, reverb := false) -> AudioStreamPlayer:
	var p := play(name, from_db, 1.0, reverb)
	var tw := create_tween()
	tw.tween_property(p, "volume_db", to_db, seconds)
	tw.tween_callback(p.stop)
	tw.tween_callback(p.queue_free)
	return p


func play(name: String, vol_db := 0.0, pitch := 1.0, reverb := false) -> AudioStreamPlayer:
	if not sounds.has(name):
		_sample(name)
	var p := AudioStreamPlayer.new()
	p.stream = sounds[name]
	p.volume_db = vol_db
	p.pitch_scale = pitch
	p.bus = fx_bus if reverb else "Master"
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
	return p
