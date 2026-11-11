extends Node
## 사용자 설정 (자동 로드). user://settings.cfg 에 저장.

const PATH := "user://settings.cfg"

var volume := 80
var screen_fx := 2         # 화면 효과: 0 끔 · 1 약함(효과 약하게 + 지직임 가끔) · 2 강함(효과 강하게 + 지직임 자주)
var text_speed := 1        # 0 느림 · 1 보통 · 2 빠름 · 3 즉시
var fullscreen := false
var booted := false        # 이번 실행에서 부팅 연출을 보았는지


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var cf := ConfigFile.new()
	if cf.load(PATH) == OK:
		volume = int(cf.get_value("audio", "volume", volume))
		# 예전 설정(crt_level)이 있으면 그 값을 이어받음
		screen_fx = clampi(int(cf.get_value("video", "screen_fx", cf.get_value("video", "crt_level", screen_fx))), 0, 2)
		fullscreen = bool(cf.get_value("video", "fullscreen", fullscreen))
		text_speed = int(cf.get_value("game", "text_speed", text_speed))
	apply()


func apply() -> void:
	var bus := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_mute(bus, volume <= 0)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(volume, 1) / 100.0))
	Crt.set_level(screen_fx)
	Crt.auto_freq = screen_fx
	var want := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != want and DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(want)


func save_settings() -> void:
	var cf := ConfigFile.new()
	cf.set_value("audio", "volume", volume)
	cf.set_value("video", "screen_fx", screen_fx)
	cf.set_value("video", "fullscreen", fullscreen)
	cf.set_value("game", "text_speed", text_speed)
	cf.save(PATH)


## 초당 타이핑 글자 수 (즉시 = 0)
func chars_per_second() -> float:
	return [45.0, 90.0, 170.0, 0.0][clampi(text_speed, 0, 3)]


func toggle_fullscreen() -> void:
	fullscreen = not fullscreen
	apply()
	save_settings()
