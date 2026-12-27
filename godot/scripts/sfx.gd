extends Node
## 효과음 · 공간음 자동 로드.
## 소리는 모두 audio/fx/ 의 파일이며 tools/gen_sfx.py 로 만듭니다 (실제 녹음 CC0 + 계산한 울림).
## 크기는 파일을 만들 때 맞춰 두었으므로 부르는 쪽에서는 상황에 따른 가감만 합니다.

## 이름 → 가짓수. 2 이상이면 audio/fx/<이름>_1.ogg … 를 돌아가며 고름 (같은 소리 연속 방지)
const FX := {
	"key": 6, "hover": 3, "confirm": 3, "blip": 3, "beep": 1, "error": 1, "chime": 1, "mail": 1, "queue": 1,
	"paper": 4, "print": 1, "stamp": 2, "disk": 2, "pen": 3, "v_ok": 1, "v_no": 1, "v_rep": 1,
	"siren": 1, "pa": 1, "step": 2, "static": 4, "power": 1, "power_off": 1, "coin": 1,
}
## 자주 겹치는 소리: 재생할 때마다 음높이를 조금씩 흔듦
const JITTER := {"hover": 0.05, "confirm": 0.04, "paper": 0.07, "step": 0.05, "pen": 0.06, "disk": 0.03, "static": 0.08}

var fx := {}           # 이름 → [AudioStream…]
var last_pick := {}    # 이름 → 마지막으로 고른 번호
var players: Array = []
var room: AudioStreamPlayer        # 지금 나오는 공간음
var room_name := ""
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
	p.volume_db = vol_db
	p.pitch_scale = pitch * randf_range(1.0 - j, 1.0 + j)
	p.play()
