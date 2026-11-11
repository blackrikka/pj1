extends Control
## THE MODERATOR — 옴니코프 검열국 심사 터미널 (Godot 4 포팅)
## UI는 전부 코드로 구성합니다. 데이터는 res://data/*.json 에서 읽습니다.

const SAVE_PATH := "user://save_v2.json"
const BASE_WAGE := 15
const HEATING_BILL := 10
const FILTER_BILL := 20
const CAMPAIGN_LENGTHS := [3, 10, 30]
const DIFFICULTIES := {
	"easy": {"label": "쉬움", "cash": 65, "fine_from": 5, "fine": 3, "health_loss": 25},
	"medium": {"label": "중간", "cash": 42, "fine_from": 3, "fine": 5, "health_loss": 35},
	"hard": {"label": "어려움", "cash": 32, "fine_from": 2, "fine": 8, "health_loss": 45},
}
const DIFF_KEYS := ["easy", "medium", "hard"]
const ACTIONS := ["APPROVE", "REJECT", "REPORT"]
const ACTION_LABEL := {"APPROVE": "승인", "REJECT": "기각", "REPORT": "고발"}
const INT_KEYS := ["version", "day", "index", "cash", "warnings", "daughter_health", "earned_today",
	"reports_filed", "events_seen", "last_event_index", "judged", "accurate", "campaign_days"]

const FEEDBACK := {
	"approved": ["규정 대조 완료 · 심사 수당 +$2", "기록에 이상 없음 · 수당 +$2", "승인 결재가 보관되었습니다 · +$2", "검토 결과 일치 · 심사 수당 +$2", "분류 완료 · 크레딧 +$2", "정합성 검사 통과 · 심사 수당 +$2", "게시물 처리 완료 · 보상 +$2", "다음 건으로 넘어갑니다 · 수당 +$2"],
	"reported": ["고발 접수 완료 · 심사 수당 +$2", "검열국에 전송했습니다 · 보상 +$2", "감사 부서가 기록을 수신했습니다 · +$2", "감시 목록에 이관 완료 · 크레딧 +$2", "해당 게시물의 추적을 시작합니다 · 수당 +$2", "보고서가 봉인되었습니다 · 크레딧 +$2"],
	"rejected": ["규정 위반 표시 · 경고 +1", "기준 미달 판정 · 경고 +1", "감사 기록에 오류가 남았습니다 · 경고 +1", "분류 결과 불일치 · 경고 +1", "재교육 대상 기록 · 경고 +1", "오분류가 확인되었습니다 · 경고 +1"],
	"rescue": ["긴급 구호 승인 · 개인 크레딧 -$8 · 경고 +1", "규정보다 아이를 먼저 택했습니다 · -$8 · 경고 +1", "한 사람에게 약이 전달됩니다 · -$8 · 경고 +1", "이 판정은 되돌릴 수 없습니다 · 구호비 -$8 · 경고 +1"],
	"wrong_report": ["근거 없는 고발 · 경고 +1", "보고 기준 불일치 · 경고 +1", "성급한 신고가 기록되었습니다 · 경고 +1", "고발 대상 아님 · 경고 +1"],
}

# ---------------------------------------------------------------- 색상
const C_BG := Color("101613")
const C_PANEL := Color("1f2822")
const C_LINE := Color(0.75, 0.8, 0.68, 0.14)
const C_INK := Color("e1e3d6")
const C_MUTED := Color("818b7d")
const C_GREEN := Color("a7cf82")
const C_GREEN_B := Color("c4e99b")
const C_RED := Color("e07868")
const C_AMBER := Color("dbb66d")
const C_PAPER := Color("e5e3d3")
const C_PAPER_TOP := Color("d6d7c7")
const C_PAPER_INK := Color("262d25")
const C_PAPER_SOFT := Color("485046")

# ---------------------------------------------------------------- 상태
var data: Dictionary
var events: Array
var state: Dictionary = {}
var locked := true
var sel_diff := "medium"
var sel_len := 10
var shown_cash := 0.0

# 타이핑
var typing := false
var type_progress := 0.0
var type_total := 0
var type_sound_acc := 0

# 노드 참조
var font_reg: SystemFont
var font_bold: SystemFont
var stage: Control
var day_label: Label
var day_name_label: Label
var subtitle_label: Label
var clock_label: Label
var quota_label: Label
var quota_fill: ColorRect
var warn_label: Label
var warn_hint: Label
var cash_label: Label
var cash_hint: Label
var health_label: Label
var health_fill: ColorRect
var doc_num: Label
var case_status: Label
var avatar: Label
var author_name: Label
var author_id: Label
var author_ip: Label
var author_sector: Label
var doc_category: Label
var doc_time: Label
var doc_title: Label
var doc_content: Label
var callout: PanelContainer
var callout_text: RichTextLabel
var typing_status: Label
var action_buttons: Array = []
var rules_text: RichTextLabel
var ledger_text: RichTextLabel
var ledger_count: Label
var earnings_label: Label
var save_label: Label
var sound_button: Button
var toast: PanelContainer
var toast_label: Label
var toast_tween: Tween
var stamp: Panel
var stamp_label: Label
var stamp_sub: Label
var modal: Control
var modal_panel: PanelContainer
var modal_eyebrow: Label
var modal_title: Label
var modal_body: RichTextLabel
var modal_extra: VBoxContainer
var modal_buttons: GridContainer

# 사운드
var sound_on := true
var players: Array = []
var snd_key: AudioStreamWAV
var snd_stamp: AudioStreamWAV
var snd_siren: AudioStreamWAV
var snd_blip: AudioStreamWAV
var snd_static: AudioStreamWAV
var snd_power: AudioStreamWAV
var static_player: AudioStreamPlayer

# 브라운관
var crt_mat: ShaderMaterial
var crt_on := true
var glitch := 0.0
var glitch_timer := 6.0
var power := 0.0


func _ready() -> void:
	randomize()
	data = _load_json("res://data/game_data.json")
	events = _load_json("res://data/events.json")
	_build_fonts()
	_build_audio()
	_build_ui()
	var saved = _read_save()
	state = saved if saved != null else _fresh_state(sel_diff, sel_len)
	shown_cash = state.cash
	render()
	show_idle_case()
	crt_power_on()
	show_welcome()


func _load_json(path: String):
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("데이터 파일을 열 수 없습니다: " + path)
		return {}
	return JSON.parse_string(f.get_as_text())


# ================================================================ 저장
func _fresh_state(diff: String, days: int) -> Dictionary:
	var d: String = diff if DIFFICULTIES.has(diff) else "medium"
	return {
		"version": 2, "day": 1, "index": 0, "cash": DIFFICULTIES[d].cash, "warnings": 0,
		"daughter_health": 100, "earned_today": 0, "rescued_child": false, "reports_filed": 0,
		"entries_today": [], "events_seen": 0, "last_event_index": 0, "judged": 0, "accurate": 0,
		"completed": false, "failed": false, "started": false,
		"difficulty": d, "campaign_days": days if days in CAMPAIGN_LENGTHS else 10,
	}


func _read_save():
	if not FileAccess.file_exists(SAVE_PATH):
		return null
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return null
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return null
	for k in INT_KEYS:
		if parsed.has(k):
			parsed[k] = int(parsed[k])
	var base := _fresh_state("medium", 10)
	for k in base.keys():
		if not parsed.has(k):
			parsed[k] = base[k]
	if parsed.version != 2 or parsed.day < 1 or parsed.day > parsed.campaign_days or not DIFFICULTIES.has(parsed.difficulty):
		return null
	for e in parsed.entries_today:
		e.index = int(e.index)
	return parsed


func save_game() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		save_label.text = "기록을 저장할 수 없음"
		return
	f.store_string(JSON.stringify(state))
	save_label.text = "● 기록 자동 저장됨"


func delete_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


# ================================================================ 데이터 접근
func day_data() -> Dictionary:
	return data.days[state.day - 1]


func current_post() -> Dictionary:
	return day_data().posts[state.index]


func diff() -> Dictionary:
	return DIFFICULTIES[state.difficulty]


func quota() -> int:
	return int(data.dailyQuota)


func pad2(n) -> String:
	return "%02d" % int(n)


func money(n) -> String:
	n = int(n)
	return ("−$%d" % -n) if n < 0 else ("$%d" % n)


# ================================================================ 폰트 · 사운드
func _build_fonts() -> void:
	var names := PackedStringArray(["Malgun Gothic", "맑은 고딕", "Apple SD Gothic Neo", "Noto Sans CJK KR", "Noto Sans KR", "NanumGothic", "WenQuanYi Zen Hei"])
	font_reg = SystemFont.new()
	font_reg.font_names = names
	font_reg.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	font_bold = SystemFont.new()
	font_bold.font_names = names
	font_bold.font_weight = 700
	var th := Theme.new()
	th.default_font = font_reg
	th.default_font_size = 14
	theme = th


func _make_wav(seconds: float, gen: Callable) -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * seconds)
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in n:
		var v: float = clampf(gen.call(float(i) / rate), -1.0, 1.0)
		bytes.encode_s16(i * 2, int(v * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = bytes
	return w


func _build_audio() -> void:
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	snd_key = _make_wav(0.022, func(t): return signf(sin(TAU * 900.0 * t)) * 0.10 * (1.0 - t / 0.022))
	snd_stamp = _make_wav(0.28, func(t):
		var thump := sin(TAU * (95.0 - 140.0 * t) * t) * exp(-t * 14.0)
		var noise := randf_range(-1.0, 1.0) * exp(-t * 38.0) * 0.45
		return (thump + noise) * 0.9)
	snd_siren = _make_wav(1.7, func(t):
		var env := clampf(t / 0.1, 0.0, 1.0) * clampf((1.7 - t) / 0.3, 0.0, 1.0)
		return sin(TAU * 520.0 * t + 14.0 * sin(TAU * 1.2 * t)) * 0.16 * env)
	snd_static = _make_wav(0.5, func(t):
		var crackle := randf_range(-1.0, 1.0) * (0.55 + 0.45 * signf(sin(TAU * 31.0 * t)))
		return crackle * 0.16 * clampf((0.5 - t) / 0.2, 0.0, 1.0))
	snd_power = _make_wav(1.2, func(t):
		var thunk := sin(TAU * 60.0 * t) * exp(-t * 9.0) * 0.6
		var whine := sin(TAU * (9000.0 + 6000.0 * minf(t, 0.4)) * t) * 0.025 * clampf(t / 0.2, 0.0, 1.0) * clampf((1.2 - t) / 0.5, 0.0, 1.0)
		var buzz := randf_range(-1.0, 1.0) * exp(-t * 5.0) * 0.12
		return thunk + whine + buzz)
	static_player = AudioStreamPlayer.new()
	add_child(static_player)
	snd_blip = _make_wav(0.09, func(t): return sin(TAU * (660.0 + 900.0 * t) * t) * 0.18 * (1.0 - t / 0.09))


func play(s: AudioStream, vol_db := 0.0, pitch := 1.0) -> void:
	if not sound_on:
		return
	for p in players:
		if not p.playing:
			p.stream = s
			p.volume_db = vol_db
			p.pitch_scale = pitch
			p.play()
			return


# ================================================================ UI 헬퍼
func _box(bg: Color, border := Color(0, 0, 0, 0), bw := 0, radius := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	return s


func _place(c: Control, parent: Control, l: float, t: float, r: float, b: float) -> Control:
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


func _panel(parent: Control, l: float, t: float, r: float, b: float, style: StyleBox) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", style)
	_place(p, parent, l, t, r, b)
	return p


func _label(parent: Control, text: String, size: int, color: Color, l: float, t: float, r: float, b: float,
		align := HORIZONTAL_ALIGNMENT_LEFT, bold := false, valign := VERTICAL_ALIGNMENT_CENTER) -> Label:
	var lb := Label.new()
	lb.text = text
	lb.add_theme_font_size_override("font_size", size)
	lb.add_theme_color_override("font_color", color)
	if bold:
		lb.add_theme_font_override("font", font_bold)
	lb.horizontal_alignment = align
	lb.vertical_alignment = valign
	lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lb.clip_text = true
	lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(lb, parent, l, t, r, b)
	return lb


func _rich(parent: Control, size: int, color: Color) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.scroll_active = false
	r.fit_content = false
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_font_size_override("normal_font_size", size)
	r.add_theme_font_size_override("bold_font_size", size)
	r.add_theme_font_override("normal_font", font_reg)
	r.add_theme_font_override("bold_font", font_bold)
	r.add_theme_color_override("default_color", color)
	r.add_theme_constant_override("line_separation", 5)
	parent.add_child(r)
	return r


func _style_button(b: Button, bg: Color, border: Color, fg: Color, size := 14) -> void:
	b.add_theme_stylebox_override("normal", _box(bg, border, 1, 2))
	b.add_theme_stylebox_override("hover", _box(bg.lightened(0.12), border.lightened(0.2), 1, 2))
	b.add_theme_stylebox_override("pressed", _box(bg.darkened(0.15), border, 1, 2))
	b.add_theme_stylebox_override("focus", _box(Color(0, 0, 0, 0), C_GREEN_B, 2, 2))
	b.add_theme_stylebox_override("disabled", _box(bg.darkened(0.35), border.darkened(0.4), 1, 2))
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, fg)
	b.add_theme_color_override("font_disabled_color", Color(fg, 0.35))
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_font_override("font", font_bold)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


# ================================================================ UI 구성
func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = C_BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var glow := _panel(self, 0.1, 0.15, 0.7, 0.85, _box(Color(0.29, 0.37, 0.25, 0.06), Color(0, 0, 0, 0), 0, 400))
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE

	stage = Control.new()
	stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stage)

	# 상단 바
	var top := _panel(stage, 0, 0, 1, 0.09, _box(Color(0.06, 0.086, 0.07, 0.85)))
	var line := ColorRect.new()
	line.color = C_LINE
	_place(line, top, 0, 1, 1, 1)
	line.offset_top = -1
	_label(top, "◇", 24, C_GREEN, 0.02, 0, 0.05, 1, HORIZONTAL_ALIGNMENT_CENTER, true)
	_label(top, "OMNICORP", 14, C_INK, 0.055, 0.12, 0.3, 0.55, HORIZONTAL_ALIGNMENT_LEFT, true)
	_label(top, "정보정화국 · 제4지부", 10, C_MUTED, 0.055, 0.5, 0.3, 0.9)
	_label(top, "●  단말기 연결됨   |   2089.04.17", 11, Color("929a8e"), 0.45, 0, 0.84, 1, HORIZONTAL_ALIGNMENT_RIGHT)
	sound_button = Button.new()
	sound_button.text = "♫ SOUND ON"
	sound_button.focus_mode = Control.FOCUS_NONE
	_style_button(sound_button, Color(0, 0, 0, 0), C_LINE, Color("a6b19f"), 11)
	_place(sound_button, top, 0.86, 0.22, 0.98, 0.78)
	sound_button.pressed.connect(func():
		sound_on = not sound_on
		sound_button.text = "♫ SOUND ON" if sound_on else "♫ SOUND OFF")

	# 제목 줄
	subtitle_label = _label(stage, "", 10, C_MUTED, 0.03, 0.105, 0.5, 0.14)
	day_label = _label(stage, "DAY 01", 26, C_GREEN_B, 0.03, 0.135, 0.2, 0.2, HORIZONTAL_ALIGNMENT_LEFT, true)
	day_name_label = _label(stage, "", 22, C_INK, 0.145, 0.135, 0.5, 0.2)
	_label(stage, "SHIFT TIME", 9, C_MUTED, 0.5, 0.105, 0.66, 0.14, HORIZONTAL_ALIGNMENT_RIGHT)
	clock_label = _label(stage, "09:00", 26, C_INK, 0.5, 0.135, 0.66, 0.2, HORIZONTAL_ALIGNMENT_RIGHT, true)

	# 지표
	var met := _panel(stage, 0.03, 0.215, 0.66, 0.33, _box(Color(0.12, 0.15, 0.13, 0.8), C_LINE, 1))
	var cols := [0.0, 0.25, 0.47, 0.75, 1.0]
	for i in range(1, 4):
		var d := ColorRect.new()
		d.color = C_LINE
		_place(d, met, cols[i], 0, cols[i], 1)
		d.offset_right = 1
	_label(met, "오늘 처리량", 10, Color("99a294"), 0.02, 0.06, 0.24, 0.32)
	quota_label = _label(met, "00 / 15", 21, C_INK, 0.02, 0.3, 0.24, 0.68, HORIZONTAL_ALIGNMENT_LEFT, true)
	var qbg := ColorRect.new()
	qbg.color = Color("3b463b")
	_place(qbg, met, 0.02, 0.78, 0.23, 0.82)
	quota_fill = ColorRect.new()
	quota_fill.color = C_GREEN
	_place(quota_fill, qbg, 0, 0, 0, 1)

	_label(met, "누적 경고", 10, Color("99a294"), 0.27, 0.06, 0.46, 0.32)
	warn_label = _label(met, "00 회", 21, C_INK, 0.27, 0.3, 0.46, 0.68, HORIZONTAL_ALIGNMENT_LEFT, true)
	warn_hint = _label(met, "", 9, Color("788374"), 0.27, 0.68, 0.46, 0.95)

	_label(met, "보유 크레딧", 10, Color("99a294"), 0.49, 0.06, 0.74, 0.32)
	cash_label = _label(met, "$042", 21, C_GREEN_B, 0.49, 0.3, 0.74, 0.68, HORIZONTAL_ALIGNMENT_LEFT, true)
	cash_hint = _label(met, "", 9, Color("788374"), 0.49, 0.68, 0.745, 0.95)

	_label(met, "가족 의료 필터", 10, Color("99a294"), 0.77, 0.06, 0.98, 0.32)
	health_label = _label(met, "100%", 21, C_AMBER, 0.77, 0.3, 0.98, 0.68, HORIZONTAL_ALIGNMENT_LEFT, true)
	var hbg := ColorRect.new()
	hbg.color = Color("3b463b")
	_place(hbg, met, 0.77, 0.78, 0.97, 0.82)
	health_fill = ColorRect.new()
	health_fill.color = C_GREEN
	_place(health_fill, hbg, 0, 0, 1, 1)

	# 문서 카드
	var card := _panel(stage, 0.03, 0.35, 0.66, 0.765, _box(C_PAPER, Color(0.71, 0.76, 0.66, 0.4), 1))
	_panel(card, 0, 0, 1, 0.11, _box(C_PAPER_TOP))
	doc_num = _label(card, "▤  검토 문서   DOC —", 11, Color("465044"), 0.025, 0, 0.6, 0.11)
	case_status = _label(card, "● 심사 대기", 10, Color("798470"), 0.6, 0, 0.975, 0.11, HORIZONTAL_ALIGNMENT_RIGHT)
	avatar = Label.new()
	avatar.text = "?"
	avatar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	avatar.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	avatar.add_theme_font_override("font", font_bold)
	avatar.add_theme_font_size_override("font_size", 18)
	avatar.add_theme_color_override("font_color", Color("526249"))
	var av_bg := _panel(card, 0.025, 0.14, 0.075, 0.28, _box(Color("c7cebc"), Color("bac2ad"), 1))
	_place(avatar, av_bg, 0, 0, 1, 1)
	_label(card, "게시자 식별 정보", 9, Color("818779"), 0.09, 0.13, 0.42, 0.19)
	author_name = _label(card, "문서 대기 중", 14, C_PAPER_INK, 0.09, 0.18, 0.42, 0.25, HORIZONTAL_ALIGNMENT_LEFT, true)
	author_id = _label(card, "ID: —", 10, Color("818779"), 0.09, 0.245, 0.42, 0.3)
	_label(card, "접속 주소", 9, Color("818779"), 0.45, 0.13, 0.7, 0.19)
	author_ip = _label(card, "—. —. —", 15, Color("394339"), 0.45, 0.18, 0.7, 0.27, HORIZONTAL_ALIGNMENT_LEFT, true)
	_label(card, "거주 구역", 9, Color("818779"), 0.73, 0.13, 0.975, 0.19)
	author_sector = _label(card, "구역 —", 15, Color("394339"), 0.73, 0.18, 0.975, 0.27, HORIZONTAL_ALIGNMENT_LEFT, true)
	var sep := ColorRect.new()
	sep.color = Color(0.2, 0.24, 0.2, 0.13)
	_place(sep, card, 0, 0.32, 1, 0.32)
	sep.offset_bottom = 1
	doc_category = _label(card, "시민 게시물", 10, Color("839078"), 0.035, 0.34, 0.6, 0.4)
	doc_time = _label(card, "08:59", 10, Color("839078"), 0.6, 0.34, 0.965, 0.4, HORIZONTAL_ALIGNMENT_RIGHT)
	doc_title = _label(card, "다음 게시물이 도착하기를 기다리는 중", 19, C_PAPER_INK, 0.035, 0.4, 0.965, 0.5, HORIZONTAL_ALIGNMENT_LEFT, true)
	doc_content = _label(card, "", 15, C_PAPER_SOFT, 0.035, 0.51, 0.965, 0.72, HORIZONTAL_ALIGNMENT_LEFT, false, VERTICAL_ALIGNMENT_TOP)
	doc_content.add_theme_constant_override("line_spacing", 8)
	callout = PanelContainer.new()
	var cs := _box(Color(0.67, 0.45, 0.29, 0.1), Color("bb865e"), 0)
	cs.border_width_left = 3
	cs.content_margin_left = 12
	cs.content_margin_right = 10
	cs.content_margin_top = 6
	cs.content_margin_bottom = 6
	callout.add_theme_stylebox_override("panel", cs)
	_place(callout, card, 0.035, 0.72, 0.965, 0.9)
	callout_text = _rich(callout, 11, Color("78583e"))
	callout_text.fit_content = true
	callout.visible = false
	var bot := ColorRect.new()
	bot.color = Color(0.2, 0.24, 0.2, 0.13)
	_place(bot, card, 0, 0.92, 1, 0.92)
	bot.offset_bottom = 1
	_label(card, "●  원본 데이터 무결성 확인", 9, Color("858b7b"), 0.025, 0.92, 0.5, 1)
	typing_status = _label(card, "입력 대기", 9, Color("858b7b"), 0.5, 0.92, 0.975, 1, HORIZONTAL_ALIGNMENT_RIGHT)

	# 판정 버튼
	_label(stage, "판정 기록", 11, Color("b9c0b1"), 0.03, 0.775, 0.3, 0.805, HORIZONTAL_ALIGNMENT_LEFT, true)
	_label(stage, "단축키 A · R · F   |   Space 타이핑 건너뛰기", 10, Color("7e897c"), 0.3, 0.775, 0.66, 0.805, HORIZONTAL_ALIGNMENT_RIGHT)
	var specs := [
		["✓  APPROVE   통과 · 승인", Color("2c3f30"), Color("617d5b"), Color("c6e7ae")],
		["×  REJECT   기각 · 반려", Color("4a3230"), Color("8b5d53"), Color("efaea1")],
		["⚑  REPORT   고발 · 신고", Color("2a2e2c"), Color("646b65"), Color("d0d1c5")],
	]
	for i in 3:
		var b := Button.new()
		b.text = specs[i][0]
		b.focus_mode = Control.FOCUS_NONE
		b.disabled = true
		_style_button(b, specs[i][1], specs[i][2], specs[i][3], 14)
		var x0 := 0.03 + i * 0.2133
		_place(b, stage, x0, 0.81, x0 + 0.2033, 0.9)
		var act: String = ACTIONS[i]
		b.pressed.connect(func(): choose_action(act))
		b.mouse_entered.connect(func():
			if not b.disabled:
				play(snd_key, -12.0, 0.6))
		action_buttons.append(b)
	_label(stage, "▣ 모든 판정은 되돌릴 수 없으며 사내 기록에 남습니다.", 9, Color("778176"), 0.03, 0.905, 0.66, 0.935)

	# 오른쪽: 규정집
	var rules := _panel(stage, 0.69, 0.105, 0.97, 0.58, _box(Color(C_PANEL, 0.9), C_LINE, 1))
	_label(rules, "직원용 열람 자료", 9, C_MUTED, 0.06, 0.02, 0.8, 0.07)
	_label(rules, "오늘의 규정집", 17, C_INK, 0.06, 0.06, 0.8, 0.14, HORIZONTAL_ALIGNMENT_LEFT, true)
	var seal := _label(rules, "규정", 10, Color("dd8c7b"), 0.8, 0.04, 0.94, 0.13, HORIZONTAL_ALIGNMENT_CENTER, true)
	seal.add_theme_stylebox_override("normal", _box(Color(0, 0, 0, 0), Color("a9675e"), 1))
	rules_text = _rich(rules, 11, Color("c4cbbd"))
	_place(rules_text, rules, 0.06, 0.16, 0.95, 0.98)
	rules_text.scroll_active = true
	rules_text.mouse_filter = Control.MOUSE_FILTER_PASS

	# 오른쪽: 근무 기록부
	var ledger := _panel(stage, 0.69, 0.595, 0.97, 0.935, _box(Color(C_PANEL, 0.9), C_LINE, 1))
	_label(ledger, "최근 판정", 9, C_MUTED, 0.06, 0.03, 0.6, 0.11)
	_label(ledger, "근무 기록부", 16, C_INK, 0.06, 0.1, 0.6, 0.22, HORIZONTAL_ALIGNMENT_LEFT, true)
	ledger_count = _label(ledger, "00 / 15", 10, Color("93a189"), 0.6, 0.1, 0.94, 0.22, HORIZONTAL_ALIGNMENT_RIGHT)
	ledger_text = _rich(ledger, 11, Color("b8c1b3"))
	_place(ledger_text, ledger, 0.06, 0.25, 0.95, 0.85)
	var lsep := ColorRect.new()
	lsep.color = C_LINE
	_place(lsep, ledger, 0, 0.86, 1, 0.86)
	lsep.offset_bottom = 1
	_label(ledger, "오늘 예상 수당", 10, Color("899386"), 0.06, 0.86, 0.6, 1)
	earnings_label = _label(ledger, "$00", 12, C_GREEN_B, 0.6, 0.86, 0.94, 1, HORIZONTAL_ALIGNMENT_RIGHT, true)

	# 상태 바
	_label(stage, "●  TERMINAL 04-B · INTERNAL NETWORK", 9, Color("697569"), 0.03, 0.955, 0.4, 0.99)
	save_label = _label(stage, "기록 저장 대기", 9, Color("697569"), 0.4, 0.955, 0.6, 0.99, HORIZONTAL_ALIGNMENT_CENTER)
	_label(stage, "F9 브라운관 효과 · F11 전체 화면   |   OMNICORP © 2089 · 질서는 번영입니다", 9, Color("697569"), 0.55, 0.955, 0.97, 0.99, HORIZONTAL_ALIGNMENT_RIGHT)

	# 도장
	var ss := _box(Color(0.09, 0.17, 0.11, 0.8), C_GREEN, 9, 138)
	ss.anti_aliasing_size = 1.5
	ss.corner_detail = 24
	ss.shadow_color = Color(C_GREEN, 0.35)
	ss.shadow_size = 30
	stamp = _panel(self, 0.5, 0.5, 0.5, 0.5, ss)
	stamp.offset_left = -150
	stamp.offset_right = 150
	stamp.offset_top = -150
	stamp.offset_bottom = 150
	stamp.pivot_offset = Vector2(150, 150)
	stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stamp_label = _label(stamp, "", 52, C_GREEN, 0, 0.28, 1, 0.62, HORIZONTAL_ALIGNMENT_CENTER, true)
	stamp_sub = _label(stamp, "", 12, C_GREEN, 0, 0.6, 1, 0.72, HORIZONTAL_ALIGNMENT_CENTER)
	stamp.visible = false

	# 토스트
	toast = PanelContainer.new()
	var ts := _box(Color(0.094, 0.14, 0.106, 0.97), Color("61785a"), 1, 2)
	ts.content_margin_left = 18
	ts.content_margin_right = 18
	ts.content_margin_top = 10
	ts.content_margin_bottom = 10
	toast.add_theme_stylebox_override("panel", ts)
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(toast, self, 0.15, 0.85, 0.85, 0.85)
	toast.grow_vertical = Control.GROW_DIRECTION_BEGIN
	toast_label = Label.new()
	toast_label.add_theme_font_size_override("font_size", 13)
	toast_label.add_theme_color_override("font_color", Color("d7e5ca"))
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast.add_child(toast_label)
	toast.modulate.a = 0.0


	# 모달 (CRT 위)
	modal = ColorRect.new()
	modal.color = Color(0.016, 0.03, 0.024, 0.8)
	modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(modal)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.add_child(center)
	modal_panel = PanelContainer.new()
	modal_panel.custom_minimum_size = Vector2(620, 0)
	var ms := _box(Color("202923"), Color(0.68, 0.76, 0.59, 0.38), 1, 2)
	ms.shadow_color = Color(0, 0, 0, 0.55)
	ms.shadow_size = 40
	modal_panel.add_theme_stylebox_override("panel", ms)
	center.add_child(modal_panel)
	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 0)
	modal_panel.add_child(mv)
	var mtop := _modal_strip("●  정보정화국 · 내부 공지", "04-B")
	mv.add_child(mtop)
	var mm := MarginContainer.new()
	for side in ["left", "right"]:
		mm.add_theme_constant_override("margin_" + side, 30)
	mm.add_theme_constant_override("margin_top", 24)
	mm.add_theme_constant_override("margin_bottom", 20)
	mv.add_child(mm)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 12)
	mm.add_child(inner)
	modal_eyebrow = Label.new()
	modal_eyebrow.add_theme_font_size_override("font_size", 10)
	modal_eyebrow.add_theme_color_override("font_color", Color("9dba87"))
	inner.add_child(modal_eyebrow)
	modal_title = Label.new()
	modal_title.add_theme_font_size_override("font_size", 23)
	modal_title.add_theme_font_override("font", font_bold)
	modal_title.add_theme_color_override("font_color", Color("e5e8d9"))
	modal_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inner.add_child(modal_title)
	modal_body = _rich(inner, 13, Color("aab4a4"))
	modal_body.fit_content = true
	modal_body.custom_minimum_size = Vector2(560, 0)
	modal_extra = VBoxContainer.new()
	modal_extra.add_theme_constant_override("separation", 10)
	inner.add_child(modal_extra)
	var bm := MarginContainer.new()
	for side in ["left", "right"]:
		bm.add_theme_constant_override("margin_" + side, 30)
	bm.add_theme_constant_override("margin_bottom", 22)
	mv.add_child(bm)
	modal_buttons = GridContainer.new()
	modal_buttons.add_theme_constant_override("h_separation", 10)
	modal_buttons.add_theme_constant_override("v_separation", 10)
	bm.add_child(modal_buttons)
	mv.add_child(_modal_strip("본 문서는 기밀입니다.", "OMNICORP SECURITY DIVISION"))
	modal.visible = false

	# 브라운관 후처리: 모든 UI(모달 포함) 위에서 화면 전체를 다시 그림
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	var crt := ColorRect.new()
	crt.set_anchors_preset(Control.PRESET_FULL_RECT)
	crt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crt_mat = ShaderMaterial.new()
	crt_mat.shader = load("res://crt.gdshader")
	crt.material = crt_mat
	var bbc := BackBufferCopy.new()
	bbc.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	layer.add_child(bbc)
	layer.add_child(crt)


func _modal_strip(left: String, right: String) -> Control:
	var pc := PanelContainer.new()
	var s := _box(Color(0, 0, 0, 0.12))
	s.content_margin_left = 20
	s.content_margin_right = 20
	s.content_margin_top = 9
	s.content_margin_bottom = 9
	pc.add_theme_stylebox_override("panel", s)
	var h := HBoxContainer.new()
	pc.add_child(h)
	var a := Label.new()
	a.text = left
	a.add_theme_font_size_override("font_size", 9)
	a.add_theme_color_override("font_color", Color("8d9a8a"))
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(a)
	var b := Label.new()
	b.text = right
	b.add_theme_font_size_override("font_size", 9)
	b.add_theme_color_override("font_color", Color("677466"))
	h.add_child(b)
	return pc


# ================================================================ 모달
## buttons: [{label, on, style(0 기본/1 보조/2 위험)}]
func show_modal(eyebrow: String, title: String, body: String, buttons: Array, extra: Control = null) -> void:
	modal_eyebrow.text = eyebrow
	modal_title.text = title
	modal_body.text = body
	for c in modal_extra.get_children():
		c.queue_free()
	if extra != null:
		modal_extra.add_child(extra)
	modal_extra.visible = extra != null
	for c in modal_buttons.get_children():
		modal_buttons.remove_child(c)
		c.queue_free()
	modal_buttons.columns = 1 if buttons.size() == 1 else 2
	var first: Button = null
	for i in buttons.size():
		var cfg: Dictionary = buttons[i]
		var b := Button.new()
		var prefix := ("%d · " % (i + 1)) if buttons.size() > 1 else ""
		b.text = prefix + cfg.label
		b.custom_minimum_size = Vector2(275 if buttons.size() > 1 else 560, 46)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var style: int = cfg.get("style", 0)
		if style == 1:
			_style_button(b, Color(0, 0, 0, 0), C_LINE, Color("a0aa9b"), 12)
		elif style == 2:
			_style_button(b, Color("583933"), Color("85584f"), Color("f0c2b5"), 12)
		else:
			_style_button(b, Color("3b5239"), Color("718564"), Color("d7e7c9"), 12)
		var cb: Callable = cfg.get("on", Callable())
		b.pressed.connect(func():
			play(snd_blip, -6.0)
			hide_modal()
			if cb.is_valid():
				cb.call())
		modal_buttons.add_child(b)
		if first == null:
			first = b
	modal.visible = true
	modal.modulate.a = 0.0
	modal_panel.scale = Vector2(0.98, 0.98)
	modal_panel.pivot_offset = modal_panel.size / 2
	var tw := create_tween().set_parallel(true)
	tw.tween_property(modal, "modulate:a", 1.0, 0.22)
	tw.tween_property(modal_panel, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if first:
		first.call_deferred("grab_focus")


func hide_modal() -> void:
	modal.visible = false


# ================================================================ 흐름
func show_welcome() -> void:
	var saved = _read_save()
	if saved != null and (saved.completed or saved.failed):
		state = saved
		render()
		show_modal("검열국 단말기 04-B", "완료된 근무 기록이 있습니다",
			"마지막 기록을 다시 확인하거나 새로운 캠페인을 시작할 수 있습니다.\n\n[b]%d일 캠페인 · %s · 최종 크레딧 %s[/b]" % [saved.campaign_days, DIFFICULTIES[saved.difficulty].label, money(saved.cash)],
			[{"label": "최종 기록 보기", "on": func(): finish_game(saved.failed)},
			 {"label": "새 캠페인", "style": 1, "on": func(): show_setup(saved)}])
	elif saved != null:
		state = saved
		shown_cash = state.cash
		render()
		show_modal("검열국 단말기 04-B", "기록된 근무가 있습니다",
			"진행 중인 기록을 불러오시겠습니까?\n\n[b]DAY %s / %d[/b] · %s · 처리 %s / %d · 보유 크레딧 %s" % [pad2(saved.day), saved.campaign_days, DIFFICULTIES[saved.difficulty].label, pad2(saved.index), quota(), money(saved.cash)],
			[{"label": "기록 이어하기", "on": func(): open_shift_if_needed()},
			 {"label": "새 캠페인", "style": 1, "on": func(): show_setup(saved)}])
	else:
		show_setup(null)


func _setup_controls() -> Control:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 6)
	var summary := Label.new()
	var make_opt := func(title: String, items: Array, selected: int, on_pick: Callable) -> VBoxContainer:
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var t := Label.new()
		t.text = title
		t.add_theme_font_override("font", font_bold)
		t.add_theme_font_size_override("font_size", 12)
		t.add_theme_color_override("font_color", Color("c4cfbd"))
		v.add_child(t)
		var o := OptionButton.new()
		for it in items:
			o.add_item(it)
		o.select(selected)
		o.custom_minimum_size = Vector2(270, 38)
		o.add_theme_stylebox_override("normal", _box(Color("18211b"), Color("56654f"), 1))
		o.add_theme_stylebox_override("hover", _box(Color("1e2a22"), Color("718564"), 1))
		o.add_theme_stylebox_override("focus", _box(Color(0, 0, 0, 0), C_GREEN_B, 1))
		o.add_theme_color_override("font_color", Color("e0e5d7"))
		o.item_selected.connect(on_pick)
		v.add_child(o)
		return v
	var dlabels := []
	for k in DIFF_KEYS:
		dlabels.append(DIFFICULTIES[k].label)
	var llabels := []
	for n in CAMPAIGN_LENGTHS:
		llabels.append("%d일 캠페인" % n)
	var update_summary := func():
		var d = DIFFICULTIES[sel_diff]
		summary.text = "초기 자금 $%d · %d회째 경고부터 $%d 벌금 · 필터 미구매 시 건강 -%d%%\n1~3일차 스토리 후 규정 심사가 이어집니다." % [d.cash, d.fine_from, d.fine, d.health_loss]
	grid.add_child(make_opt.call("난이도", dlabels, DIFF_KEYS.find(sel_diff), func(i):
		sel_diff = DIFF_KEYS[i]
		update_summary.call()))
	grid.add_child(make_opt.call("근무 기간", llabels, CAMPAIGN_LENGTHS.find(sel_len), func(i): sel_len = CAMPAIGN_LENGTHS[i]))
	var wrap := VBoxContainer.new()
	wrap.add_child(grid)
	summary.add_theme_font_size_override("font_size", 10)
	summary.add_theme_color_override("font_color", Color("899588"))
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary.custom_minimum_size = Vector2(560, 0)
	wrap.add_child(summary)
	update_summary.call()
	return wrap


func show_setup(saved) -> void:
	var prior := ""
	if saved != null:
		prior = "\n\n새 캠페인을 시작하면 진행 중인 기록은 교체됩니다. 현재: [b]DAY %s · %s[/b]" % [pad2(saved.day), money(saved.cash)]
	var buttons := [{"label": "새 캠페인 시작" if saved != null else "근무 시작", "style": 2 if saved != null else 0,
		"on": func(): start_new_game()}]
	if saved != null:
		buttons.append({"label": "돌아가기", "style": 1, "on": func(): show_welcome()})
	show_modal("새 근무 기록" if saved != null else "OMNICORP · 정보정화국",
		"새 캠페인 설정" if saved != null else "오늘의 질서가 내일의 번영입니다.",
		"옴니코프 정보정화국의 심사 담당자로서 매일 15건의 게시물을 처리하고 가족의 생계를 책임지십시오. 승인·기각·고발 판정은 되돌릴 수 없으며 근무 기록은 자동 저장됩니다." + prior,
		buttons, _setup_controls())


func start_new_game() -> void:
	state = _fresh_state(sel_diff, sel_len)
	state.started = true
	shown_cash = state.cash
	save_game()
	render()
	show_daily_briefing(true)


func open_shift_if_needed() -> void:
	if not state.started:
		show_daily_briefing(true)
	elif state.index >= quota():
		settle_day()
	elif state.index > 0 and state.index % 5 == 0 and state.last_event_index != state.index:
		show_interlude()
	else:
		load_post()


func show_daily_briefing(first: bool) -> void:
	var d := day_data()
	var body: String = d.briefing + "\n\n[color=#d6c798]%s · %d일 캠페인 · 오늘의 할당량 [b]%d건[/b] · 정확한 판정 1건당 [b]$2[/b] · 기본 일당 [b]$%d[/b][/color]" % [diff().label, state.campaign_days, quota(), BASE_WAGE]
	show_modal("근무 지침 · DAY " + pad2(state.day), "DAY %s — %s" % [pad2(state.day), d.name], body,
		[{"label": "지침 확인 · 심사 시작" if first else "다음 근무 시작", "on": func():
			state.started = true
			save_game()
			render()
			load_post()}])


func show_interlude() -> void:
	var beat := int(state.index / 5)
	var ev: Dictionary = events[(state.day * 7 + beat * 13 + state.reports_filed) % events.size()]
	var recent := "Avery Reed"
	if state.entries_today.size() > 0:
		recent = state.entries_today[-1].name
	var body: String = ev.body.replace("{name}", recent).replace("{day}", str(state.day))
	show_modal("근무 사이 사건 · DAY %s · %s건 처리" % [pad2(state.day), pad2(state.index)], ev.title,
		"[color=#d2d9c9]" + body + "[/color]\n\n[color=#d6c798]잠깐의 선택도 근무 기록에 남습니다. 숫자 키 1 · 2 로도 고를 수 있습니다.[/color]",
		[{"label": ev.a.label, "on": func(): resolve_interlude(ev.a)},
		 {"label": ev.b.label, "style": 1, "on": func(): resolve_interlude(ev.b)}])


func resolve_interlude(choice: Dictionary) -> void:
	var eff: Dictionary = choice.get("effect", {})
	var changes := [choice.result]
	if eff.get("cash", 0):
		var c := int(eff.cash)
		state.cash += c
		changes.append("크레딧 %s$%d" % ["+" if c > 0 else "−", absi(c)])
	if eff.get("health", 0):
		var h := int(eff.health)
		state.daughter_health = clampi(state.daughter_health + h, 0, 100)
		changes.append("가족 건강 %s%d%%" % ["+" if h > 0 else "−", absi(h)])
	for i in int(eff.get("warning", 0)):
		state.warnings += 1
		changes.append("경고 +1")
		if state.warnings >= diff().fine_from:
			state.cash -= diff().fine
			changes.append("벌금 −$%d" % diff().fine)
	state.events_seen += 1
	state.last_event_index = state.index
	render()
	save_game()
	show_toast(" · ".join(changes), 2.4)
	if state.cash < 0 or state.daughter_health <= 0:
		finish_game(true)
		return
	load_post()


# ================================================================ 렌더
func render() -> void:
	if state.is_empty():
		return
	var d := day_data()
	var q := quota()
	var done := mini(state.index, q)
	day_label.text = "DAY %s/%s" % [pad2(state.day), pad2(state.campaign_days)]
	day_name_label.text = "/  " + d.name
	subtitle_label.text = d.subtitle
	quota_label.text = "%s / %d" % [pad2(done), q]
	create_tween().tween_property(quota_fill, "anchor_right", float(done) / q, 0.35).set_trans(Tween.TRANS_CUBIC)
	warn_label.text = "%s 회" % pad2(state.warnings)
	warn_label.add_theme_color_override("font_color", C_RED if state.warnings >= diff().fine_from else C_INK)
	warn_hint.text = "%d회째 경고부터 $%d 벌금" % [diff().fine_from, diff().fine]
	# 크레딧 숫자는 부드럽게 카운트
	var tw := create_tween()
	tw.tween_method(func(v): _set_cash_text(v), shown_cash, float(state.cash), 0.45).set_trans(Tween.TRANS_CUBIC)
	shown_cash = state.cash
	var projected: int = state.cash + BASE_WAGE - HEATING_BILL - FILTER_BILL
	cash_hint.text = "정산 예상 %s (일당 +$%d · 비용 −$%d)" % [money(projected), BASE_WAGE, HEATING_BILL + FILTER_BILL]
	cash_hint.add_theme_color_override("font_color", C_RED if projected < 0 else Color("8fae78"))
	var hp: int = state.daughter_health
	health_label.text = "%d%%" % hp
	var hcol := C_RED if hp <= 35 else (C_AMBER if hp <= 65 else C_GREEN)
	health_label.add_theme_color_override("font_color", hcol)
	health_fill.color = hcol
	create_tween().tween_property(health_fill, "anchor_right", maxf(0.0, hp / 100.0), 0.45).set_trans(Tween.TRANS_CUBIC)
	ledger_count.text = "%s / %d" % [pad2(done), q]
	earnings_label.text = "$" + pad2(state.earned_today)
	var minutes := 9 * 60 + done * 36
	clock_label.text = "%02d:%02d" % [minutes / 60, minutes % 60]
	_render_rules()
	_render_ledger()


func _set_cash_text(v: float) -> void:
	var n := int(round(v))
	cash_label.text = ("−$%03d" % -n) if n < 0 else ("$%03d" % n)
	cash_label.add_theme_color_override("font_color", C_RED if n < 0 else C_GREEN_B)


func _render_rules() -> void:
	var s := "[color=#8b9689]규정을 위반한 게시물은 즉시 처리하십시오. 예외는 허용되지 않습니다.[/color]\n"
	var i := 0
	for r in day_data().rules:
		i += 1
		var num_col := "#dbb66d" if r.isNew else "#829775"
		s += "\n[color=%s]0%d[/color]  [b]%s[/b]%s\n[color=#899388]%s[/color]\n" % [num_col, i, r.title, "  [color=#dbb66d]NEW[/color]" if r.isNew else "", r.body]
	rules_text.text = s


func _render_ledger() -> void:
	var entries: Array = state.entries_today
	if entries.is_empty():
		ledger_text.text = "\n[center][color=#727e72]아직 기록된 판정이 없습니다.[/color][/center]"
		return
	var s := ""
	var start := maxi(0, entries.size() - 6)
	for i in range(entries.size() - 1, start - 1, -1):
		var e: Dictionary = entries[i]
		var col: String = {"APPROVE": "#a7cf82", "REJECT": "#e28f80", "REPORT": "#c7cab8"}[e.action]
		var mark := "" if e.rescue else ("  [color=#a7cf82]✓[/color]" if e.correct else "  [color=#e07868]✗[/color]")
		var title: String = e.title
		if title.length() > 16:
			title = title.substr(0, 15) + "…"
		var tcol := "#b8c1b3" if (e.correct or e.rescue) else "#a98a84"
		s += "[color=#71806e]%s[/color]  [color=%s]%s[/color]   [color=%s]%s[/color]%s\n" % [pad2(e.index), tcol, title, col, ACTION_LABEL[e.action], mark]
	ledger_text.text = s


func show_idle_case() -> void:
	doc_num.text = "▤  검토 문서   DOC —"
	author_name.text = "문서 대기 중"
	author_id.text = "ID: —"
	author_ip.text = "—. —. —"
	author_sector.text = "구역 —"
	avatar.text = "?"
	doc_title.text = "다음 게시물이 도착하기를 기다리는 중"
	doc_content.text = "근무 시작 버튼을 눌러 오늘의 문서 심사를 시작하십시오."
	doc_content.visible_ratio = 1.0
	callout.visible = false
	case_status.text = "● 심사 대기"
	typing_status.text = "입력 대기"
	_set_buttons(false)


func _set_buttons(enabled: bool) -> void:
	for i in 3:
		var b: Button = action_buttons[i]
		b.disabled = not enabled or (ACTIONS[i] == "REPORT" and state.get("day", 1) < 3)
		b.tooltip_text = "DAY 3부터 사용할 수 있습니다" if (ACTIONS[i] == "REPORT" and state.get("day", 1) < 3) else ""


# ================================================================ 게시물
func load_post() -> void:
	if state.completed:
		return
	if state.index >= quota():
		settle_day()
		return
	locked = true
	_set_buttons(false)
	render()
	var p := current_post()
	doc_num.text = "▤  검토 문서   " + p.id
	author_name.text = p.name
	author_id.text = "ID: " + p.author
	author_ip.text = p.ip
	author_sector.text = "구역 %d" % int(p.sector)
	avatar.text = p.name.substr(0, 1)
	doc_category.text = p.category
	doc_time.text = clock_label.text + " 접수"
	doc_title.text = p.title
	doc_content.text = p.content
	doc_content.visible_characters = 0
	typing_status.text = "문서 입력 중…"
	case_status.text = "● 내용 판독 중"
	var tags: Array = p.tags
	if "childDilemma" in tags:
		callout.visible = true
		callout_text.text = "[b]특별 사례 · 미성년자 긴급 구호[/b]\n승인하면 규정 위반 경고 1회와 개인 부담 $8이 발생합니다. 판정 전에 사유를 확인하십시오."
	elif "obituary" in tags and state.reports_filed > 0:
		callout.visible = true
		callout_text.text = "[b]사내 기록 대조 완료[/b]\n이 IP는 오늘 접수한 고발 대상자의 주소와 일치합니다. 사망 확인 게시물입니다."
	else:
		callout.visible = false
	# 문서 카드가 살짝 떠오르며 들어옴
	var card: Control = doc_title.get_parent()
	card.modulate.a = 0.0
	card.position.y += 10
	var tw := create_tween().set_parallel(true)
	tw.tween_property(card, "modulate:a", 1.0, 0.25)
	tw.tween_property(card, "position:y", card.position.y - 10, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	type_total = p.content.length()
	type_progress = 0.0
	type_sound_acc = 0
	typing = true


func _process(delta: float) -> void:
	_update_crt(delta)
	if not typing:
		return
	type_progress += delta * 90.0
	var shown := mini(int(type_progress), type_total)
	if shown - type_sound_acc >= 4:
		type_sound_acc = shown
		play(snd_key, -14.0, randf_range(0.85, 1.25))
	doc_content.visible_characters = shown
	if shown >= type_total:
		_finish_typing()


func _finish_typing() -> void:
	typing = false
	doc_content.visible_characters = -1
	locked = false
	typing_status.text = "입력 완료 · 판정 대기"
	case_status.text = "● 심사 대기"
	_set_buttons(true)


func expected_action(p: Dictionary) -> Dictionary:
	var content: String = p.content
	var prefix := int(p.ip.substr(0, 3))
	var reasons := []
	if int(prefix / 100.0) != int(p.sector):
		reasons.append("IP 구역 불일치")
	for w in data.forbiddenWords:
		if content.find(w) != -1:
			reasons.append("반체제 표현: " + w)
			break
	if state.day >= 2 and not content.ends_with(data.slogan):
		reasons.append("필수 문구 오타 또는 누락")
	if state.day >= 3 and "rationComplaint" in p.tags:
		return {"action": "REPORT", "reason": "배급품 불만 게시물은 고발 대상"}
	if reasons.size() > 0:
		return {"action": "REJECT", "reason": " · ".join(reasons)}
	return {"action": "APPROVE", "reason": "모든 규정 확인 완료"}


func choose_action(action: String) -> void:
	if locked or modal.visible:
		return
	var p := current_post()
	var expd := expected_action(p)
	var is_rescue: bool = "childDilemma" in p.tags and action == "APPROVE"
	var correct: bool = action == expd.action and not is_rescue
	locked = true
	_set_buttons(false)
	show_stamp(action)
	var feedback: String
	if is_rescue:
		state.rescued_child = true
		state.warnings += 1
		state.cash -= 8
		feedback = FEEDBACK.rescue.pick_random()
		if state.warnings >= diff().fine_from:
			state.cash -= diff().fine
			feedback += " · 누적 경고 벌금 −$%d" % diff().fine
	elif correct:
		state.cash += 2
		state.earned_today += 2
		feedback = FEEDBACK.approved.pick_random()
		if action == "REPORT":
			state.reports_filed += 1
			play(snd_siren)
			feedback = FEEDBACK.reported.pick_random()
	else:
		state.warnings += 1
		feedback = (FEEDBACK.wrong_report if action == "REPORT" else FEEDBACK.rejected).pick_random()
		feedback += " · 정답: %s (%s)" % [ACTION_LABEL[expd.action], expd.reason]
		if state.warnings >= diff().fine_from:
			state.cash -= diff().fine
			feedback += " · 벌금 −$%d" % diff().fine
		if action == "REPORT":
			play(snd_siren)
		_shake(9.0)
		crt_glitch(0.8, 0.45)
	state.judged += 1
	if correct or is_rescue:
		state.accurate += 1
	state.entries_today.append({"index": state.index + 1, "id": p.id, "title": p.title, "name": p.name,
		"action": action, "correct": correct, "rescue": is_rescue})
	state.index += 1
	render()
	save_game()
	var ok := correct or is_rescue
	show_toast(feedback, 1.6 if ok else 3.0)
	await get_tree().create_timer(1.65 if ok else 3.0).timeout
	hide_stamp()
	if state.cash < 0 or state.daughter_health <= 0:
		finish_game(true)
	elif state.index >= quota():
		settle_day()
	elif state.index % 5 == 0 and state.last_event_index != state.index:
		show_interlude()
	else:
		load_post()


# ================================================================ 연출
func show_stamp(action: String) -> void:
	var col: Color = {"APPROVE": C_GREEN, "REJECT": Color("eb635b"), "REPORT": Color("d1d1c2")}[action]
	var bg: Color = {"APPROVE": Color(0.09, 0.17, 0.11, 0.82), "REJECT": Color(0.23, 0.1, 0.09, 0.85), "REPORT": Color(0.09, 0.1, 0.1, 0.88)}[action]
	var s := stamp.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	s.bg_color = bg
	s.border_color = col
	s.shadow_color = Color(col, 0.35)
	stamp.add_theme_stylebox_override("panel", s)
	stamp_label.text = {"APPROVE": "통 과", "REJECT": "기 각", "REPORT": "고 발"}[action]
	stamp_label.add_theme_color_override("font_color", col)
	stamp_sub.text = "OMNICORP · " + action
	stamp_sub.add_theme_color_override("font_color", col)
	stamp.visible = true
	stamp.modulate.a = 0.0
	stamp.scale = Vector2(2.6, 2.6)
	stamp.rotation_degrees = -21.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(stamp, "modulate:a", 1.0, 0.12)
	tw.tween_property(stamp, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(stamp, "rotation_degrees", -3.0, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	get_tree().create_timer(0.16).timeout.connect(func():
		play(snd_stamp)
		_shake(5.0))


func hide_stamp() -> void:
	var tw := create_tween()
	tw.tween_property(stamp, "modulate:a", 0.0, 0.18)
	tw.tween_callback(func(): stamp.visible = false)


func _shake(power: float) -> void:
	var tw := create_tween()
	for i in 6:
		var k := power * (1.0 - i / 6.0)
		tw.tween_property(stage, "position", Vector2(randf_range(-k, k), randf_range(-k, k)), 0.035)
	tw.tween_property(stage, "position", Vector2.ZERO, 0.04)


func show_toast(msg: String, seconds := 1.6) -> void:
	toast_label.text = msg
	if toast_tween:
		toast_tween.kill()
	toast_tween = create_tween()
	toast_tween.tween_property(toast, "modulate:a", 1.0, 0.15)
	toast_tween.tween_interval(seconds)
	toast_tween.tween_property(toast, "modulate:a", 0.0, 0.3)


# ================================================================ 정산 · 엔딩
func settle_day() -> void:
	if state.completed or state.index < quota():
		return
	locked = true
	var finished_day: int = state.day
	var before: int = state.cash
	state.cash += BASE_WAGE
	var heating_paid: bool = state.cash >= HEATING_BILL
	state.cash -= HEATING_BILL
	var filter_paid: bool = state.cash >= FILTER_BILL
	if filter_paid:
		state.cash -= FILTER_BILL
	else:
		state.daughter_health = maxi(0, state.daughter_health - diff().health_loss)
	save_game()
	render()
	if state.cash < 0 or state.daughter_health <= 0:
		finish_game(true)
		return
	var correct_today := 0
	for e in state.entries_today:
		if e.correct or e.rescue:
			correct_today += 1
	var lines := "오늘의 심사를 마쳤습니다. 정확한 판정 [b]%d / %d건[/b] · 판정 수당 [b]$%d[/b] · 기본 일당 [b]$%d[/b]\n\n" % [correct_today, quota(), state.earned_today, BASE_WAGE]
	lines += "난방비 [b]−$%d %s[/b] · 의료 필터 [b]%s[/b]\n\n" % [HEATING_BILL, "납부" if heating_paid else "미납",
		("−$%d 납부" % FILTER_BILL) if filter_paid else ("[color=#e07868]구매 실패 · 가족 건강 −%d%%[/color]" % diff().health_loss)]
	if state.rescued_child and finished_day == 2:
		lines += "[color=#d6c798]익명 구조 요청 결과: 아이가 구호 약품을 전달받았습니다. 구호 승인 비용 $8은 돌려받을 수 없습니다.[/color]\n\n"
	lines += "정산 전 %s → 정산 후 [b]%s[/b] · 가족 건강 [b]%d%%[/b]" % [money(before), money(state.cash), state.daughter_health]
	if finished_day >= state.campaign_days:
		state.completed = true
		save_game()
		show_modal("근무일 정산 · DAY " + pad2(finished_day), "마지막 결산이 완료되었습니다", lines,
			[{"label": "최종 결과 보기", "on": func(): finish_game(false)}])
		return
	state.day += 1
	state.index = 0
	state.earned_today = 0
	state.entries_today = []
	state.started = false
	state.last_event_index = 0
	save_game()
	render()
	show_idle_case()
	show_modal("근무일 정산 · DAY " + pad2(finished_day), "일일 결산이 완료되었습니다", lines,
		[{"label": "결산 확인", "on": func(): show_daily_briefing(false)}])


func finish_game(game_over: bool) -> void:
	if game_over and not state.failed:
		state.failed = true
		save_game()
		crt_glitch(1.0, 0.6)
		await get_tree().create_timer(0.55).timeout
		await crt_power_off()
		await get_tree().create_timer(0.6).timeout
		crt_power_on()
	if game_over:
		state.failed = true
	else:
		state.completed = true
	locked = true
	save_game()
	show_idle_case()
	var title: String
	var ending: String
	if game_over and state.daughter_health <= 0:
		title = "필터가 멈췄습니다"
		ending = "크레딧이 부족해 교체 필터를 구하지 못했습니다. 딸의 건강은 %d%%까지 떨어졌습니다. 단말기는 계속 판정을 기다립니다." % state.daughter_health
	elif game_over:
		title = "계정 동결"
		ending = "누적 벌금과 생활비로 크레딧이 마이너스가 되었습니다. 정보정화국은 근무 계약을 즉시 종료했습니다."
	elif state.rescued_child and state.reports_filed > 0:
		title = "틈새로 새어든 온기"
		ending = "아이에게 약이 도착했고, 당신은 배급품 불만 게시물을 고발했습니다. 아이 하나의 생명과 한 사람의 죽음이 같은 기록부에 남았습니다. 딸의 필터는 이번 달도 교체할 수 있습니다."
	elif state.rescued_child:
		title = "작은 예외"
		ending = "당신은 규정을 어기고 아이에게 약을 보냈습니다. 공식 기록에는 경고가 남고, 익명의 아이에게는 내일이 남았습니다."
	elif state.reports_filed > 0:
		title = "충성의 기록"
		ending = "모든 지침을 이행했습니다. 보고서는 승인되었고, 근무 기록은 깨끗합니다. 고발된 사람의 이름은 부고장에만 남았습니다."
	else:
		title = "정상 작동"
		ending = "당신은 %d일의 심사를 마쳤습니다. 기록부에는 판정과 수당, 그리고 지나간 사람들의 글이 남아 있습니다." % state.campaign_days
	var acc := "—"
	if state.judged > 0:
		acc = "%d%%" % int(round(100.0 * state.accurate / state.judged))
	var summary := "%d일 캠페인 · %s · 최종 크레딧 [b]%s[/b] · 누적 경고 [b]%d[/b] · 가족 건강 [b]%d%%[/b] · 판정 정확도 [b]%s[/b] · 근무 중 사건 [b]%d건[/b] · 구호 승인 [b]%s[/b]" % [
		state.campaign_days, diff().label, money(state.cash), state.warnings, state.daughter_health, acc, state.events_seen, "예" if state.rescued_child else "아니오"]
	show_modal("근무 계약 종료" if game_over else "%d일 근무 기록 · 최종 결산" % state.campaign_days, title,
		ending + "\n\n[color=#d6c798]" + summary + "[/color]",
		[{"label": "새 캠페인", "on": func(): show_setup(state)},
		 {"label": "저장 기록 삭제", "style": 2, "on": func():
			delete_save()
			state = _fresh_state(sel_diff, sel_len)
			shown_cash = state.cash
			render()
			show_idle_case()
			show_welcome()}])


# ================================================================ 입력
func _unhandled_input(event: InputEvent) -> void:
	var ke := event as InputEventKey
	if ke == null or not ke.pressed or ke.echo:
		return
	var key: int = ke.keycode
	if key == KEY_F9:
		crt_on = not crt_on
		crt_mat.set_shader_parameter("enabled", 1.0 if crt_on else 0.0)
		show_toast("브라운관 효과 " + ("켜짐" if crt_on else "꺼짐") + " (F9)", 1.2)
		return
	if key == KEY_F11:
		var fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if fs else DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if modal.visible:
		var idx := key - KEY_1
		var btns := modal_buttons.get_children()
		if idx >= 0 and idx < btns.size():
			btns[idx].emit_signal("pressed")
			get_viewport().set_input_as_handled()
		return
	if key == KEY_SPACE and typing:
		doc_content.visible_characters = type_total
		_finish_typing()
		get_viewport().set_input_as_handled()
		return
	var map := {KEY_A: "APPROVE", KEY_R: "REJECT", KEY_F: "REPORT"}
	if map.has(key):
		var i := ACTIONS.find(map[key])
		if not action_buttons[i].disabled:
			choose_action(map[key])
		get_viewport().set_input_as_handled()


# ================================================================ 브라운관 연출
func _update_crt(delta: float) -> void:
	if crt_mat == null:
		return
	# 가끔 저절로 지직거림
	glitch_timer -= delta
	if glitch_timer <= 0.0:
		glitch_timer = randf_range(5.0, 14.0)
		crt_glitch(randf_range(0.35, 0.75), randf_range(0.12, 0.3))
	crt_mat.set_shader_parameter("glitch", glitch)
	crt_mat.set_shader_parameter("power_on", power)


## strength 0~1, seconds 동안 지직임 후 서서히 가라앉음
func crt_glitch(strength: float, seconds: float) -> void:
	if not crt_on:
		return
	var tw := create_tween()
	tw.tween_property(self, "glitch", maxf(glitch, strength), 0.03)
	tw.tween_interval(seconds * 0.5)
	tw.tween_property(self, "glitch", 0.0, seconds * 0.5).set_ease(Tween.EASE_IN)
	if sound_on:
		static_player.stream = snd_static
		static_player.volume_db = linear_to_db(clampf(strength, 0.2, 1.0)) - 4.0
		static_player.play()


func crt_power_on() -> void:
	power = 0.0
	play(snd_power, -3.0)
	var tw := create_tween()
	tw.tween_interval(0.15)
	tw.tween_property(self, "power", 1.0, 1.0).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): crt_glitch(0.5, 0.25))


func crt_power_off() -> void:
	play(snd_static, -2.0, 0.6)
	var tw := create_tween()
	tw.tween_property(self, "power", 0.0, 0.45).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	await tw.finished
