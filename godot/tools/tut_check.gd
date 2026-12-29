extends Node
## 수습 기간 점검 (내보내기에서 제외): 실제 마우스 · 키 입력으로 안내를 따라가며 확인.
## godot --path godot res://tools/tut_check.tscn -- <ko|en|ja> [화면을 저장할 폴더 | -] [1: 첫날만 | 2: 나머지만]
class Checker extends Node:
	var g
	var fails := 0
	var dir := ""
	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		_run()
	func ok(n: String, c: bool, d := "") -> void:
		if not c:
			fails += 1
		print("ok   " if c else "FAIL ", n, "  ", d if not c else "")
	func wait(s: float) -> void:
		await get_tree().create_timer(s, true, false, true).timeout
	func shot(n: String) -> void:
		if dir == "":
			return
		await wait(0.35)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(dir.path_join("%s_%s.png" % [Loc.lang, n]))
	func key(code: int) -> void:
		for p in [true, false]:
			var e := InputEventKey.new()
			e.keycode = code
			e.physical_keycode = code
			e.pressed = p
			get_viewport().push_input(e, true)
	func move(p: Vector2) -> void:
		var e := InputEventMouseMotion.new()
		e.position = p
		e.global_position = p
		get_viewport().push_input(e, true)
	func click(p: Vector2) -> void:
		move(p)
		for d in [true, false]:
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = d
			e.position = p
			e.global_position = p
			get_viewport().push_input(e, true)
			await wait(0.05)
		await wait(0.1)
	func mid(c: Control) -> Vector2:
		return c.get_global_rect().get_center()
	## 본문에서 누를 수 있는 낱말의 자리
	func hit_pos() -> Vector2:
		var got := [false]
		var f := func(_m): got[0] = true
		g.doc_content.meta_hover_started.connect(f)
		var r: Rect2 = g.doc_content.get_global_rect()
		var at := Vector2(-1, -1)
		move(r.position - Vector2(300, 0))
		var y := r.position.y + 4
		while y < r.end.y and at.x < 0:
			var x := r.position.x + 3
			while x < r.end.x:
				move(Vector2(x, y))
				if got[0]:
					at = Vector2(x + 3, y + 2)
					break
				x += 7
			y += 6
		g.doc_content.meta_hover_started.disconnect(f)
		return at
	func pad():
		for c in g.modal.find_children("*", "Control", true, false):
			if c.has_method("export_signature") and not c.is_queued_for_deletion():
				return c
		return null
	func sign_now() -> void:
		var p = pad()
		var o: Vector2 = p.get_global_rect().position
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = true
		e.position = o + Vector2(90, 110)
		get_viewport().push_input(e, true)
		for i in 40:
			move(o + Vector2(90 + i * 9, 100 + sin(i * 0.55) * 42))
		e = e.duplicate()
		e.pressed = false
		e.position = o + Vector2(440, 100)
		get_viewport().push_input(e, true)
		await wait(0.1)
	func norma():
		for c in g.modal.find_children("*", "Control", true, false):
			if c is Norma and not c.is_queued_for_deletion():
				return c
		return null
	## 노르마의 말을 끝까지 넘김. 글이 칸을 넘치지 않는지도 확인
	func say_pages(name: String) -> void:
		for i in 12:
			var n = norma()
			if n == null:
				return
			await wait(0.1)
			if n.talking:
				g.modal_buttons[0].pressed.emit()
				await wait(0.1)
			var t: RichTextLabel = n.get_parent().get_child(1)
			ok("노르마 말이 칸에 들어감 %d" % (i + 1), t.get_line_count() * 25 - 6 <= t.size.y, "%d줄 / %d" % [t.get_line_count(), t.size.y])
			await shot("%s_%d" % [name, i + 1])
			g.modal_buttons[0].pressed.emit()
			await wait(0.1)
	func btn(root: Node, t: String):
		for b in root.find_children("*", "Button", true, false):
			if b.text == t and b.is_visible_in_tree():
				return b
		return null
	func fresh(cfg: Dictionary, st := {}) -> void:
		Saves.pending_state = null
		Saves.pending_new = {"difficulty": "medium", "campaign_days": 30, "tutorial": true}.merged(cfg, true)
		if not st.is_empty():
			Saves.pending_state = st
		get_tree().change_scene_to_file("res://game.tscn")
		await wait(0.2)
		g = get_tree().current_scene
	## 이야기 → DAY 카드를 넘기며 창이 뜰 때까지. 그 전에 본 순서를 돌려줌
	func to_modal() -> Array:
		var seen := []
		for i in 400:
			var s := "창" if g.modal.visible else ("DAY" if g.intro.visible and g.intro_sub.text != "" else ("이야기" if g.prologue.visible else ""))
			if s != "" and (seen.is_empty() or seen[-1] != s):
				seen.append(s)
			if g.modal.visible:
				break
			if g.prologue.visible:
				g._prologue_next()
			await wait(0.05)
		return seen
	## 글이 다 나오고 안내(또는 창)가 뜰 때까지
	func settle(idx := -1) -> void:
		for i in 300:
			if g.state.index >= idx and g.typing:
				g._finish_typing()
				for k in 40:   # 안내 · 창이 뜨거나 판정할 수 있을 때까지
					await wait(0.05)
					if g.coach_wait != "" or g.modal.visible or not g.locked:
						break
				await wait(0.15)
				return
			await wait(0.05)
	func judge(k: int) -> int:
		var n: int = g.state.index
		key(k)
		await wait(0.1)
		return int(g.state.index) - n
	func at(day: int, id: String, extra := {}) -> void:
		var i := 0
		for k in 15:
			if g.data.days[day - 1].posts[k].id == id:
				i = k
		await fresh({}, g._fresh_state("medium", 30, true).merged({"day": day, "index": i, "last_event_index": i, "started": true, "sig_seen": true, "prologue_seen": true}.merged(extra, true), true))
		await wait(0.8)
		await settle()
	func _run() -> void:
		await get_tree().process_frame
		var a := OS.get_cmdline_user_args()
		if a.size() > 1 and a[1] != "-":
			dir = a[1]
		var part: String = a[2] if a.size() > 2 else ""
		Settings.booted = true
		Loc.set_language(a[0] if a.size() > 0 else "ko", false)
		if part != "2":
			await _first_day()
		if part != "1":
			await _other_days()
		print("tut_check fails=", fails)
		get_tree().quit()
	func _first_day() -> void:
		# 1) 순서: 이야기 → DAY 카드 → 지침. 서명은 아직 묻지 않음
		await fresh({})
		var seen := await to_modal()
		ok("이야기 → DAY → 지침 순서", seen == ["이야기", "DAY", "창"], str(seen))
		ok("지침 전에 서명을 묻지 않음", pad() == null and not g.state.get("sig_seen", false))
		await wait(0.3)
		await shot("01_norma_typing")
		ok("첫날은 노르마의 인사", norma() != null and norma().talking)
		key(KEY_SPACE)
		await wait(0.1)
		ok("누르면 글이 바로 다 나옴", not norma().talking and g.modal.visible)
		await shot("01_norma_1")
		await say_pages("01_norma")
		for i in 40:
			await wait(0.05)
			if g.typing or g.coach_wait != "":
				break
		ok("지침 뒤 설명 없이 바로 첫 글", g.typing and g.coach_wait == "")
		# 2) 첫 글: 주소 → 금지어 → 서명 → 승인
		await settle()
		ok("첫 안내는 주소", g.coach_wait == "next" and g.coach.visible)
		await shot("02_identity")
		key(KEY_SPACE)
		await wait(0.3)
		await shot("03_words")
		key(KEY_SPACE)
		await wait(0.4)
		ok("서명 창이 글을 처리하는 중에 뜸", pad() != null and g.state.index == 0)
		await shot("04_sign_empty")
		var okb = btn(g.modal, UI.t("이 서명으로 등록"))
		ok("빈 서명은 등록할 수 없음", okb != null and okb.disabled)
		ok("서명 전에는 판정되지 않음", await judge(KEY_A) == 0)
		await sign_now()
		await shot("05_signed")
		ok("그리면 등록할 수 있음", not okb.disabled)
		await click(mid(okb))
		await wait(0.4)
		ok("서명 뒤 승인 안내", g.coach_wait == "action" and g.guided_expect == "APPROVE" and g.state.sig_seen)
		await shot("06_approve")
		ok("다른 판정은 거부", await judge(KEY_R) == 0)
		await shot("06b_refused")
		ok("승인하면 한 건만 처리", await judge(KEY_A) == 1 and g.locked)
		await shot("07_stamp")
		# 3) 둘째 글: 틀린 칸 찾기
		await settle(1)
		ok("틀린 칸 찾기", g.coach_task == "spot")
		await shot("08_spot")
		await click(mid(g.zones.content))
		ok("다른 칸을 누르면 다시", g.coach_task == "spot" and g.coach_miss == 1)
		key(KEY_SPACE)
		await wait(0.1)
		ok("Space 로 실습이 넘어가지 않음", g.coach_task == "spot")
		await click(mid(g.zones.identity))
		await wait(0.3)
		ok("맞는 칸을 누르면 기각 안내", g.guided_expect == "REJECT")
		await shot("09_reject")
		ok("기각", await judge(KEY_R) == 1)
		# 4) 셋째 글: 규정집 열기 → 일부러 틀림
		await settle(2)
		ok("규정집 열기", g.coach_task == "open:rules")
		await shot("10_open_rules")
		await click(mid(g.tab_rules))
		await wait(0.4)
		ok("탭을 누르면 열리고 다음 안내", g.rules_open and g.coach_wait == "next")
		await shot("11_rules")
		key(KEY_SPACE)
		await wait(0.2)
		ok("혼자 판정", g.coach_wait == "" and not g.locked)
		ok("틀려도 넘어감", await judge(KEY_R) == 1 and g.state.warnings == 0)
		# 5) 넷째 글: 금지어 찾기
		await settle(3)
		ok("금지어 찾기", g.coach_task == "find:word")
		await shot("12_find")
		var r: Rect2 = g.doc_content.get_global_rect()
		for i in 2:
			await click(Vector2(r.end.x - 6, r.end.y - 6))
		ok("빗나가면 센다", g.coach_miss == 2 and g.coach_task == "find:word", str(g.coach_miss))
		await shot("13_find_hint")
		var hp := await hit_pos()
		ok("금지어 자리가 있음", hp.x > 0)
		await click(hp)
		await wait(0.3)
		ok("찾으면 기각 안내", g.guided_expect == "REJECT" and g.coach_miss == 0, "%s %d" % [g.guided_expect, g.coach_miss])
		await shot("14_found")
		ok("기각 2", await judge(KEY_R) == 1)
		await settle(4)
		ok("혼자 하기 안내", g.coach_wait == "next")
		await shot("15_alone")
		# 6) 근무 현황 · 건강
		await at(1, "D1-006")
		await shot("16_metrics")
		key(KEY_SPACE)
		await wait(0.3)
		await shot("17_health")
		key(KEY_SPACE)
		await wait(0.2)
		ok("현황 안내 뒤 판정 가능", not g.locked and g.coach_wait == "")
		# 7) 틀린 글 다시 보기 (한 번만)
		await judge(KEY_R)
		await settle(6)
		var wrong: bool = not g.state.entries_today[-1].correct
		ok("틀린 뒤 기록부 안내", wrong and g.coach_task == "ledger", "%s %s" % [wrong, g.coach_task])
		await shot("18_ledger")
		g.ledger_text.picked.emit(g.state.entries_today.size() - 1)
		await wait(1.2)
		ok("안내 중에 보고서가 열림", g.report_layer.visible and not g.coach.visible)
		await shot("19_report")
		g.close_report()
		await wait(0.3)
		ok("닫으면 판정으로", g.coach_wait == "" and not g.locked)
		await judge(KEY_R if g.expected_action(g.current_post()).action == "APPROVE" else KEY_A)
		await settle(7)
		ok("기록부 안내는 한 번만", g.coach_wait == "" and not g.locked)
	func _other_days() -> void:
		# 8) 둘째 날
		await fresh({})
		await fresh({}, g._fresh_state("medium", 30, true).merged({"day": 2, "sig_seen": true, "prologue_seen": true}, true))
		await to_modal()
		await say_pages("20_norma2")
		ok("인사 다음에 지침", norma() == null and g.modal.visible and g.modal_buttons.size() == 1)
		await shot("20_brief2")
		g.modal_buttons[0].pressed.emit()
		for i in 60:   # 느린 컴퓨터에서도 안내가 뜰 때까지 기다림
			await wait(0.05)
			if g.coach_wait == "next":
				break
		ok("새 규정 안내", g.coach_wait == "next" and g.rules_open and g.mail_tab == "rules")
		await shot("21_rule3")
		key(KEY_SPACE)
		await settle()
		ok("필수 문구 승인 안내", g.guided_expect == "APPROVE")
		await shot("22_slogan")
		await judge(KEY_A)
		await settle(1)
		ok("메일함 열기", g.coach_task == "open:mail")
		await shot("23_mail")
		key(KEY_M)
		for i in 40:
			await wait(0.05)
			if g.coach_wait == "next":
				break
		ok("M 키로 열림", g.rules_open and g.mail_tab == "mail" and g.coach_wait == "next")
		await shot("24_mail_open")
		await at(2, "D2-004")
		ok("틀린 문장 찾기", g.coach_task == "find:slogan")
		await shot("25_find_slogan")
		await click(await hit_pos())
		await wait(0.3)
		ok("찾으면 직접 정하는 안내", g.coach_wait == "next" and g.guided_expect == "")
		await shot("26_dilemma")
		await at(2, "D2-005", {"notes": g.state.notes})
		ok("메모 열기", g.coach_task == "memo")
		await shot("27_memo")
		await click(mid(g.zones.memo))
		await wait(0.3)
		ok("메모장이 열리고 적힌 것이 있음", g.desk_note != null and not g.coach.visible and g.state.notes.size() > 0)
		await shot("28_memo_open")
		g._close_desk_note()
		await wait(0.3)
		ok("닫으면 판정으로 2", g.coach_wait == "" and not g.locked)
		# 9) 셋째 날
		await fresh({}, g._fresh_state("medium", 30, true).merged({"day": 3, "sig_seen": true, "prologue_seen": true}, true))
		await to_modal()
		await say_pages("29_norma3")
		g.modal_buttons[0].pressed.emit()
		await wait(0.8)
		await shot("29_rule4")
		key(KEY_SPACE)
		await wait(0.3)
		await shot("30_report_button")
		await at(3, "D3-003")
		await shot("31_ration")
		# 수습이 끝나는 날: 노르마의 마지막 인사 → 근무 조건
		await fresh({}, g._fresh_state("medium", 30, true).merged({"day": 3, "index": 6, "last_event_index": 5, "started": true, "sig_seen": true, "prologue_seen": true}, true))
		await wait(0.8)
		g.state.choose_after_tutorial = true
		g.state.budget_tutorial = true
		g._after_budget(3)
		await wait(0.3)
		ok("마지막 인사에는 건너뛰기가 없음", norma() != null and btn(g.modal, UI.t("안내 건너뛰기")) == null)
		await say_pages("31_grad")
		ok("인사가 끝나면 근무 조건", norma() == null and g.modal.visible and g.modal_buttons[0].text.contains(UI.t("쉬움")))
		await shot("31_conditions")
		# 화면에 안 나온 경우까지: 모든 대사가 칸(7줄)에 들어가는가
		var pages: Array = Norma.HELLO.map(func(t): return UI.t(t)) + Norma.GRADUATE.map(func(t): return UI.t(t))
		pages[3] = pages[3] % [15, 15]
		for x in [Norma.DAY2_GOOD, Norma.DAY2_BAD]:
			pages.append(UI.t(Norma.DAY2) % [15, 12] + UI.t(x))
		for x in [Norma.DAY2_FILTER, Norma.DAY2_NO_FILTER, Norma.DAY3_RESCUED, Norma.DAY3_REFUSED]:
			pages.append(UI.t(x) + UI.t(Norma.TO_BRIEF))
		pages.append(UI.t(Norma.DAY3) % [30, 28])
		var m := UI.rich(16, UI.C_INK, false)
		m.custom_minimum_size = Vector2(478, 192)
		g.add_child(m)
		m.size = Vector2(478, 192)
		for t in pages:
			m.text = UI.keep_words(t)
			await wait(0.05)
			ok("대사 길이", m.get_line_count() <= 7, "%d줄 %s" % [m.get_line_count(), t.left(30)])
		m.queue_free()
		# 인사에서 바로 건너뛰기
		await fresh({})
		await to_modal()
		btn(g.modal, UI.t("안내 건너뛰기")).pressed.emit()
		await wait(0.4)
		ok("인사에서 건너뛰면 바로 첫 글", norma() == null and g.typing and g.coach_skip_all and not g.modal.visible)
		# 10) 건너뛰기: 서명은 한 번 받고, 불러와도 안내가 다시 나오지 않음
		await fresh({}, g._fresh_state("medium", 30, true).merged({"started": true, "prologue_seen": true}, true))
		await wait(0.8)
		await settle()
		g._coach_skip()
		await wait(0.4)
		ok("건너뛰어도 서명은 받음", pad() != null and g.locked)
		await fresh({}, Saves.read("auto") if Saves.read("auto").get("tut_skip", false) else g.state.duplicate(true))
		await wait(0.8)
		await settle()
		ok("서명 창에서 껐다 켜도 다시 물음", pad() != null and g.coach_skip_all)
		await sign_now()
		btn(g.modal, UI.t("이 서명으로 등록")).pressed.emit()
		await wait(0.4)
		ok("서명 뒤 바로 판정", not g.locked and g.coach_wait == "")
		ok("안내 없이 한 건", await judge(KEY_R) == 1)
		await settle(1)
		ok("다음 글도 안내 없음", g.coach_wait == "" and not g.locked)
		await at(1, "D1-002")
		await click(mid(g.zones.identity))
		await wait(0.3)
		g._coach_skip()
		await wait(0.2)
		ok("판정 안내 중에 꺼도 자유롭게 판정", g.guided_expect == "" and not g.coach.visible and await judge(KEY_A) == 1)
		# 11) 수습을 건너뛴 새 게임: 이야기 → DAY → 서명 → 지침
		await fresh({"tutorial": false})
		var seen := await to_modal()
		ok("바로 시작해도 이야기가 먼저", seen == ["이야기", "DAY", "창"] and pad() != null, str(seen))
		await wait(0.5)
		await shot("32_direct_sign")
		await sign_now()
		btn(g.modal, UI.t("이 서명으로 시작")).pressed.emit()
		await wait(0.5)
		ok("서명 뒤 지침", pad() == null and g.modal.visible and g.modal_buttons.size() == 1)
		await shot("33_direct_brief")

func _ready() -> void:
	get_tree().root.add_child.call_deferred(Checker.new())
