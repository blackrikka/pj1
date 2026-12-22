class_name Incident
extends Control
## 근무 중 돌발 이벤트 (선택지 없음). 문구는 한국어 원문 → UI.t 로 번역.
## - 막는 이벤트(BLOCKING): 글과 글 사이에 화면을 차지하고, 끝나면 finished 를 보냄
##     gaze 시선 점검(움직이면 실패) · applause 기립 박수(연타) · blackout 정전(발전기 돌리기)
## - 흐르는 이벤트: 글을 읽는 동안 옆에서 벌어짐. 판정을 막지 않음
##     broadcast 속보 · ink 끼어든 글 · lina 음성 메모 · arrest 옆자리 · audit 원격 접속 · moth 나방 · rush 긴급 지정

signal finished

const BLOCKING := ["gaze", "applause", "blackout"]
## 종류: [처음 나오는 날, 한 근무 기간에 나오는 최대 횟수]
const KINDS := {
	"lina": [1, 9], "broadcast": [2, 10], "moth": [3, 3],
	"gaze": [4, 6], "blackout": [4, 5], "rush": [4, 9], "ink": [5, 4],
	"applause": [6, 6], "audit": [6, 6], "arrest": [8, 6],
}
## 이야기에 맞춰 날짜가 정해진 이벤트: 전황이 바뀐 날의 속보 · 레나가 사라지기 전날
const FIXED := {1: "lina", 7: "broadcast", 12: "broadcast", 15: "arrest", 20: "broadcast", 22: "lina", 26: "broadcast"}

const PRESS_HINT := "[%s] 또는 클릭"

const GAZE_TITLE := "시선 점검"
const GAZE_READY := "렌즈가 당신을 봅니다. 곧 손을 멈추십시오."
const GAZE_HOLD := "움직이지 마십시오."
const GAZE_LINES := ["정기 점검입니다.", "불규칙한 눈 깜빡임이 감지되었습니다.", "방금 한숨을 쉬셨습니다.", "이유는 알려 드리지 않습니다."]
const GAZE_OK := "점검 완료. 이상 없음. 이상 없음도 기록됩니다."
const GAZE_FAIL := "움직임이 감지되었습니다. 이유를 추정해 기록합니다."

const APPLAUSE_TITLE := "기립 박수"
const APPLAUSE_LINES := ["스피커에서 수호자의 말씀이 끝났습니다. 모두 일어서서 박수를 칩니다.", "승전 보도가 끝났습니다. 심사실 전체가 일어섭니다.",
	"수호자의 초상이 새로 걸렸습니다. 누군가 박수를 시작했습니다."]
const APPLAUSE_RULE := "가장 먼저 멈춘 사람이 기록됩니다."
const APPLAUSE_OK := "다른 자리에서 박수가 먼저 멎었습니다. 모두 그쪽을 보지 않으려 애씁니다."
const APPLAUSE_FAIL := "가장 먼저 멈춘 사람: 04-B. 옆자리의 박수 소리가 조금 더 커집니다."

const BLACKOUT_LINES := ["모든 화면이 한꺼번에 꺼집니다. 렌즈의 붉은 불만 남습니다.", "환풍기가 멎습니다. 옆자리의 숨소리가 들립니다.",
	"어둠 속에서 누군가 짧게 웃었습니다. 곧 조용해집니다.", "전기가 나갔습니다. 렌즈는 다른 전기를 씁니다."]
const BLACKOUT_RULE := "비상 발전기를 돌리십시오."
const BLACKOUT_OK := "전력 복구. 꺼져 있던 동안의 기록은 남아 있습니다."

const BROADCAST_HEAD := "긴급 속보"
const BROADCASTS := [
	"%s 전선에서 대승. 적은 어제보다 두 배 많았고, 어제는 없었습니다.",
	"%s의 방송은 모두 거짓입니다. 듣지 않은 시민은 신고할 필요가 없습니다.",
	"배급 빵의 무게가 늘었습니다. 지난달의 무게는 정정되었습니다.",
	"오늘 밤 하늘의 불빛은 별입니다. %s의 비행기가 아닙니다.",
	"구역 4의 공기는 역대 가장 맑습니다. 창문은 열지 마십시오.",
	"전쟁 채권을 산 어린이에게 박수를 보냅니다. 사지 않은 어린이의 이름은 내일 발표합니다.",
]
const BROADCAST_FLIP := "연방은 %s과 전쟁 중입니다. 언제나 그랬습니다. 다르게 기억하는 시민은 가까운 창구에서 정정받으십시오."

const LINA_TITLE := "음성 메모  ·  집"
## [며칠부터, 내용]
const LINA := [
	[1, "“아빠, 나 필터 숫자 읽을 줄 알아. 초록색이면 좋은 거지?”"],
	[2, "“오늘 창문에 새가 앉았어. 진짜 새. 금방 갔어.”"],
	[4, "“옆집 언니가 이제 안 놀아 준대. 아빠 일 때문이래.”"],
	[5, "“저녁 안 먹고 기다릴게. 아니다, 조금만 먹을게.”"],
	[8, "“나 오늘 기침 세 번밖에 안 했어. 세어 봤어.”"],
	[11, "“집 벽에서 웅 하는 소리가 나. 아빠도 들려?”"],
	[14, "“관찰 공책에 쓸 게 없어서 구름 그렸어. 그래도 되지?”"],
	[18, "“아빠, 사람이 없어지면 의자는 누가 가져가?”"],
	[22, "(기침 소리. 그리고 녹음이 끊깁니다.)"],
]

const ARREST_HEAD := "복도"
## [처음 날, 마지막 날, 줄들]
const ARREST := [
	[15, 15, ["군홧발 소리가 복도를 지나옵니다.", "04-C 앞에서 멈춥니다.", "“오스트로바 씨. 잠깐이면 됩니다.”", "보온병이 바닥을 구르는 소리. 그리고 타자 소리가 다시 이어집니다."]],
	[8, 30, ["군홧발 소리가 복도를 지나옵니다.", "당신의 등 뒤에서 멈춥니다.", "……", "다시 멀어집니다. 당신은 숨을 쉬지 않고 있었습니다."]],
	[8, 30, ["두 줄 뒤에서 의자가 넘어집니다.", "아무도 돌아보지 않습니다.", "의자를 다시 세우는 소리가 들립니다. 앉는 소리는 들리지 않습니다."]],
	[10, 30, ["누군가 복도에서 자기 이름을 크게 외칩니다.", "한 번 더. 이번에는 더 멀리서.", "당신은 그 이름을 적지 않았습니다."]],
	[17, 30, ["문이 열리고, 빈 상자를 든 사람이 들어옵니다.", "04-E의 서랍이 비워집니다. 달력, 컵, 아이 사진.", "상자가 나갑니다. 새 이름표가 붙습니다."]],
]

const INK_LINES := [
	"이 글은 3초 뒤에 사라집니다.\n\n당신이 지운 글을 우리는 전부 베껴 두었습니다.",
	"렌즈는 화면을 보지 못합니다. 당신의 얼굴만 봅니다.\n\n그러니 표정만 조심하세요.",
	"4-1-8. 숫자를 기억하지 마세요.\n\n누가 물으면, 숫자는 없었습니다.",
	"04-B에는 당신보다 먼저 앉은 사람이 있었습니다.\n\n그 사람도 이 글을 읽었습니다.",
]

const AUDIT_TAG := "감사국 · 원격 접속"
const RUSH_HEAD := "긴급 지정 문서"
const RUSH_BODY := "시간 안에 정확히 판정하면 수당이 붙습니다."
const RUSH_LATE := "시간이 지났습니다. 다른 단말기가 처리했습니다."
const RUSH_OK := "긴급 문서 처리 완료"

const RED := Color("e0503f")
const AMBER := Color("dbb66d")
const SOFT := Color("d9e0cf")

var kind := ""
var variant := 0
var day := 1
var targets := {}          # 이벤트가 쓰는 화면 위치 {doc, photo, memo, approve: Control}
var success := true
var ended := false
var t := 0.0
var _phase := 0
var _power := 0.0
var _last_mouse := Vector2.ZERO
var _moved := 0.0
var _title: Label
var _text: Label
var _hint: Label
var _bar: ColorRect
var _dark: ColorRect
var _sprite: Control
var _shown := 0


static func is_blocking(k: String) -> bool:
	return k in BLOCKING


## 하루치 계획. seen: {종류: 나온 횟수} · bad: 이야기 · 안내가 있어 비워 둘 순번
## 하루 1~3개. 돌려줌: [{at: 순번, id: 종류, done: false}]
static func plan(day_n: int, seen: Dictionary, bad: Array, quota: int) -> Array:
	var ranges := [[2, 4], [6, 9], [11, 13]]
	var count := 1 if day_n <= 3 else (3 if day_n >= 6 and day_n % 4 == 0 else 2)
	if day_n <= 3:
		ranges = [[6, 9]]
	ranges.shuffle()
	var slots := []
	for r in ranges:
		var free := []
		for i in range(r[0], r[1] + 1):
			if not i in bad and i % 5 != 0 and i < quota:
				free.append(i)
		if not free.is_empty() and slots.size() < count:
			slots.append(free.pick_random())
	slots.sort()
	var used := []
	var out := []
	for s in slots:
		var id := ""
		if FIXED.has(day_n) and not FIXED[day_n] in used:
			id = FIXED[day_n]
		else:
			# 가장 덜 나온 종류 가운데 하나. 막는 이벤트는 하루 한 번까지
			var best := 999
			var pool := []
			for k in KINDS:
				var n := int(seen.get(k, 0))
				if day_n < int(KINDS[k][0]) or n >= int(KINDS[k][1]) or k in used:
					continue
				if is_blocking(k) and used.any(func(u): return is_blocking(u)):
					continue
				if n < best:
					best = n
					pool = []
				if n == best:
					pool.append(k)
			if pool.is_empty():
				# 다 나왔으면 되풀이해도 어색하지 않은 것으로
				pool = ["broadcast", "rush", "audit"].filter(func(k): return not k in used)
			id = pool.pick_random()
		used.append(id)
		out.append({"at": s, "id": id, "done": false})
	return out


# ================================================================ 시작
func start(k: String, variant_n: int, day_n: int, tg: Dictionary) -> void:
	kind = k
	variant = variant_n
	day = day_n
	targets = tg
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)   # 이미 트리에 있으므로 크기도 함께 맞춤
	process_mode = Node.PROCESS_MODE_PAUSABLE
	mouse_filter = Control.MOUSE_FILTER_STOP if is_blocking(kind) else Control.MOUSE_FILTER_IGNORE
	match kind:
		"gaze": _start_gaze()
		"applause": _start_applause()
		"blackout": _start_blackout()
		"broadcast": _start_broadcast()
		"ink": _start_ink()
		"lina": _start_lina()
		"arrest": _start_arrest()
		"audit": _start_audit()
		"moth": _start_moth()
		"rush": _start_rush()


func _end() -> void:
	if ended:
		return
	ended = true
	finished.emit()
	queue_free()


## 다음 글로 넘어가기 전에 치움 (정산 · 사건 창이 뜰 때)
func stop() -> void:
	_end()


## 판정이 내려졌을 때: 문서를 가리는 것 · 문서에 딸린 것을 정리. 긴급 문서를 제때 맞혔으면 true
func on_judged(correct: bool) -> bool:
	if ended:
		return false
	if kind == "rush":
		var ok := _phase == 0 and correct
		_end()
		return ok
	if kind == "ink":
		_end()
	return false


func _pick(list: Array) -> Variant:
	return list[variant % list.size()]


func _lbl(parent: Control, text: String, size: int, col: Color, l: float, t0: float, r: float, b: float, align := HORIZONTAL_ALIGNMENT_CENTER, font: Font = null) -> Label:
	var x := UI.label(parent, text, size, col, l, t0, r, b, align, font)
	x.clip_text = false
	return x


func _veil(alpha: float) -> ColorRect:
	var c := ColorRect.new()
	c.color = Color(0.012, 0.02, 0.016, alpha)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(c, self, 0, 0, 1, 1)
	return c


func _gauge(l: float, t0: float, r: float, b: float, col: Color, parent: Control = self) -> void:
	var bg := UI.inset(parent, l, t0, r, b, Color("141a15"))
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar = ColorRect.new()
	_bar.color = col
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(_bar, bg, 0, 0, 0, 1)
	_bar.offset_left = 3
	_bar.offset_top = 3
	_bar.offset_bottom = -3


func _press_hint() -> String:
	return UI.t(PRESS_HINT) % Settings.key_name("skip")


# ================================================================ 막는 이벤트
func _start_gaze() -> void:
	_dark = _veil(0.86)
	_sprite = Eye.new()
	_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(_sprite, self, 0.5, 0.33, 0.5, 0.33)
	_title = _lbl(self, UI.t(GAZE_TITLE), 26, Color("f1e9dc"), 0.1, 0.5, 0.9, 0.57, HORIZONTAL_ALIGNMENT_CENTER, UI.F_PIXEL_B)
	_text = _lbl(self, UI.t(_pick(GAZE_LINES)) + "\n" + UI.t(GAZE_READY), 16, SOFT, 0.15, 0.58, 0.85, 0.69)
	_gauge(0.36, 0.72, 0.64, 0.745, RED)
	Sfx.play("siren", -8.0, 0.8)
	Crt.glitch_burst(0.4, 0.25, false)


func _tick_gaze(delta: float) -> void:
	var m := get_viewport().get_mouse_position()
	if _phase == 0:
		if t > 2.4:
			_phase = 1
			t = 0.0
			_moved = 0.0
			_text.text = UI.t(GAZE_HOLD)
			_text.add_theme_color_override("font_color", RED)
			_text.add_theme_font_size_override("font_size", 20)
			Sfx.play("beep", -8.0, 0.6)
	elif _phase == 1:
		_moved += m.distance_to(_last_mouse)
		_bar.anchor_right = clampf(t / 3.6, 0.0, 1.0)
		(_sprite as Eye).stare = true
		if _moved > 14.0:
			_gaze_fail()
		elif t > 3.6:
			_phase = 2
			t = 0.0
			success = true
			_text.text = UI.t(GAZE_OK)
			_text.add_theme_color_override("font_color", Color("a7cf82"))
			_text.add_theme_font_size_override("font_size", 16)
			Sfx.play("chime", -10.0)
	elif t > 2.0:
		_end()
	_last_mouse = m


func _gaze_fail() -> void:
	_phase = 2
	t = 0.0
	success = false
	_text.text = UI.t(GAZE_FAIL)
	_text.add_theme_font_size_override("font_size", 16)
	Sfx.play("error", -4.0)
	Crt.glitch_burst(0.6, 0.3)


func _start_applause() -> void:
	_dark = _veil(0.84)
	_sprite = Hands.new()
	_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(_sprite, self, 0.5, 0.33, 0.5, 0.33)
	_title = _lbl(self, UI.t(APPLAUSE_TITLE), 26, Color("f1e9dc"), 0.1, 0.47, 0.9, 0.54, HORIZONTAL_ALIGNMENT_CENTER, UI.F_PIXEL_B)
	_text = _lbl(self, UI.t(_pick(APPLAUSE_LINES)) + "\n" + UI.t(APPLAUSE_RULE), 16, SOFT, 0.12, 0.55, 0.88, 0.67)
	_gauge(0.36, 0.7, 0.64, 0.73, AMBER)
	_hint = _lbl(self, _press_hint(), 15, AMBER, 0.2, 0.745, 0.8, 0.8, HORIZONTAL_ALIGNMENT_CENTER, UI.F_PIXEL_B)
	Sfx.play("chime", -8.0, 0.8)


func _tick_applause(delta: float) -> void:
	if _phase == 0:
		if _power < 1.0:
			_power = maxf(0.0, _power - 0.1 * delta)
		_bar.anchor_right = _power
		_hint.modulate.a = 0.55 + 0.45 * sin(t * 8.0)
		# 심사실의 박수 소리
		if int(t * 9.0) != _shown:
			_shown = int(t * 9.0)
			Sfx.play("key", -20.0, randf_range(0.5, 0.8))
		if _power >= 1.0 or t > 9.0:
			success = _power >= 1.0
			_phase = 1
			t = 0.0
			_hint.visible = false
			_text.text = UI.t(APPLAUSE_OK) if success else UI.t(APPLAUSE_FAIL)
			_text.add_theme_color_override("font_color", SOFT if success else RED)
			Sfx.play("chime" if success else "error", -8.0)
	elif t > 2.8:
		_end()


func _start_blackout() -> void:
	_dark = _veil(0.0)
	_sprite = LensDot.new()
	_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(_sprite, self, 0.91, 0.9725, 0.91, 0.9725)
	_text = _lbl(self, UI.t(_pick(BLACKOUT_LINES)), 17, Color("b9c2b4"), 0.12, 0.38, 0.88, 0.5)
	_text.modulate.a = 0.0
	_title = _lbl(self, UI.t(BLACKOUT_RULE), 16, AMBER, 0.12, 0.53, 0.88, 0.59, HORIZONTAL_ALIGNMENT_CENTER, UI.F_PIXEL_B)
	_title.modulate.a = 0.0
	_gauge(0.38, 0.61, 0.62, 0.635, AMBER)
	_bar.get_parent().modulate.a = 0.0
	_hint = _lbl(self, _press_hint(), 15, AMBER, 0.2, 0.65, 0.8, 0.7, HORIZONTAL_ALIGNMENT_CENTER, UI.F_PIXEL_B)
	_hint.modulate.a = 0.0
	Sfx.play("stamp", -6.0, 0.5)
	Crt.glitch_burst(0.7, 0.3)
	var tw := create_tween()
	tw.tween_property(_dark, "color:a", 0.975, 0.18)
	tw.tween_interval(0.5)
	tw.tween_property(_text, "modulate:a", 1.0, 0.6)
	tw.tween_interval(0.9)
	tw.tween_property(_title, "modulate:a", 1.0, 0.3)
	tw.parallel().tween_property(_bar.get_parent(), "modulate:a", 1.0, 0.3)
	tw.parallel().tween_property(_hint, "modulate:a", 1.0, 0.3)
	tw.tween_callback(func(): _phase = 1)


func _tick_blackout(delta: float) -> void:
	if _phase == 1:
		_power = minf(1.0, _power + 0.05 * delta)   # 누르지 않아도 비상 전원이 천천히 들어옴 (막히지 않게)
		_bar.anchor_right = _power
		_dark.color.a = 0.975 - 0.3 * _power
		if _power >= 1.0:
			_phase = 2
			t = 0.0
			_text.text = UI.t(BLACKOUT_OK)
			for n in [_title, _hint, _bar.get_parent()]:
				n.visible = false
			Sfx.play("confirm", -2.0, 0.7)
			create_tween().tween_property(_dark, "color:a", 0.55, 0.5)
	elif _phase == 2 and t > 2.0:
		_end()


func _press() -> void:
	if kind == "applause" and _phase == 0:
		_power = minf(1.0, _power + 0.085)
		(_sprite as Hands).clap()
		Sfx.play("key", -8.0, randf_range(0.6, 0.75))
	elif kind == "blackout" and _phase == 1:
		_power = minf(1.0, _power + 0.1)
		Sfx.play("stamp", -16.0, 0.7 + _power * 0.5)
	elif kind == "gaze" and _phase == 1:
		_gaze_fail()


func _gui_input(event: InputEvent) -> void:
	if is_blocking(kind) and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_press()
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if not is_blocking(kind) or ended:
		return
	var ke := event as InputEventKey
	if ke == null or not ke.pressed:
		return
	get_viewport().set_input_as_handled()   # 막는 이벤트 동안에는 판정 · 메일 키가 뒤로 새지 않게
	if ke.echo:
		return
	if kind == "gaze" or Settings.is_key(ke, "skip") or ke.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		_press()


# ================================================================ 흐르는 이벤트
## 오른쪽 아래(판정기록 창 위)의 작은 창: 읽는 글을 가리지 않음
func _side_window(title: String) -> Control:
	var w := UI.window(self, 0.676, 0.70, 0.976, 0.925, title)
	var pane := UI.inset(w[1], 0, 0, 1, 1, Color("0f1511"))
	pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25)
	return pane


func _fade_out() -> void:
	if _phase >= 90:
		return
	_phase = 90
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.4)
	tw.tween_callback(_end)


func _start_broadcast() -> void:
	var enemy: String = UI.t(World.ENEMY_NAME[World.enemy(day)])
	var line: String = UI.t(BROADCAST_FLIP) if day in World.WAR_FLIPS else UI.t(_pick(BROADCASTS))
	if line.contains("%s"):
		line = line % enemy
	var band := ColorRect.new()
	band.color = Color(0.5, 0.1, 0.075, 0.96)
	band.clip_contents = true
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(band, self, 0, 0, 1, 0.052)
	_text = UI.make_label(line, 17, Color("ffece4"), UI.F_PIXEL_B)
	_text.autowrap_mode = TextServer.AUTOWRAP_OFF
	band.add_child(_text)
	var head := ColorRect.new()
	head.color = Color("ffece4")
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(head, band, 0, 0, 0.13, 1)
	_lbl(head, UI.t(BROADCAST_HEAD), 15, Color("7a1a12"), 0, 0, 1, 1, HORIZONTAL_ALIGNMENT_CENTER, UI.F_PIXEL_B)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.2)
	Sfx.play("siren", -6.0)
	_place_ticker.call_deferred(band)


func _place_ticker(band: Control) -> void:
	_text.reset_size()
	var w := _text.get_minimum_size().x
	_text.position = Vector2(band.size.x, (band.size.y - _text.get_minimum_size().y) / 2.0)
	var stop_x := band.size.x * 0.13 - w - 20.0
	var tw := create_tween()
	tw.tween_property(_text, "position:x", stop_x, (band.size.x - stop_x) / 175.0)
	tw.tween_callback(_fade_out)


func _start_ink() -> void:
	var doc: Control = targets.get("doc")
	var r: Rect2 = doc.get_global_rect() if doc else Rect2(120, 260, 700, 250)
	var p := ColorRect.new()
	p.color = Color(0.03, 0.05, 0.04, 0.97)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	p.position = r.position
	p.size = r.size
	_text = _lbl(p, UI.t(_pick(INK_LINES)), 16, Color("a7cf82"), 0.06, 0.05, 0.94, 0.95, HORIZONTAL_ALIGNMENT_LEFT, UI.F_MONO)
	_text.visible_characters = 0
	Crt.glitch_burst(0.8, 0.35)


func _tick_ink() -> void:
	var n := int(t * 34.0)
	if n < _text.text.length():
		_text.visible_characters = n
		if n - _shown >= 3:
			_shown = n
			Sfx.play("key", -16.0, randf_range(0.6, 0.8))
	elif _phase == 0:
		_text.visible_characters = -1
		_phase = 1
		t = 100.0
	elif _phase == 1 and t > 103.2:
		_phase = 2
		Crt.glitch_burst(0.8, 0.3)
		_end()


func _start_lina() -> void:
	var line := ""
	var open := LINA.filter(func(x): return day >= int(x[0]))
	# 이른 것부터 차례로 (variant = 지금까지 나온 횟수). 22일차에는 끊긴 녹음
	line = LINA[-1][1] if day == 22 else open[variant % open.size()][1]
	var pane := _side_window(UI.t(LINA_TITLE))
	_sprite = Wave.new()
	_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(_sprite, pane, 0.05, 0.08, 0.95, 0.3)
	_text = _lbl(pane, UI.t(line), 15, Color("f0e6cf"), 0.05, 0.32, 0.95, 0.95, HORIZONTAL_ALIGNMENT_LEFT)
	_text.visible_ratio = 0.0
	create_tween().tween_property(_text, "visible_ratio", 1.0, 2.2).set_delay(0.4)
	Sfx.play("beep", -8.0, 1.2)


func _start_arrest() -> void:
	_sprite = _side_window(UI.t(ARREST_HEAD))
	_text = _lbl(_sprite, "", 14, SOFT, 0.05, 0.05, 0.95, 0.95, HORIZONTAL_ALIGNMENT_LEFT)
	_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP


func _arrest_lines() -> Array:
	if day == 15:
		return ARREST[0][2]
	var open := ARREST.slice(1).filter(func(x): return day >= int(x[0]) and day <= int(x[1]))
	return open[variant % open.size()][2]


func _tick_arrest() -> void:
	var lines := _arrest_lines()
	var n := mini(int(t / 2.1) + 1, lines.size())
	if n != _shown:
		_shown = n
		var parts := []
		for i in n:
			parts.append(UI.t(lines[i]))
		_text.text = "\n".join(parts)
		Sfx.play("stamp", -14.0, 0.55)
		get_tree().create_timer(0.4, false).timeout.connect(func(): Sfx.play("stamp", -16.0, 0.5))
	if t > 2.1 * lines.size() + 2.6:
		_fade_out()


func _start_audit() -> void:
	_sprite = TextureRect.new()
	(_sprite as TextureRect).texture = load("res://images/cursors/arrow.png")
	_sprite.modulate = Color(1.0, 0.55, 0.48)
	_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sprite)
	var tag := PanelContainer.new()
	var sb := UI.box(Color(0.45, 0.1, 0.07, 0.95))
	sb.set_content_margin_all(4)
	tag.add_theme_stylebox_override("panel", sb)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UI.make_label(UI.t(AUDIT_TAG), 12, Color("ffe3dc"), UI.F_PIXEL)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	tag.add_child(l)
	_sprite.add_child(tag)
	tag.position = Vector2(24, 22)
	# 남의 커서가 내 책상 위를 돌아다님: 문서 → 사진 · 메모 → 승인 단추 위에서 망설이다 나감
	var order: Array = [["doc", "photo", "approve"], ["memo", "doc", "memo"], ["photo", "photo", "doc"], ["approve", "doc", "approve"], ["doc", "memo", "photo"]][variant % 5]
	_sprite.position = Vector2(size.x + 20, size.y * 0.3)
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	for k in order:
		var c: Control = targets.get(k)
		var at: Vector2 = c.get_global_rect().get_center() if c else size * 0.5
		at += Vector2(randf_range(-14, 14), randf_range(-10, 10))
		tw.tween_property(_sprite, "position", at, randf_range(0.9, 1.4))
		tw.tween_callback(func(): Sfx.play("hover", -6.0))
		tw.tween_interval(randf_range(0.8, 1.5))
	tw.tween_property(_sprite, "position", Vector2(size.x + 20, size.y * 0.6), 1.0)
	tw.tween_callback(_end)
	Sfx.play("static", -10.0)


func _start_moth() -> void:
	var doc: Control = targets.get("doc")
	var r: Rect2 = doc.get_global_rect() if doc else Rect2(120, 260, 700, 250)
	_sprite = Moth.new()
	_sprite.size = Vector2(52, 44)
	_sprite.mouse_filter = Control.MOUSE_FILTER_STOP
	_sprite.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_child(_sprite)
	_sprite.position = Vector2(r.end.x + 60, -50)
	_sprite.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and _phase < 2:
			_moth_leave())
	var land := Vector2(r.position.x + r.size.x * randf_range(0.55, 0.8), r.position.y + r.size.y * randf_range(0.45, 0.7))
	var tw := create_tween()
	tw.tween_property(_sprite, "position", land, 1.8).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func():
		(_sprite as Moth).flying = false
		_phase = maxi(_phase, 1)
		Sfx.play("hover", -4.0))
	tw.tween_interval(1.2)
	for i in 4:
		tw.tween_property(_sprite, "position", Vector2(randf_range(-22, 22), randf_range(-14, 8)), 0.5).as_relative()
		tw.tween_interval(randf_range(0.8, 1.6))
	tw.tween_callback(_moth_leave)
	set_meta("tw", tw)


func _moth_leave() -> void:
	if _phase >= 2:
		return
	_phase = 2
	(get_meta("tw") as Tween).kill()
	(_sprite as Moth).flying = true
	_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Sfx.play("hover", -2.0, 1.4)
	var tw := create_tween()
	# 유일하게 불이 켜진 곳, 렌즈 쪽으로
	tw.tween_property(_sprite, "position", Vector2(size.x * 0.91 - 26, size.y * 0.9725 - 22), 1.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(self, "modulate:a", 0.0, 0.4)
	tw.tween_callback(_end)


const RUSH_SECONDS := 25.0


func _start_rush() -> void:
	var pane := _side_window(UI.t(RUSH_HEAD))
	_text = _lbl(pane, UI.t(RUSH_BODY), 15, Color("ffe0d6"), 0.05, 0.05, 0.95, 0.62, HORIZONTAL_ALIGNMENT_LEFT)
	_gauge(0.05, 0.68, 0.95, 0.88, RED, pane)
	_bar.anchor_right = 1.0
	Sfx.play("siren", -10.0, 1.2)


func _tick_rush() -> void:
	if _phase != 0:
		return
	var left := 1.0 - t / RUSH_SECONDS
	_bar.anchor_right = clampf(left, 0.0, 1.0)
	if left < 0.3 and int(t * 2.0) != _shown:
		_shown = int(t * 2.0)
		Sfx.play("beep", -16.0, 0.9)
	if left <= 0.0:
		_phase = 1
		_text.text = UI.t(RUSH_LATE)
		Sfx.play("error", -10.0)
		var tw := create_tween()
		tw.tween_interval(2.2)
		tw.tween_callback(_fade_out)


func _process(delta: float) -> void:
	if ended:
		return
	t += delta
	match kind:
		"gaze": _tick_gaze(delta)
		"applause": _tick_applause(delta)
		"blackout": _tick_blackout(delta)
		"ink": _tick_ink()
		"arrest": _tick_arrest()
		"rush": _tick_rush()
		"lina":
			if t > 8.0:
				_fade_out()


# ================================================================ 그림
class Eye extends Control:
	var stare := false
	var t := 0.0
	func _process(d: float) -> void:
		t += d
		queue_redraw()
	func _draw() -> void:
		var open := 1.0 if stare else (0.15 if fmod(t, 2.0) < 0.12 else 1.0)
		var pts := PackedVector2Array()
		for i in 33:
			var a := TAU * i / 32.0
			pts.append(Vector2(cos(a) * 120.0, sin(a) * absf(sin(a)) * 62.0 * open))
		draw_colored_polygon(pts, Color("120b0a"))
		draw_polyline(pts, Color("e0503f"), 4.0)
		if open > 0.5:
			var look := Vector2.ZERO if stare else Vector2(sin(t * 1.7) * 34.0, 0)
			draw_circle(look, 34.0, Color("8f2a20"))
			draw_circle(look, 17.0, Color("120b0a"))
			draw_rect(Rect2(look + Vector2(-14, -16), Vector2(8, 8)), Color("ffd9cf"))


class Hands extends Control:
	## 손바닥을 마주한 두 손 (엄지가 안쪽). 왼손은 좌우로 뒤집어 그림
	const HAND := ["........11.......", ".....11122111....", "....1221221221...", "....122122122111.", "....1221221221221", "....1221221221221", "....1221221221221", ".11.1221221221221", "12211222222222221", "12221222222222221", ".1222222222222221", "..122222222222221", "...12222222222221", "....122222222221.", ".....1222222221..", ".....1222222221..", ".....1111111111.."]
	var gap := 30.0
	func clap() -> void:
		gap = 0.0
	func _process(d: float) -> void:
		gap = move_toward(gap, 30.0, d * 190.0)
		queue_redraw()
	func _draw() -> void:
		var px := 8.0
		for side in [-1, 1]:
			for y in HAND.size():
				for x in 17:
					var c: String = HAND[y][x]
					if c == ".":
						continue
					var cx: float = (gap + x * px) * side - (px if side < 0 else 0.0)
					draw_rect(Rect2(Vector2(cx, (y - 8.5) * px), Vector2(px, px)), Color("3a362c") if c == "1" else Color("d8d2be"))


class LensDot extends Control:
	var t := 0.0
	func _process(d: float) -> void:
		t += d
		queue_redraw()
	func _draw() -> void:
		var k := 0.75 + 0.25 * sin(t * 2.2)
		draw_circle(Vector2.ZERO, 30.0, Color(0.88, 0.25, 0.18, 0.10 * k))
		draw_circle(Vector2.ZERO, 16.0, Color(0.88, 0.25, 0.18, 0.22 * k))
		draw_circle(Vector2.ZERO, 6.0, Color(1.0, 0.36, 0.28, k))


class Wave extends Control:
	var t := 0.0
	func _process(d: float) -> void:
		t += d
		queue_redraw()
	func _draw() -> void:
		var n := int(size.x / 6.0)
		for i in n:
			var h := absf(sin(i * 0.9 + t * 7.0) * sin(i * 0.23 + t * 2.1)) * size.y * 0.9 * clampf(3.2 - t * 0.5, 0.06, 1.0) + 2.0
			h = minf(h, size.y)
			draw_rect(Rect2(i * 6.0, (size.y - h) / 2.0, 3.0, h), Color("c9a96b"))


class Moth extends Control:
	const OPEN := ["..aa.......aa..", ".abba.....abba.", ".abcba.k.abcba.", "..abbbkkkbbba..", "...abbkkkbba...", "....aakkkaa....", "...ab.kkk.ba...", "...aa..k..aa..."]
	const SHUT := [".......k.......", "......k.k......", ".....aakaa.....", "....abkkkba....", "....abkkkba....", "...abbkkkbba...", "...abc.k.cba...", "...aa.....aa..."]
	const COL := {"a": Color("5b5140"), "b": Color("a8997a"), "c": Color("d9caa3"), "k": Color("2b261d")}
	var flying := true
	var t := 0.0
	func _process(d: float) -> void:
		t += d
		queue_redraw()
	func _draw() -> void:
		var up := int(t * 14.0) % 2 == 0 if flying else fmod(t, 1.9) < 0.12
		var rows: Array = OPEN if (up == flying) else SHUT
		if not flying:
			rows = SHUT if up else OPEN
		var px := 3.4
		for y in rows.size():
			for x in 15:
				var c: String = rows[y][x]
				if COL.has(c):
					draw_rect(Rect2(Vector2(x, y) * px + Vector2(0, 8), Vector2(px, px)), COL[c])
