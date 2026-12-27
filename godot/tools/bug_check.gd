extends Node
## 버그 재현 · 회귀 확인용 (내보내기에서 제외). 각 줄이 PASS / FAIL 로 나옴
class T extends Node:
	var g
	var fails := 0
	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		_run()
	func wait(s: float) -> void:
		await get_tree().create_timer(s, true, false, true).timeout
	func ok(name: String, c: bool, info := "") -> void:
		print(("PASS  " if c else "FAIL  ") + name + ("" if info == "" else "   [" + info + "]"))
		if not c:
			fails += 1
	func key(code: int) -> void:
		for p in [true, false]:
			var e := InputEventKey.new()
			e.keycode = code
			e.physical_keycode = code
			e.pressed = p
			get_viewport().push_input(e)
	func fresh(day: int, opts := {}) -> void:
		var cfg := {"difficulty": "medium", "campaign_days": 30, "tutorial": false}
		cfg.merge(opts, true)
		Saves.pending_state = null
		Saves.pending_new = cfg
		get_tree().change_scene_to_file("res://game.tscn")
		await wait(0.2)
		g = get_tree().current_scene
		g.state.sig_seen = true
		g.state.prologue_seen = true
		g.state.started = true
		g.state.day = day
		g.prologue.visible = false
		g.intro.visible = false
		await wait(1.2)
	func btn(root: Node, text: String) -> Button:
		for b in root.find_children("*", "Button", true, false):
			if b.text == text or (b is UI.TitleButton and b.glyph == text):
				return b
		return null
	func ready_post() -> void:
		g._finish_typing()
		await wait(0.3)
	func _run() -> void:
		await get_tree().process_frame
		Settings.booted = true
		# 1) 수첩을 연 채 판정 키
		await fresh(10)
		await ready_post()
		g._open_notebook()
		var i0: int = g.state.index
		key(KEY_A)
		await wait(0.1)
		ok("수첩이 열려 있으면 A 키로 판정되지 않음", g.state.index == i0)
		# 2) □ 최대화 → 되돌리기
		await fresh(10)
		g._open_notebook()
		var mx := btn(g.desk_note, "□")
		var w: Control = mx.get_parent().get_parent().get_parent()
		var a0 := w.anchor_left
		mx.pressed.emit()
		var a1 := w.anchor_left
		mx.pressed.emit()
		ok("□ 버튼이 커졌다가 원래 크기로 돌아옴", a1 < a0 and is_equal_approx(w.anchor_left, a0), "%s %s %s" % [a0, a1, w.anchor_left])
		# 3) 새 메모 저장 · 지우기
		g._open_notebook("new")
		var te: TextEdit = g.desk_note.find_children("*", "TextEdit", true, false)[0]
		te.text = "시험 메모"
		btn(g.desk_note, UI.t("메모 저장")).pressed.emit()
		var n1: int = g.state.notes.size()
		g.state.index = g.quota()
		var del := btn(g.desk_note, UI.t("지우기"))
		del.pressed.emit()
		await wait(0.1)
		ok("하루 끝(15/15)에서 메모를 지워도 창이 다시 그려짐", g.state.notes.size() == n1 - 1 and btn(g.desk_note, UI.t("지우기")) == null)
		# 4) 리나 저녁 장면이 수첩에 남음
		await fresh(6)
		g._lina_event(LinaEvents.for_day(5), 5, func(): pass)
		await wait(0.1)
		g.modal_buttons[1].pressed.emit()
		await wait(0.1)
		ok("리나 저녁 장면(5일차)이 수첩에 기록됨", g.state.notes.any(func(n): return n.key == "lina:5"))
		# 5) 크레딧이 모자랄 때 실제로 본 결과가 기록됨
		await fresh(9)
		g.state.cash = 0
		g._lina_event(LinaEvents.for_day(8), 8, func(): pass)
		await wait(0.1)
		g.modal_buttons[0].pressed.emit()
		await wait(0.1)
		var bad: bool = g.state.notes.any(func(n): return str(n.key).begins_with("lina") and n.body == LinaEvents.for_day(8).a.result)
		ok("돈이 없어 못 한 일을 한 것처럼 적지 않음", not bad)
		# 6) 메일 40통을 넘어 밀려도 열어 둔 답장이 그 메일에 적용됨
		await fresh(12)
		g.state.inbox = []
		for k in 39:
			g._push_mail({"id": "x%d" % k, "from": "인사팀", "subject": "s", "body": "b"})
		var ci: int = g._push_mail({"id": "c4", "kind": "chat", "from": MailData.COWORKER, "body": MailData.CHAT[3].body, "rid": "c4"})
		g._open_mail(ci)
		await wait(0.1)
		g._push_mail({"id": "late", "from": "인사팀", "subject": "s", "body": "b"})
		await wait(0.1)   # 예전 단추는 프레임 끝에 사라짐
		if g.mail_choices.get_child_count() > 0:
			g.mail_choices.get_child(0).pressed.emit()
		await wait(0.1)
		var c4 = null
		for it in g.state.inbox:
			if it.id == "c4":
				c4 = it
		ok("메일함이 밀려도 답장이 맞는 메일에 저장됨", c4 != null and int(c4.chosen) == 0)
		# 7) 두 태그 모두 기록
		await fresh(3, {"tutorial": true})
		g.state.notes = []
		Notebook.on_post(g.state, g._find_post("D3-003"))
		ok("D3-003 이 배급 불만 묶음에도 들어감", g.state.notes.any(func(n): return n.key == "t:rationComplaint"))
		# 8) 저장 → 불러오기 뒤 수첩 열기
		g._open_notebook()
		g.save_game()
		var s = Saves.read("auto")
		ok("저장 파일에 수첩이 그대로 있음", s.notes.size() == g.state.notes.size())
		g.state.lina_seen = [5, 8]
		g.save_game()
		ok("불러온 저장에서도 이미 본 리나 장면을 알아봄", 5 in Saves.read("auto").lina_seen)
		# 9) 수첩이 열린 동안 텔레스크린 경고 · 서랍
		ok("수첩이 열려 있으면 아래 서랍이 튀어나오지 않음", g._drawer_overlay_blocked())
		# 10) 배급소 간판이 한 번만 그려짐
		await fresh(5)
		g.state.day = 6
		g.show_budget(5)
		await wait(0.2)
		var signs := 0
		for l in g.modal_box.find_children("*", "Label", true, false):
			if l.text.begins_with("ration.exe -"):
				signs += 1
		ok("배급소 창이 한 겹", signs == 1, str(signs))
		# 11) 일시 정지 하위 메뉴에서 Esc = 뒤로
		await fresh(5)
		g.open_pause()
		g._pause_settings()
		await wait(0.1)
		key(KEY_ESCAPE)
		await wait(0.1)
		ok("설정에서 Esc 는 '뒤로'", g.pause_layer.visible)
		get_tree().paused = false
		# 12) 첫날 배급 안내: 돈이 모자라도 막히지 않음 · 넉넉하면 안내가 나옴
		for c in [5, 60]:
			await fresh(1, {"tutorial": true})
			g.state.cash = c
			g.show_budget(1)
			await wait(0.2)
			var dis: bool = g.modal_buttons[0].disabled
			ok("첫날 배급소 (보유 $%d)" % c, dis == (c == 60))
		# 13) 현황판 아랫줄이 어느 언어에서도 잘리지 않음
		for code in ["ko", "en", "ja"]:
			Loc.set_language(code, false)
			await fresh(8)
			for l in [g.warn_hint, g.cash_hint]:
				var w2: float = l.get_theme_font("font").get_string_size(l.text, 0, -1, l.get_theme_font_size("font_size")).x
				ok("현황판 문구가 칸에 들어감 " + code, w2 <= l.size.x, "%s %d/%d" % [l.text, w2, l.size.x])
		# 14) 선택지에 효과(크레딧 · 건강 · 경고 · 비용)가 보이지 않음
		var re := RegEx.create_from_string("[0-9$·]")
		for code in ["en", "ja", "ko"]:
			Loc.set_language(code, false)
			var bad_l := []
			await fresh(10)
			for i in g.events.size():
				var v: Dictionary = Loc.event_view(i, g.events[i])
				for l in [v.a.label, v.b.label]:
					var s2: String = g._choice_text(l)
					if s2 == "" or re.search(s2.replace("04-", "")) and code != "ja":
						bad_l.append(s2)
			g.state.index = 5
			g.show_interlude()
			for b in g.modal_buttons:
				if re.search(b.text.substr(3)):
					bad_l.append(b.text)
			g._lina_event(LinaEvents.for_day(8), 8, func(): pass)
			for b in g.modal_buttons:
				if re.search(b.text.substr(3)):
					bad_l.append(b.text)
			g._clear_modal()
			var mi: int = g._push_mail({"id": "r1", "kind": "sms", "from": MailData.UNKNOWN, "body": "x", "rid": "r1"})
			g._open_mail(mi)
			for b in g.mail_choices.get_children():
				if re.search(b.text):
					bad_l.append(b.text)
			ok("선택지에 효과가 보이지 않음 " + code, bad_l.is_empty() and g.mail_choices.get_child_count() > 0, str(bad_l))
		# 15) 튜토리얼 안내(2일차 약 요청 · 첫날 배급소 직원)에 대가 숫자가 보이지 않음
		for code in ["en", "ja", "ko"]:
			Loc.set_language(code, false)
			var num := RegEx.create_from_string("\\$[0-9]|[0-9]%")
			await fresh(2, {"tutorial": true})
			for i in g.day_data().posts.size():
				if "childDilemma" in g.day_data().posts[i].tags:
					g.state.index = i
			g.load_post()
			await wait(0.3)
			var call_t: String = g.callout_text.text
			var seen_t: String = call_t + UI.t(g.TUT_POSTS["D2-004"].steps[0][1])
			await fresh(1, {"tutorial": true})
			g.state.cash = 60
			g.show_budget(1)
			await wait(0.2)
			for i in 3:
				g.budget_rows[i].pressed.emit()
				seen_t += "\n" + g.modal_box._clerk.text
			ok("튜토리얼 안내에 대가 숫자가 없음 " + code, call_t != "" and num.search(seen_t) == null, call_t.replace("\n", " / "))
		# 16) 글이 다 나온 직후(안내가 뜨기 전) 판정 키를 연타해도 안내가 다음 글로 밀리지 않음
		await fresh(3, {"tutorial": true})   # 3일차 첫 글에는 안내가 없음
		g.state.index = 2                    # D3-003: 안내가 붙은 글
		g.load_post()
		await wait(0.1)
		var free16: bool = g.coach_wait == "" and not g.modal.visible and g.typing
		g._finish_typing()
		for i in 6:
			key(KEY_A)
			await wait(0.02)
		ok("(점검 조건) 안내 · 창이 없고 글이 입력되는 중", free16)
		ok("안내가 뜨기 전에는 판정되지 않음", g.state.entries_today.is_empty(), "판정 %d건" % g.state.entries_today.size())
		await wait(0.4)
		ok("안내가 제 글 위에 뜸", g.coach_wait == "next" and g.state.index == 2)
		await fresh(1, {"tutorial": true})
		if g.typing:
			g._finish_typing()
		await wait(0.5)
		var n16 := 0
		while g.coach_wait == "next" and n16 < 5:
			n16 += 1
			g.coach_advance.emit()
			await wait(0.2)
		key(KEY_R)
		await wait(0.1)
		ok("안내와 다른 판정은 거부", g.state.entries_today.is_empty() and g.guided_expect == "APPROVE", str(g.guided_expect))
		key(KEY_A)
		await wait(0.2)
		ok("안내대로 누르면 판정되고 안내가 끝남", g.state.entries_today.size() == 1 and g.guided_expect == "", "판정 %d건" % g.state.entries_today.size())
		var old := {"notes": [{"key": "voss:4", "title": "옛 이름", "body": "본문"}], "inbox": [{"id": "d4-voss", "from": "옛 이름"}, {"id": "d4-rent", "from": "집주인"}]}
		Notebook.refresh(old)
		ok("옛 저장의 감사관 이름을 새 이름으로 맞춤", old.notes[0].title == "감사관 포스의 메모" and old.notes[0].body == "본문" and old.inbox[0].from == "감사관 포스" and old.inbox[1].from == "집주인", str(old))
		# 17) 계산하는 동안에는 담거나 뺄 수 없고, 두 번 결제되지 않음
		await fresh(4)
		g.state.cash = 80
		g.show_budget(4)
		await wait(0.5)
		var sum17: int = 0
		for i17 in g.modal_box.items.size():
			if g.modal_box.picked[i17]:
				sum17 += int(g.modal_box.items[i17].cost)
		key(KEY_ENTER)
		await wait(0.1)
		key(KEY_1)
		key(KEY_2)
		key(KEY_ENTER)
		await wait(2.2)
		ok("계산 중에 누른 키로 결제가 바뀌지 않음", g.state.cash == 80 - sum17 and not ("filter" in g.state.get("last_budget", {}).get("skipped", [])), "$%d · 물건값 $%d" % [g.state.cash, sum17])
		# 18) 저장: 쓰기 성공 · 덮어쓰기는 확인 뒤에만 · 임시 파일이 남지 않음
		await fresh(4)
		Saves.delete("2")
		g.open_pause()
		g._pause_slots("save")
		await wait(0.1)
		g.state.cash = 11
		g._save_to("2")
		await wait(0.1)
		g.state.cash = 22
		g._pause_confirm_slot("save", "2")
		await wait(0.1)
		var kept: int = int(Saves.meta("2").cash)
		g._save_to("2")
		ok("저장 · 덮어쓰기", kept == 11 and int(Saves.meta("2").cash) == 22 and not FileAccess.file_exists("user://save_2.json.tmp"), "%d → %d" % [kept, int(Saves.meta("2").cash)])
		Saves.delete("2")
		g.close_pause()
		# 19) 쓰다가 닫은 메모가 남아 있음
		g._open_notebook("new")
		await wait(0.1)
		var te19: TextEdit = g.desk_note.find_children("*", "TextEdit", true, false)[0]
		te19.text = "쓰던 메모"
		te19.text_changed.emit()
		g._close_desk_note()
		await wait(0.1)
		g._open_notebook("new")
		await wait(0.1)
		ok("닫은 뒤에도 쓰던 메모가 남음", g.desk_note.find_children("*", "TextEdit", true, false)[0].text == "쓰던 메모")
		g._close_desk_note()
		# 19-2) 글을 연달아 불러와도 카드가 밀리지 않음
		await fresh(9)
		await wait(0.6)
		var y19: float = g.card.position.y
		for i19 in 6:
			g.load_post()
		await wait(0.6)
		ok("연달아 불러와도 문서 자리가 그대로", absf(g.card.position.y - y19) < 1.0, "%.1f → %.1f" % [y19, g.card.position.y])
		# 21) 서명: 새 근무는 빈 칸 · 기록마다 따로 · 예전 기록은 옛 파일에서 옮겨 옴
		await fresh(4)
		var sigA := {"aspect": 2.0, "strokes": [[[0.1, 0.2], [0.8, 0.4], [1.5, 0.9]]]}
		Saves.set_signature(g.state, sigA)
		Saves.write("2", g.state)
		await fresh(4)
		ok("새 근무는 서명이 비어 있음", Saves.signature().is_empty() and not g.state.has("signature"))
		g.show_signature_dialog()
		await wait(0.2)
		var pad21 = null
		for c in g.modal.find_children("*", "Control", true, false):
			if c.has_method("export_signature"):
				pad21 = c
		ok("서명란이 빈 채로 열림", pad21 != null and pad21.strokes.is_empty())
		# 22) 누른 채 칸 밖으로 나가면 펜이 떨어짐
		var mb := func(p: Vector2, down: bool):
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = down
			e.position = p
			pad21._gui_input(e)
		var mv := func(p: Vector2):
			var e := InputEventMouseMotion.new()
			e.position = p
			pad21._gui_input(e)
		mb.call(Vector2(50, 50), true)
		for p22 in [Vector2(80, 60), Vector2(120, 90), Vector2(120, 500), Vector2(200, 600), Vector2(200, 60), Vector2(260, 70)]:
			mv.call(p22)
		mb.call(Vector2(260, 70), false)
		var inside := true
		for p22 in pad21.strokes[0]:
			inside = inside and Rect2(-0.1, -0.1, pad21.size.x + 0.2, pad21.size.y + 0.2).has_point(p22)
		ok("칸 밖으로 나가면 획이 끝남", pad21.strokes.size() == 1 and pad21.strokes[0].size() == 4 and inside, str(pad21.strokes))
		mb.call(Vector2(300, 50), true)
		mv.call(Vector2(330, 60))
		mb.call(Vector2(330, 60), false)
		ok("다시 누르면 새 획", pad21.strokes.size() == 2)
		for b in g.modal.find_children("*", "Button", true, false):
			if b.text == UI.t("이 서명으로 시작"):
				b.pressed.emit()
		await wait(0.2)
		ok("서명이 근무 기록에 담김", g.state.has("signature") and Saves.signature().strokes.size() == 2)
		var old21: Dictionary = Saves.read("2")
		Saves.use_signature(old21, true)
		ok("불러오면 그 기록의 서명", Saves.signature().strokes.size() == 1)
		old21.erase("signature")
		var f21 := FileAccess.open(Saves.SIGNATURE_PATH, FileAccess.WRITE)
		f21.store_string(JSON.stringify(sigA))
		f21.close()
		old21.sig_seen = true
		Saves.use_signature(old21, true)
		ok("예전 기록은 옛 서명을 옮겨 옴", old21.has("signature") and Saves.signature().strokes.size() == 1)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Saves.SIGNATURE_PATH))
		Saves.delete("2")
		# 23) 메일함: 글자 사이 · 줄 오른쪽 빈 곳을 눌러도 열림
		await fresh(9)
		g._deliver_day_mail()
		g._tab_click("mail")
		await wait(0.8)
		var rows23: Array = g.mail_list.box.get_children()
		var miss23 := 0
		for spot in [Vector2(0.97, 0.5), Vector2(0.5, 0.5), Vector2(0.02, 0.5), Vector2(0.6, 0.03), Vector2(0.6, 0.97)]:
			g._show_mail_list()
			await wait(0.1)
			var r23: Rect2 = g.mail_list.box.get_child(1).get_global_rect()
			for down in [true, false]:
				var e23 := InputEventMouseButton.new()
				e23.button_index = MOUSE_BUTTON_LEFT
				e23.pressed = down
				e23.position = r23.position + r23.size * spot
				e23.global_position = e23.position
				get_viewport().push_input(e23, true)
			await wait(0.1)
			if g.mail_open_i != g.state.inbox.size() - 2:
				miss23 += 1
		ok("메일 줄 어디를 눌러도 열림", rows23.size() >= 2 and miss23 == 0, "줄 %d · 빗나감 %d" % [rows23.size(), miss23])
		# 24) X 버튼이 제목줄 안에 들어감 (규정집 · 메일함, 메모장)
		var bar24: Control = g.rules_chev.get_parent().get_parent()
		g._open_notebook("all")
		await wait(0.2)
		var x24: Array = g.desk_note.find_children("*", "Button", true, false).filter(func(b): return b is UI.TitleButton and b.glyph == "×")
		ok("X 버튼이 제목줄 안 · 같은 크기", bar24.get_global_rect().encloses(g.rules_chev.get_global_rect()) and x24.size() == 1 and x24[0].get_parent().get_parent().get_global_rect().encloses(x24[0].get_global_rect()) and x24[0].size == g.rules_chev.size, "%s / %s" % [g.rules_chev.size, bar24.size])
		g._close_desk_note()
		# 20) 코드가 부르는 소리가 모두 있음
		var miss := []
		for f in DirAccess.get_files_at("res://scripts"):
			if not f.ends_with(".gd"):
				continue
			var rx := RegEx.create_from_string("Sfx\\.play\\((.*?)\\)\\n?")
			for m in rx.search_all(FileAccess.get_file_as_string("res://scripts/" + f)):
				for q in RegEx.create_from_string("\"([a-z_]+)\"").search_all(m.get_string(1)):
					if not Sfx.fx.has(q.get_string(1)) or null in Sfx.fx[q.get_string(1)]:
						miss.append(f + ":" + q.get_string(1))
		for nm in Sfx.SCENE.values().map(func(x): return x[1]) + Sfx.ENDING.values().map(func(x): return x[1]) + Sfx.TYPING.values().map(func(x): return x[0]) + ["g_filter", "g_heat", "g_food", "g_rent", "box"]:
			if nm != "" and not Sfx.fx.has(nm):
				miss.append(nm)
		for rm in Sfx.SCENE.values().map(func(x): return x[0]) + Sfx.ENDING.values().map(func(x): return x[0]) + ["tension", "heart"]:
			if not ResourceLoader.exists("res://audio/fx/room_%s.ogg" % rm):
				miss.append("room_" + rm)
		for e in Endings.LIST:
			if not Sfx.ENDING.has(e.id):
				miss.append("엔딩 " + str(e.id))
		for i20 in Incident.ARREST.size():
			if Incident.ARREST[i20][2].size() != Incident.ARREST_SND[i20].size():
				miss.append("복도 %d" % i20)
			for a20 in Incident.ARREST_SND[i20]:
				if a20 != "" and not Sfx.fx.has(a20.get_slice(":", 0)):
					miss.append(a20)
		ok("모든 효과음 파일이 있음", miss.is_empty() and Sfx.fx.size() == Sfx.FX.size(), ", ".join(miss))
		print("fails=", fails)
		get_tree().paused = false
		get_tree().quit()


func _ready() -> void:
	get_tree().root.add_child.call_deferred(T.new())
