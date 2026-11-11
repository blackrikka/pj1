extends Node
## 개발용 자동 플레이 테스트 (내보내기에서 제외).
## 실행: godot --path godot res://tools/autotest.tscn -- <스크린샷 폴더>
## 타이틀 → 새 게임(수습 기간 진행 → 수습 후 쉬움 · 7일 선택) → 수습 안내 → 정식 근무 → 엔딩까지 진행하며 화면을 저장합니다.

class Driver extends Node:
	var out := "user://"
	var shots := {}

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		_run()

	func shot(name: String) -> void:
		await get_tree().process_frame
		await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(out.path_join(name + ".png"))
		print("shot ", name)

	func wait(s: float) -> void:
		await get_tree().create_timer(s, true, false, true).timeout

	func scene() -> Node:
		return get_tree().current_scene

	func find_button(n: Node, text: String) -> Button:
		for c in n.get_children():
			if c is Button and c.text.find(text) != -1 and c.is_visible_in_tree():
				return c
			var r := find_button(c, text)
			if r:
				return r
		return null

	func press(text: String) -> bool:
		var b := find_button(get_tree().root, text)
		if b:
			if b.toggle_mode:
				b.button_pressed = true
			b.emit_signal("pressed")
			return true
		print("button not found: ", text)
		return false

	func _run() -> void:
		if OS.get_environment("PRO_TEST") != "":
			await wait(1.0)
			Saves.pending_new = {"difficulty": "medium", "campaign_days": 10, "tutorial": true}
			get_tree().change_scene_to_file("res://game.tscn")
			await wait(1.5)
			var pg = scene()
			while pg.pro_text.visible_ratio < 1.0:
				await wait(0.1)
			pg._prologue_next()
			await wait(0.5)
			await shot("p_a")
			print("page2 visible chars @0.5s: ", pg.pro_text.visible_characters, " / ", pg.pro_text.get_total_character_count())
			await wait(0.6)
			await shot("p_b")
			print("page2 visible chars @1.1s: ", pg.pro_text.visible_characters)
			get_tree().quit()
			return
		if OS.get_environment("DOC_GALLERY") != "":
			await _doc_gallery()
			return
		if OS.get_environment("SHOT_SETTINGS") != "":
			await _settings_shots()
			return
		await wait(1.0)
		await shot("01_boot")
		await wait(3.4)
		await shot("02_title")
		press("새 게임")
		await wait(0.5)
		await shot("03_newgame_ask")
		press("아니요")
		await wait(0.5)
		await shot("03b_conditions")
		press("뒤로")
		await wait(0.5)
		press("예, 수습")
		await wait(0.9)
		await shot("04a_after_start")   # 게임 화면이 비치면 안 됨
		var g = scene()
		var page := 0
		while not g.modal.visible:
			await wait(0.3)
			if g.prologue.visible:
				if g.pro_text.visible_ratio >= 1.0:
					page += 1
					if page in [1, 3, 5, 6]:
						await shot("04b_prologue_%d" % page)
				g._prologue_next()
			elif g.intro.visible and g.intro_sub.text != "" and not shots.has("intro1"):
				shots["intro1"] = true
				await shot("04_day_intro")
		await wait(0.5)
		await shot("05_briefing")
		press("지침 확인")
		var coach_shots := 0
		Engine.time_scale = 1.0
		# 1일차 소개 안내
		while true:
			await wait(0.5)
			if g.coach_wait == "next":
				if coach_shots < 8:
					coach_shots += 1
					await shot("06_coach_%d" % coach_shots)
				g.coach_advance.emit()
			elif g.typing:
				g._finish_typing()
			elif g.coach_wait == "action":
				break
		await wait(0.4)
		await shot("07_guided_post1")
		g.choose_action("REJECT")  # 안내와 다른 판정 → 거부되어야 함
		await wait(0.3)
		await shot("08_guided_wrong")
		await wait(1.0)
		g.choose_action("APPROVE")
		await wait(0.5)
		await shot("09_stamp")
		# 일시 정지 · 저장
		await wait(1.6)
		g.open_pause()
		await wait(0.4)
		await shot("10_pause")
		press("저장하기")
		await wait(0.3)
		var slot_btn := find_button(get_tree().root, "슬롯 1")
		slot_btn.emit_signal("pressed")
		await wait(0.4)
		await shot("11_saved_slot")
		g.close_pause()
		Engine.time_scale = 5.0
		var guard := 0
		var last_tag := ""
		while guard < 3000:
			guard += 1
			await wait(0.2)
			g = scene()
			if g == null or not ("state" in g):
				continue
			if g.ending.visible:
				Engine.time_scale = 1.0
				await wait(3.0)
				await shot("90_ending")
				print("ENDING state: day=", g.state.day, " cash=", g.state.cash, " acc=", g.state.accurate, "/", g.state.judged, " warn=", g.state.warnings)
				break
			if g.prologue.visible:
				var etag := "evening_%d" % g.state.day
				if g.pro_text.visible_ratio >= 1.0 and not shots.has(etag) and g.pro_text.text != "":
					shots[etag] = true
					Engine.time_scale = 1.0
					await shot("60_" + etag)
					Engine.time_scale = 5.0
				g._prologue_next()
				continue
			if g.intro.visible:
				var tag := "intro_%d" % g.state.day
				if tag != last_tag and g.state.day in [2, 4]:
					last_tag = tag
					Engine.time_scale = 1.0
					await wait(1.3)
					await shot("20_" + tag)
					Engine.time_scale = 5.0
				continue
			if g.coach_wait == "next":
				var tag := "coach_%s_%d" % [g.state.day, g.state.index]
				if not shots.has(tag) and shots.size() < 10:
					shots[tag] = true
					Engine.time_scale = 1.0
					await wait(0.4)
					await shot("30_" + tag)
					Engine.time_scale = 5.0
				g.coach_advance.emit()
				continue
			if g.modal.visible and g.modal_buttons.size() > 0:
				var t: String = ""
				var tag := "modal_%d_%d" % [g.state.day, g.state.index]
				if not shots.has(tag) and shots.size() < 22:
					shots[tag] = true
					Engine.time_scale = 1.0
					await wait(0.5)
					await shot("40_" + tag)
					Engine.time_scale = 5.0
				if is_instance_valid(g.modal_buttons[0]):
					g.modal_buttons[0].emit_signal("pressed")
				continue
			if g.typing:
				g._finish_typing()
				continue
			if not g.locked:
				var p = g.current_post()
				var a: String = g.guided_expect if g.guided_expect != "" else g.expected_action(p).action
				if "childDilemma" in p.tags:
					a = "APPROVE"
				if g.state.day == 5 and g.state.index == 2:
					a = "APPROVE" if a != "APPROVE" else "REJECT"   # 정식 근무 오답 → 경고 확인
				g.choose_action(a)
				if g.state.day == 4 and g.state.index == 3:
					Engine.time_scale = 1.0
					await wait(0.6)
					await shot("50_day4_board")
					Engine.time_scale = 5.0
		Engine.time_scale = 1.0
		press("타이틀로")
		await wait(2.5)
		await shot("95_title_after")
		press("불러오기")
		await wait(0.5)
		await shot("96_load")
		get_tree().quit()


	## 문서 양식 견본: 종류별 게시물을 띄워 저장
	func _doc_gallery() -> void:
		await wait(1.0)
		Crt.auto_freq = 0
		Saves.pending_new = {"difficulty": "medium", "campaign_days": 10, "tutorial": false}
		get_tree().change_scene_to_file("res://game.tscn")
		await wait(1.0)
		var g = scene()
		g.state.started = true
		g.state.prologue_seen = true
		g.prologue.visible = false
		g.intro.visible = false
		g._clear_modal()
		var picks := [[1, 6], [1, 0], [1, 1], [1, 2], [1, 3], [1, 8], [1, 12], [2, 3], [3, 2], [1, 10], [3, 12], [4, 6], [6, 9]]
		for pk in picks:
			g.state.day = pk[0]
			g.state.index = pk[1]
			g.state.reports_filed = 1 if pk[0] == 3 else 0
			g.load_post()
			await wait(0.4)
			if g.typing:
				g.doc_content.visible_characters = -1
				g._finish_typing()
			await wait(0.5)
			await shot("g_%s" % g.current_post().id)
		# 오판 표시
		g.state.day = 1
		g.state.index = 10
		g.state.tutorial = false
		g.load_post()
		await wait(0.3)
		g.doc_content.visible_characters = -1
		g._finish_typing()
		await wait(0.2)
		g.choose_action("REJECT")
		await wait(0.9)
		await shot("g_misjudge")
		await wait(3.5)
		g.state.day = 2
		g.state.index = 3
		g.load_post()
		g.doc_content.visible_characters = -1
		g._finish_typing()
		await wait(0.2)
		g.choose_action("APPROVE")   # 아이 구호
		await wait(2.2)
		g._show_judgment_report(0)
		await wait(1.6)
		await shot("g_report_misjudge")
		g.close_report()
		g._show_judgment_report(1)
		await wait(1.6)
		await shot("g_report_rescue")
		g.close_report()
		await wait(0.2)
		print("feedback sample: ", g.FEEDBACK.rejected_ok[0])
		get_tree().quit()

	func _settings_shots() -> void:
		await wait(1.0)
		var t = scene()
		t.boot_skip = true
		await wait(1.5)
		Crt.auto_freq = 0
		press("설정")
		await wait(0.9)
		await shot("s1_settings")
		await wait(0.5)
		await shot("s2_settings_later")
		Settings.text_speed = 0
		var opt: OptionButton = null
		for o in get_tree().root.find_children("*", "OptionButton", true, false):
			if o.get_item_text(0).begins_with("느림"):
				opt = o
		opt.select(0)
		opt.item_selected.emit(0)
		await wait(0.8)
		await shot("s3_slow")
		opt.select(3)
		opt.item_selected.emit(3)
		await wait(0.3)
		await shot("s4_instant")
		# 단축키 탭: 승인 키를 Q 로 바꾸고, 겹치는 키 맞바꿈 확인
		press("단축키")
		await wait(0.3)
		var kb := find_button(get_tree().root, Settings.key_name("approve"))
		kb.emit_signal("pressed")
		await wait(0.2)
		await shot("s5_keymap_listening")
		var e := InputEventKey.new()
		e.keycode = KEY_R
		e.pressed = true
		kb.gui_input.emit(e)
		await wait(0.3)
		print("before confirm approve=", Settings.key_name("approve"), " reject=", Settings.key_name("reject"))
		await shot("s6_keymap_confirm")
		press("확인  (Enter)")
		await wait(0.3)
		print("approve=", Settings.key_name("approve"), " reject=", Settings.key_name("reject"))
		await shot("s7_keymap_applied")
		press("단축키 기본값")
		await wait(0.3)
		await shot("s8_reset_confirm")
		print("before reset confirm approve=", Settings.key_name("approve"))
		press("확인  (Enter)")
		await wait(0.2)
		print("after reset approve=", Settings.key_name("approve"), " reject=", Settings.key_name("reject"))
		get_tree().quit()


func _ready() -> void:
	var d := Driver.new()
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		d.out = args[0]
	get_tree().root.add_child.call_deferred(d)
	get_tree().change_scene_to_file.call_deferred("res://title.tscn")
