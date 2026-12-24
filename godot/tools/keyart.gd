extends Control
## 상점용 키아트: 게임의 창 · 글꼴 · 브라운관 효과로 그림. 게임 내용은 드러내지 않음 (내보내기에서 제외).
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


func bar(parent: Control, r: Rect2) -> void:
	var c := ColorRect.new()
	c.color = Color("191b18")
	at(c, parent, r)


## 모든 글이 검게 지워진 문서 창 (내용은 하나도 보이지 않음)
func redacted(r: Rect2, sd: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var k := 1.3 if sq else 1.0
	var w := win(r, "")
	bar(w[3], Rect2(8, 5, rng.randf_range(90, 150), 10))
	var p := UI.panel(w[1], 0, 0, 1, 1, UI.box(UI.C_PAPER))
	p.clip_contents = true
	UI.panel(p, 0, 0, 1, 0, UI.box(UI.C_PAPER_TOP)).offset_bottom = 30 * k
	bar(p, Rect2(16, 9 * k, 120 * k, 12 * k))
	var y := 48.0 * k
	while y < r.size.y:
		var x := 18.0
		var stop := (r.size.x - 40.0) * (1.0 if rng.randf() < 0.7 else rng.randf_range(0.35, 0.7))
		while x < stop:
			var bw := minf(rng.randf_range(34, 130) * k, stop - x + 14)
			bar(p, Rect2(x, y, bw, 17 * k))
			x += bw + 10 * k
		y += 31 * k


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
	var mr: Rect2
	var sheets: Array
	if sq:
		sheets = [Rect2(620, 30, 600, 430), Rect2(40, 60, 620, 440), Rect2(690, 760, 540, 420), Rect2(60, 800, 600, 390)]
		mr = Rect2(130, 262, 1020, 720)
	else:
		sheets = [Rect2(760, 24, 420, 330), Rect2(120, 30, 430, 330), Rect2(890, 200, 366, 330), Rect2(24, 170, 380, 330), Rect2(760, 420, 420, 236), Rect2(130, 410, 440, 248)]
		mr = Rect2(240, 108, 800, 474)
	var n := 0
	for s in sheets:
		n += 1
		redacted(s, 40 + n)
	# 뒤쪽 문서는 살짝 어둡게: 가운데로 눈이 가도록
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.06, 0.055, 0.34)
	UI.place(dim, self, 0, 0, 1, 1)
	# 가운데 창
	var w := win(mr, "the_moderator.exe — UNITAS OS · 04-B")
	var pane := UI.inset(w[1], 0, 0, 1, 1, NAVY)
	pane.clip_contents = true
	await get_tree().process_frame
	var pw := pane.size.x
	if sq:
		emblem(pane, Vector2(pw / 2, 202), 1.36)
		logo(pane, "THE", 84, 392)
		logo(pane, "MODERATOR", 144, 480)
	else:
		emblem(pane, Vector2(pw / 2, 158), 1.1)
		logo(pane, "THE MODERATOR", 84, 308)
	# 작업 표시줄
	var tb := Panel.new()
	tb.add_theme_stylebox_override("panel", UI.bevel(UI.OS_FACE, true, 0.0))
	at(tb, self, Rect2(0, H - 38, W, 38))
	text(tb, "TERMINAL 04-B", 14, UI.OS_INK, Vector2(36, 11), UI.F_PIXEL)
	text(tb, "● REC", 14, RED, Vector2(W - 96, 11), UI.F_PIXEL)
