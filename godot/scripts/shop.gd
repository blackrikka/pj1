class_name Shop
extends Control
## 퇴근 후 배급소 장면. 초록 단말기 화면에서 벗어나 누런 나트륨 등 아래 배급소 창구에 선 느낌.
## 물건 카드(도트 그림 + 가격표)를 눌러 계산대에 올리고, 오른쪽 영수증과 아래 리나의 방 상태가 즉시 바뀜.
## 데이터는 game.gd 가 만들어 넘기고(setup), 선택은 cards 버튼의 pressed 신호로 돌려줌.

const SODIUM := Color("e6b96a")
const WALL := Color("14110d")
const PAPER := Color("e9e1c8")
const INK := Color("2b261d")
const RED := Color("c4402f")

## 도트 그림 (16×16). 글자 → 색
const PAL := {
	"k": Color("1a1610"), "w": Color("ece5cc"), "g": Color("7fb35f"), "G": Color("3f6a3a"),
	"r": Color("c4402f"), "R": Color("7a2a20"), "y": Color("dbb66d"), "Y": Color("9a7a3a"),
	"b": Color("a2713f"), "B": Color("5a3d22"), "s": Color("9aa5a3"), "S": Color("5f6a69"),
	"o": Color("e8903c"), "h": Color("dfe9e6"), "p": Color("d99aa8"), "c": Color("efe0b0"),
}
const SPRITES := {
	"filter": [
		"................",
		".....kkkkkk.....",
		".....kSSSSk.....",
		"....kkkkkkkk....",
		"...kshhssssSk...",
		"..kshhssssssSk..",
		"..kshGGGGGGSSk..",
		"..kshGGwwGGSSk..",
		"..kshGwwwwGSSk..",
		"..kshGGwwGGSSk..",
		"..kshGGwwGGSSk..",
		"..kshGGGGGGSSk..",
		"..kssssssssSSk..",
		"...kSSSSSSSSk...",
		"....kkkkkkkk....",
		"................",
	],
	"heat": [
		"................",
		"......kkkk......",
		".....kyyyyk.....",
		"....kkkkkkkk....",
		"...krrrrrrrrk...",
		"..krhrrrrrrrRk..",
		"..krhrrroorrRk..",
		"..krrrroyyorRk..",
		"..krrroyyyyoRk..",
		"..krrroyyyyoRk..",
		"..krrrroyyorRk..",
		"..krrrrroorrRk..",
		"..krrrrrrrrRRk..",
		"...kRRRRRRRRk...",
		"....kkkkkkkk....",
		"................",
	],
	"food": [
		"................",
		"................",
		".kkkkkkkkkkkkkk.",
		".kcccccccccccck.",
		".kcbbbbbbbbbbck.",
		".kcbbyyybbbbbck.",
		".kcbyyyyybbbbck.",
		".kcbbyyyybbbbck.",
		".kcbbbbbbbbbbck.",
		".kcrrrrrrrrrrck.",
		".kcrwwwwwwwwrck.",
		".kcrrrrrrrrrrck.",
		".kcccccccccccck.",
		".kkkkkkkkkkkkkk.",
		"................",
		"................",
	],
	"rent": [
		"................",
		"................",
		"..kkkkkkkkkkkk..",
		"..kwwwwwwwwwwk..",
		"..kwkwwwwwwkwk..",
		"..kwwkwwwwkwwk..",
		"..kwwwkkkkwwwk..",
		"..kwwwwwwwwwwk..",
		"..kwwrrrrrrwwk..",
		"..kwwrwwwwrwwk..",
		"..kwwrrrrrrwwk..",
		"..kwwwwwwwwwwk..",
		"..kkkkkkkkkkkk..",
		"................",
		"................",
		"................",
	],
	"wish": [
		"................",
		"....kk....kk....",
		"...kppk..kppk...",
		"...kppk..kppk...",
		"...kppkkkkppk...",
		"..kkwwwwwwwwkk..",
		"..kwwwwwwwwwwk..",
		"..kwwkwwwwkwwk..",
		"..kwwwwppwwwwk..",
		"..kwwwwkkwwwwk..",
		"...kwwwwwwwwk...",
		"..kwwwwwwwwwwk..",
		"..kwwppwwppwwk..",
		"...kkkkkkkkkk...",
		"................",
		"................",
	],
}

signal receipt_done

var cards: Array = []            # Button 목록 (숫자 키 · 클릭으로 선택)
var confirm: Button
var items: Array = []            # setup 으로 받은 항목 데이터
var picked: Array = []
var cash := 0
var t := 0.0
var _goods: Array = []
var _tags: Array = []
var _marks: Array = []
var _receipt_box: VBoxContainer
var _receipt_paper: Control
var _body: Control
var _queue: Label
var _call_no := 0
var _my_no := 0
var _qt := 0.0
var _clerk: Label
var _clock: Label
var _paid: Label
var _lina_bars: Array = []
var _lina_quote: RichTextLabel
var _lina_hp: Label
var _lina_title: Label
var _day_text := ""
var _health_now := 100
var _led := 0.0


class Goods extends Control:
	var kind := "filter"
	var on := false
	var lift := 0.0

	func _draw() -> void:
		var rows: Array = SPRITES.get(kind, SPRITES.wish)
		var cell := floorf(minf(size.x, size.y) / 16.0)
		if cell < 1.0:
			return
		var w := cell * 16.0
		var ox := floorf((size.x - w) * 0.5)
		var oy := floorf(size.y - w) - lift
		# 바닥 그림자
		draw_rect(Rect2(ox + cell * 2, oy + w - cell * 0.4 + lift, w - cell * 4, cell * 0.8), Color(0, 0, 0, 0.4))
		var dim := 1.0 if on else 0.8
		for y in 16:
			var row: String = rows[y]
			for x in 16:
				var ch := row[x]
				if ch == ".":
					continue
				var c: Color = PAL[ch]
				draw_rect(Rect2(ox + x * cell, oy + y * cell, cell, cell), Color(c.r * dim, c.g * dim, c.b * dim, 1.0))


class Bg extends Control:
	var led := 0.0

	func _draw() -> void:
		var s := size
		# 나트륨 등 불빛이 위에서 내려오는 느낌
		for i in 36:
			var a := 0.085 * (1.0 - float(i) / 36.0)
			draw_rect(Rect2(0, s.y * 0.012 * i, s.x, s.y * 0.012 + 1), Color(0.9, 0.62, 0.25, a))
		# 뒷벽 타일 줄
		var step := 54.0
		var x := 0.0
		while x < s.x:
			draw_line(Vector2(x, 0), Vector2(x, s.y), Color(1, 0.9, 0.6, 0.025), 1.0)
			x += step
		# 계산대 상판
		var y0 := s.y * 0.795
		draw_rect(Rect2(0, y0, s.x, 5), Color("5a3d22"))
		draw_rect(Rect2(0, y0 + 5, s.x, 3), Color("2a1c10"))
		# 감시 카메라 (천장 모서리): 배급소에서도 기록됨
		var cp := Vector2(s.x * 0.6975, 20)
		draw_line(cp + Vector2(10, -18), cp + Vector2(-2, 2), Color("4a504c"), 4.0)
		draw_circle(cp, 11.0, Color("2b302d"))
		draw_arc(cp, 11.0, 0, TAU, 20, Color("6a726d"), 2.0)
		draw_circle(cp + Vector2(-3, 2), 5.0, Color("0d0f0e"))
		draw_circle(cp + Vector2(-3, 2), 2.0, Color(RED, 0.4 + 0.6 * led))
		# 어두운 가장자리
		draw_rect(Rect2(0, 0, 10, s.y), Color(0, 0, 0, 0.35))
		draw_rect(Rect2(s.x - 10, 0, 10, s.y), Color(0, 0, 0, 0.35))


class Barcode extends Control:
	var seed_v := 1

	func _draw() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_v
		var x := 0.0
		while x < size.x - 3:
			var w := float(rng.randi_range(1, 3))
			draw_rect(Rect2(x, 0, w, size.y), Color("2b261d"))
			x += w + float(rng.randi_range(1, 3))


class Paper extends Control:
	## 영수증 종이: 아래쪽 톱니 모양 절단선
	func _draw() -> void:
		var pts := PackedVector2Array([Vector2(0, 0), Vector2(size.x, 0)])
		var n := 16
		var tooth := 7.0
		var y := size.y - tooth
		pts.append(Vector2(size.x, y))
		for i in range(n, -1, -1):
			var x := size.x * float(i) / n
			pts.append(Vector2(x, y + (tooth if i % 2 == 0 else 0.0)))
		draw_colored_polygon(pts, PAPER)
		draw_polyline(PackedVector2Array([Vector2(0, 0), Vector2(0, y)]), Color(0, 0, 0, 0.12), 2.0)
		# 은은한 가로 질감
		var yy := 6.0
		while yy < y:
			draw_line(Vector2(0, yy), Vector2(size.x, yy), Color(0.4, 0.3, 0.15, 0.04), 1.0)
			yy += 7.0


## data: {day, date, cash, health, items:[{key, cost, name, skip, loss(+잃음/−얻음), wish, old}], rent_note}
func setup(data: Dictionary) -> void:
	items = data.items
	cash = int(data.cash)
	_health_now = int(data.health)
	_day_text = str(data.date)
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var wall := UI.Wall.new()
	wall.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(wall, self, 0, 0, 1, 1)
	_build_sign(data)
	_build_sign(data)
	_build_cards()
	_build_lina()
	_build_receipt(data)
	picked = []
	for i in items.size():
		picked.append(false)


func _build_sign(data: Dictionary) -> void:
	var win := UI.window(self, 0.03, 0.04, 0.68, 0.72, "ration.exe — " + UI.t("제4구역 배급소"))
	_body = win[1]
	var head := UI.inset(_body, 0, 0, 1, 0.15)
	UI.label(head, UI.t("제4구역 배급소"), 26, Color("f0d9a8"), 0.025, 0.06, 0.6, 0.66, HORIZONTAL_ALIGNMENT_LEFT, UI.F_PIXEL_B)
	UI.label(head, "OMNICORP RATION STATION · No.4", 13, Color("a8987a"), 0.025, 0.62, 0.6, 0.95, HORIZONTAL_ALIGNMENT_LEFT, UI.F_PIXEL)
	UI.label(head, UI.t("● 영업 중"), 14, Color("e8c97a"), 0.6, 0.08, 0.975, 0.45, HORIZONTAL_ALIGNMENT_RIGHT, UI.F_PIXEL_B)
	_call_no = randi() % 60 + 20
	_my_no = _call_no + 5 + randi() % 4
	_queue = UI.label(head, "", 14, Color("c5b58e"), 0.4, 0.48, 0.975, 0.92, HORIZONTAL_ALIGNMENT_RIGHT, UI.F_PIXEL)
	_queue.text = UI.t("호출 %04d  ·  내 번호 %04d") % [_call_no, _my_no]
	_clerk = UI.label(_body, "", 14, UI.OS_INK, 0.0, 0.155, 1.0, 0.205, HORIZONTAL_ALIGNMENT_LEFT, UI.F_MED)
	_clerk.offset_left = 6
	_clerk.text = UI.t("창구 직원: 다음 분. 사원증을 올려 주세요.")
	# 작업 표시줄
	var tbar := Panel.new()
	tbar.add_theme_stylebox_override("panel", UI.bevel(UI.OS_FACE, true, 0.0))
	tbar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(tbar, self, 0, 0.945, 1, 1)
	var tab := UI.label(tbar, "ration.exe", 13, UI.OS_INK, 0.012, 0.12, 0.16, 0.88, HORIZONTAL_ALIGNMENT_CENTER, UI.F_PIXEL_B)
	tab.add_theme_stylebox_override("normal", UI.bevel(UI.OS_FACE.darkened(0.06), false, 2.0))
	UI.label(tbar, data.date + "  ·  TERMINAL 04-B", 13, UI.OS_INK, 0.2, 0, 0.7, 1, HORIZONTAL_ALIGNMENT_LEFT, UI.F_PIXEL)
	UI.label(tbar, "● REC", 13, Color("a8322a"), 0.78, 0, 0.88, 1, HORIZONTAL_ALIGNMENT_RIGHT, UI.F_PIXEL)
	_clock = UI.label(tbar, "19:42", 14, UI.OS_INK, 0.89, 0, 0.99, 1, HORIZONTAL_ALIGNMENT_RIGHT, UI.F_PIXEL_B)


func _build_cards() -> void:
	var n := items.size()
	var area := UI.zone(_body, 0.0, 0.215, 1.0, 1.0)
	var gap := 0.012
	var cw := (1.0 - gap * (n - 1)) / n
	for i in n:
		var it: Dictionary = items[i]
		var x0 := i * (cw + gap)
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		UI.place(b, area, x0, 0.0, x0 + cw, 1.0)
		_style_card(b, false)
		cards.append(b)
		b.mouse_entered.connect(func(): Sfx.play("hover", -14.0))
		# 번호
		var num := UI.label(b, str(i + 1), 14, UI.OS_SHADE, 0.04, 0.02, 0.2, 0.09, HORIZONTAL_ALIGNMENT_LEFT, UI.F_PIXEL_B)
		num.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# 도트 그림
		var gi := UI.inset(b, 0.06, 0.06, 0.94, 0.5, Color("1d231e"))
		gi.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var g := Goods.new()
		g.kind = it.key
		g.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.place(g, b, 0.08, 0.08, 0.92, 0.5)
		_goods.append(g)
		# 이름
		var nm := UI.label(b, it.name, (16 if n <= 3 else 14), UI.OS_INK, 0.05, 0.535, 0.95, 0.65, HORIZONTAL_ALIGNMENT_CENTER, UI.F_BOLD)
		nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nm.clip_text = false
		# 가격표
		var tag := PanelContainer.new()
		var ts := UI.bevel(Color("19221c"), false, 4.0)
		tag.add_theme_stylebox_override("panel", ts)
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.place(tag, b, 0.15, 0.67, 0.85, 0.77)
		var pl := Label.new()
		pl.text = ("$%d" % int(it.cost)) if int(it.get("old", 0)) == 0 else ("$%d → $%d" % [int(it.old), int(it.cost)])
		pl.add_theme_font_override("font", UI.F_PIXEL_B)
		pl.add_theme_font_size_override("font_size", 20)
		pl.add_theme_color_override("font_color", Color("e0907e") if int(it.get("old", 0)) > 0 else Color("a6d98a"))
		pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		pl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag.add_child(pl)
		_tags.append(tag)
		# 빠뜨리면
		var sk := UI.label(b, it.skip, 13, Color("8a3326") if it.key in ["filter", "rent"] else Color("4d493c"), 0.06, 0.80, 0.94, 0.98, HORIZONTAL_ALIGNMENT_CENTER, UI.F_BODY, VERTICAL_ALIGNMENT_TOP)
		sk.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sk.clip_text = false
		# 담음 표식
		var mk := UI.label(b, UI.t("담음"), 14, UI.OS_TITLE_TXT, 0.62, 0.02, 0.97, 0.09, HORIZONTAL_ALIGNMENT_CENTER, UI.F_PIXEL_B)
		mk.add_theme_stylebox_override("normal", UI.box(UI.OS_TITLE))
		mk.visible = false
		_marks.append(mk)


func _style_card(b: Button, on: bool) -> void:
	var face := UI.OS_FACE.darkened(0.1) if on else UI.OS_FACE
	var m := 8.0
	var st_n := UI.bevel(face, not on, m)
	var st_h := UI.bevel(face.lightened(0.06), not on, m)
	for st in ["normal", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(st, st_n)
	b.add_theme_stylebox_override("hover", st_h)


func _build_lina() -> void:
	var lw := UI.window(self, 0.03, 0.74, 0.68, 0.93, UI.t("집에서 기다리는 리나") + " — family.log")
	var p := UI.inset(lw[1], 0, 0, 1, 1)
	_lina_title = UI.label(p, UI.t("집에서 기다리는 리나"), 14, Color("c9a96b"), 0.025, 0.05, 0.4, 0.3, HORIZONTAL_ALIGNMENT_LEFT, UI.F_PIXEL_B)
	var names := [UI.t("필터"), UI.t("난방"), UI.t("식탁")]
	for i in 3:
		var y := 0.34 + i * 0.21
		UI.label(p, names[i], 13, Color("a8987a"), 0.025, y, 0.1, y + 0.19, HORIZONTAL_ALIGNMENT_LEFT, UI.F_PIXEL)
		var bg := ColorRect.new()
		bg.color = Color("2a2217")
		UI.place(bg, p, 0.105, y + 0.05, 0.3, y + 0.15)
		var f := ColorRect.new()
		f.color = Color("7fb35f")
		UI.place(f, bg, 0, 0, 1, 1)
		_lina_bars.append(f)
	_lina_hp = UI.label(p, "", 14, Color("e6d9ba"), 0.33, 0.05, 0.975, 0.3, HORIZONTAL_ALIGNMENT_RIGHT, UI.F_PIXEL_B)
	_lina_quote = UI.rich(13, Color("d8c9a6"), false)
	_lina_quote.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(_lina_quote, p, 0.33, 0.36, 0.975, 0.97)


func _build_receipt(data: Dictionary) -> void:
	var rw := UI.window(self, 0.715, 0.04, 0.975, 0.72, "receipt.txt")
	_receipt_paper = UI.inset(rw[1], 0, 0, 1, 1, Color("e4dec6"))
	_receipt_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 16)
	m.add_theme_constant_override("margin_right", 16)
	m.add_theme_constant_override("margin_top", 14)
	m.add_theme_constant_override("margin_bottom", 20)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(m, _receipt_paper, 0, 0, 1, 1)
	_receipt_box = VBoxContainer.new()
	_receipt_box.add_theme_constant_override("separation", 5)
	_receipt_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(_receipt_box)
	_paid = UI.label(self, "PAID", 40, Color("2f6a2a"), 0.745, 0.3, 0.945, 0.42, HORIZONTAL_ALIGNMENT_CENTER, UI.F_PIXEL_B)
	_paid.add_theme_stylebox_override("normal", UI.bevel(Color("c9dcb8"), true, 6.0))
	_paid.pivot_offset = Vector2(100, 40)
	_paid.visible = false
	confirm = UI.primary_button(UI.t("계산하기"))
	confirm.focus_mode = Control.FOCUS_NONE
	UI.place(confirm, self, 0.715, 0.745, 0.975, 0.83)
	confirm.mouse_entered.connect(func():
		if not confirm.disabled:
			Sfx.play("hover", -14.0))
	UI.label(self, UI.t("구매 기록은 시민 등급 산정에 반영됩니다."), 13, Color("dcd7c2"), 0.715, 0.84, 0.975, 0.92, HORIZONTAL_ALIGNMENT_CENTER, UI.F_BODY, VERTICAL_ALIGNMENT_TOP)


func _rrow(l: String, r: String, size := 12, col := INK, font: Font = null) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var a := UI.make_label(l, size, col, font if font else UI.F_MED)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	h.add_child(a)
	var b := UI.make_label(r, size, col, font if font else UI.F_PIXEL_B)
	b.autowrap_mode = TextServer.AUTOWRAP_OFF
	h.add_child(b)
	return h


func _dash() -> Label:
	var d := UI.make_label("- - - - - - - - - - - - - - - - - -", 13, Color(INK, 0.5), UI.F_PIXEL)
	d.autowrap_mode = TextServer.AUTOWRAP_OFF
	d.clip_text = true
	return d


## 선택 상태가 바뀔 때마다 호출: 카드 · 영수증 · 리나의 방을 다시 그림
func refresh(sel: Array, rest: int, spend: int) -> void:
	picked = sel
	var heat_on := true
	var filter_on := true
	var food_on := true
	var loss := 0
	for i in items.size():
		var on: bool = sel[i]
		_style_card(cards[i], on)
		_goods[i].on = on
		_goods[i].lift = 10.0 if on else 0.0
		_goods[i].queue_redraw()
		_marks[i].visible = on
		var key: String = items[i].key
		if not on:
			match key:
				"heat": heat_on = false
				"filter": filter_on = false
				"food": food_on = false
			if key != "wish":
				loss += int(items[i].loss)
		elif key == "wish":
			loss -= int(items[i].loss)
	# 영수증
	for c in _receipt_box.get_children():
		c.queue_free()
	var head := UI.make_label(UI.t("OMNICORP 배급청"), 15, INK, UI.F_BOLD)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_receipt_box.add_child(head)
	var sub := UI.make_label(UI.t("제4구역 · 영수증"), 13, Color(INK, 0.7), UI.F_PIXEL)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_receipt_box.add_child(sub)
	_receipt_box.add_child(_dash())
	var any := false
	for i in items.size():
		if sel[i]:
			any = true
			_receipt_box.add_child(_rrow(items[i].name, "$%d" % int(items[i].cost)))
	if not any:
		var e := UI.make_label(UI.t("(아직 아무것도 담지 않았습니다)"), 14, Color(INK, 0.55), UI.F_MED)
		_receipt_box.add_child(e)
	_receipt_box.add_child(_dash())
	_receipt_box.add_child(_rrow(UI.t("합계"), "$%d" % spend, 13, INK, UI.F_BOLD))
	_receipt_box.add_child(_rrow(UI.t("지갑"), "$%d" % cash, 12, Color(INK, 0.75)))
	var neg := rest < 0
	_receipt_box.add_child(_rrow(UI.t("남는 돈"), ("−$%d" % -rest) if neg else "$%d" % rest, 17, RED if neg else INK, UI.F_BOLD))
	if neg:
		var w := UI.make_label(UI.t("돈이 모자랍니다. 무언가를 내려놓아야 합니다."), 11, RED, UI.F_MED)
		_receipt_box.add_child(w)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 6)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_receipt_box.add_child(spacer)
	var bc := Barcode.new()
	bc.seed_v = spend * 7 + sel.count(true) * 131 + cash
	bc.custom_minimum_size = Vector2(0, 26)
	bc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_receipt_box.add_child(bc)
	confirm.disabled = neg
	var clerk_line := UI.t("창구 직원: 확인됐습니다. 계산대로 가시죠.")
	var any_off := false
	for i in items.size():
		if not sel[i]:
			any_off = true
			match items[i].key:
				"filter": clerk_line = UI.t("창구 직원: 필터는 안 담으십니까? 기록에 남습니다.")
				"rent": clerk_line = UI.t("창구 직원: 집세 미납은 연체로 기록됩니다.")
				"food": clerk_line = UI.t("창구 직원: 식료품 없이요. 그렇게 적어 두겠습니다.")
				"heat": clerk_line = UI.t("창구 직원: 난방은 선택 품목입니다. 추워도 규정 위반은 아닙니다.")
				_: pass
			if items[i].key in ["filter", "rent"]:
				break
	if not any_off and sel.count(true) == 0:
		clerk_line = UI.t("창구 직원: 다음 분. 사원증을 올려 주세요.")
	if neg:
		clerk_line = UI.t("창구 직원: 잔액이 부족합니다. 하나 내려놓으십시오.")
	_clerk.text = clerk_line
	# 리나의 방
	var st := [filter_on, heat_on, food_on]
	var cols := [Color("7fb35f"), Color("d99a45"), Color("c9a96b")]
	for i in 3:
		_lina_bars[i].anchor_right = 1.0 if st[i] else 0.14
		_lina_bars[i].color = cols[i] if st[i] else Color("c4402f")
	var after := clampi(_health_now - loss, 0, 100)
	var arrow := " → "
	_lina_hp.text = UI.t("리나 건강") + "  %d%%%s%d%%" % [_health_now, arrow, after]
	_lina_hp.add_theme_color_override("font_color", Color("e6d9ba") if after >= _health_now else Color("e0907e"))
	var q: String
	var has_rent_skip := false
	for i in items.size():
		if items[i].key == "rent" and not sel[i]:
			has_rent_skip = true
	if not heat_on:
		q = UI.t("“아빠… 손이 시려워. 담요 하나 더 있어?”")
	elif not food_on:
		q = UI.t("“나는 배 안 고파. 진짜야. 아빠 먹어.”")
	elif not filter_on:
		q = UI.t("“마스크가 자꾸 젖어. 괜찮아, 참을 수 있어.”")
	elif has_rent_skip:
		q = UI.t("“아저씨가 또 올까? 그럼 나 자는 척할게.”")
	else:
		q = UI.t("“오늘은 방이 따뜻해! 아빠 빨리 와!”")
	_lina_quote.text = q


## 계산 연출: 영수증에 도장이 찍히고 잠시 뒤 신호를 보냄
func pay() -> void:
	confirm.disabled = true
	for c in cards:
		c.disabled = true
	Sfx.play("paper", -4.0)
	var tw := create_tween()
	tw.tween_property(_receipt_paper, "position:y", _receipt_paper.position.y + 14, 0.15)
	tw.tween_property(_receipt_paper, "position:y", _receipt_paper.position.y, 0.2)
	await get_tree().create_timer(0.35).timeout
	_paid.visible = true
	_paid.scale = Vector2(2.4, 2.4)
	var tw2 := create_tween().set_parallel(true)
	tw2.tween_property(_paid, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	Sfx.play("stamp", -6.0)
	await get_tree().create_timer(0.2).timeout
	Sfx.play("coin", -4.0)
	await get_tree().create_timer(0.75).timeout
	receipt_done.emit()


func _process(delta: float) -> void:
	t += delta
	_qt += delta
	if _qt > 2.6 and _call_no < _my_no - 1:
		_qt = 0.0
		_call_no += 1
		_queue.text = UI.t("호출 %04d  ·  내 번호 %04d") % [_call_no, _my_no]
		Sfx.play("blip", -16.0)
	var scene: Bg = get_node_or_null("Bg")
	if scene:
		scene.led = 0.5 + 0.5 * sin(t * 4.0)
		scene.queue_redraw()
