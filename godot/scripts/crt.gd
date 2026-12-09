extends CanvasLayer
## 브라운관 후처리 레이어 (자동 로드). 모든 화면 위에 그려지며 장면이 바뀌어도 유지됩니다.

const LEVELS := [
	{},
	{"curvature": 0.025, "aberration": 0.35, "scan_strength": 0.07, "mask_strength": 0.05, "noise_strength": 0.015, "vignette_strength": 0.4},
	{"curvature": 0.07, "aberration": 1.4, "scan_strength": 0.22, "mask_strength": 0.22, "noise_strength": 0.045, "vignette_strength": 0.75},
]

var mat: ShaderMaterial
var level := 2            # 지금 화면에 적용 중인 세기
var user_level := 2       # 설정의 ‘화면 효과’ (상한)
var user_wobble := 1      # 설정의 ‘울렁거림’: 0 끔 · 1 약함 · 2 강함
const WOBBLE := [0.0, 0.35, 1.0]
var context := "cinematic"  # cinematic: 타이틀 · 컷신 (설정대로) / play: 근무 화면 (질감 · 울렁거림 · 지직임 모두 최대 약함)
var glitch := 0.0
var power := 1.0
var auto_freq := 1   # 0 끔, 1 가끔, 2 자주
var _timer := 12.0
var _bbc: BackBufferCopy
var _rect: ColorRect
var _wob := 0.0


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	var bbc := BackBufferCopy.new()
	bbc.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(bbc)
	_bbc = bbc
	_rect = ColorRect.new()
	var rect := _rect
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mat = ShaderMaterial.new()
	mat.shader = load("res://crt.gdshader")
	rect.material = mat
	add_child(rect)
	_apply_level()


## 설정의 화면 효과. 컷신에서는 이 세기 그대로, 근무 화면에서는 최대 ‘약함’
func set_user_level(l: int) -> void:
	user_level = clampi(l, 0, 2)
	_apply_level()


func set_wobble(l: int) -> void:
	user_wobble = clampi(l, 0, 2)
	_apply_level()


func set_context(c: String) -> void:
	context = c
	_apply_level()


func _apply_level() -> void:
	set_level(user_level if context == "cinematic" else mini(user_level, 1))
	var w: int = user_wobble if context == "cinematic" else mini(user_wobble, 1)
	_wob = WOBBLE[w]
	mat.set_shader_parameter("wobble_amount", _wob)


func set_level(l: int) -> void:
	level = clampi(l, 0, 2)
	mat.set_shader_parameter("enabled", 0.0 if level == 0 else 1.0)
	for k in LEVELS[level]:
		mat.set_shader_parameter(k, LEVELS[level][k])


func _process(delta: float) -> void:
	# 지직임은 화면 효과(질감)와 별개: 질감을 꺼도 지직임 설정이 켜져 있으면 나타남
	if auto_freq > 0 and power >= 1.0:
		_timer -= delta
		if _timer <= 0.0:
			# 근무 화면에서는 더 드물고 약하게
			var play := context != "cinematic"
			_timer = (randf_range(18.0, 40.0) if auto_freq == 1 else randf_range(7.0, 16.0)) * (1.6 if play else 1.0)
			glitch_burst(randf_range(0.3, 0.7) * (0.45 if play else 1.0), randf_range(0.12, 0.3))
	mat.set_shader_parameter("glitch", glitch)
	mat.set_shader_parameter("power_on", power)
	# 질감 · 울렁거림 · 지직임이 모두 꺼져 있으면 화면 복사와 셰이더를 통째로 건너뜀
	var need := level > 0 or _wob > 0.0 or glitch > 0.001 or power < 1.0
	if _rect.visible != need:
		_rect.visible = need
		_bbc.visible = need


## strength 0~1 만큼 seconds 동안 지직거림
## 지직임 설정이 ‘끔’이면 오답 · 알림 때의 지직임도 나오지 않음
func glitch_burst(strength: float, seconds: float, with_sound := true) -> void:
	if auto_freq == 0:
		return
	if context != "cinematic":
		strength *= 0.6
	var tw := create_tween()
	tw.tween_property(self, "glitch", maxf(glitch, strength), 0.03)
	tw.tween_interval(seconds * 0.5)
	tw.tween_property(self, "glitch", 0.0, seconds * 0.5).set_ease(Tween.EASE_IN)
	if with_sound:
		Sfx.play("static", linear_to_db(clampf(strength, 0.2, 1.0)) - 4.0)


func power_on(duration := 1.0) -> void:
	power = 0.0
	Sfx.play("power", -3.0)
	var tw := create_tween()
	tw.tween_interval(0.12)
	tw.tween_property(self, "power", 1.0, duration).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	await tw.finished
	glitch_burst(0.45, 0.22)


func power_off(duration := 0.42) -> void:
	Sfx.play("power_off", -4.0)
	var tw := create_tween()
	tw.tween_property(self, "power", 0.0, duration).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	await tw.finished


## 화면 끄기 → 장면 전환 → 화면 켜기
func change_scene(path: String) -> void:
	await power_off()
	get_tree().paused = false
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	power_on(0.8)
