extends Control
## 타이틀 화면: 부팅 연출 → 로고 · 메뉴 (이어하기 / 새 게임 / 불러오기 / 설정 / 정보 / 종료)

const LOG_LINES := [
	"[04-B] DOC#%05d 판정: 기각 — IP 구역 불일치",
	"[04-B] DOC#%05d 판정: 승인",
	"[02-A] DOC#%05d 판정: 고발 — 감사 부서 이관",
	"[SYS] 구역 %d 접속 로그 동기화 완료",
	"[SYS] 필수 문구 검사기 v3.%d 로드",
	"[07-C] DOC#%05d 판정: 기각 — 반체제 표현",
	"[AUD] 직원 %04d 근무 기록 검토 중",
	"[SYS] 배급 불만 감지 필터 갱신 (%d건)",
	"[04-B] DOC#%05d 판정: 승인",
	"[NET] 내부망 패킷 %d 수신",
]
const BOOT_LINES := [
	["OMNICORP TERMINAL BIOS  v4.0.2", 0.10],
	["(C) 2089 UNITAS FEDERATION · OMNICORP CENSORSHIP BUREAU", 0.05],
	["", 0.05],
	["메모리 검사 ........................ 65536K  OK", 0.22],
	["내부망 연결 ........................ 04-B  OK", 0.18],
	["검열 규정 데이터베이스 ............. 30일분 OK", 0.18],
	["직원 생체 인증 ..................... 확인", 0.25],
	["관찰 렌즈 .......................... 작동", 0.22],
	["", 0.05],
	["접속을 승인합니다. 오늘의 질서가 내일의 번영입니다.", 0.4],
]

const OS_LINES := [
	["UNITAS OS 7.2  (kernel 7.2.0-omni)", 0.08, 120.0],
	["[  0.004] 장치 트리 불러오는 중", 0.05, 200.0],
	["[  0.112] 보안 모듈 로드 · 내부망 04-B", 0.05, 200.0],
	["[  0.287] 감시 서비스 guardiand 시작", 0.05, 200.0],
	["[  0.301] 입력 기록기 inputlogd 시작", 0.05, 200.0],
	["@bar:파일 시스템 마운트", 0.15],
	["@bar:검열 엔진 적재", 0.2],
	["", 0.05],
]
const LOGIN_LINES := [
	["omnicorp-04b login: op-04B", 0.2, 22.0],
	["Password: ●●●●●●●●●●", 0.15, 26.0],
	["생체 인증 · 시선 등록 ........ 확인", 0.3, 200.0],
	["Last login: 어제 18:02 · 단말기 04-B", 0.15, 200.0],
	["", 0.05],
]
const SHELL_LINES := [
	["op-04B@omnicorp:~$ ./the_moderator --shift", 0.35, 26.0],
	["근무 프로그램을 시작합니다. 오늘의 질서가 내일의 번영입니다.", 0.4, 200.0],
]

var root: Control
var log_label: Label
var log_text := ""
var menu_box: Control
var menu_buttons := {}
var info_label: Label
var panel_layer: Control
var current_panel: Control = null
var boot_layer: Control
var boot_label: Label
var boot_skip := false
var counter_label: Label
var counter := 12408
var logo: Label
var emblem: Control
var eye_pupil: Panel
var footer_hint: Label

# 새 게임 선택값
var ng_diff := "medium"
var ng_len := 10
var ng_challenge := ""


func _ready() -> void:
	theme = UI.theme()
	Crt.set_context("cinematic")   # 타이틀은 브라운관 효과를 진하게
	_build()
	_refresh_menu()
	# 언어를 바꾸면 화면을 새 언어로 다시 그림 (설정 창은 다시 열림)
	Loc.language_changed.connect(func(): get_tree().reload_current_scene())
	if Settings.reopen_settings:
		Settings.reopen_settings = false
		boot_layer.visible = false
		_reveal()
		_open_settings()
		return
	if Settings.booted:
		boot_layer.visible = false
		_reveal()
	else:
		Settings.booted = true
		_boot_sequence()


# ================================================================ 구성
const T_BG := Color("11161e")
const T_ACC := Color("d9a84e")
const T_ACC_B := Color("f1d393")
const T_COOL := Color("7fa3c2")


func _build() -> void:
	var wall := UI.Wall.new()
	wall.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(wall, self, 0, 0, 1, 1)
	var win := UI.window(self, 0.14, 0.07, 0.92, 0.85, "the_moderator.exe — UNITAS OS · 04-B")
	var pane := UI.inset(win[1], 0, 0, 1, 1, T_BG)
	pane.clip_contents = true

	# 흐르는 판정 로그 (배경)
	log_label = Label.new()
	log_label.add_theme_font_override("font", UI.F_MONO)
	log_label.add_theme_font_size_override("font_size", 14)
	log_label.add_theme_color_override("font_color", Color(0.5, 0.65, 0.8, 0.09))
	log_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	log_label.clip_text = true
	UI.place(log_label, pane, 0.56, 0.0, 0.99, 1.0)
	for i in 60:
		_push_log()

	root = Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(root, pane, 0, 0, 1, 1)

	# 상단 바
	UI.label(root, UI.t("UNITAS · OMNICORP 제4지부"), 14, UI.C_MUTED, 0.06, 0.03, 0.6, 0.08, HORIZONTAL_ALIGNMENT_LEFT, UI.F_PIXEL)
	UI.label(root, "TERMINAL 04-B  ONLINE", 14, T_COOL, 0.6, 0.03, 0.94, 0.08, HORIZONTAL_ALIGNMENT_RIGHT, UI.F_PIXEL)
	UI.hline(root, 0.06, 0.09, 0.94)

	# 로고
	var eyebrow := UI.label(root, "CLASSIFIED · INTERNAL USE ONLY" + ("  ·  BETA" if Build.is_beta() else ""), 14, UI.C_AMBER, 0.06, 0.15, 0.6, 0.2, HORIZONTAL_ALIGNMENT_LEFT, UI.F_PIXEL)
	eyebrow.name = "Eyebrow"
	logo = UI.label(root, "THE MODERATOR", 60, T_ACC_B, 0.055, 0.2, 0.75, 0.34, HORIZONTAL_ALIGNMENT_LEFT, UI.F_PIXEL_B)
	logo.add_theme_color_override("font_shadow_color", Color(0.95, 0.7, 0.3, 0.35))
	logo.add_theme_constant_override("shadow_offset_x", 0)
	logo.add_theme_constant_override("shadow_offset_y", 0)
	logo.add_theme_constant_override("shadow_outline_size", 14)
	var sub := UI.label(root, UI.t("유니타스 검열국 옴니코프 심사 터미널"), 22, UI.C_INK, 0.06, 0.35, 0.6, 0.42, HORIZONTAL_ALIGNMENT_LEFT, UI.F_MED)
	sub.name = "Sub"
	var slogan := UI.label(root, UI.t(World.TRIAD), 14, UI.C_MUTED, 0.06, 0.43, 0.64, 0.49)
	slogan.name = "Slogan"

	# 바탕화면 아이콘 (메뉴)
	menu_box = Control.new()
	menu_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(menu_box, self, 0, 0, 1, 1)
	var ic := 0
	for item in [["continue", "이어하기"], ["new", "새 게임"], ["load", "불러오기"], ["endings", "엔딩 기록"], ["achievements", "업적"], ["settings", "설정"], ["about", "정보"], ["quit", "종료"]]:
		var key: String = item[0]
		var b := _menu_icon(key, UI.t(item[1]), ic)
		b.pressed.connect(func(): _on_menu(key))
		menu_buttons[key] = b
		ic += 1
	info_label = UI.label(root, "", 14, UI.C_SOFT, 0.06, 0.58, 0.58, 0.8, HORIZONTAL_ALIGNMENT_LEFT, null, VERTICAL_ALIGNMENT_TOP)

	# 엠블럼 (오른쪽)
	emblem = Control.new()
	emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(emblem, root, 0.8, 0.48, 0.8, 0.48)
	for i in 3:
		var sq := Panel.new()
		var sz := 220.0 - i * 60.0
		sq.add_theme_stylebox_override("panel", UI.box(Color(0, 0, 0, 0), Color(T_COOL, 0.55 - i * 0.12), 2 if i == 0 else 1))
		sq.size = Vector2(sz, sz)
		sq.position = Vector2(-sz / 2, -sz / 2)
		sq.pivot_offset = Vector2(sz / 2, sz / 2)
		sq.rotation_degrees = 45
		sq.mouse_filter = Control.MOUSE_FILTER_IGNORE
		emblem.add_child(sq)
		var tw := sq.create_tween().set_loops()
		tw.tween_property(sq, "rotation_degrees", 45.0 + (90.0 if i % 2 == 0 else -90.0), 14.0 + i * 4.0).as_relative()
	# 수호자의 눈: 눈동자가 마우스를 따라감
	var lid := Panel.new()
	lid.add_theme_stylebox_override("panel", UI.box(Color(0.05, 0.07, 0.1, 0.85), T_ACC_B, 2, 35))
	lid.size = Vector2(150, 70)
	lid.position = Vector2(-75, -35)
	lid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	emblem.add_child(lid)
	eye_pupil = Panel.new()
	eye_pupil.add_theme_stylebox_override("panel", UI.box(Color("0a0e14"), T_ACC_B, 3, 24))
	eye_pupil.size = Vector2(48, 48)
	eye_pupil.position = Vector2(-24, -24)
	eye_pupil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	emblem.add_child(eye_pupil)
	var dot := Panel.new()
	dot.add_theme_stylebox_override("panel", UI.box(T_ACC_B, Color(0, 0, 0, 0), 0, 10))
	dot.size = Vector2(20, 20)
	dot.position = Vector2(14, 14)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	eye_pupil.add_child(dot)
	counter_label = UI.label(root, "", 14, UI.C_MUTED, 0.62, 0.78, 0.98, 0.92, HORIZONTAL_ALIGNMENT_CENTER, UI.F_PIXEL)

	# 작업 표시줄
	var tbar := Panel.new()
	tbar.add_theme_stylebox_override("panel", UI.bevel(UI.OS_FACE, true, 0.0))
	tbar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(tbar, self, 0, 0.945, 1, 1)
	footer_hint = UI.label(tbar, "", 14, UI.OS_INK, 0.012, 0, 0.62, 1, HORIZONTAL_ALIGNMENT_LEFT, UI.F_PIXEL)
	UI.label(tbar, ("v1.2-beta 체험판" if Build.is_beta() else "v1.2") + " · OMNICORP © 2089", 14, UI.OS_INK, 0.62, 0, 0.99, 1, HORIZONTAL_ALIGNMENT_RIGHT, UI.F_PIXEL)

	# 패널 레이어
	panel_layer = ColorRect.new()
	(panel_layer as ColorRect).color = Color(0.02, 0.04, 0.03, 0.82)
	panel_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel_layer.visible = false
	add_child(panel_layer)

	# 부팅 화면
	boot_layer = ColorRect.new()
	(boot_layer as ColorRect).color = Color("050806")
	boot_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(boot_layer)
	boot_label = UI.label(boot_layer, "", 14, UI.C_GREEN, 0.08, 0.1, 0.92, 0.9, HORIZONTAL_ALIGNMENT_LEFT, UI.F_MONO, VERTICAL_ALIGNMENT_TOP)


const CHALLENGES := [["", "없음", "기본 규칙"], ["strict", "무결점", "경고 5회째에 재교육 · 즉시 종료"], ["austerity", "긴축", "생활비 +$1 · 일당 −$1 · 감시 한 단계 강화"]]

const ICONS := {
	"continue": ["kkkkkkkkkkkk", "kwwwwwwwwwwk", "kwwgwwwwwwwk", "kwwggwwwwwwk", "kwwgggwwwwwk", "kwwggggwwwwk", "kwwgggwwwwwk", "kwwggwwwwwwk", "kwwgwwwwwwwk", "kkkkkkkkkkkk", "....kkkk....", "...kkkkkk..."],
	"new": ["..kkkkkkkk..", "..kwwwwwwk..", "..kwwyywwk..", "..kyyyyyyk..", "..kyyyyyyk..", "..kwwyywwk..", "..kwwwwwwk..", "..kwsssswk..", "..kwwwwwwk..", "..kwsssswk..", "..kwwwwwwk..", "..kkkkkkkk.."],
	"load": ["............", ".kkkkk......", ".kyyyyk.....", "kkkkkkkkkkk.", "kyyyyyyyyyyk", "kyyyyyyyyyyk", "kyyyyyyyyyyk", "kyyyyyyyyyyk", "kyyyyyyyyyyk", "kyyyyyyyyyyk", "kyyyyyyyyyyk", "kkkkkkkkkkkk"],
	"endings": ["............", ".kkkkkkkkkk.", ".krrrrrrrrk.", ".krwwwwwwrk.", ".krwkkkkwrk.", ".krwwwwwwrk.", ".krwkkkkwrk.", ".krwwwwwwrk.", ".krrrrrrrrk.", ".kkkkkkkkkk.", "............", "............"],
	"achievements": ["............", ".kkkkkkkkkk.", ".kyyyyyyyyk.", "kkkyyyyyykkk", "kykyyyyyykyk", "kkkyyyyyykkk", ".kkyyyyyykk.", "...kyyyyk...", ".....kyk....", "....kyyyk...", "...kkkkkkk..", "............"],
	"settings": ["kkkkkkkkkkkk", "kcccccccccck", "kckkkkkkkkck", "kcccyyccccck", "kckkkkkkkkck", "kcccccccccck", "kckkkkkkkkck", "kccccccyycck", "kckkkkkkkkck", "kcccccccccck", "kkkkkkkkkkkk", "............"],
	"about": ["....kkkk....", "..kkwwwwkk..", ".kwwwkkwwwk.", ".kwwwwwwwwk.", ".kwwwkkwwwk.", ".kwwwkkwwwk.", ".kwwwkkwwwk.", ".kwwwkkwwwk.", ".kwwwwwwwwk.", "..kkwwwwkk..", "....kkkk....", "............"],
	"quit": ["....kkkk....", "..kkrrrrkk..", ".krrrwwrrrk.", ".krrrwwrrrk.", ".krwrwwrwrk.", ".krwrwwrwrk.", ".krwwwwwwrk.", ".krrwwwwrrk.", ".krrrrrrrrk.", "..kkrrrrkk..", "....kkkk....", "............"],
}


func _menu_icon(key: String, text: String, idx: int) -> Button:
	var b := UI.desk_icon(menu_box, text, ICONS[key], 0.014, 0.035 + idx * 0.112)
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_entered.connect(func():
		if not b.disabled:
			b.grab_focus())
	b.focus_entered.connect(func():
		Sfx.play("hover", -8.0)
		_update_info())
	b.pressed.connect(func(): Sfx.play("confirm", -4.0))
	return b


func _refresh_menu() -> void:
	footer_hint.text = UI.t("↑↓ 선택 · Enter 확인 · Esc 뒤로 · %s 전체 화면") % Settings.key_name("fullscreen")
	menu_buttons["continue"].disabled = Saves.latest_continuable() == ""
	var has_any := false
	for s in Saves.SLOTS:
		if not Saves.meta(s).is_empty():
			has_any = true
	menu_buttons["load"].disabled = not has_any


func _update_info() -> void:
	var f := get_viewport().gui_get_focus_owner()
	if f == menu_buttons["continue"]:
		var slot := Saves.latest_continuable()
		info_label.text = (UI.t("최근 기록 · ") + Saves.slot_name(slot) + "\n" + Saves.describe(Saves.meta(slot))) if slot != "" else ""
	elif f == menu_buttons["new"]:
		info_label.text = UI.t("새 근무를 등록합니다.\n처음이라면 수습 기간(튜토리얼)을 권장합니다.")
	elif f == menu_buttons["load"]:
		info_label.text = UI.t("자동 저장 또는 수동 슬롯에서 불러옵니다.")
	elif f == menu_buttons["settings"]:
		info_label.text = UI.t("볼륨 · 화면 효과 · 텍스트 속도 · 화면 모드")
	else:
		info_label.text = ""


# ================================================================ 연출
## 줄 목록을 타자 치듯 출력. 항목: [문구, 뒤 대기 초] · 문구가 "@bar:이름" 이면 진행 막대 한 줄
func _type_lines(lines: Array, text: String) -> String:
	for line in lines:
		if boot_skip:
			break
		var s: String = UI.t(line[0])
		if s.begins_with("@bar:"):
			var title := s.substr(5)
			var k := 0.0
			while k < 1.0 and not boot_skip:
				if not is_inside_tree():
					return text
				k += get_process_delta_time() * 0.9
				var n := int(clampf(k, 0.0, 1.0) * 24.0)
				boot_label.text = text + "%s  [%s%s] %3d%%█" % [title, "■".repeat(n), "·".repeat(24 - n), int(clampf(k, 0.0, 1.0) * 100)]
				if randf() < 0.15:
					Sfx.play("key", -20.0, randf_range(0.7, 1.0))
				await get_tree().process_frame
			text += "%s  [%s] 100%%\n" % [title, "■".repeat(24)]
			boot_label.text = text + "█"
			await get_tree().create_timer(line[1]).timeout
			continue
		var shown := 0.0
		var last_snd := 0
		while shown < s.length() and not boot_skip:
			if not is_inside_tree():
				return text
			shown += get_process_delta_time() * float(line[2] if line.size() > 2 else 240.0)
			var n := mini(int(shown), s.length())
			boot_label.text = text + s.substr(0, n) + "█"
			if n - last_snd >= 3:
				last_snd = n
				Sfx.play("key", -16.0, randf_range(0.9, 1.2))
			await get_tree().process_frame
		if not is_inside_tree():
			return text
		text += s + "\n"
		boot_label.text = text + "█"
		Sfx.play("beep", -14.0)
		await get_tree().create_timer(line[1]).timeout
	return text


func _boot_sequence() -> void:
	Crt.power = 0.0
	Crt.power_on(0.9)
	await get_tree().create_timer(0.6).timeout
	# 1단계: 펌웨어 점검
	await _type_lines(BOOT_LINES, "")
	if not is_inside_tree():
		return
	# 2단계: 운영체제 부팅 → 로그인 → 터미널에서 프로그램 실행
	if not boot_skip:
		await get_tree().create_timer(0.35).timeout
		Crt.glitch_burst(0.5, 0.2)
		boot_label.text = ""
		var t := await _type_lines(OS_LINES, "")
		if not is_inside_tree():
			return
		t = await _type_lines(LOGIN_LINES, t)
		if not is_inside_tree():
			return
		await _type_lines(SHELL_LINES, t)
	if not boot_skip:
		await get_tree().create_timer(0.3).timeout
	Crt.glitch_burst(0.8, 0.35)
	var tw := create_tween()
	tw.tween_property(boot_layer, "modulate:a", 0.0, 0.35)
	await tw.finished
	boot_layer.visible = false
	_reveal()


func _reveal() -> void:
	var items := [root.get_node("Eyebrow"), logo, root.get_node("Sub"), root.get_node("Slogan")]
	for i in items.size():
		var c: Control = items[i]
		c.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_interval(0.08 * i)
		tw.tween_property(c, "modulate:a", 1.0, 0.4)
	menu_box.modulate.a = 0.0
	create_tween().tween_property(menu_box, "modulate:a", 1.0, 0.5).set_delay(0.35)
	Sfx.play("chime", -6.0)
	Sfx.play_music("title")
	var first: Button = menu_buttons["continue"] if not menu_buttons["continue"].disabled else menu_buttons["new"]
	first.grab_focus()


var _log_acc := 0.0
var _logo_acc := 0.0
func _process(delta: float) -> void:
	_log_acc += delta
	if _log_acc > 0.35:
		_log_acc = 0.0
		_push_log()
		counter += randi_range(0, 3)
		counter_label.text = UI.t("검토 대기 문서  %s건\n오늘 처리된 판정  %s건") % [_comma(counter), _comma(counter * 3 + 1741)]
	if eye_pupil and is_instance_valid(eye_pupil):
		var to := (get_global_mouse_position() - emblem.global_position)
		var off := to.normalized() * minf(to.length() * 0.06, 1.0) * Vector2(34, 6)
		eye_pupil.position = eye_pupil.position.lerp(Vector2(-24, -24) + off, minf(1.0, delta * 6.0))
	_logo_acc += delta
	if _logo_acc > 3.0 and randf() < 0.01:
		_logo_acc = 0.0
		var tw := create_tween()
		tw.tween_property(logo, "position:x", logo.position.x + randf_range(-6, 6), 0.03)
		tw.tween_property(logo, "position:x", logo.position.x, 0.05)


func _push_log() -> void:
	var tmpl: String = UI.t(LOG_LINES[randi() % LOG_LINES.size()])
	var line := tmpl % randi_range(1, 99999) if tmpl.count("%") == 1 else tmpl
	log_text += line + "\n"
	var lines := log_text.split("\n")
	if lines.size() > 70:
		log_text = "\n".join(lines.slice(lines.size() - 70))
	log_label.text = log_text


func _comma(n: int) -> String:
	var s := str(n)
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out


# ================================================================ 메뉴 동작
func _on_menu(key: String) -> void:
	match key:
		"continue":
			var slot := Saves.latest_continuable()
			if slot != "":
				_start_from_slot(slot)
		"new":
			_open_new_game()
		"load":
			_open_load()
		"settings":
			_open_settings()
		"endings":
			_open_endings()
		"achievements":
			_open_achievements()
		"about":
			_open_about()
		"quit":
			await Crt.power_off(0.5)
			get_tree().quit()


func _start_from_slot(slot: String) -> void:
	var s = Saves.read(slot)
	if s == null:
		Sfx.play("error")
		return
	Saves.pending_state = s
	Saves.pending_new = null
	Crt.change_scene("res://game.tscn")


func _show_panel(p: Control) -> void:
	_close_panel(false)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.add_child(p)
	panel_layer.add_child(center)
	panel_layer.visible = true
	current_panel = center
	p.modulate.a = 0.0
	p.scale = Vector2(0.98, 0.98)
	await get_tree().process_frame
	p.pivot_offset = p.size / 2
	var tw := create_tween().set_parallel(true)
	tw.tween_property(p, "modulate:a", 1.0, 0.18)
	tw.tween_property(p, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	# 패널을 열 때 어느 버튼도 미리 강조하지 않음 (마우스 · Tab 으로 고름)


func _close_panel(refocus := true) -> void:
	if current_panel:
		current_panel.queue_free()
		current_panel = null
	panel_layer.visible = false
	if refocus:
		_refresh_menu()
		menu_buttons["new"].grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	var ke := event as InputEventKey
	if ke == null or not ke.pressed or ke.echo or Settings.capturing:
		return
	if boot_layer.visible:
		boot_skip = true
		get_viewport().set_input_as_handled()
		return
	if Settings.is_key(ke, "fullscreen"):
		Settings.toggle_fullscreen()
	elif ke.keycode == KEY_ESCAPE and current_panel:
		Sfx.play("blip", -6.0)
		_close_panel()
		get_viewport().set_input_as_handled()


## 새 게임: 먼저 수습 기간(튜토리얼) 진행 여부를 묻습니다.
func _open_new_game() -> void:
	if Build.is_beta():
		_open_beta_new_game()
		return
	var d := UI.dialog(620, UI.t("새 근무 등록"), UI.t("수습 기간을 진행하시겠습니까?"))
	var v: VBoxContainer = d[1]
	var r := UI.rich(15, UI.C_SOFT)
	r.custom_minimum_size = Vector2(560, 0)
	r.text = UI.t("처음 3일은 [color=#dbb66d]수습 기간(튜토리얼)[/color]입니다. 규정이 하루에 하나씩 늘어나고, 화면 안내를 따라 실습 게시물을 판정합니다. 오답을 내도 경고와 벌금이 쌓이지 않습니다.\n\n수습 기간에서만 볼 수 있는 이야기가 있습니다. 난이도와 근무 기간은 수습을 마친 뒤 정합니다.")
	v.add_child(r)
	if not Saves.meta("auto").is_empty():
		v.add_child(UI.make_label(UI.t("※ 자동 저장 기록은 새 근무로 교체됩니다. 수동 슬롯 1~3은 그대로 남습니다."), 14, UI.C_AMBER))
	var yes := UI.secondary_button(UI.t("예, 수습 기간부터 (권장)"))
	yes.pressed.connect(func():
		Saves.pending_new = {"difficulty": "medium", "campaign_days": 10, "tutorial": true, "choose_after_tutorial": true}
		Saves.pending_state = null
		Crt.change_scene("res://game.tscn"))
	var no := UI.secondary_button(UI.t("아니요, 바로 근무 (DAY 04부터)"))
	no.pressed.connect(func(): _open_conditions())
	v.add_child(UI.button_row([yes, no]))
	var back := UI.secondary_button(UI.t("뒤로 (Esc)"))
	back.pressed.connect(func(): _close_panel())
	v.add_child(back)
	_show_panel(d[0])


## 체험판: 조건 선택 없이 짧은 근무(수습 1~3 + 4~5일)로 바로 시작
func _open_beta_new_game() -> void:
	var d := UI.dialog(640, UI.t("체험판 · 새 근무 등록"), UI.t("체험판을 시작하시겠습니까?"))
	var v: VBoxContainer = d[1]
	var r := UI.rich(15, UI.C_SOFT)
	r.custom_minimum_size = Vector2(580, 0)
	r.text = UI.t("이것은 [color=#dbb66d]체험판[/color]입니다. 수습 기간(DAY 1~3)을 포함한 [b]5일[/b]의 근무를 플레이할 수 있습니다.

옛 동료의 이야기, 바뀌는 전황, 더 많은 규정과 엔딩은 정식 출시에서 만날 수 있습니다.

[color=#a7cf82]정식 출시를 기대해 주세요.[/color]")
	v.add_child(r)
	if not Saves.meta("auto").is_empty():
		v.add_child(UI.make_label(UI.t("※ 자동 저장 기록은 새 근무로 교체됩니다. 수동 슬롯 1~3은 그대로 남습니다."), 14, UI.C_AMBER))
	var start := UI.primary_button(UI.t("체험판 시작 (DAY 1~5)"))
	start.pressed.connect(func():
		Saves.pending_new = {"difficulty": "medium", "campaign_days": Build.BETA_DAYS, "tutorial": true, "choose_after_tutorial": false}
		Saves.pending_state = null
		Crt.change_scene("res://game.tscn"))
	var back := UI.secondary_button(UI.t("뒤로 (Esc)"))
	back.pressed.connect(func(): _close_panel())
	v.add_child(UI.button_row([start, back]))
	_show_panel(d[0])


## 수습 기간을 건너뛸 때: 근무 조건 선택 후 DAY 04부터
func _open_conditions() -> void:
	var d := UI.dialog(720, UI.t("새 근무 등록 · DAY 04부터"), UI.t("근무 조건을 선택하십시오"))
	var v: VBoxContainer = d[1]

	v.add_child(UI.make_label(UI.t("난이도"), 13, UI.C_SOFT, UI.F_PIXEL))
	var dg := ButtonGroup.new()
	var drow := HBoxContainer.new()
	drow.add_theme_constant_override("separation", 10)
	var diffs := [
		["easy", UI.t("쉬움"), UI.t("초기 자금 $65\n5회째 경고부터 벌금 $3\n필터 미구매 시 건강 −25%")],
		["medium", UI.t("중간"), UI.t("초기 자금 $42\n3회째 경고부터 벌금 $5\n필터 미구매 시 건강 −35%")],
		["hard", UI.t("어려움"), UI.t("초기 자금 $32\n2회째 경고부터 벌금 $8\n필터 미구매 시 건강 −45%")],
	]
	for it in diffs:
		var b := UI.choice_button(UI.t(it[1]), UI.t(it[2]), dg)
		b.custom_minimum_size = Vector2(0, 92)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.button_pressed = it[0] == ng_diff
		var k: String = it[0]
		b.pressed.connect(func(): ng_diff = k)
		drow.add_child(b)
	v.add_child(drow)

	v.add_child(UI.make_label(UI.t("근무 기간"), 13, UI.C_SOFT, UI.F_PIXEL))
	var lg := ButtonGroup.new()
	var lrow := HBoxContainer.new()
	lrow.add_theme_constant_override("separation", 10)
	for it in [[7, "7일", "짧은 근무"], [10, "10일", "기본 · 권장"], [30, "30일", "최종 감사까지"]]:
		var b := UI.choice_button(UI.t(it[1]), UI.t(it[2]), lg)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.button_pressed = it[0] == ng_len
		var n: int = it[0]
		b.pressed.connect(func(): ng_len = n)
		lrow.add_child(b)
	v.add_child(lrow)

	v.add_child(UI.make_label(UI.t("도전 모드"), 13, UI.C_SOFT, UI.F_PIXEL))
	var cg := ButtonGroup.new()
	var crow := HBoxContainer.new()
	crow.add_theme_constant_override("separation", 10)
	for it in CHALLENGES:
		var b := UI.choice_button(UI.t(it[1]), UI.t(it[2]), cg)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.button_pressed = it[0] == ng_challenge
		var ck: String = it[0]
		b.pressed.connect(func(): ng_challenge = ck)
		crow.add_child(b)
	v.add_child(crow)

	if not Saves.meta("auto").is_empty():
		v.add_child(UI.make_label(UI.t("※ 자동 저장 기록은 새 근무로 교체됩니다. 수동 슬롯 1~3은 그대로 남습니다."), 14, UI.C_AMBER))
	var start := UI.primary_button(UI.t("근무 시작"))
	start.pressed.connect(func():
		Saves.pending_new = {"difficulty": ng_diff, "campaign_days": ng_len, "tutorial": false, "challenge": ng_challenge}
		Saves.pending_state = null
		Crt.change_scene("res://game.tscn"))
	var back := UI.secondary_button(UI.t("뒤로"))
	back.pressed.connect(func(): _open_new_game())
	v.add_child(UI.button_row([start, back]))
	_show_panel(d[0])


func _open_load() -> void:
	var d := UI.dialog(620, UI.t("근무 기록 열람"), UI.t("불러오기"))
	var v: VBoxContainer = d[1]
	v.add_child(UI.build_slot_list("load", func(slot): _start_from_slot(slot)))
	var back := UI.secondary_button(UI.t("뒤로 (Esc)"))
	back.pressed.connect(func(): _close_panel())
	v.add_child(back)
	_show_panel(d[0])


func _open_settings() -> void:
	var d := UI.dialog(620, UI.t("단말기 설정"), UI.t("설정"))
	var v: VBoxContainer = d[1]
	v.add_child(UI.build_settings())
	var back := UI.secondary_button(UI.t("뒤로 (Esc)"))
	back.pressed.connect(func(): _close_panel())
	v.add_child(back)
	_show_panel(d[0])


func _open_achievements() -> void:
	var done := Achievements.seen()
	var d := UI.dialog(700, UI.t("업적 기록"), UI.t("업적 %d / %d") % [done.size(), Achievements.LIST.size()])
	var v: VBoxContainer = d[1]
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	for a in Achievements.LIST:
		var got: bool = done.has(a.id)
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", UI.bevel(Color("0f1511"), false, 8.0))
		pc.custom_minimum_size = Vector2(318, 0)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 2)
		col.add_child(UI.make_label(("★ " if got else "☆ ") + UI.t(a.title), 14, UI.C_AMBER if got else UI.C_MUTED, UI.F_PIXEL_B))
		var dl := UI.make_label(UI.t(a.desc), 13, UI.C_SOFT if got else Color("5f6c5e"), UI.F_MED)
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(dl)
		if got:
			col.add_child(UI.make_label(str(done[a.id]), 12, UI.C_MUTED, UI.F_PIXEL))
		pc.add_child(col)
		grid.add_child(pc)
	v.add_child(grid)
	var back := UI.secondary_button(UI.t("뒤로 (Esc)"))
	back.pressed.connect(func(): _close_panel())
	v.add_child(back)
	_show_panel(d[0])


## 엔딩 기록: 본 엔딩은 제목과 날짜. 못 본 엔딩은 ??? (힌트는 몇 개만), 히든 엔딩은 찾기 전까지 칸만 보임
func _open_endings() -> void:
	var seen := Saves.endings_seen()
	var main_seen := 0
	var hidden_seen := 0
	var hidden_total := 0
	for e in Endings.LIST:
		if e.get("hidden", false):
			hidden_total += 1
			if seen.has(e.id):
				hidden_seen += 1
		elif seen.has(e.id):
			main_seen += 1
	var d := UI.dialog(900, UI.t("기록 보관소"), UI.t("엔딩 기록  %d / %d") % [main_seen, Endings.main_count()])
	var v: VBoxContainer = d[1]
	var grid := _endings_grid()
	var hgrid := _endings_grid()
	var n := 0
	for e in Endings.LIST:
		var hidden: bool = e.get("hidden", false)
		if not hidden:
			n += 1
		var got: bool = seen.has(e.id)
		var pc := PanelContainer.new()
		var fail: bool = e.get("fail", false)
		var border := (Color("8a3a32") if fail else (UI.C_AMBER if hidden else UI.C_LINE)) if got else Color("2c352c")
		var sb := UI.box(Color(0.11, 0.145, 0.12, 0.9) if got else Color(0.07, 0.09, 0.08, 0.9), border, 1, 2)
		sb.set_content_margin_all(8 if hidden else 10)
		pc.add_theme_stylebox_override("panel", sb)
		pc.custom_minimum_size = Vector2(272, 0)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 2)
		var num := "H%d  " % (hgrid.get_child_count() + 1) if hidden else "%02d  " % n
		var head_col: Color = (UI.C_RED if fail else (UI.C_AMBER if hidden else UI.C_GREEN_B)) if got else UI.C_MUTED
		col.add_child(UI.make_label(num + (UI.t(e.title) if got else "???"), 14, head_col, UI.F_BOLD))
		var sub_text: String
		if got:
			sub_text = UI.t("처음 본 날 ") + str(seen[e.id])
		elif hidden:
			sub_text = UI.t("숨겨진 엔딩")
		elif e.id in Endings.OPEN_HINTS:
			sub_text = UI.t("힌트: ") + UI.t(e.hint)
		else:
			sub_text = UI.t("힌트: ") + "????"
		var sub := UI.make_label(sub_text, 13, UI.C_SOFT if got else Color("6f7a6c"))
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sub.custom_minimum_size = Vector2(252, 0)
		col.add_child(sub)
		pc.add_child(col)
		(hgrid if hidden else grid).add_child(pc)
	if Build.is_beta():
		v.add_child(UI.make_label(UI.t("체험판에서는 일부 엔딩만 열립니다. 정식 출시를 기대해 주세요."), 14, UI.C_AMBER))
	v.add_child(grid)
	v.add_child(UI.make_label(UI.t("히든 엔딩  %d / %d") % [hidden_seen, hidden_total], 13, UI.C_AMBER, UI.F_BOLD))
	v.add_child(hgrid)
	v.add_child(UI.make_label(UI.t("붉은 테두리는 근무 계약이 중간에 끝나는 엔딩입니다."), 13, UI.C_MUTED))
	var back := UI.secondary_button(UI.t("뒤로 (Esc)"))
	back.pressed.connect(func(): _close_panel())
	v.add_child(back)
	_show_panel(d[0])


func _endings_grid() -> GridContainer:
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 6)
	return g


func _open_about() -> void:
	var d := UI.dialog(620, UI.t("기록 보관소"), UI.t("정보"))
	var v: VBoxContainer = d[1]
	var r := UI.rich(14, UI.C_SOFT)
	r.custom_minimum_size = Vector2(560, 0)
	r.text = UI.t("[b]THE MODERATOR[/b] — 유니타스 검열국 옴니코프 심사 터미널\n\n") + \
		UI.t("2089년, 수호자가 다스리는 유니타스 연방. 당신은 연방 검열국 옴니코프의 심사 담당자입니다. 인쇄소를 잃고, 딸 리나의 의료 필터 값을 벌기 위해 이 단말기 앞에 앉았습니다. 당신은 화면을 보고, 화면은 당신을 봅니다.\n\n") + \
		UI.t("매일 시민 게시물을 규정에 따라 승인·기각·고발하고, 그 수당으로 가족의 생계를 꾸립니다. 규정과 양심 사이에서 무엇을 남길지는 당신의 몫입니다.")
	v.add_child(r)
	var back := UI.secondary_button(UI.t("뒤로 (Esc)"))
	back.pressed.connect(func(): _close_panel())
	v.add_child(back)
	_show_panel(d[0])
