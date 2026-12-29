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
			if c is Button and (c.text.find(text) != -1 or ("caption" in c and c.caption.find(text) != -1)) and c.is_visible_in_tree():
				return c
			var r := find_button(c, text)
			if r:
				return r
		return null

	## 서명 창이 떠 있으면 실제로 그려서 등록
	func sign_pad(g, shot_name: String) -> bool:
		for n in g.modal.find_children("*", "Control", true, false):
			if not n.has_method("export_signature"):
				continue
			var a := Vector2(40, 60)
			var ev := InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.pressed = true
			ev.position = a
			n._gui_input(ev)
			for i in 20:
				var m := InputEventMouseMotion.new()
				m.position = a + Vector2(i * 15, sin(i) * 30)
				n._gui_input(m)
			ev = InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.position = a
			n._gui_input(ev)
			await wait(0.2)
			await shot(shot_name)
			for b in g.modal.find_children("*", "Button", true, false):
				if b.text == UI.t("이 서명으로 등록"):
					b.emit_signal("pressed")
			await wait(0.2)
			return true
		return false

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
		if OS.get_environment("RULE_TEST") != "":
			await wait(1.0)
			Crt.auto_freq = 0
			Saves.pending_new = {"difficulty": "medium", "campaign_days": 30, "tutorial": false}
			get_tree().change_scene_to_file("res://game.tscn")
			await wait(1.5)
			var g = scene()
			var rally_at := []
			for day in range(1, 31):
				var cnt := {"APPROVE": 0, "REJECT": 0, "REPORT": 0}
				var extra := {"watch": 0, "image": 0, "relay": 0, "war": 0, "unperson": 0, "world": 0}
				for i in 15:
					g.state.day = day
					g.state.index = i
					var p = g.current_post()
					var ex = g.expected_action(p, day)
					cnt[ex.action] += 1
					if str(p.author) in g._watchlist(day) and ex.action == "REPORT":
						extra.watch += 1
					if day >= 6 and ExtraRules.banned_image(ExtraRules.attachment(p, day)):
						extra.image += 1
						if ExtraRules.attachment(p, day) == "rally" and rally_at.size() < 2:
							rally_at.append([day, i])
					if ExtraRules.relay_of(str(p.ip)) in g._relays(day):
						extra.relay += 1
					if World.breaks_war(p, day):
						extra.war += 1
					if World.breaks_unperson(p, day):
						extra.unperson += 1
					if str(p.id).begins_with("W"):
						extra.world += 1
				print("day %02d " % day, cnt, " ", extra, " watch=", g._watchlist(day), " relays=", g._relays(day))
			# 화면: 집회 사진 문서 · 규정집 · 보고서 · 근무 화면 / 컷신 세기
			g.prologue.visible = false
			g.intro.visible = false
			g._clear_modal()
			g.state.started = true
			var ri: Array = rally_at[0]
			g.state.day = 8
			g.state.index = ri[1] if ri[0] == 8 else 0
			for pick in rally_at:
				if pick[0] >= 8:
					g.state.day = pick[0]
					g.state.index = pick[1]
					break
			g.state.entries_today = []
			Crt.set_context("play")
			g.load_post()
			await wait(0.4)
			g.doc_content.visible_characters = -1
			g._finish_typing()
			await wait(0.6)
			await shot("r_rally_play")
			g.choose_action("APPROVE")
			await wait(3.4)
			g._show_judgment_report(0)
			await wait(1.6)
			await shot("r_report")
			g.close_report()
			Crt.set_context("cinematic")
			await wait(0.3)
			await shot("r_cinematic_same_screen")
			Crt.set_context("play")
			# 규정 08 · 09: 옛 적국 글과 지워진 인물 글
			for spec in [[9, 2, "r_war"], [9, 13, "r_unperson"], [4, 7, "r_citizen"]]:
				g.state.day = spec[0]
				g.state.index = spec[1]
				g.state.entries_today = []
				g.load_post()
				await wait(0.4)
				g.doc_content.visible_characters = -1
				g._finish_typing()
				await wait(0.6)
				await shot(spec[2] + "_doc")
				g.choose_action("APPROVE")
				await wait(3.4)
				g._show_judgment_report(0)
				await wait(1.6)
				await shot(spec[2] + "_report")
				g.close_report()
				await wait(0.3)
			g._set_tab("rules")
			await wait(0.3)
			await shot("r_rules_day9")
			get_tree().quit()
			return
		if OS.get_environment("CRT_OFF_TEST") != "":
			await wait(1.0)
			Settings.crt_level = 0
			Settings.glitch_freq = 1
			Settings.apply()
			Crt._timer = 999.0
			Saves.pending_new = {"difficulty": "medium", "campaign_days": 10, "tutorial": false}
			get_tree().change_scene_to_file("res://game.tscn")
			await wait(1.5)
			var g = scene()
			while not g.modal.visible:
				if g.prologue.visible:
					g.pro_skip = true
					g.prologue_advance.emit()
				await wait(0.3)
			g.modal_buttons[0].emit_signal("pressed")
			await wait(1.5)
			g._finish_typing()
			await wait(0.5)
			await shot("c_off_calm")
			Crt.glitch_burst(0.9, 1.2)
			await wait(0.25)
			await shot("c_off_glitch")
			await wait(1.5)
			Settings.glitch_freq = 0
			Settings.apply()
			Crt.glitch_burst(0.9, 1.2)
			await wait(0.25)
			print("glitch with freq 0: ", Crt.glitch)
			await shot("c_off_noglitch")
			get_tree().quit()
			return
		if OS.get_environment("MAIL_TEST") != "":
			await _mail_test()
			return
		if OS.get_environment("LANG_SWITCH") != "":
			await wait(1.0)
			Settings.language = "ko"
			Loc.set_language("ko", false)
			Saves.pending_new = {"difficulty": "medium", "campaign_days": 10, "tutorial": false}
			get_tree().change_scene_to_file("res://game.tscn")
			await wait(1.5)
			var g = scene()
			while not g.modal.visible:
				if g.prologue.visible:
					g.pro_skip = true
					g.prologue_advance.emit()
				await wait(0.3)
			g.modal_buttons[0].emit_signal("pressed")
			await wait(1.0)
			while g.typing:
				g._finish_typing()
				await wait(0.1)
			g.choose_action(g.expected_action(g.current_post()).action)
			await wait(2.5)
			print("before: day=", g.state.day, " index=", g.state.index, " day_name=", g.day_name_label.text)
			g.open_pause()
			g._pause_settings()
			await wait(0.5)
			var opt: OptionButton = null
			for o in get_tree().root.find_children("*", "OptionButton", true, false):
				if o.get_item_text(0) == "한국어":
					opt = o
			opt.select(1)
			opt.item_selected.emit(1)
			await wait(2.5)
			var g2 = scene()
			print("after: same_node=", g2 == g, " day=", g2.state.day, " index=", g2.state.index, " day_name=", g2.day_name_label.text, " paused=", get_tree().paused, " pause_visible=", g2.pause_layer.visible, " lang=", Loc.lang)
			await shot("switch_after")
			get_tree().quit()
			return
		if OS.get_environment("LANG_TEST") != "":
			await _lang_gallery(OS.get_environment("LANG_TEST"))
			return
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
		while not ("modal" in scene()):
			await wait(0.2)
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
		while g.modal.visible:   # 노르마의 첫인사 (첫날은 지침 창이 없음)
			g.modal_buttons[0].emit_signal("pressed")
			await wait(0.3)
		var coach_shots := 0
		Engine.time_scale = 1.0
		# 1일차 소개 안내
		while true:
			await wait(0.5)
			if g.coach_wait in ["next", "do"]:
				if coach_shots < 8:
					coach_shots += 1
					await shot("06_coach_%d" % coach_shots)
				g.coach_advance.emit()
			elif await sign_pad(g, "04a2_signature"):   # 첫 승인 직전에 서명 등록
				pass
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
			if g.coach_wait in ["next", "do"]:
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
				if g.budget_rows.size() > 0:
					tag = "budget_%d" % g.state.day
					if g.state.day == 3 and not shots.has("budget_skip"):
						shots["budget_skip"] = true
						g.budget_rows[1].emit_signal("pressed")
						g.budget_rows[2].emit_signal("pressed")
				if not shots.has(tag) and (shots.size() < 22 or tag.begins_with("budget")):
					shots[tag] = true
					Engine.time_scale = 1.0
					await wait(0.5)
					await shot("40_" + tag)
					Engine.time_scale = 5.0
				if g.modal_buttons.is_empty() or (g.modal_box is Shop and g.modal_box.paying):
					continue   # 계산 연출 중
				if is_instance_valid(g.modal_buttons[0]):
					if g.modal_buttons[0].disabled and g.budget_rows.size() >= 3:
						for r in 3:
							g.budget_rows[r].emit_signal("pressed")
						await wait(0.2)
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


	## 메일 · 특별 수칙 · 잉크 메시지 흐름
	func _mail_test() -> void:
		await wait(1.0)
		Crt.auto_freq = 0
		Saves.pending_new = {"difficulty": "medium", "campaign_days": 10, "tutorial": false}
		get_tree().change_scene_to_file("res://game.tscn")
		await wait(1.2)
		var g = scene()
		var done := {}
		var guard := 0
		Engine.time_scale = 4.0
		while guard < 4000 and g.state.day <= 7:
			guard += 1
			await wait(0.15)
			if g.prologue.visible:
				g.pro_skip = true
				g.prologue_advance.emit()
				continue
			if g.intro.visible:
				continue
			if g.modal.visible and g.modal_buttons.size() > 0:
				var tag := "modal_%d_%d" % [g.state.day, g.state.index]
				if (g.state.day == 4 and g.state.index == 0 and not done.has("brief")) or (g.state.day == 5 and g.state.index == 0 and not done.has("settle4")):
					done["brief" if g.state.day == 4 else "settle4"] = true
					Engine.time_scale = 1.0
					await wait(0.5)
					await shot("m_%s" % tag)
					Engine.time_scale = 4.0
				if g.modal_buttons.is_empty() or (g.modal_box is Shop and g.modal_box.paying):
					continue   # 계산 연출 중
				if is_instance_valid(g.modal_buttons[0]):
					if g.modal_buttons[0].disabled and g.budget_rows.size() >= 3:
						for r in 3:
							g.budget_rows[r].emit_signal("pressed")
						await wait(0.2)
					g.modal_buttons[0].emit_signal("pressed")
				continue
			if g.state.day == 4 and g.state.index == 0 and not done.has("list") and g.state.started:
				done["list"] = true
				Engine.time_scale = 1.0
				g._set_tab("mail")
				await wait(0.4)
				await shot("m_01_list")
				g._open_mail(g.state.inbox.size() - 1)
				await wait(0.4)
				await shot("m_02_rule")
				g._set_tab("rules")
				await wait(0.3)
				await shot("m_03_rules_tab")
				Engine.time_scale = 4.0
			if g.notify_box.visible and not done.has("n%d" % g.state.day):
				done["n%d" % g.state.day] = true
				Engine.time_scale = 1.0
				await wait(0.4)
				await shot("m_n_day%d" % g.state.day)
				var ni: int = g.notify_index
				g._open_mail(ni)
				await wait(0.4)
				await shot("m_sms_day%d" % g.state.day)
				if g.state.inbox[ni].rid == "r1":
					g._choose_reply(ni, 1)
				elif g.state.inbox[ni].rid == "r2":
					g._choose_reply(ni, 0)
				await wait(0.4)
				await shot("m_sms_day%d_reply" % g.state.day)
				g._set_tab("rules")
				Engine.time_scale = 4.0
			if g.typing:
				g._finish_typing()
				continue
			if not g.locked and not g.modal.visible:
				var p = g.current_post()
				var a: String = g.expected_action(p).action
				if p.id == "S06-NET":
					Engine.time_scale = 1.0
					await wait(0.3)
					await shot("m_net_post")
					a = "APPROVE"
					Engine.time_scale = 4.0
				g.choose_action(a)
		print("MAIL: day=", g.state.day, " trust=", g.state.resist_trust, " promised=", g.state.resist_promised, " helped=", g.state.resist_helped, " sent=", g.state.msgs_sent, " inbox=", g.state.inbox.size())
		get_tree().quit()

	## 언어별 화면 견본
	func _lang_gallery(code: String) -> void:
		Crt.auto_freq = 0
		Settings.language = code
		Loc.set_language(code)
		await wait(2.0)
		var t = scene()
		t.boot_skip = true
		await wait(2.0)
		await shot("%s_01_title" % code)
		t._open_new_game()
		await wait(0.6)
		await shot("%s_02_newgame" % code)
		Saves.pending_new = {"difficulty": "medium", "campaign_days": 10, "tutorial": true}
		get_tree().change_scene_to_file("res://game.tscn")
		await wait(1.2)
		var g = scene()
		while g.pro_page.text == "" or g.pro_text.visible_ratio < 1.0:
			await wait(0.1)
		g._prologue_next()
		await wait(0.3)
		while g.pro_text.visible_ratio < 1.0:
			await wait(0.1)
		await shot("%s_03_prologue" % code)
		g.pro_skip = true
		g.prologue_advance.emit()
		var guard := 0
		while not g.modal.visible:
			await wait(0.5)
			guard += 1
			if guard % 4 == 0:
				print("wait briefing: pro=", g.prologue.visible, " intro=", g.intro.visible, " started=", g.state.started, " day=", g.state.day)
		await wait(0.5)
		await shot("%s_04_briefing" % code)
		while g.modal.visible:
			g.modal_buttons[0].emit_signal("pressed")
			await wait(0.3)
		var n := 0
		while g.coach_wait != "action":
			await wait(0.4)
			if g.coach_wait in ["next", "do"]:
				n += 1
				await shot("%s_05_coach_%d" % [code, n])
				g.coach_advance.emit()
			elif await sign_pad(g, "%s_05_sign" % code):
				pass
			elif g.typing:
				g._finish_typing()
		await wait(0.4)
		await shot("%s_06_guided" % code)
		g.choose_action("APPROVE")
		await wait(2.5)
		g.coach_hide()
		g.coach_skip_all = true
		g.state.tutorial = false
		for pk in [[1, 2], [1, 3], [2, 3], [1, 8]]:
			g._clear_modal()
			g.state.day = pk[0]
			g.state.index = pk[1]
			g.load_post()
			await wait(0.3)
			g.doc_content.visible_characters = -1
			g._finish_typing()
			await wait(0.5)
			await shot("%s_07_doc_%s" % [code, g.current_post().id])
		g._show_judgment_report(0)
		await wait(1.6)
		await shot("%s_08_report" % code)
		g.close_report()
		g.state.index = 5
		g.show_interlude()
		await wait(0.6)
		await shot("%s_09_event" % code)
		g._clear_modal()
		g.open_pause()
		g._pause_settings()
		await wait(0.6)
		await shot("%s_10_settings" % code)
		g.close_pause()
		g.state.day = 4
		g._deliver_day_mail()
		g._set_tab("mail")
		await wait(0.4)
		await shot("%s_12_mail" % code)
		g._open_mail(g.state.inbox.size() - 1)
		await wait(0.4)
		await shot("%s_13_mail_open" % code)
		g._set_tab("rules")
		g.state.rescued_child = true
		g.state.reports_filed = 1
		g.state.ezra_reported = true
		g.show_ending(false)
		await wait(3.2)
		await shot("%s_11_ending" % code)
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
	if OS.get_environment("DEBUG_LOC") != "":
		print("lang=", Loc.lang, " settings=", Settings.language, " locale=", TranslationServer.get_locale(), " fallback=", ProjectSettings.get_setting("internationalization/locale/fallback"))
		print("t(새 게임)=", UI.t("새 게임"), " tr=", tr("새 게임"))
		for f in [UI.F_PIXEL, UI.F_PIXEL_B, UI.F_MONO, UI.KO_BODY, UI.JP_SANS]:
			print(f.resource_path, " -> ", f.fallbacks.map(func(x): return x.resource_path))
		get_tree().quit()
		return
	var d := Driver.new()
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		d.out = args[0]
	get_tree().root.add_child.call_deferred(d)
	get_tree().change_scene_to_file.call_deferred("res://title.tscn")
