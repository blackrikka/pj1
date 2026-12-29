class_name UI
extends RefCounted
## 공용 UI 키트: 글꼴 · 색상 · 테마 · 레이아웃 헬퍼와 설정/저장 슬롯 패널 빌더.

# 화면의 글자는 도트 글꼴(갈무리)로 통일. 단, 손글씨 게시글만 손글씨 글꼴(나눔손글씨 펜 · 일본어 Yomogi)
# Pretendard · Noto 는 갈무리에 없는 글자(✓ · 일부 한자)만 대신 그림
const PX_REG := preload("res://fonts/Galmuri11.ttf")
const PX_BOLD := preload("res://fonts/Galmuri11-Bold.ttf")
const PX_MONO := preload("res://fonts/GalmuriMono11.ttf")
const KO_BODY := preload("res://fonts/Pretendard-Regular.otf")
const JP_SANS := preload("res://fonts/NotoSansJP.ttf")
const KO_HAND := preload("res://fonts/NanumPenScript.ttf")
const JP_HAND := preload("res://fonts/Yomogi.ttf")
static var F_PIXEL: Font = PX_REG
static var F_PIXEL_B: Font = PX_BOLD
static var F_MONO: Font = PX_MONO
static var F_BODY: Font = PX_REG
static var F_MED: Font = PX_REG
static var F_BOLD: Font = PX_BOLD
static var F_HAND: Font = KO_HAND
static var F_SERIF: Font = PX_MONO
static var F_SERIF_B: Font = PX_BOLD
static var _clean_bold: FontVariation


## 언어에 맞는 글꼴 (갈무리 굵은체에는 일본어 가나가 없어 일본어는 굵은 글씨도 보통체)
static func use_language_fonts(code: String) -> void:
	var ja := code == "ja"
	if Settings.font_mode == "clean":
		# 또렷한 글꼴: Pretendard (굵은 글씨는 같은 글꼴을 두껍게)
		if _clean_bold == null:
			_clean_bold = FontVariation.new()
			_clean_bold.base_font = KO_BODY
			_clean_bold.variation_embolden = 0.55
		F_PIXEL = KO_BODY
		F_MONO = KO_BODY
		F_PIXEL_B = _clean_bold
		F_BODY = KO_BODY
		F_MED = KO_BODY
		F_BOLD = _clean_bold
		F_SERIF = KO_BODY
		F_SERIF_B = _clean_bold
	else:
		F_PIXEL = PX_REG
		F_MONO = PX_MONO
		F_PIXEL_B = PX_BOLD
		F_BODY = PX_REG
		F_MED = PX_REG
		F_BOLD = PX_REG if ja else PX_BOLD
		F_SERIF = PX_MONO
		F_SERIF_B = PX_REG if ja else PX_BOLD
	F_HAND = JP_HAND if ja else KO_HAND
	_theme = null

const C_BG := Color("0d1310")
const C_BG2 := Color("131b16")
const C_PANEL := Color("1b241e")
const C_LINE := Color(0.75, 0.82, 0.68, 0.16)
const C_INK := Color("e3e6d8")
const C_SOFT := Color("aab4a4")
const C_MUTED := Color("7f8a7b")
const C_GREEN := Color("a7cf82")
const C_GREEN_B := Color("c8ef9f")
const C_GREEN_D := Color("3b5239")
const C_RED := Color("e07868")
const C_AMBER := Color("dbb66d")
const C_PAPER := Color("e7e4d2")
const C_PAPER_TOP := Color("d7d7c5")
const C_PAPER_INK := Color("262d25")
const C_PAPER_SOFT := Color("4a5247")

static var _theme: Theme


## 화면 문구 번역 (한국어 원문이 키)
static func t(s: String) -> String:
	return String(TranslationServer.translate(s))


static func theme() -> Theme:
	if _theme:
		return _theme
	# 글꼴에 없는 글자 · 기호는 다른 글꼴로 대체 (한 방향으로만: 순환하면 Godot 가 거부함)
	#   갈무리 굵은체 · 고정폭 → 갈무리 → Pretendard → Noto Sans JP
	var body: Font = KO_BODY
	if body.fallbacks.is_empty():
		# 또렷한 글꼴에서도 □ · ☐ · ▸ 같은 기호가 나오도록 갈무리 사본을 맨 뒤에 둠 (사본이라 순환하지 않음)
		var tail: FontFile = PX_REG.duplicate()
		tail.fallbacks = []
		body.fallbacks = [JP_SANS, tail]
	var px: FontFile = PX_REG
	if px.fallbacks.is_empty():
		px.fallbacks = [KO_BODY]
	for f in [PX_BOLD, PX_MONO, KO_HAND, JP_HAND]:
		if f.fallbacks.is_empty():
			f.fallbacks = [PX_REG]
	# 도트가 번지지 않게 안티에일리어싱 · 서브픽셀 위치를 끔
	for f in [PX_REG, PX_BOLD, PX_MONO]:
		var ff: FontFile = f
		ff.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		ff.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		ff.hinting = TextServer.HINTING_NONE
	var t := Theme.new()
	t.default_font = F_BODY
	t.default_font_size = 14
	t.set_color("font_color", "Label", C_INK)
	# 버튼
	style_button_theme(t, "Button")
	# 드롭다운
	style_button_theme(t, "OptionButton")
	t.set_constant("arrow_margin", "OptionButton", 10)
	var pm := box(Color("18211b"), Color("56654f"), 1)
	pm.set_content_margin_all(6)
	t.set_stylebox("panel", "PopupMenu", pm)
	t.set_stylebox("hover", "PopupMenu", box(C_GREEN_D, Color(0, 0, 0, 0), 0))
	t.set_color("font_color", "PopupMenu", C_INK)
	t.set_color("font_hover_color", "PopupMenu", C_GREEN_B)
	t.set_font("font", "PopupMenu", F_BODY)
	t.set_font_size("font_size", "PopupMenu", 14)
	t.set_constant("v_separation", "PopupMenu", 8)
	# 슬라이더
	var track := box(Color("2c362e"), Color(0, 0, 0, 0), 0, 2)
	track.content_margin_top = 3
	track.content_margin_bottom = 3
	t.set_stylebox("slider", "HSlider", track)
	var fill := box(C_GREEN, Color(0, 0, 0, 0), 0, 2)
	fill.content_margin_top = 3
	fill.content_margin_bottom = 3
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	# 툴팁
	t.set_stylebox("panel", "TooltipPanel", box(Color("18211b"), C_LINE, 1, 2))
	t.set_color("font_color", "TooltipLabel", C_INK)
	_theme = t
	return t


static func style_button_theme(t: Theme, type: String) -> void:
	t.set_stylebox("normal", type, padded_bevel(OS_FACE, true))
	t.set_stylebox("hover", type, padded_bevel(OS_FACE.lightened(0.08), true))
	t.set_stylebox("pressed", type, padded_bevel(OS_FACE.darkened(0.08), false))
	t.set_stylebox("focus", type, box(Color(0, 0, 0, 0), OS_INK, 1, 0))
	t.set_stylebox("disabled", type, padded_bevel(OS_FACE.darkened(0.12), true))
	t.set_color("font_color", type, OS_INK)
	t.set_color("font_hover_color", type, OS_INK)
	t.set_color("font_pressed_color", type, OS_INK)
	t.set_color("font_focus_color", type, OS_INK)
	t.set_color("font_disabled_color", type, Color(OS_INK, 0.4))
	t.set_font("font", type, F_MED)


static func padded(s: StyleBoxFlat, h := 14.0, v := 8.0) -> StyleBoxFlat:
	s.content_margin_left = h
	s.content_margin_right = h
	s.content_margin_top = v
	s.content_margin_bottom = v
	return s


static func box(bg: Color, border := Color(0, 0, 0, 0), bw := 0, radius := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	# 단말기 화면처럼 각지게: 작은 둥근 모서리는 없앰 (원형 도장 · 렌즈처럼 큰 반지름만 유지)
	var r := radius if radius >= 8 else 0
	s.set_corner_radius_all(r)
	s.anti_aliasing = r > 0
	return s


static func place(c: Control, parent: Control, l: float, t: float, r: float, b: float) -> Control:
	if c.get_parent() == null:
		parent.add_child(c)
	c.anchor_left = l
	c.anchor_top = t
	c.anchor_right = r
	c.anchor_bottom = b
	c.offset_left = 0
	c.offset_top = 0
	c.offset_right = 0
	c.offset_bottom = 0
	return c


static func panel(parent: Control, l: float, t: float, r: float, b: float, style: StyleBox) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", style)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(p, parent, l, t, r, b)
	return p


static func zone(parent: Control, l: float, t: float, r: float, b: float) -> Control:
	var z := Control.new()
	z.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(z, parent, l, t, r, b)
	return z


static func hline(parent: Control, l: float, t: float, r: float, color := C_LINE) -> ColorRect:
	var c := ColorRect.new()
	c.color = color
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(c, parent, l, t, r, t)
	c.offset_bottom = 1
	return c


static func vline(parent: Control, l: float, t: float, b: float, color := C_LINE) -> ColorRect:
	var c := ColorRect.new()
	c.color = color
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(c, parent, l, t, l, b)
	c.offset_right = 1
	return c


## 위치 지정 라벨. font 생략 시 본문 글꼴.
static func label(parent: Control, text: String, size: int, color: Color, l: float, t: float, r: float, b: float,
		align := HORIZONTAL_ALIGNMENT_LEFT, font: Font = null, valign := VERTICAL_ALIGNMENT_CENTER) -> Label:
	var lb := make_label(text, size, color, font)
	lb.horizontal_alignment = align
	lb.vertical_alignment = valign
	lb.clip_text = true
	place(lb, parent, l, t, r, b)
	return lb


## 컨테이너용 라벨
static func make_label(text: String, size: int, color: Color, font: Font = null) -> Label:
	var lb := Label.new()
	lb.text = text
	lb.add_theme_font_size_override("font_size", size)
	lb.add_theme_color_override("font_color", color)
	if font:
		lb.add_theme_font_override("font", font)
	lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return lb


## 한국어 문장이 단어 중간에서 줄바꿈되지 않게 함: 한글 사이에 보이지 않는 연결 문자(U+2060)를 넣음.
## BBCode 태그는 건드리지 않고, 다른 언어는 그대로 돌려줌. 화면 표시용 (저장 · 비교에는 원문을 쓸 것)
static func keep_words(s: String) -> String:
	if Loc.lang != "ko":
		return s
	var out := PackedStringArray()
	var tag := false
	for i in s.length():
		var ch := s[i]
		out.append(ch)
		if ch == "[":
			tag = true
		elif ch == "]":
			tag = false
		elif not tag and (ch == ")" or ch.is_valid_int() or s.unicode_at(i) >= 0xAC00 and s.unicode_at(i) <= 0xD7A3):
			var j := i + 1   # 굵게 · 색 태그를 사이에 두고 붙은 말도 한 낱말로 봄 ([b]기각[/b]입니다)
			while j < s.length() and s[j] == "[" and s.find("]", j) != -1:
				j = s.find("]", j) + 1
			if j < s.length() and s[j] != " " and s[j] != "\n":
				out.append("\u2060")
	return "".join(out)


static func rich(size: int, color: Color, fit := true) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.scroll_active = false
	r.fit_content = fit
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_font_size_override("normal_font_size", size)
	r.add_theme_font_size_override("bold_font_size", size)
	r.add_theme_font_override("normal_font", F_BODY)
	r.add_theme_font_override("bold_font", F_BOLD)
	r.add_theme_color_override("default_color", color)
	r.add_theme_constant_override("line_separation", 6)
	return r


static func style_button(b: Button, bg: Color, border: Color, fg: Color, size := 14, font: Font = null) -> void:
	b.add_theme_stylebox_override("normal", padded(box(bg, border, 1, 2)))
	b.add_theme_stylebox_override("hover", padded(box(bg.lightened(0.1), border.lightened(0.25), 1, 2)))
	b.add_theme_stylebox_override("pressed", padded(box(bg.darkened(0.15), border, 1, 2)))
	b.add_theme_stylebox_override("focus", box(Color(0, 0, 0, 0), C_GREEN_B, 2, 2))
	b.add_theme_stylebox_override("disabled", padded(box(bg.darkened(0.45), border.darkened(0.5), 1, 2)))
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, fg)
	b.add_theme_color_override("font_hover_color", fg.lightened(0.15))
	b.add_theme_color_override("font_disabled_color", Color(fg, 0.3))
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_font_override("font", font if font else F_BOLD)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func primary_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	os_button(b, Color("a9bd98"), Color("1f3a1a"), 14)
	b.custom_minimum_size = Vector2(0, 44)
	_wire_sfx(b)
	return b


static func secondary_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	os_button(b, OS_FACE, OS_INK, 14, F_MED)
	b.custom_minimum_size = Vector2(0, 44)
	_wire_sfx(b)
	return b


static func danger_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	os_button(b, Color("cba193"), Color("4a1610"), 14)
	b.custom_minimum_size = Vector2(0, 44)
	_wire_sfx(b)
	return b


## 선택형 버튼 (토글). 카드형 선택지에 사용.
static func choice_button(title: String, desc: String, group: ButtonGroup) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.button_group = group
	b.text = title + ("\n" + desc if desc != "" else "")
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	os_button(b, OS_FACE, OS_INK, 13, F_MED)
	_mark_selected(b)
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var sbx: BevelBox = b.get_theme_stylebox(st)
		sbx.content_margin_top = 9
		sbx.content_margin_bottom = 9
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_wire_sfx(b)
	return b


## 토글 버튼: 고른 것이 한눈에 보이게 눌린 면을 초록으로
static func _mark_selected(b: Button) -> void:
	b.add_theme_stylebox_override("pressed", padded_bevel(Color("a9bd98"), false))
	b.add_theme_stylebox_override("hover_pressed", padded_bevel(Color("b4c8a3"), false))
	for k in ["font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, Color("1f3a1a"))


static func _wire_sfx(b: BaseButton) -> void:
	b.mouse_entered.connect(func():
		if not b.disabled:
			Sfx.play("hover", -10.0))
	b.pressed.connect(func(): Sfx.play("confirm", -6.0))


# ================================================================ 사무용 OS 창 (UNITAS OS)
const OS_FACE := Color("b3ad97")
const OS_LIGHT := Color("dcd7c2")
const OS_SHADE := Color("736d59")
const OS_EDGE := Color("1f1c15")
const OS_TITLE := Color("3d5457")
const OS_TITLE_TXT := Color("f0ead6")
const OS_INK := Color("2d2a22")
const OS_DESK := Color("647671")


## 두 겹 입체 테두리 (튀어나온 / 들어간)
class BevelBox extends StyleBox:
	var face := Color("b3ad97")
	var light := Color("dcd7c2")
	var dark := Color("736d59")
	var edge := Color("1f1c15")
	var raised := true

	func _draw(ci: RID, r: Rect2) -> void:
		RenderingServer.canvas_item_add_rect(ci, r, edge)
		var i := r.grow(-1.0)
		RenderingServer.canvas_item_add_rect(ci, i, face)
		var tl := light if raised else dark
		var br := dark if raised else light
		RenderingServer.canvas_item_add_rect(ci, Rect2(i.position, Vector2(i.size.x, 2)), tl)
		RenderingServer.canvas_item_add_rect(ci, Rect2(i.position, Vector2(2, i.size.y)), tl)
		RenderingServer.canvas_item_add_rect(ci, Rect2(i.position.x, i.end.y - 2, i.size.x, 2), br)
		RenderingServer.canvas_item_add_rect(ci, Rect2(i.end.x - 2, i.position.y, 2, i.size.y), br)


static func bevel(face := Color("b3ad97"), raised := true, margin := 6.0) -> BevelBox:
	var b := BevelBox.new()
	b.face = face
	b.raised = raised
	b.set_content_margin_all(margin)
	return b


## 사무용 버튼: 눌리면 안으로 들어감
static func os_button(b: Button, face := Color("b3ad97"), fg := Color("2d2a22"), size := 13, font: Font = null) -> void:
	b.add_theme_stylebox_override("normal", padded_bevel(face, true))
	b.add_theme_stylebox_override("hover", padded_bevel(face.lightened(0.08), true))
	b.add_theme_stylebox_override("pressed", padded_bevel(face.darkened(0.08), false))
	b.add_theme_stylebox_override("hover_pressed", padded_bevel(face.darkened(0.04), false))
	b.add_theme_stylebox_override("focus", box(Color(0, 0, 0, 0), Color("2d2a22"), 1, 0))
	b.add_theme_stylebox_override("disabled", padded_bevel(face.darkened(0.12), true))
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, fg)
	b.add_theme_color_override("font_disabled_color", Color(fg, 0.4))
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_font_override("font", font if font else F_BOLD)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func padded_bevel(face: Color, raised: bool) -> BevelBox:
	var b := bevel(face, raised, 4.0)
	b.content_margin_left = 10
	b.content_margin_right = 10
	return b


## 바탕화면: 은은한 점 무늬 + 크게 비치는 감시 로고
class Wall extends Control:
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("55665f"))
		var y := 0.0
		var odd := false
		while y < size.y:
			var x := 4.0 if odd else 0.0
			while x < size.x:
				draw_rect(Rect2(x, y, 2, 2), Color(0, 0, 0, 0.07))
				x += 8.0
			y += 4.0
			odd = not odd
		# 대형 로고 (눈)
		var c := Vector2(size.x * 0.52, size.y * 0.5)
		for r in [260.0, 200.0, 140.0]:
			draw_arc(c, r, 0, TAU, 64, Color(0, 0, 0, 0.05), 6.0)
		draw_circle(c, 70.0, Color(0.55, 0.15, 0.1, 0.06))


## 바탕화면 아이콘 (도트 그림 + 이름)
class DeskIcon extends Button:
	var rows: Array = []
	var caption := ""
	const PAL := {"k": Color("1f1c15"), "w": Color("efeada"), "s": Color("a9b0aa"), "S": Color("6c7570"),
		"y": Color("e0c470"), "b": Color("8a6a3e"), "r": Color("b0432f"), "g": Color("6f9a62"), "c": Color("cbc5b0")}

	func _draw() -> void:
		var cell := 3.0
		var w := 12.0 * cell
		var ox := floorf((size.x - w) * 0.5)
		for y in rows.size():
			var row: String = rows[y]
			for x in row.length():
				var ch := row[x]
				if ch == ".":
					continue
				draw_rect(Rect2(ox + x * cell + 1, 6 + y * cell + 1, cell, cell), Color(0, 0, 0, 0.35))
		for y in rows.size():
			var row: String = rows[y]
			for x in row.length():
				var ch := row[x]
				if ch == ".":
					continue
				draw_rect(Rect2(ox + x * cell, 6 + y * cell, cell, cell), PAL[ch])
		var f: Font = UI.F_PIXEL
		var tw := f.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		var tx := floorf((size.x - tw) * 0.5)
		var hov := is_hovered() or has_focus()
		if hov:
			draw_rect(Rect2(ox - 4, 3, w + 8, 41), Color(0.85, 0.95, 0.9, 0.2))
			draw_rect(Rect2(tx - 3, 46, tw + 6, 17), Color("2f5a63"))
		draw_string(f, Vector2(tx + 1, 59), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0, 0, 0, 0.55))
		draw_string(f, Vector2(tx, 58), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("f0ead6"))

	var _shown := -1

	func _process(_d: float) -> void:
		# 상태(마우스 · 포커스 · 비활성)가 바뀔 때만 다시 그림
		var st := (1 if is_hovered() else 0) + (2 if has_focus() else 0) + (4 if disabled else 0)
		if st != _shown:
			_shown = st
			self_modulate.a = 0.4 if disabled else 1.0
			queue_redraw()


static func desk_icon(parent: Control, caption: String, rows: Array, l: float, t: float) -> Button:
	var b := DeskIcon.new()
	b.rows = rows
	b.caption = caption
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for st in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	place(b, parent, l, t, l, t)
	b.offset_right = 78
	b.offset_bottom = 66
	return b


## 창: [창 Panel, 본문 Control, 제목 Label, 제목줄 Control]. 본문은 제목줄 아래 안쪽 영역.
static func window(parent: Control, l: float, t: float, r: float, b: float, title: String) -> Array:
	var w := Panel.new()
	w.add_theme_stylebox_override("panel", bevel(OS_FACE, true, 0.0))
	w.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(w, parent, l, t, r, b)
	var shadow := ColorRect.new()
	shadow.color = Color(0, 0, 0, 0.28)
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shadow.show_behind_parent = true
	place(shadow, w, 0, 0, 1, 1)
	shadow.offset_left = 6
	shadow.offset_top = 6
	shadow.offset_right = 6
	shadow.offset_bottom = 6
	var bar := ColorRect.new()
	bar.color = OS_TITLE
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(bar, w, 0, 0, 1, 0)
	bar.offset_left = 4
	bar.offset_right = -4
	bar.offset_top = 4
	bar.offset_bottom = 24
	var tl := label(bar, title, 14, OS_TITLE_TXT, 0, 0, 1, 1, HORIZONTAL_ALIGNMENT_LEFT, F_PIXEL_B)
	tl.offset_left = 8
	var body := Control.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(body, w, 0, 0, 1, 1)
	body.offset_left = 8
	body.offset_right = -8
	body.offset_top = 30
	body.offset_bottom = -8
	return [w, body, tl, bar]


## 제목줄(높이 20) 안에 들어가는 ─ □ × 버튼 하나. 모든 창이 같은 크기 · 모양을 씀
const TITLE_BTN := Vector2(22, 16)

## 기호를 글자로 넣으면 글꼴 높이만큼 버튼이 커지므로 직접 그림
class TitleButton extends Button:
	var glyph := "×"
	var ink := Color.WHITE

	func _draw() -> void:
		var c := (size / 2.0).floor()
		match glyph:
			"×":
				for i in range(-3, 4):
					draw_rect(Rect2(c + Vector2(i - 1, i - 1), Vector2(2, 1)), ink)
					draw_rect(Rect2(c + Vector2(i - 1, -i - 1), Vector2(2, 1)), ink)
			"□":
				draw_rect(Rect2(c + Vector2(-5, -4), Vector2(10, 8)), ink, false, 1.0)
				draw_rect(Rect2(c + Vector2(-5, -4), Vector2(10, 2)), ink)
			_:
				draw_rect(Rect2(c + Vector2(-4, 2), Vector2(8, 2)), ink)

static func title_button(glyph: String, on_press: Callable) -> Button:
	var close := glyph == "×"
	var b := TitleButton.new()
	b.glyph = glyph
	b.ink = Color.WHITE if close else OS_INK
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = TITLE_BTN
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 1)   # 빈 글자의 줄 높이가 버튼을 키우지 않게
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var base := Color("c9534a") if close else OS_FACE
	for st in ["normal", "hover", "pressed", "focus"]:
		var sb := bevel(base.lightened(0.12) if st == "hover" else base, st != "pressed", 0.0)
		sb.content_margin_left = 0
		sb.content_margin_right = 0
		sb.content_margin_top = 0
		sb.content_margin_bottom = 0
		b.add_theme_stylebox_override(st, sb)
	b.pressed.connect(on_press)
	_wire_sfx(b)
	return b


## 창 제목줄 우측의 ─ □ × 버튼. on_max 가 비어 있으면 □ 는 생략
static func window_controls(win: Array, on_close: Callable, on_max := Callable()) -> void:
	var list := [title_button("─", on_close)]
	if on_max.is_valid():
		list.append(title_button("□", on_max))
	list.append(title_button("×", on_close))
	title_buttons(win[3], list)


## 제목줄(bar) 오른쪽 끝에 버튼들을 세로 가운데로 붙임
static func title_buttons(bar: Control, list: Array) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_END
	place(row, bar, 1, 0, 1, 1)
	row.offset_left = -80
	row.offset_right = -2
	for b in list:
		row.add_child(b)


## 어두운 계기판 · 목록용으로 들어간 면
static func inset(parent: Control, l: float, t: float, r: float, b: float, face := Color("19211c")) -> Panel:
	var p := Panel.new()
	var bb := bevel(face, false, 0.0)
	p.add_theme_stylebox_override("panel", bb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(p, parent, l, t, r, b)
	return p


## 전자결재 서명: 손으로 휘갈긴 듯한 선이 progress(0~1)만큼 그려짐
class Signature extends Control:
	var progress := 0.0:
		set(v):
			progress = v
			queue_redraw()
	var col := Color("1d2a52")
	var pts := PackedVector2Array()
	var strokes: Array = []   # 등록한 서명: [PackedVector2Array(0~aspect, 0~1 좌표)]
	var aspect := 3.0

	## 등록한 서명이 있으면 그것을 쓰고, 없으면 무작위 서명을 만듦
	func reseed(seed_v: int) -> void:
		var sig := Saves.signature()
		if not sig.is_empty():
			strokes = sig.strokes
			aspect = float(sig.aspect)
			pts = PackedVector2Array()
			return
		strokes = []
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_v
		pts = PackedVector2Array()
		var n := 70
		var f1 := rng.randf_range(2.0, 3.2)
		var f2 := rng.randf_range(5.0, 7.0)
		var a1 := rng.randf_range(0.22, 0.32)
		var a2 := rng.randf_range(0.05, 0.12)
		var ph := rng.randf() * TAU
		for i in n:
			var t := float(i) / (n - 1)
			var env := sin(t * PI) * 0.85 + 0.15
			var y := 0.55 - t * 0.14 + (sin(t * TAU * f1 + ph) * a1 + sin(t * TAU * f2) * a2) * env
			pts.append(Vector2(0.06 + t * 0.86, clampf(y, 0.08, 0.95)))

	func _draw() -> void:
		if not strokes.is_empty():
			_draw_strokes()
			return
		if pts.size() < 2:
			return
		var upto := int(round(progress * (pts.size() - 1)))
		if upto < 1:
			return
		var out := PackedVector2Array()
		for i in upto + 1:
			out.append(Vector2(pts[i].x * size.x, pts[i].y * size.y))
		draw_polyline(out, col, 2.0, false)
		# 밑줄
		if progress > 0.8:
			var w := (progress - 0.8) / 0.2
			draw_line(Vector2(size.x * 0.08, size.y * 0.9), Vector2(size.x * (0.08 + 0.8 * w), size.y * 0.86), col, 1.5)

	func _draw_strokes() -> void:
		var total := 0
		for st in strokes:
			total += st.size()
		var left := int(round(progress * total))
		var k := minf(size.x * 0.9 / aspect, size.y * 0.85)
		var off := Vector2((size.x - aspect * k) * 0.5, (size.y - k) * 0.5)
		for st in strokes:
			if left <= 0:
				break
			var n: int = mini(st.size(), left)
			left -= n
			var out := PackedVector2Array()
			for i in n:
				out.append(off + st[i] * k)
			if out.size() == 1:
				draw_circle(out[0], 1.3, col)
			else:
				draw_polyline(out, col, 2.0, true)


## 마우스로 서명을 받는 칸
class SignaturePad extends Control:
	var strokes: Array = []          # 화면 픽셀 좌표의 획 목록
	var _drawing := false
	signal changed

	func _init() -> void:
		mouse_default_cursor_shape = Control.CURSOR_CROSS
		mouse_filter = Control.MOUSE_FILTER_STOP
		clip_contents = true

	func has_ink() -> bool:
		for st in strokes:
			if st.size() >= 3:
				return true
		return false

	func clear() -> void:
		strokes = []
		_drawing = false
		queue_redraw()
		changed.emit()

	## 안쪽 점 a 에서 바깥 점 b 로 가는 선이 칸 가장자리와 만나는 곳
	func _edge(a: Vector2, b: Vector2) -> Vector2:
		var k := 1.0
		for i in 2:
			if b[i] < 0.0:
				k = minf(k, a[i] / (a[i] - b[i]))
			elif b[i] > size[i]:
				k = minf(k, (size[i] - a[i]) / (b[i] - a[i]))
		return a.lerp(b, clampf(k, 0.0, 1.0))

	## 저장해 둔 서명(정규화 좌표)을 칸 크기에 맞춰 불러옴
	func load_signature(sig: Dictionary) -> void:
		strokes = []
		if sig.is_empty():
			queue_redraw()
			return
		var k := minf(size.x * 0.9 / float(sig.aspect), size.y * 0.85)
		var off := Vector2((size.x - float(sig.aspect) * k) * 0.5, (size.y - k) * 0.5)
		for st in sig.strokes:
			var out := PackedVector2Array()
			for p in st:
				out.append(off + p * k)
			strokes.append(out)
		queue_redraw()
		changed.emit()

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_drawing = true
				strokes.append(PackedVector2Array([e.position]))
			else:
				_drawing = false
				changed.emit()
			queue_redraw()
			accept_event()
		elif e is InputEventMouseMotion and _drawing and not strokes.is_empty():
			var st: PackedVector2Array = strokes[-1]
			if not Rect2(Vector2.ZERO, size).has_point(e.position):
				# 누른 채 칸 밖으로 나가면 가장자리까지만 긋고 펜을 뗌. 다시 그리려면 칸 안에서 새로 눌러야 함
				if not st.is_empty():
					st.append(_edge(st[-1], e.position))
					strokes[-1] = st
				_drawing = false
				queue_redraw()
				changed.emit()
				accept_event()
				return
			if st.is_empty() or st[-1].distance_to(e.position) >= 1.5:
				st.append(e.position)
				strokes[-1] = st
				queue_redraw()
			accept_event()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("e4dec6"))
		# 서명 줄
		draw_line(Vector2(size.x * 0.06, size.y * 0.78), Vector2(size.x * 0.94, size.y * 0.78), Color(0.2, 0.17, 0.1, 0.45), 1.5)
		draw_string(UI.F_PIXEL, Vector2(size.x * 0.06, size.y * 0.78 + 17), "X", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.2, 0.17, 0.1, 0.6))
		for st in strokes:
			if st.size() == 1:
				draw_circle(st[0], 1.3, Color("1d2a52"))
			elif st.size() > 1:
				draw_polyline(st, Color("1d2a52"), 2.2, true)

	## 저장용: 가로세로 비율을 지킨 정규화 좌표 (높이 1, 가로 aspect 이하)
	func export_signature() -> Dictionary:
		var mn := Vector2(INF, INF)
		var mx := Vector2(-INF, -INF)
		for st in strokes:
			for p in st:
				mn = Vector2(minf(mn.x, p.x), minf(mn.y, p.y))
				mx = Vector2(maxf(mx.x, p.x), maxf(mx.y, p.y))
		var w := maxf(mx.x - mn.x, 1.0)
		var h := maxf(mx.y - mn.y, 1.0)
		var unit := maxf(h, w * 0.25)
		var out := []
		for st in strokes:
			var arr := []
			for p in st:
				arr.append([snappedf((p.x - mn.x) / unit, 0.001), snappedf((p.y - mn.y) / unit + (unit - h) * 0.5 / unit, 0.001)])
			if arr.size() > 0:
				out.append(arr)
		return {"aspect": snappedf(w / unit, 0.001), "strokes": out}


## 눌러서 여는 목록 (메일함 · 판정기록): 글자뿐 아니라 줄 전체가 눌리고, 마우스를 대면 줄이 밝아짐
class RowList extends ScrollContainer:
	signal picked(id: int)
	var color := Color.WHITE
	var wrap := true
	var box: VBoxContainer

	func _init() -> void:
		horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		box = VBoxContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_theme_constant_override("separation", 0)
		add_child(box)

	func _text(bb: String) -> RichTextLabel:
		var r := UI.rich(12, color)
		r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.text = bb
		return r

	func _empty() -> void:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()

	func show_note(bb: String) -> void:
		_empty()
		box.add_child(_text(bb))

	## rows: [[번호, bbcode], …]
	func show_rows(rows: Array) -> void:
		_empty()
		for row in rows:
			var id: int = row[0]
			var b := PanelContainer.new()
			var off := StyleBoxFlat.new()
			off.bg_color = Color(1, 1, 1, 0)
			off.set_content_margin_all(3)
			off.content_margin_left = 6
			var on: StyleBoxFlat = off.duplicate()
			on.bg_color = Color(1, 1, 1, 0.09)
			b.add_theme_stylebox_override("panel", off)
			b.mouse_filter = Control.MOUSE_FILTER_PASS   # 휠은 목록으로 넘김
			b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			b.mouse_entered.connect(func(): b.add_theme_stylebox_override("panel", on))
			b.mouse_exited.connect(func(): b.add_theme_stylebox_override("panel", off))
			b.gui_input.connect(func(e: InputEvent):
				if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
					b.accept_event()
					picked.emit.call_deferred(id))
			var r := _text(row[1])
			if not wrap:
				r.autowrap_mode = TextServer.AUTOWRAP_OFF
				r.clip_contents = true
			b.add_child(r)
			box.add_child(b)


## 패널 네 모서리의 단말기식 꺾쇠 표시
class Brackets extends Control:
	var col := Color(0.66, 0.81, 0.51, 0.55)
	var len := 12.0

	func _draw() -> void:
		var w := size.x
		var h := size.y
		for c in [[Vector2(0, 0), 1, 1], [Vector2(w, 0), -1, 1], [Vector2(0, h), 1, -1], [Vector2(w, h), -1, -1]]:
			var p: Vector2 = c[0]
			draw_line(p + Vector2(-1.0 * c[1], 0), p + Vector2(len * c[1], 0), col, 2.0)
			draw_line(p + Vector2(0, -1.0 * c[2]), p + Vector2(0, len * c[2]), col, 2.0)


static func brackets(parent: Control, color := Color(0.66, 0.81, 0.51, 0.55)) -> Control:
	var b := Brackets.new()
	b.col = color
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(b, parent, 0, 0, 1, 1)
	return b


## 근무 화면 배경: 희미한 격자와 가장자리를 어둡게 하는 비네팅
class Grid extends Control:
	func _draw() -> void:
		var step := 48.0
		var c := Color(0.66, 0.81, 0.51, 0.035)
		var x := 0.0
		while x < size.x:
			draw_line(Vector2(x, 0), Vector2(x, size.y), c, 1.0)
			x += step
		var y := 0.0
		while y < size.y:
			draw_line(Vector2(0, y), Vector2(size.x, y), c, 1.0)
			y += step


static func backdrop(parent: Control) -> void:
	var g := Grid.new()
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(g, parent, 0, 0, 1, 1)
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.55, 1.0])
	grad.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0.55)])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 256
	tex.height = 256
	var tr := TextureRect.new()
	tr.texture = tex
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(tr, parent, 0, 0, 1, 1)


## 대화상자 틀: [PanelContainer, 내용 VBox] 반환
static func dialog(width: float, eyebrow: String, title: String) -> Array:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", bevel(OS_FACE, true, 4.0))
	pc.custom_minimum_size = Vector2(width, 0)
	var frame := VBoxContainer.new()
	frame.add_theme_constant_override("separation", 4)
	pc.add_child(frame)
	# 제목줄
	var bar := PanelContainer.new()
	var bs := box(OS_TITLE)
	bs.content_margin_left = 10
	bs.content_margin_right = 8
	bs.content_margin_top = 3
	bs.content_margin_bottom = 3
	bar.add_theme_stylebox_override("panel", bs)
	var bh := HBoxContainer.new()
	bar.add_child(bh)
	var tl := make_label("UNITAS OS - " + (eyebrow if eyebrow != "" else UI.t("시스템 메시지")), 14, OS_TITLE_TXT, F_PIXEL_B)
	tl.autowrap_mode = TextServer.AUTOWRAP_OFF
	tl.clip_text = true
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bh.add_child(tl)
	var rec := make_label("● REC", 13, Color("e0907e"), F_PIXEL)
	rec.autowrap_mode = TextServer.AUTOWRAP_OFF
	bh.add_child(rec)
	frame.add_child(bar)
	# 어두운 내용면
	var inner := PanelContainer.new()
	var ins := bevel(Color("19221c"), false, 0.0)
	inner.add_theme_stylebox_override("panel", ins)
	frame.add_child(inner)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 28)
	m.add_theme_constant_override("margin_right", 28)
	m.add_theme_constant_override("margin_top", 22)
	m.add_theme_constant_override("margin_bottom", 24)
	inner.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	m.add_child(v)
	if title != "":
		v.add_child(make_label(title, 24, Color("eef1e3"), F_BOLD))
	return [pc, v]


static func strip(left: String, right: String) -> Control:
	var pc := PanelContainer.new()
	var s := box(Color(0, 0, 0, 0.18))
	s.content_margin_left = 20
	s.content_margin_right = 20
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	pc.add_theme_stylebox_override("panel", s)
	var h := HBoxContainer.new()
	pc.add_child(h)
	var a := make_label(left, 14, Color("8d9a8a"), F_PIXEL)
	a.autowrap_mode = TextServer.AUTOWRAP_OFF
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(a)
	var b := make_label(right, 14, Color("5f6c5e"), F_PIXEL)
	b.autowrap_mode = TextServer.AUTOWRAP_OFF
	h.add_child(b)
	return pc


static func button_row(buttons: Array) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	for b in buttons:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(b)
	return h


# ---------------------------------------------------------------- 설정 패널
static func _setting_row(title: String, ctrl: Control) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	var l := make_label(title, 14, C_SOFT, F_MED)
	l.custom_minimum_size = Vector2(150, 0)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	h.add_child(l)
	ctrl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(ctrl)
	return h


static func _option(items: Array, selected: int, on_pick: Callable) -> OptionButton:
	var o := OptionButton.new()
	for it in items:
		o.add_item(it)
	o.select(selected)
	o.custom_minimum_size = Vector2(0, 40)
	o.item_selected.connect(func(i):
		Sfx.play("confirm", -6.0)
		on_pick.call(i))
	return o


## 설정 패널: [일반] [단축키] 탭
static func build_settings() -> VBoxContainer:
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 14)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	outer.add_child(tabs)
	var general := _build_general()
	var keymap := build_keymap()
	outer.add_child(general)
	outer.add_child(keymap)
	keymap.visible = false
	var group := ButtonGroup.new()
	for t in [["일반", general], ["단축키", keymap]]:
		var b := Button.new()
		b.text = UI.t(t[0])
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = t[1] == general
		b.custom_minimum_size = Vector2(110, 34)
		os_button(b, OS_FACE, OS_INK, 12, F_PIXEL_B)
		_mark_selected(b)
		_wire_sfx(b)
		var page: Control = t[1]
		b.toggled.connect(func(on):
			if on:
				general.visible = page == general
				keymap.visible = page == keymap)
		tabs.add_child(b)
	return outer


static func _build_general() -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	var lang_names := []
	var cur := 0
	for i in Loc.LANGS.size():
		lang_names.append(Loc.LANGS[i][1])
		if Loc.LANGS[i][0] == Loc.lang:
			cur = i
	var lang_title := UI.t("언어")
	if lang_title != "Language":
		lang_title += " · Language"   # 다른 언어 사용자도 찾을 수 있게
	v.add_child(_setting_row(lang_title, _option(lang_names, cur, func(i):
		Settings.language = Loc.LANGS[i][0]
		Settings.save_settings()
		Settings.reopen_settings = true
		Loc.set_language(Settings.language))))
	v.add_child(_setting_row(UI.t("글꼴"), _option([UI.t("도트 글꼴"), UI.t("또렷한 글꼴")], 1 if Settings.font_mode == "clean" else 0, func(i):
		Settings.font_mode = "clean" if i == 1 else "pixel"
		Settings.save_settings()
		Settings.reopen_settings = true
		Loc.set_language(Settings.language))))
	var vol_box := HBoxContainer.new()
	vol_box.add_theme_constant_override("separation", 12)
	var slider := HSlider.new()
	slider.min_value = 0
	slider.max_value = 100
	slider.step = 5
	slider.value = Settings.volume
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.custom_minimum_size = Vector2(0, 24)
	var vol_label := make_label("%d%%" % Settings.volume, 14, C_GREEN_B, F_PIXEL)
	vol_label.custom_minimum_size = Vector2(52, 0)
	vol_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	slider.value_changed.connect(func(val):
		Settings.volume = int(val)
		vol_label.text = "%d%%" % int(val)
		Settings.apply()
		Settings.save_settings()
		Sfx.play("hover", -6.0))
	vol_box.add_child(slider)
	vol_box.add_child(vol_label)
	v.add_child(_setting_row(UI.t("마스터 볼륨"), vol_box))
	var fx_desc := make_label("", 14, C_MUTED)
	var fx_texts := [UI.t("브라운관 질감을 끕니다. (지직임 · 울렁거림은 따로 설정)"), UI.t("모든 화면에 옅은 주사선 · 약한 곡면"), UI.t("타이틀 · 컷신은 진하게, 근무 화면은 옅게")]
	fx_desc.text = fx_texts[Settings.crt_level]
	v.add_child(_setting_row(UI.t("화면 효과"), _option([UI.t("끔"), UI.t("약함"), UI.t("강함")], Settings.crt_level, func(i):
		Settings.crt_level = i
		fx_desc.text = fx_texts[i]
		Settings.apply()
		Settings.save_settings())))
	v.add_child(_indent(fx_desc))
	v.add_child(_setting_row(UI.t("지직임"), _option([UI.t("끔"), UI.t("가끔"), UI.t("자주")], Settings.glitch_freq, func(i):
		Settings.glitch_freq = i
		Settings.apply()
		Settings.save_settings()
		if i > 0:
			Crt.glitch_burst(0.5 if i == 2 else 0.3, 0.25))))
	var gl_desc := make_label(UI.t("근무 화면에서는 컷신보다 드물고 약하게 나옵니다."), 14, C_MUTED)
	v.add_child(_indent(gl_desc))
	var wb_desc := make_label("", 14, C_MUTED)
	var wb_texts := [UI.t("화면이 흔들리지 않습니다."), UI.t("모든 화면에서 아주 살짝 흔들립니다."), UI.t("타이틀 · 컷신은 크게 울렁이고, 근무 화면은 살짝")]
	wb_desc.text = wb_texts[Settings.wobble_level]
	v.add_child(_setting_row(UI.t("울렁거림"), _option([UI.t("끔"), UI.t("약함"), UI.t("강함")], Settings.wobble_level, func(i):
		Settings.wobble_level = i
		wb_desc.text = wb_texts[i]
		Settings.apply()
		Settings.save_settings())))
	v.add_child(_indent(wb_desc))

	# 텍스트 속도: 고르면 아래 견본 문장이 그 속도로 타이핑됨
	var preview := rich(13, C_PAPER_SOFT)
	preview.text = UI.t("제 딸은 열 살입니다. 오늘의 질서가 내일의 번영입니다.")
	var pv_box := PanelContainer.new()
	var pvs := bevel(Color("d6d1bb"), false, 6.0)
	pvs.content_margin_left = 14
	pvs.content_margin_right = 14
	pvs.content_margin_top = 5
	pvs.content_margin_bottom = 5
	pv_box.add_theme_stylebox_override("panel", pvs)
	pv_box.add_child(preview)
	var speed_names := [UI.t("느림"), UI.t("보통"), UI.t("빠름"), UI.t("즉시")]
	var opt := _option(_speed_items(speed_names), Settings.text_speed, func(i):
		Settings.text_speed = i
		Settings.save_settings()
		_run_preview(preview))
	v.add_child(_setting_row(UI.t("텍스트 속도"), opt))
	v.add_child(_indent(pv_box))
	preview.ready.connect(func(): _run_preview(preview))
	v.add_child(_setting_row(UI.t("화면 모드"), _option([UI.t("창 모드"), UI.t("전체 화면")], 1 if Settings.fullscreen else 0, func(i):
		Settings.fullscreen = i == 1
		Settings.apply_display()
		Settings.save_settings())))
	return v


static func _section(title: String) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var l := make_label(title, 14, Color("9dba87"), F_PIXEL)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	h.add_child(l)
	var line := ColorRect.new()
	line.color = C_LINE
	line.custom_minimum_size = Vector2(0, 1)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(line)
	return h


## 단축키 목록: 칸을 누른 뒤 새 키를 누르면 바뀜 (Esc 취소). 겹치면 서로 맞바꿈.
static func build_keymap() -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 6)
	v.add_child(grid)
	var note := make_label(UI.t("칸을 누른 뒤 새 키를 누르십시오. Esc는 취소입니다. Esc · 1~3 · Enter는 고정 키입니다."), 14, C_MUTED)
	var key_buttons := {}
	var pending := {"action": "", "code": 0}
	var refresh := func():
		for a in key_buttons:
			if is_instance_valid(key_buttons[a]):
				key_buttons[a].text = Settings.key_name(a)

	# 최종 확인 상자
	var confirm := PanelContainer.new()
	var cs := box(Color(0.6, 0.45, 0.2, 0.12), C_AMBER, 1, 3)
	cs.set_content_margin_all(12)
	confirm.add_theme_stylebox_override("panel", cs)
	confirm.visible = false
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 10)
	confirm.add_child(cv)
	var ctext := rich(14, C_INK)
	cv.add_child(ctext)
	var ok_b := primary_button(UI.t("확인  (Enter)"))
	ok_b.custom_minimum_size = Vector2(0, 38)
	var no_b := secondary_button(UI.t("취소  (Esc)"))
	no_b.custom_minimum_size = Vector2(0, 38)
	cv.add_child(button_row([ok_b, no_b]))

	var release := func(node: Node):
		# 다음 프레임에 해제해서 같은 키 입력이 게임 동작으로 새지 않게 함
		node.get_tree().process_frame.connect(func(): Settings.capturing = false, CONNECT_ONE_SHOT)
	var close_confirm := func(msg: String):
		confirm.visible = false
		note.text = msg
		pending.action = ""
		refresh.call()
		release.call(confirm)
	ok_b.pressed.connect(func():
		if pending.action == "":
			return
		var action: String = pending.action
		if action == "__reset__":
			Settings.reset_keys()
			close_confirm.call(UI.t("기본값으로 되돌렸습니다."))
			return
		var other := ""
		for it in Settings.KEY_ACTIONS:
			if it[0] != action and Settings.key(it[0]) == int(pending.code):
				other = it[0]
		Settings.set_key(action, int(pending.code))
		var msg := UI.t("적용했습니다: %s → %s") % [_action_title(action), Settings.key_name(action)]
		if other != "":
			msg += "   ·   %s → %s" % [_action_title(other), Settings.key_name(other)]
		close_confirm.call(msg))
	no_b.pressed.connect(func(): close_confirm.call(UI.t("변경을 취소했습니다.")))
	for cb in [ok_b, no_b]:
		cb.gui_input.connect(func(e):
			var ke := e as InputEventKey
			if ke and ke.pressed and not ke.echo and ke.keycode == KEY_ESCAPE:
				cb.accept_event()
				Sfx.play("blip", -8.0)
				close_confirm.call(UI.t("변경을 취소했습니다.")))

	for item in Settings.KEY_ACTIONS:
		var action: String = item[0]
		var l := make_label(UI.t(item[1]), 14, C_SOFT, F_MED)
		l.custom_minimum_size = Vector2(150, 0)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		grid.add_child(l)
		var b := Button.new()
		b.text = Settings.key_name(action)
		b.custom_minimum_size = Vector2(0, 36)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_override("font", F_PIXEL)
		b.add_theme_font_size_override("font_size", 14)
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		key_buttons[action] = b
		b.pressed.connect(func():
			if b.has_meta("listening") or confirm.visible:
				return
			b.set_meta("listening", true)
			Settings.capturing = true
			b.text = UI.t("새 키를 누르십시오…")
			b.add_theme_color_override("font_color", C_AMBER)
			b.add_theme_color_override("font_focus_color", C_AMBER)
			b.grab_focus()
			Sfx.play("blip", -6.0))
		b.gui_input.connect(func(e):
			if not b.has_meta("listening"):
				return
			var ke := e as InputEventKey
			if ke == null or not ke.pressed or ke.echo:
				if e is InputEventMouseButton:
					b.accept_event()
				return
			b.accept_event()
			b.remove_meta("listening")
			b.remove_theme_color_override("font_color")
			b.remove_theme_color_override("font_focus_color")
			var code := ke.keycode if ke.keycode != 0 else ke.physical_keycode
			if code == KEY_ESCAPE:
				Sfx.play("blip", -8.0)
				close_confirm.call(UI.t("변경을 취소했습니다."))
				return
			if code in Settings.RESERVED_KEYS or code == 0:
				Sfx.play("error", -6.0)
				close_confirm.call(UI.t("%s 키는 지정할 수 없습니다. (Esc · 1~3 · Enter는 고정)") % Settings.keycode_name(code))
				return
			if code == Settings.key(action):
				close_confirm.call(UI.t("이미 %s 키입니다.") % Settings.keycode_name(code))
				return
			# 바로 바꾸지 않고 최종 확인
			pending.action = action
			pending.code = code
			b.text = Settings.keycode_name(code) + "  ?"
			var t := UI.t("[b]%s[/b] 키를 [color=#a6b19f][lb]%s[rb][/color] → [color=#dbb66d][b][lb]%s[rb][/b][/color] (으)로 바꿀까요?") % [UI.t(item[1]), Settings.key_name(action), Settings.keycode_name(code)]
			for it in Settings.KEY_ACTIONS:
				if it[0] != action and Settings.key(it[0]) == code:
					t += UI.t("\n[color=#aab4a4]이미 [b]%s[/b]에 쓰이는 키라서, %s 키는 [lb]%s[rb] → [lb]%s[rb](으)로 맞바뀝니다.[/color]") % [UI.t(it[1]), UI.t(it[1]), Settings.keycode_name(code), Settings.key_name(action)]
			ctext.text = t
			confirm.visible = true
			note.text = UI.t("단축키 변경 확인")
			Sfx.play("confirm", -6.0)
			ok_b.grab_focus())
		grid.add_child(b)
	var reset := secondary_button(UI.t("단축키 기본값으로"))
	reset.custom_minimum_size = Vector2(0, 36)
	reset.pressed.connect(func():
		if confirm.visible:
			return
		pending.action = "__reset__"
		var parts := []
		for it in Settings.KEY_ACTIONS:
			parts.append("%s [lb]%s[rb]" % [UI.t(it[1]), Settings.keycode_name(Settings.DEFAULT_KEYS[it[0]])])
		ctext.text = UI.t("[b]단축키를 모두 기본값으로 되돌릴까요?[/b]\n[color=#aab4a4]") + "  ·  ".join(parts) + "[/color]"
		confirm.visible = true
		Settings.capturing = true
		note.text = UI.t("단축키 변경 확인")
		ok_b.grab_focus())
	v.add_child(confirm)
	v.add_child(note)
	v.add_child(reset)
	return v


static func _action_title(action: String) -> String:
	for it in Settings.KEY_ACTIONS:
		if it[0] == action:
			return UI.t(it[1])
	return action


static func _indent(c: Control) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 166)
	m.add_theme_constant_override("margin_top", -6)
	m.add_child(c)
	return m


static func _speed_items(names: Array) -> Array:
	var out := []
	for i in names.size():
		var cps: float = [45.0, 90.0, 170.0, 0.0][i]
		out.append(names[i] + (UI.t("  ·  한 번에 표시") if cps <= 0.0 else UI.t("  ·  초당 %d자") % int(cps)))
	return out


## 견본 문장을 현재 텍스트 속도로 반복 타이핑
static func _run_preview(r: RichTextLabel) -> void:
	if not is_instance_valid(r):
		return
	if r.has_meta("tw"):
		var old: Tween = r.get_meta("tw")
		if old and old.is_valid():
			old.kill()
	var total := r.get_total_character_count()
	var cps := Settings.chars_per_second()
	var tw := r.create_tween().set_loops()
	if cps <= 0.0:
		r.visible_characters = -1
		tw.tween_interval(1.0)
	else:
		r.visible_characters = 0
		tw.tween_property(r, "visible_characters", total, total / cps).from(0)
		tw.tween_interval(1.2)
	r.set_meta("tw", tw)


# ---------------------------------------------------------------- 저장 슬롯 목록
## mode: "load" 또는 "save". on_pick(slot: String)
static func build_slot_list(mode: String, on_pick: Callable) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	var slots: Array = Saves.SLOTS if mode == "load" else Saves.MANUAL_SLOTS
	for slot in slots:
		var meta: Dictionary = Saves.meta(slot)
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 64)
		var head := Saves.slot_name(slot)
		if meta.is_empty():
			b.text = head + UI.t("\n비어 있음")
			b.disabled = mode == "load"
		else:
			b.text = head + "   ·   " + str(meta.get("saved_at", "")) + "\n" + Saves.describe(meta)
		os_button(b, OS_FACE, OS_INK, 13, F_MED)
		for st in ["normal", "hover", "pressed", "disabled"]:
			var sbx: BevelBox = b.get_theme_stylebox(st)
			sbx.content_margin_top = 9
			sbx.content_margin_bottom = 9
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_wire_sfx(b)
		var s: String = slot
		b.pressed.connect(func(): on_pick.call(s))
		v.add_child(b)
	return v
