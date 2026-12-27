extends Node
## 효과음 · 공간음 자동 로드.
## 소리는 모두 audio/fx/ 의 파일이며 tools/gen_sfx.py 로 만듭니다 (전부 실제 녹음, CC0).
## 크기는 파일을 만들 때 맞춰 두었으므로 부르는 쪽에서는 상황에 따른 가감만 합니다.

## 이름 → 가짓수. 2 이상이면 audio/fx/<이름>_1.ogg … 를 돌아가며 고름 (같은 소리 연속 방지)
const FX := {
	"key": 6, "hover": 3, "confirm": 3, "blip": 3, "beep": 1, "error": 1, "chime": 1, "mail": 1, "queue": 1,
	"paper": 4, "print": 1, "stamp": 2, "disk": 2, "pen": 3, "v_ok": 1, "v_no": 1, "v_rep": 1,
	"siren": 1, "pa": 1, "step": 2, "static": 4, "power": 1, "power_off": 1, "coin": 1,
	"credit": 1, "wrong": 1, "tele": 4, "write": 4, "omen": 1, "shift": 1,
	"boots_in": 1, "boots_halt": 1, "flask": 1, "chair": 1, "drawer": 1, "door": 1, "knock": 1, "ring": 1, "tape": 1, "desk": 1, "link": 1, "ink": 1,
	"lamp": 1, "dish": 1, "metal": 1, "locker": 1, "horn": 1, "box": 1,
	"g_filter": 1, "g_heat": 1, "g_food": 1, "g_rent": 1,
	"end_warm": 1, "end_ink": 1, "end_state": 1, "end_bad": 1, "end_plain": 1,
}
## 글의 종류에 따른 입력 소리: [이름, 크기, 몇 글자마다]
const TYPING := {"memo": ["tele", -13.0, 3], "form": ["tele", -15.0, 4], "hand": ["write", -9.0, 3], "poster": ["write", -10.0, 4]}
## 이야기 장면 그림 → [공간음, 장면이 뜰 때 한 번 나는 소리]
const SCENE := {
	"street": ["street", ""], "alley": ["street", "step"], "shop": ["hall", ""], "press": ["office", "metal"], "omni": ["office", "beep"],
	"terminal": ["office", "beep"], "desk": ["office", ""], "locker": ["office", "locker"], "interview": ["office", "paper"],
	"envelope": ["home", "g_rent"], "underdoor": ["home", "knock"], "cough": ["home", "lamp"], "home_red": ["home", "lamp"],
	"home_cold": ["cold", ""], "home_green": ["home", ""], "home_sleep": ["home", ""], "table": ["home", "dish"], "song": ["home", "horn"],
	"drawing": ["home", "write"], "types": ["home", "metal"], "sink": ["home", ""],
}
## 엔딩 → [공간음, 소리]. 없는 것은 근무 계약이 끝나는 엔딩으로 봄
const ENDING := {
	"drawing": ["home", "end_warm"], "warmth": ["home", "end_warm"], "exception": ["home", "end_warm"], "warmroom": ["home", "end_warm"],
	"ink": ["home", "end_ink"], "nextissue": ["home", "end_ink"], "silent": ["office", "end_ink"],
	"loyal": ["office", "end_state"], "flawless": ["office", "end_state"], "correction": ["office", "end_state"], "eye": ["street", "end_state"],
	"normal": ["office", "end_plain"], "handtomouth": ["hall", "end_plain"], "winter": ["cold", "end_bad"], "frozen": ["office", "end_bad"],
	"filter": ["home", "end_bad"], "evicted": ["street", "end_bad"], "reeducation": ["office", "end_bad"],
}
## 자주 겹치는 소리: 재생할 때마다 음높이를 조금씩 흔듦
const JITTER := {"hover": 0.05, "confirm": 0.04, "paper": 0.07, "step": 0.05, "pen": 0.06, "disk": 0.03, "static": 0.08, "key": 0.05, "tele": 0.05, "write": 0.12}

## 게임 안 소리 전체의 크기 (타이틀 음악과 맞춤)
const GAIN := 6.0

var fx := {}           # 이름 → [AudioStream…]
var last_pick := {}    # 이름 → 마지막으로 고른 번호
var players: Array = []
var room: AudioStreamPlayer        # 지금 나오는 공간음
var room_name := ""
var layers := {}        # 공간음 위에 겹치는 "tension" 긴장음 · "heart" 심장 박동 → AudioStreamPlayer
var later := 0          # 예약한 소리의 묶음 번호 (화면이 바뀌면 남은 예약은 버림)
var bgm: AudioStreamPlayer
var bgm_name := ""
var bgm_tween: Tween

## 배경음악: 이름 → [파일, 음량 dB]. 반복 재생, 같은 곡이 이미 나오는 중이면 이어서 둡니다.
const MUSIC := {
	"title": ["bgm_title", -9.0],
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 16:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	for name in FX:
		var list := []
		for i in int(FX[name]):
			list.append(load("res://audio/fx/%s.ogg" % (name if FX[name] == 1 else "%s_%d" % [name, i + 1])))
		fx[name] = list


## 공간음: "office" 심사실 · "hall" 배급소 · "home" 집. 바뀔 때는 겹쳐 가며 넘어감
func set_room(name: String, vol_db := 0.0, fade := 1.6) -> void:
	vol_db += GAIN
	if name == room_name and room != null:
		create_tween().tween_property(room, "volume_db", vol_db, fade)
		return
	room_name = name
	if room != null:
		var old := room
		var out := create_tween()
		out.tween_property(old, "volume_db", -50.0, fade).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		out.tween_callback(old.queue_free)
	var st: AudioStreamOggVorbis = load("res://audio/fx/room_%s.ogg" % name)
	st.loop = true
	room = AudioStreamPlayer.new()
	room.stream = st
	room.volume_db = vol_db - 14.0   # 앞 소리가 사라지기 전에 들어와 빈틈이 없게
	add_child(room)
	room.play()
	create_tween().tween_property(room, "volume_db", vol_db, fade * 0.4)


## 겹침음의 세기 0~1. 0이면 서서히 사라짐
func set_layer(name: String, amount: float, fade := 2.0) -> void:
	var p: AudioStreamPlayer = layers.get(name)
	if p == null:
		if amount <= 0.0:
			return
		var st: AudioStreamOggVorbis = load("res://audio/fx/room_%s.ogg" % name)
		st.loop = true
		p = AudioStreamPlayer.new()
		p.stream = st
		p.volume_db = -50.0
		add_child(p)
		layers[name] = p
	if is_equal_approx(p.get_meta("amount", 0.0), amount):
		return
	p.set_meta("amount", amount)
	if amount > 0.0 and not p.playing:
		p.play()
	if p.has_meta("tw") and p.get_meta("tw").is_valid():
		p.get_meta("tw").kill()
	var tw := create_tween()
	p.set_meta("tw", tw)
	tw.tween_property(p, "volume_db", lerpf(-16.0, 0.0, amount) + GAIN if amount > 0.0 else -50.0, fade)
	if amount <= 0.0:
		tw.tween_callback(p.stop)


## 이야기 장면: 그림에 맞는 공간음과 소리
func scene(pic: String) -> void:
	var s: Array = SCENE.get(pic, ["home", ""])
	set_room(s[0])
	if s[1] != "":
		play_later(0.35, s[1], -5.0)


## 잠시 뒤에 재생. cancel_later()로 남은 것을 버림
func play_later(sec: float, name: String, vol_db := 0.0, pitch := 1.0) -> void:
	var id := later
	get_tree().create_timer(sec, false).timeout.connect(func():
		if id == later:
			play(name, vol_db, pitch))


func cancel_later() -> void:
	later += 1


func play_music(name: String, fade := 1.5) -> void:
	if not MUSIC.has(name) or (bgm_name == name and bgm != null and bgm.playing):
		return
	var path := "res://audio/%s.ogg" % MUSIC[name][0]
	if not ResourceLoader.exists(path):
		return
	var st = load(path)
	if st is AudioStreamOggVorbis:
		st.loop = true
	if bgm == null:
		bgm = AudioStreamPlayer.new()
		add_child(bgm)
	if bgm_tween:
		bgm_tween.kill()
	bgm_name = name
	bgm.stream = st
	bgm.volume_db = -60.0
	bgm.play()
	bgm_tween = create_tween()
	bgm_tween.tween_property(bgm, "volume_db", float(MUSIC[name][1]), fade)


func stop_music(fade := 1.0) -> void:
	if bgm == null or not bgm.playing:
		return
	bgm_name = ""
	if bgm_tween:
		bgm_tween.kill()
	bgm_tween = create_tween()
	bgm_tween.tween_property(bgm, "volume_db", -60.0, fade)
	bgm_tween.tween_callback(bgm.stop)


func _free_player() -> AudioStreamPlayer:
	for p in players:
		if not p.playing:
			return p
	return null


func play(name: String, vol_db := 0.0, pitch := 1.0) -> void:
	var list: Array = fx.get(name, [])
	var p := _free_player()
	if list.is_empty() or p == null:
		return
	var k := randi() % list.size()
	if list.size() > 1 and k == last_pick.get(name, -1):
		k = (k + 1) % list.size()
	last_pick[name] = k
	var j: float = JITTER.get(name, 0.0)
	p.stream = list[k]
	p.volume_db = vol_db + GAIN
	p.pitch_scale = pitch * randf_range(1.0 - j, 1.0 + j)
	p.play()
