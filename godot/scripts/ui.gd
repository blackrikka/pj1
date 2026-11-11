class_name UI
extends RefCounted
## 공용 UI 키트: 글꼴 · 색상 · 테마 · 레이아웃 헬퍼와 설정/저장 슬롯 패널 빌더.

const F_BODY := preload("res://fonts/Pretendard-Regular.otf")
const F_MED := preload("res://fonts/Pretendard-Medium.otf")
const F_BOLD := preload("res://fonts/Pretendard-Bold.otf")
const F_PIXEL := preload("res://fonts/Galmuri11.ttf")
const F_PIXEL_B := preload("res://fonts/Galmuri11-Bold.ttf")
const F_MONO := preload("res://fonts/GalmuriMono11.ttf")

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


static func theme() -> Theme:
	if _theme:
		return _theme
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
	t.set_stylebox("normal", type, padded(box(Color("223026"), Color("4d6347"), 1, 2)))
	t.set_stylebox("hover", type, padded(box(Color("2c3f30"), Color("7f9d6e"), 1, 2)))
	t.set_stylebox("pressed", type, padded(box(Color("1a241d"), Color("7f9d6e"), 1, 2)))
	t.set_stylebox("focus", type, box(Color(0, 0, 0, 0), C_GREEN_B, 2, 2))
	t.set_stylebox("disabled", type, padded(box(Color("161d18"), Color("2c362e"), 1, 2)))
	t.set_color("font_color", type, C_INK)
	t.set_color("font_hover_color", type, C_GREEN_B)
	t.set_color("font_pressed_color", type, C_GREEN_B)
	t.set_color("font_focus_color", type, C_INK)
	t.set_color("font_disabled_color", type, Color(C_MUTED, 0.6))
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
	s.set_corner_radius_all(radius)
	s.anti_aliasing = radius > 0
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
	style_button(b, Color("3b5239"), Color("7f9d6e"), Color("e0efd2"), 14)
	b.custom_minimum_size = Vector2(0, 44)
	_wire_sfx(b)
	return b


static func secondary_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	style_button(b, Color(0.1, 0.13, 0.11, 0.6), Color("4a5a47"), Color("b3bdad"), 14, F_MED)
	b.custom_minimum_size = Vector2(0, 44)
	_wire_sfx(b)
	return b


static func danger_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	style_button(b, Color("583933"), Color("9a645a"), Color("f6cbbf"), 14)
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
	b.add_theme_stylebox_override("normal", padded(box(Color("18211b"), Color("3b473a"), 1, 2), 14, 10))
	b.add_theme_stylebox_override("hover", padded(box(Color("1f2b22"), Color("6b8560"), 1, 2), 14, 10))
	b.add_theme_stylebox_override("pressed", padded(box(Color("26381f"), C_GREEN, 2, 2), 14, 10))
	b.add_theme_stylebox_override("hover_pressed", padded(box(Color("2b4024"), C_GREEN_B, 2, 2), 14, 10))
	b.add_theme_stylebox_override("focus", box(Color(0, 0, 0, 0), C_GREEN_B, 1, 2))
	b.add_theme_color_override("font_color", C_SOFT)
	b.add_theme_color_override("font_hover_color", C_INK)
	b.add_theme_color_override("font_pressed_color", C_GREEN_B)
	b.add_theme_color_override("font_hover_pressed_color", C_GREEN_B)
	b.add_theme_color_override("font_focus_color", C_INK)
	b.add_theme_font_override("font", F_MED)
	b.add_theme_font_size_override("font_size", 13)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_wire_sfx(b)
	return b


static func _wire_sfx(b: BaseButton) -> void:
	b.mouse_entered.connect(func():
		if not b.disabled:
			Sfx.play("hover", -10.0))
	b.pressed.connect(func(): Sfx.play("confirm", -6.0))


## 대화상자 틀: [PanelContainer, 내용 VBox] 반환
static func dialog(width: float, eyebrow: String, title: String) -> Array:
	var pc := PanelContainer.new()
	var s := box(Color("19221c"), Color(0.68, 0.76, 0.59, 0.35), 1, 3)
	s.shadow_color = Color(0, 0, 0, 0.6)
	s.shadow_size = 40
	s.set_content_margin_all(0)
	pc.add_theme_stylebox_override("panel", s)
	pc.custom_minimum_size = Vector2(width, 0)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 0)
	pc.add_child(outer)
	outer.add_child(strip("●  OMNICORP · 정보정화국", "TERMINAL 04-B"))
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 30)
	m.add_theme_constant_override("margin_right", 30)
	m.add_theme_constant_override("margin_top", 24)
	m.add_theme_constant_override("margin_bottom", 26)
	outer.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	m.add_child(v)
	if eyebrow != "":
		v.add_child(make_label(eyebrow, 12, Color("9dba87"), F_PIXEL))
	if title != "":
		var tl := make_label(title, 26, Color("eef1e3"), F_BOLD)
		v.add_child(tl)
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
	var a := make_label(left, 12, Color("8d9a8a"), F_PIXEL)
	a.autowrap_mode = TextServer.AUTOWRAP_OFF
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(a)
	var b := make_label(right, 12, Color("5f6c5e"), F_PIXEL)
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


static func build_settings() -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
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
	v.add_child(_setting_row("마스터 볼륨", vol_box))
	var fx_desc := make_label("", 12, C_MUTED)
	var fx_texts := ["브라운관 질감과 지직임을 모두 끕니다.", "옅은 주사선과 곡면 · 가끔 지직거림", "진한 주사선 · 곡면 · RGB 번짐 · 자주 지직거림"]
	fx_desc.text = fx_texts[Settings.screen_fx]
	v.add_child(_setting_row("화면 효과", _option(["끔", "약함", "강함"], Settings.screen_fx, func(i):
		Settings.screen_fx = i
		fx_desc.text = fx_texts[i]
		Settings.apply()
		Settings.save_settings()
		if i > 0:
			Crt.glitch_burst(0.5 if i == 2 else 0.3, 0.25))))
	v.add_child(_indent(fx_desc))

	# 텍스트 속도: 고르면 아래 견본 문장이 그 속도로 타이핑됨
	var preview := rich(15, C_PAPER_SOFT)
	preview.text = "제 딸은 열 살입니다. 오늘의 질서가 내일의 번영입니다."
	var pv_box := PanelContainer.new()
	var pvs := box(C_PAPER, Color(0.71, 0.76, 0.66, 0.5), 1, 2)
	pvs.content_margin_left = 14
	pvs.content_margin_right = 14
	pvs.content_margin_top = 8
	pvs.content_margin_bottom = 8
	pv_box.add_theme_stylebox_override("panel", pvs)
	pv_box.add_child(preview)
	var speed_names := ["느림", "보통", "빠름", "즉시"]
	var opt := _option(_speed_items(speed_names), Settings.text_speed, func(i):
		Settings.text_speed = i
		Settings.save_settings()
		_run_preview(preview))
	v.add_child(_setting_row("텍스트 속도", opt))
	v.add_child(_indent(pv_box))
	preview.ready.connect(func(): _run_preview(preview))
	v.add_child(_setting_row("화면 모드", _option(["창 모드", "전체 화면"], 1 if Settings.fullscreen else 0, func(i):
		Settings.fullscreen = i == 1
		Settings.apply()
		Settings.save_settings())))
	return v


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
		out.append(names[i] + ("  ·  한 번에 표시" if cps <= 0.0 else "  ·  초당 %d자" % int(cps)))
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
			b.text = head + "\n비어 있음"
			b.disabled = mode == "load"
		else:
			b.text = head + "   ·   " + str(meta.get("saved_at", "")) + "\n" + Saves.describe(meta)
		b.add_theme_stylebox_override("normal", padded(box(Color("18211b"), Color("3b473a"), 1, 2), 16, 10))
		b.add_theme_stylebox_override("hover", padded(box(Color("223026"), Color("7f9d6e"), 1, 2), 16, 10))
		b.add_theme_stylebox_override("pressed", padded(box(Color("1a241d"), C_GREEN, 1, 2), 16, 10))
		b.add_theme_stylebox_override("focus", box(Color(0, 0, 0, 0), C_GREEN_B, 2, 2))
		b.add_theme_stylebox_override("disabled", padded(box(Color("141a16"), Color("262f28"), 1, 2), 16, 10))
		b.add_theme_color_override("font_color", C_SOFT)
		b.add_theme_color_override("font_hover_color", C_GREEN_B)
		b.add_theme_color_override("font_focus_color", C_INK)
		b.add_theme_color_override("font_disabled_color", Color(C_MUTED, 0.5))
		b.add_theme_font_override("font", F_MED)
		b.add_theme_font_size_override("font_size", 13)
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_wire_sfx(b)
		var s: String = slot
		b.pressed.connect(func(): on_pick.call(s))
		v.add_child(b)
	return v
