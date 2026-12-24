extends Control
## 상점용 키아트: 게임의 창 · 글꼴 · 사진 · 브라운관 효과로 그대로 그림 (내보내기에서 제외).
## 16:9  godot --path . --resolution 1920x1080 res://tools/keyart.tscn -- <저장할 png>
## 1:1   godot --path . --resolution 1080x1080 res://tools/keyart.tscn -- <저장할 png>

const NAVY := Color("11161e")
const GOLD := Color("d9a84e")
const GOLD_B := Color("f1d393")
const COOL := Color("7fa3c2")
const RED := Color("a8322a")
var sq := false


func _ready() -> void:
	Loc.set_language("ko", false)
	theme = UI.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	sq = size.y > size.x * 0.8
	_build()
	# 게임과 같은 브라운관 질감. 작은 썸네일에서도 읽히도록 휘어짐과 어두운 모서리만 줄임
	Crt.auto_freq = 0
	Crt.set_context("cinematic")
	var look := {"curvature": 0.03, "aberration": 0.9, "scan_strength": 0.16, "mask_strength": 0.14, "noise_strength": 0.02, "vignette_strength": 0.5, "wobble_amount": 0.0}
	for k in look:
		Crt.mat.set_shader_parameter(k, look[k])
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	get_tree().quit()


func at(c: Control, parent: Control, r: Rect2) -> Control:
	UI.place(c, parent, 0, 0, 0, 0)
	c.position = r.position
	c.size = r.size
	return c


func win(r: Rect2, title: String) -> Array:
	var w := UI.window(self, r.position.x / size.x, r.position.y / size.y, r.end.x / size.x, r.end.y / size.y, title)
	UI.window_controls(w, func(): pass, func(): pass)
	return w


func text(parent: Control, s: String, px: int, col: Color, pos: Vector2, font: Font) -> Label:
	var l := UI.make_label(s, px, col, font)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	parent.add_child(l)
	l.position = pos
	return l


func picture(parent: Control, path: String) -> void:
	var t := TextureRect.new()
	t.texture = load(path)
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.clip_contents = true
	UI.place(t, parent, 0, 0, 1, 1)


func photo_win(r: Rect2, title: String, path: String) -> void:
	picture(UI.inset(win(r, title)[1], 0, 0, 1, 1), path)


func bar(parent: Control, r: Rect2) -> void:
	var c := ColorRect.new()
	c.color = Color("191b18")
	at(c, parent, r)


## 시민의 손글씨: 줄마다 [글, 지운 곳 …]. 지운 곳은 [시작 x, 너비]
func letter(r: Rect2, title: String, head: String, lines: Array, stamp: String, stamp_at: Vector2) -> void:
	var w := win(r, title)
	var p := UI.panel(w[1], 0, 0, 1, 1, UI.box(UI.C_PAPER))
	p.clip_contents = true
	UI.panel(p, 0, 0, 1, 0, UI.box(UI.C_PAPER_TOP)).offset_bottom = 30
	text(p, head, 14, Color("465044"), Vector2(14, 7), UI.F_PIXEL)
	var y := 44.0
	for ln in lines:
		var rule := ColorRect.new()
		rule.color = Color(0.35, 0.45, 0.6, 0.22)
		at(rule, p, Rect2(0, y + 32, r.size.x, 1))
		text(p, ln[0], 29, Color("26386b"), Vector2(34, y - 2), UI.F_HAND)
		for b in ln.slice(1):
			bar(p, Rect2(34 + b[0], y - 3, b[1], 31))
		y += 37
	var m := ColorRect.new()
	m.color = Color(0.8, 0.25, 0.2, 0.4)
	at(m, p, Rect2(24, 30, 1, r.size.y))
	var st := Panel.new()
	st.add_theme_stylebox_override("panel", UI.box(Color(0, 0, 0, 0), Color(RED, 0.92), 5, 4))
	at(st, p, Rect2(stamp_at, Vector2(126, 62)))
	st.rotation_degrees = -9
	UI.label(st, stamp, 36, Color(RED, 0.95), 0, 0, 1, 1, HORIZONTAL_ALIGNMENT_CENTER, UI.F_PIXEL_B)


## 수호자의 눈 (타이틀 화면의 문양). 여기서는 정면을 봄
func emblem(parent: Control, c: Vector2, k: float) -> void:
	for i in 3:
		var s := (188.0 - i * 40.0) * k
		var p := Panel.new()
		p.add_theme_stylebox_override("panel", UI.box(Color(0.1, 0.16, 0.22, 0.25), Color(COOL, 0.6 - i * 0.12), 3 if i == 0 else 2))
		at(p, parent, Rect2(c - Vector2(s, s) / 2, Vector2(s, s)))
		p.pivot_offset = Vector2(s, s) / 2
		p.rotation_degrees = [45.0, 62.0, 28.0][i]
	for spec in [[Vector2(220, 104), Color(0.04, 0.06, 0.09, 0.96), 4, 52], [Vector2(78, 78), Color("0a0e14"), 5, 39]]:
		var e := Panel.new()
		e.add_theme_stylebox_override("panel", UI.box(spec[1], GOLD_B, spec[2], int(spec[3] * k)))
		at(e, parent, Rect2(c - spec[0] * k / 2, spec[0] * k))
	var dot := Panel.new()
	dot.add_theme_stylebox_override("panel", UI.box(GOLD_B, Color(0, 0, 0, 0), 0, 40))
	at(dot, parent, Rect2(c - Vector2(16, 16) * k, Vector2(32, 32) * k))


func logo(parent: Control, s: String, px: int, y: float) -> void:
	var l := UI.make_label(s, px, GOLD_B, UI.F_PIXEL_B)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_shadow_color", Color(0.95, 0.7, 0.3, 0.3))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 0)
	l.add_theme_constant_override("shadow_outline_size", int(px * 0.22))
	at(l, parent, Rect2(0, y, parent.size.x, px * 1.2))


func _build() -> void:
	var wall := UI.Wall.new()
	UI.place(wall, self, 0, 0, 1, 1)
	var W := size.x
	var H := size.y
	var post := [["요즘 우리 동네 물맛이 이상합니다.", [184, 108]], ["옆집 아저씨가 돌아오지 않아요.", [0, 116]], ["아무도 그 이름을 말하지 않습니다.", [58, 92]], ["저만 기억하는 걸까요?"], ["누가 이 글을 읽고 있나요?", [36, 76]], ["제발 지우지 말아 주세요."]]
	var log := ["[04-B] 판정: 기각 — 반체제 표현", "[04-B] 판정: 승인", "[02-A] 판정: 고발 — 감사 부서 이관", "[04-B] 판정: 기각 — 금지어", "[07-C] 판정: 기각 — IP 구역 불일치", "[04-B] 판정: 고발", "[SYS] 직원 04-B 시선 기록 중", "[04-B] 판정: 기각"]
	var mr: Rect2
	if sq:
		letter(Rect2(26, 26, 590, 420), "문서 열람.exe", "검토 문서   D17-006", post, "기각", Vector2(420, 60))
		photo_win(Rect2(770, 40, 470, 360), "첨부 사진.bmp", "res://images/photos/rally_0.png")
		photo_win(Rect2(40, 850, 420, 330), "가족.bmp", "res://images/family.png")
		_log(Rect2(790, 830, 460, 350), log)
		mr = Rect2(130, 250, 1020, 690)
	else:
		letter(Rect2(22, 22, 470, 400), "문서 열람.exe", "검토 문서   D17-006", post, "기각", Vector2(38, 264))
		photo_win(Rect2(930, 26, 324, 262), "첨부 사진.bmp", "res://images/photos/rally_0.png")
		photo_win(Rect2(30, 436, 292, 232), "가족.bmp", "res://images/family.png")
		_log(Rect2(938, 404, 318, 264), log)
		mr = Rect2(246, 104, 788, 462)
	# 가운데 창
	var w := win(mr, "the_moderator.exe — UNITAS OS · 04-B")
	var pane := UI.inset(w[1], 0, 0, 1, 1, NAVY)
	pane.clip_contents = true
	await get_tree().process_frame
	var pw := pane.size.x
	for i in 40:
		text(pane, "[%s] DOC#%05d %s" % [["04-B", "02-A", "07-C"][i % 3], 41207 + i * 37, ["판정: 기각", "판정: 승인", "판정: 고발", "판정: 기각"][i % 4]], 14, Color(0.5, 0.65, 0.8, 0.10), Vector2(24 if i % 2 == 0 else pw - 210, 14 + (i / 2) * 32), UI.F_MONO)
	if sq:
		emblem(pane, Vector2(pw / 2, 188), 1.36)
		logo(pane, "THE", 84, 340)
		logo(pane, "MODERATOR", 144, 424)
	else:
		emblem(pane, Vector2(pw / 2, 142), 1.0)
		logo(pane, "THE MODERATOR", 84, 274)
	# 판정 단추: 가운데 창 아래에 걸침
	var k := 1.35 if sq else 1.0
	var bw := Vector2(196, 58) * k
	var bx := W / 2 - bw.x * 1.5 - 12
	var by := mr.end.y - 26 * k
	var tray := Panel.new()
	tray.add_theme_stylebox_override("panel", UI.bevel(UI.OS_FACE, true, 0.0))
	at(tray, self, Rect2(bx - 12, by - 12, bw.x * 3 + 48, bw.y + 24))
	var i := 0
	for spec in [["[A] 승인", Color("9dbb8c"), Color("22301c")], ["[R] 기각", Color("d59a90"), Color("4a1914")], ["[F] 고발", Color("a9b3b8"), Color("23292d")]]:
		var b := Panel.new()
		b.add_theme_stylebox_override("panel", UI.bevel(spec[1], true, 0.0))
		at(b, self, Rect2(bx + i * (bw.x + 12), by, bw.x, bw.y))
		UI.label(b, spec[0], 24 if not sq else 36, spec[2], 0, 0, 1, 1, HORIZONTAL_ALIGNMENT_CENTER, UI.F_PIXEL_B)
		i += 1
	# 작업 표시줄
	var tb := Panel.new()
	tb.add_theme_stylebox_override("panel", UI.bevel(UI.OS_FACE, true, 0.0))
	at(tb, self, Rect2(0, H - 38, W, 38))
	text(tb, "TERMINAL 04-B   INTERNAL NETWORK", 14, UI.OS_INK, Vector2(36, 11), UI.F_PIXEL)
	text(tb, "● REC  09:00:06", 14, RED, Vector2(W - 170, 11), UI.F_PIXEL)


func _log(r: Rect2, lines: Array) -> void:
	var p := UI.inset(win(r, "판정기록.log")[1], 0, 0, 1, 1)
	p.clip_contents = true
	var y := 12.0
	for s in lines:
		text(p, s, 14 if not sq else 20, UI.C_RED if s.contains("기각") else (UI.C_AMBER if s.contains("고발") or s.contains("SYS") else UI.C_GREEN), Vector2(12, y), UI.F_MONO)
		y += 27.0 if not sq else 36.0
