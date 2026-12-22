class_name Incident
extends Control
## 근무 중 저절로 벌어지는 일 (선택지 · 조작 없음): 화면에 뜨는 메시지와 원격 접속.
## 판정을 막지 않고, 잠시 뒤 스스로 사라짐. 문구는 한국어 원문 → UI.t 로 번역.
##   lina 집에서 온 음성 메모 · chat 옆 단말 민서 · wrong 이전 사용자에게 온 메시지 · system 단말기 알림
##   broadcast 긴급 속보 · ink 문서에 끼어든 글 · arrest 복도 · audit 감사국 원격 접속

signal finished

## 종류: [처음 나오는 날, 한 근무 기간에 나오는 최대 횟수]
const KINDS := {
	"lina": [1, 9], "system": [2, 8], "broadcast": [3, 9], "audit": [4, 7], "chat": [5, 8],
	"wrong": [5, 5], "ink": [5, 4], "arrest": [8, 6],
}
## 이야기에 맞춰 날짜가 정해진 것: 전황이 바뀐 날의 속보 · 레나가 사라지기 전날 · 끊긴 녹음
const FIXED := {1: "lina", 4: "audit", 7: "broadcast", 12: "broadcast", 15: "arrest", 20: "broadcast", 22: "lina", 26: "broadcast"}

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

const CHAT_TITLE := "민서 (옆 단말)"
const CHAT := [
	[5, "“방금 화면 깜빡였어요? 저만 그런 거면 답하지 말아 주세요.”"],
	[6, "“감독관이 오늘 세 번 지나갔어요. 세 번 다 웃었어요.”"],
	[8, "“제 말투가 요즘 이상한가요? 쓰던 단어가 자꾸 없어져서요.”"],
	[10, "“점심 같이 먹을래요? 아, 이 메시지는 지우는 게 낫겠어요.”"],
	[13, "“어제 제가 기각한 글이 오늘 다른 사람 이름으로 또 왔어요.”"],
	[17, "“04-C 자리에 원래 누가 있었죠? 아니에요. 답하지 마세요.”"],
	[21, "“제 단말기 번호가 바뀐대요. 이유는 안 적혀 있어요.”"],
	[25, "“고마웠어요. 그냥, 지금 말해 두려고요.”"],
]

const WRONG_TITLE := "받는 사람: 04-B 이전 사용자"
## 차례대로 이어지는 이야기
const WRONG := [
	[5, "“오늘도 늦어? 국 데워 놨어.”"],
	[7, "“전화가 안 되네. 회사에서는 그런 사람 없다고 하고. 장난치지 마.”"],
	[10, "“당신 짐이 왔어. 상자 하나. 컵이 깨져 있더라.”"],
	[14, "“이 번호가 아직 켜져 있네. 그럼 지금은 누가 읽고 있는 거야?”"],
	[19, "“읽고 계신 분께. 그 의자는 조금 낮춰야 편해요. 손잡이는 왼쪽에 있어요.”"],
]

const SYSTEM_TITLE := "UNITAS OS  ·  알림"
const SYSTEM := [
	[2, "키보드 점검이 끝났습니다. 자주 쓰신 단어 12개를 보고했습니다."],
	[4, "판정 전 망설임 4.2초가 저장되지 않았습니다. 기록에 추가합니다."],
	[5, "정어 사전이 업데이트되었습니다. 삭제된 단어는 알려 드릴 수 없습니다."],
	[7, "날짜 동기화 완료. 어제의 기록 17건이 바뀌었습니다."],
	[9, "가족.bmp가 백업되었습니다. 요청한 사람: 확인할 수 없음."],
	[12, "이 단말기의 이전 사용자를 삭제했습니다. 남은 항목: 1개."],
	[18, "의자 04-C의 체중 기록을 초기화했습니다."],
	[24, "휴지통에서 글 1건이 복원되었습니다. 복원한 사람: 04-B. 시각: 03:12."],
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
## 남의 커서가 옮겨 다니는 순서와, 그때마다 접속 창에 찍히는 줄 [위치, 줄]
const AUDIT := [
	[["doc", "열람: 현재 문서"], ["photo", "열람: 가족.bmp"], ["photo", "14초 동안 열람"], ["", "연결 종료. 의견 없음."]],
	[["memo", "열람: 메모.txt"], ["memo", "마지막 줄까지 읽음"], ["doc", "계속하십시오."], ["", "연결 종료."]],
	[["photo", "열람: 가족.bmp"], ["photo", "확대: 아이의 얼굴"], ["photo", "사본 저장"], ["", "연결 종료. 의견 없음."]],
	[["approve", "승인 단추 위에서 대기"], ["doc", "판독 속도 비교 중"], ["approve", "승인 단추 위에서 대기"], ["", "연결 종료."]],
	[["doc", "04-B, 화면을 보고 있습니까?"], ["doc", "답하지 않아도 됩니다. 보입니다."], ["", "연결 종료."]],
	[["memo", "열람: 메모.txt"], ["memo", "어제보다 한 줄 늘었음"], ["photo", "열람: 가족.bmp"], ["", "연결 종료. 의견 있음."]],
	[["doc", "접속자: 04-B"], ["memo", "접속 위치: 이 자리"], ["doc", "중복 접속입니다. 둘 중 하나를 종료합니다."], ["", "연결 종료."]],
]

const RED := Color("e0503f")
const SOFT := Color("d9e0cf")

var kind := ""
var variant := 0
var day := 1
var targets := {}          # 화면 위치 {doc, photo, memo, approve: Control}
var ended := false
var t := 0.0
var _phase := 0
var _text: Label
var _shown := 0
var _hold := 8.0           # 글 창이 떠 있는 시간


## 하루치 계획 (1~3개). seen: {종류: 나온 횟수} · bad: 이야기 · 안내가 있어 비워 둘 순번 · skip: 빼야 할 종류
## 돌려줌: [{at: 순번, id: 종류, done: false}]
static func plan(day_n: int, seen: Dictionary, bad: Array, quota: int, skip := []) -> Array:
	var ranges := [[2, 4], [6, 9], [11, 13]]
	var count := 1 if day_n <= 3 else (3 if day_n % 2 == 0 else 2)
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
			# 가장 덜 나온 종류 가운데 하나
			var best := 999
			var pool := []
			for k in KINDS:
				var n := int(seen.get(k, 0))
				if day_n < int(KINDS[k][0]) or n >= int(KINDS[k][1]) or k in used or k in skip:
					continue
				# 차례대로 풀리는 글은 다음 글의 날짜가 되어야 나옴
				var list: Array = {"chat": CHAT, "wrong": WRONG, "system": SYSTEM}.get(k, [])
				if not list.is_empty() and (n >= list.size() or day_n < int(list[n][0])):
					continue
				if n < best:
					best = n
					pool = []
				if n == best:
					pool.append(k)
			if pool.is_empty():
				# 다 나왔으면 되풀이해도 어색하지 않은 것으로
				pool = ["broadcast", "audit"].filter(func(k): return not k in used and day_n >= int(KINDS[k][0]))
			if pool.is_empty():
				continue
			id = pool.pick_random()
		used.append(id)
		out.append({"at": s, "id": id, "done": false})
	return out


# ================================================================ 시작 · 끝
func start(k: String, variant_n: int, day_n: int, tg: Dictionary) -> void:
	kind = k
	variant = variant_n
	day = day_n
	targets = tg
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)   # 이미 트리에 있으므로 크기도 함께 맞춤
	process_mode = Node.PROCESS_MODE_PAUSABLE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	match kind:
		"lina": _start_lina()
		"chat": _start_note(CHAT_TITLE, CHAT, Color("cfe0c4"), "beep", 1.5)
		"wrong": _start_note(WRONG_TITLE, WRONG, Color("f0e6cf"), "beep", 0.8)
		"system": _start_note(SYSTEM_TITLE, SYSTEM, SOFT, "blip", 1.0)
		"broadcast": _start_broadcast()
		"ink": _start_ink()
		"arrest": _start_arrest()
		"audit": _start_audit()


func _end() -> void:
	if ended:
		return
	ended = true
	finished.emit()
	queue_free()


## 치움 (정산 · 사건 창이 뜰 때)
func stop() -> void:
	_end()


## 판정이 내려지면 문서를 가리는 것은 치움
func on_judged() -> void:
	if kind == "ink":
		_end()


func _pick(list: Array) -> Variant:
	return list[variant % list.size()]


func _lbl(parent: Control, text: String, size: int, col: Color, l: float, t0: float, r: float, b: float, align := HORIZONTAL_ALIGNMENT_CENTER, font: Font = null) -> Label:
	var x := UI.label(parent, text, size, col, l, t0, r, b, align, font)
	x.clip_text = false
	return x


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


# ================================================================ 메시지
## 짧은 글이 담긴 창 (민서 · 이전 사용자에게 온 글 · 단말기 알림). variant = 지금까지 나온 횟수
func _start_note(title: String, list: Array, col: Color, snd: String, pitch: float) -> void:
	var pane := _side_window(UI.t(title))
	_text = _lbl(pane, UI.t(_pick(list)[1]), 15, col, 0.05, 0.06, 0.95, 0.94, HORIZONTAL_ALIGNMENT_LEFT)
	_hold = 9.0
	Sfx.play(snd, -6.0, pitch)


func _start_lina() -> void:
	var open := LINA.filter(func(x): return day >= int(x[0]))
	# 이른 것부터 차례로. 22일차에는 끊긴 녹음
	var line: String = LINA[-1][1] if day == 22 else open[variant % open.size()][1]
	var pane := _side_window(UI.t(LINA_TITLE))
	var wave := Wave.new()
	wave.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(wave, pane, 0.05, 0.08, 0.95, 0.3)
	_text = _lbl(pane, UI.t(line), 15, Color("f0e6cf"), 0.05, 0.32, 0.95, 0.95, HORIZONTAL_ALIGNMENT_LEFT)
	_text.visible_ratio = 0.0
	create_tween().tween_property(_text, "visible_ratio", 1.0, 2.2).set_delay(0.4)
	Sfx.play("beep", -8.0, 1.2)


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


func _start_arrest() -> void:
	_text = _lbl(_side_window(UI.t(ARREST_HEAD)), "", 14, SOFT, 0.05, 0.05, 0.95, 0.95, HORIZONTAL_ALIGNMENT_LEFT)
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


# ================================================================ 원격 접속
## 남의 커서가 내 화면을 돌아다니고, 무엇을 보았는지 접속 창에 한 줄씩 찍힘
func _start_audit() -> void:
	var pane := _side_window(UI.t(AUDIT_TAG))
	_text = _lbl(pane, "", 14, Color("f0b8ac"), 0.05, 0.06, 0.95, 0.95, HORIZONTAL_ALIGNMENT_LEFT, UI.F_MONO)
	_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	var cur := TextureRect.new()
	cur.texture = load("res://images/cursors/arrow.png")
	cur.modulate = Color(1.0, 0.55, 0.48)
	cur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cur)
	cur.position = Vector2(size.x + 20, size.y * 0.3)
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_interval(0.6)
	for step in _pick(AUDIT):
		var c: Control = targets.get(step[0])
		var at: Vector2 = c.get_global_rect().get_center() + Vector2(randf_range(-14, 14), randf_range(-10, 10)) if c else Vector2(size.x + 20, size.y * 0.6)
		var line: String = step[1]
		tw.tween_property(cur, "position", at, randf_range(0.8, 1.2))
		tw.tween_callback(func():
			_text.text += ("\n" if _text.text != "" else "") + "> " + UI.t(line)
			Sfx.play("hover", -4.0))
		tw.tween_interval(randf_range(1.2, 1.7))
	tw.tween_interval(0.8)
	tw.tween_callback(_fade_out)
	Sfx.play("static", -10.0)


func _process(delta: float) -> void:
	if ended:
		return
	t += delta
	match kind:
		"ink": _tick_ink()
		"arrest": _tick_arrest()
		"lina", "chat", "wrong", "system":
			if t > _hold:
				_fade_out()


# ================================================================ 그림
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
