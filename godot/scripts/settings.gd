extends Node
## 사용자 설정 (자동 로드). user://settings.cfg 에 저장.

const PATH := "user://settings.cfg"

var volume := 80
var crt_level := 2         # 화면 효과: 0 끔 · 1 약함 · 2 강함
var glitch_freq := 1       # 지직임: 0 끔 · 1 가끔 · 2 자주
var wobble_level := 1      # 울렁거림: 0 끔 · 1 약함 · 2 강함
var text_speed := 1        # 0 느림 · 1 보통 · 2 빠름 · 3 즉시
var fullscreen := false
var language := "ko"
var font_mode := "pixel"   # "pixel" 도트 글꼴 · "clean" 또렷한 글꼴
var reopen_settings := false   # 언어를 바꾼 뒤 화면을 다시 그리고 설정 창을 다시 엶
var booted := false        # 이번 실행에서 부팅 연출을 보았는지
var capturing := false     # 설정 화면에서 새 키를 기다리는 중

## 바꿀 수 있는 단축키. Esc(메뉴 · 취소)와 숫자 1~3(선택지)은 고정.
const KEY_ACTIONS := [
	["approve", "승인"],
	["reject", "기각"],
	["report", "고발"],
	["skip", "타이핑 건너뛰기 · 다음"],
	["fullscreen", "전체 화면"],
	["mail", "메일함 열기"],
]
const DEFAULT_KEYS := {"approve": KEY_A, "reject": KEY_R, "report": KEY_F, "skip": KEY_SPACE, "fullscreen": KEY_F11, "mail": KEY_M}
const RESERVED_KEYS := [KEY_ESCAPE, KEY_1, KEY_2, KEY_3, KEY_ENTER, KEY_KP_ENTER]
var keys := DEFAULT_KEYS.duplicate()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_install_cursors()
	var cf := ConfigFile.new()
	if cf.load(PATH) == OK:
		volume = int(cf.get_value("audio", "volume", volume))
		# 예전 설정(crt_level)이 있으면 그 값을 이어받음
		# 한때 하나로 묶었던 설정(screen_fx)도 이어받음
		var fx = cf.get_value("video", "screen_fx") if cf.has_section_key("video", "screen_fx") else null
		crt_level = clampi(int(cf.get_value("video", "crt_level", fx if fx != null else crt_level)), 0, 2)
		glitch_freq = clampi(int(cf.get_value("video", "glitch_freq", fx if fx != null else glitch_freq)), 0, 2)
		wobble_level = clampi(int(cf.get_value("video", "wobble_level", wobble_level)), 0, 2)
		fullscreen = bool(cf.get_value("video", "fullscreen", fullscreen))
		text_speed = int(cf.get_value("game", "text_speed", text_speed))
		language = str(cf.get_value("game", "language", _system_language()))
		font_mode = str(cf.get_value("game", "font", font_mode))
		for a in DEFAULT_KEYS:
			keys[a] = int(cf.get_value("keys", a, DEFAULT_KEYS[a]))
	else:
		language = _system_language()
	apply()
	apply_display()


func apply() -> void:
	var bus := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_mute(bus, volume <= 0)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(volume, 1) / 100.0))
	Crt.set_user_level(crt_level)
	Crt.auto_freq = glitch_freq
	Crt.set_wobble(wobble_level)


## 창 모드는 ‘화면 모드’를 바꿀 때와 시작할 때만 적용
## (다른 설정을 바꿀 때마다 적용하면 최대화한 창이 원래 크기로 줄어듦)
func apply_display() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var mode := DisplayServer.window_get_mode()
	var is_full := mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if fullscreen and not is_full:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif not fullscreen and is_full:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)


func save_settings() -> void:
	var cf := ConfigFile.new()
	cf.set_value("audio", "volume", volume)
	cf.set_value("video", "crt_level", crt_level)
	cf.set_value("video", "glitch_freq", glitch_freq)
	cf.set_value("video", "wobble_level", wobble_level)
	cf.set_value("video", "fullscreen", fullscreen)
	cf.set_value("game", "text_speed", text_speed)
	cf.set_value("game", "language", language)
	cf.set_value("game", "font", font_mode)
	for a in keys:
		cf.set_value("keys", a, keys[a])
	cf.save(PATH)


## 초당 타이핑 글자 수 (즉시 = 0)
func chars_per_second() -> float:
	return [45.0, 90.0, 170.0, 0.0][clampi(text_speed, 0, 3)]


func toggle_fullscreen() -> void:
	fullscreen = not fullscreen
	apply_display()
	save_settings()


func key(action: String) -> int:
	return int(keys.get(action, DEFAULT_KEYS.get(action, 0)))


func key_name(action: String) -> String:
	return keycode_name(key(action))


static func keycode_name(code: int) -> String:
	var n := OS.get_keycode_string(code)
	return {"Space": "Space", "": "?"}.get(n, n)


## 키 지정. 다른 동작이 쓰던 키면 서로 맞바꿈. 예약 키면 false.
func set_key(action: String, code: int) -> bool:
	if code in RESERVED_KEYS or code == 0:
		return false
	var old := key(action)
	for a in keys:
		if a != action and int(keys[a]) == code:
			keys[a] = old
	keys[action] = code
	save_settings()
	return true


func reset_keys() -> void:
	keys = DEFAULT_KEYS.duplicate()
	save_settings()


## 이벤트가 해당 동작의 키인지
func is_key(event: InputEventKey, action: String) -> bool:
	return event.keycode == key(action) or (event.physical_keycode != 0 and event.physical_keycode == key(action) and event.keycode == 0)



## 처음 실행할 때: 운영체제 언어가 일본어 · 영어면 그 언어로
static func _system_language() -> String:
	var l := OS.get_locale_language()
	if l == "ja":
		return "ja"
	if l == "ko":
		return "ko"
	return "en"


## 어두운 화면에서도 잘 보이는 도트 마우스 커서 (흰색 + 검은 윤곽)
func _install_cursors() -> void:
	var set := [["arrow", Input.CURSOR_ARROW, Vector2(1, 1)], ["hand", Input.CURSOR_POINTING_HAND, Vector2(9, 1)],
		["ibeam", Input.CURSOR_IBEAM, Vector2(7, 13)], ["cross", Input.CURSOR_CROSS, Vector2(15, 15)],
		["arrow", Input.CURSOR_BUSY, Vector2(1, 1)], ["arrow", Input.CURSOR_FORBIDDEN, Vector2(1, 1)]]
	for c in set:
		var path := "res://images/cursors/%s.png" % c[0]
		if ResourceLoader.exists(path):
			Input.set_custom_mouse_cursor(load(path), c[1], c[2])
