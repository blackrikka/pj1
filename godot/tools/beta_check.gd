extends Node
## 체험판(5일) 전용 점검: 사람 비슷한 봇이 1일차부터 마지막 밤까지 진행 (내보내기에서 제외).
## FORCE_BETA=1 godot --headless --fixed-fps 10 --path godot res://tools/beta_check.tscn -- <방식> [언어] [스크린샷 폴더] [시작 날짜]
## 방식: perfect(전부 맞힘) · good(90%) · avg(75%) · poor(55%) · nofilter(필터를 안 삼)
class Bot extends Node:
	const ACC := {"perfect": 1.0, "good": 0.9, "avg": 0.75, "poor": 0.55, "nofilter": 1.0}
	var rng := RandomNumberGenerator.new()
	var how := "good"
	var lang := "ko"
	var dir := ""
	var a_day := 1
	var fails := 0
	var seen := {}

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		var a := OS.get_cmdline_user_args()
		how = a[0] if a.size() > 0 else "good"
		lang = a[1] if a.size() > 1 else "ko"
		dir = a[2] if a.size() > 2 else ""
		a_day = int(a[3]) if a.size() > 3 else 1
		rng.seed = hash(how)
		_run()

	func fr(n := 1) -> void:
		for i in n:
			await get_tree().process_frame

	func ok(name: String, c: bool, info := "") -> void:
		if not c:
			fails += 1
		print("%s %s %s" % ["OK  " if c else "FAIL", name, info])

	func shot(name: String) -> void:
		if dir == "" or seen.has(name):
			return
		seen[name] = true
		Crt.set_user_level(2)
		Crt.auto_freq = 0
		Crt.glitch = 0.0
		await fr(8)
		get_viewport().get_texture().get_image().save_png(dir.path_join("%s_%s.png" % [lang, name]))
		Crt.set_user_level(0)

	func _run() -> void:
		get_tree().root.size = Vector2i(1280, 720)
		await fr(2)
		Settings.booted = true
		Settings.text_speed = 3
		Loc.set_language(lang, false)
		if dir != "":
			Crt.set_user_level(0)
			Crt.set_wobble(0)
		ok("체험판 모드", Build.is_beta())
		# 타이틀의 새 게임 창 → 시작 단추
		get_tree().change_scene_to_file("res://title.tscn")
		await fr(30)
		await shot("title")
		var t = get_tree().current_scene
		t._open_new_game()
		await fr(5)
		await shot("newgame")
		var start: Button = null
		for b in t.find_children("*", "Button", true, false):
			if b.text == UI.t("체험판 시작 (DAY 1~5)"):
				start = b
		ok("시작 단추", start != null)
		start.pressed.emit()
		var g = null
		while g == null or not ("modal_buttons" in g):
			await fr()
			g = get_tree().current_scene
		await fr(3)
		if a_day > 1:   # 화면을 볼 때: 이 날부터 시작
			g.state.merge({"day": a_day, "tutorial": true, "prologue_seen": true, "sig_seen": true, "started": false}, true)
			Saves.pending_state = g.state.duplicate(true)
			Saves.pending_new = null
			get_tree().change_scene_to_file("res://game.tscn")
			await fr(4)
			g = get_tree().current_scene
		var pages := []
		var day := 0
		var idle := 0
		while not g.ending.visible:
			await fr()
			var st: Dictionary = g.state
			idle += 1
			if idle > 3000:
				ok("막히지 않음", false, "day %d idx %d 안내 %s/%s 창 %s 입력중 %s 잠금 %s 서명 %s" % [st.day, st.index, g.coach_wait, g.coach_task, g.modal.visible, g.typing, g.locked, st.get("sig_seen", false)])
				break
			if g.prologue.visible and g.pro_text.text != "":   # 이야기는 DAY 카드보다 위에 있음
				if pages.is_empty() or pages[-1] != g.pro_text.text:
					pages.append(g.pro_text.text)
					idle = 0
					var h: float = g.pro_text.get_content_height()
					if h > g.pro_text.size.y + 2 or not g.pro_frame.visible:
						ok("장면 글이 칸에 들어가고 그림이 있음", false, "%d/%d %s" % [h, g.pro_text.size.y, g.pro_text.text.left(24)])
					if dir != "":
						g.pro_tween.kill()
						g.pro_text.visible_characters = -1
						await shot("scene_%02d_d%d" % [pages.size(), st.day])
				g._prologue_next()
			elif g.coach_wait in ["next", "do"]:
				g.coach_advance.emit()
			elif g.modal.visible:
				idle = 0 if g.modal_buttons.size() > 0 else idle
				var pad = null
				for c in g.modal.find_children("*", "Control", true, false):
					if c.has_method("export_signature"):
						pad = c
				if pad:
					pad.strokes = [PackedVector2Array([Vector2(10, 10), Vector2(60, 40), Vector2(90, 12)])]
					pad.changed.emit()
					for b in g.modal.find_children("*", "Button", true, false):
						if b.text in [UI.t("이 서명으로 시작"), UI.t("이 서명으로 등록")]:
							b.pressed.emit()
				elif g.budget_rows.size() > 0:
					var key: int = st.day * 10 + int(st.index)
					if key != day:   # 결제 연출 중에는 다시 누르지 않음
						day = key
						await fr(6)
						if g.modal_buttons[0].disabled:   # 첫 배급 안내: 하나씩 직접 담기
							for i in 3:
								g.budget_rows[i].pressed.emit()
								await fr(2)
						elif how == "nofilter":
							g.budget_rows[0].pressed.emit()
						await shot("shop_%d" % st.day)
						print("  배급소 DAY %d: 지갑 $%d · 건강 %d%% · 경고 %d" % [st.day, st.cash, st.daughter_health, st.warnings])
						g.modal_buttons[0].pressed.emit()
				elif g.modal_buttons.size() > 0:
					if st.day >= 4 or st.index == 0:
						await shot("modal_%d_%d_%d" % [st.day, st.index, int(st.completed)])
					if g.modal.visible and g.modal_buttons.size() > 0 and is_instance_valid(g.modal_buttons[0]):
						g.modal_buttons[rng.randi() % g.modal_buttons.size()].pressed.emit()
			elif not g.locked and g.typing:
				g._finish_typing()
			elif not g.locked:
				idle = 0
				var act: String = g.guided_expect if g.guided_expect != "" else str(g.expected_action(g.current_post()).action)
				if g.guided_expect == "" and rng.randf() > ACC[how]:
					act = "REJECT" if act == "APPROVE" else "APPROVE"
				g.choose_action(act)
		await fr(40)
		await shot("ending")
		var st: Dictionary = g.state
		print("끝 %s: day %d · 지갑 $%d · 건강 %d%% · 경고 %d · 정확 %d/%d · 장면 %d장 · 실패 %s" % [how, st.day, st.cash, st.daughter_health, st.warnings, st.accurate, st.judged, pages.size(), st.failed])
		ok("5일차까지 감", st.failed or st.day >= 5)
		if not st.failed:
			ok("마지막 밤 장면이 나옴", pages.size() > 2 and pages[-1] == UI.keep_words(UI.t(g.NIGHT_5[2][0])), str(pages.size()))
			ok("리나의 5일차 저녁 장면이 나옴", 5 in st.get("lina_seen", []))
		await fr(20)
		ok("결산 뒤 장면 창이 닫힘", not g.prologue.visible)
		# 화면 밖으로 넘치지 않는지
		for c in g.ending.find_children("*", "PanelContainer", true, false):
			if c.get_global_rect().end.y > 722 or c.get_global_rect().position.y < -2:
				ok("결산 창이 화면 안에 있음", false, str(c.get_global_rect()))
				break
		# 다시 하기는 1일차부터
		for b in g.ending.find_children("*", "Button", true, false):
			if b.text == UI.t("같은 조건으로 새 근무"):
				b.pressed.emit()
		await fr(60)
		g = get_tree().current_scene
		ok("다시 하기는 1일차부터", "state" in g and g.state.day == 1 and g.state.campaign_days == 5)
		print("fails=", fails)
		get_tree().paused = false
		get_tree().quit()


func _ready() -> void:
	get_tree().root.add_child.call_deferred(Bot.new())
