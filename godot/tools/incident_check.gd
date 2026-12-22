extends Node
## 근무 중 메시지 · 원격 접속 점검 (내보내기에서 제외).
## 화면 없이: res://tools/incident_check.tscn · 캡처: … -- shots <폴더> <언어> [종류]
class T extends Node:
	var g
	var fails := 0
	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		var a := OS.get_cmdline_user_args()
		if a.size() >= 3 and a[0] == "shots":
			_shots(a[1], a[2])
		else:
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
	func fresh(day: int, slots := []) -> void:
		Saves.pending_state = null
		Saves.pending_new = {"difficulty": "medium", "campaign_days": 30, "tutorial": false}
		get_tree().change_scene_to_file("res://game.tscn")
		await wait(0.1)
		g = get_tree().current_scene
		g.state.sig_seen = true
		g.state.prologue_seen = true
		g.state.started = true
		g.state.day = day
		g.state.incidents = {"day": day, "list": slots}
		g.prologue.visible = false
		g.intro.visible = false
		await wait(0.4)
		var n := 0
		while (g.typing or g.locked) and n < 60:   # 글이 열릴 때까지
			n += 1
			if g.typing:
				g._finish_typing()
			await wait(0.05)
	func begin(id: String, n := 0) -> void:
		g.state.incident_seen = {id: n}
		g._start_incident({"at": 0, "id": id, "done": false})
	func judge_right() -> void:
		g.choose_action(g.expected_action(g.current_post()).action)

	func _run() -> void:
		await get_tree().process_frame
		Settings.booted = true
		# 1) 계획
		var bad := 0
		var total := 0
		var tot := {}
		for r in 200:
			var seen := {}
			for day in range(1, 31):
				var pl := Incident.plan(day, seen, [4, 6], 15)
				total += pl.size()
				var ids := []
				for s in pl:
					seen[s.id] = int(seen.get(s.id, 0)) + 1
					tot[s.id] = int(tot.get(s.id, 0)) + 1
					if s.at % 5 == 0 or s.at in [4, 6] or day < Incident.KINDS[s.id][0] or s.id in ids:
						bad += 1
					ids.append(s.id)
				if pl.is_empty():
					bad += 1
		ok("계획: 하루 1개 이상 · 하루 안에 겹침 없음 · 비울 순번 피함", bad == 0, "30일 평균 %.1f개 %s" % [total / 200.0, tot])
		# 2) 판정을 막지 않고, 돈 · 등급 · 건강을 바꾸지 않음
		for id in Incident.KINDS:
			await fresh(9)
			var b := [g.state.cash, g._cscore(), g.state.daughter_health]
			begin(id)
			await wait(0.3)
			ok(id + ": 판정 가능한 상태로 시작 · 수치 변화 없음", g._incident_on() and not g.locked and b == [g.state.cash, g._cscore(), g.state.daughter_health])
			judge_right()
			ok(id + ": 도중에 판정됨", g.state.entries_today.size() == 1 and (id != "ink" or not g._incident_on()))
		# 3) 손대지 않아도 스스로 사라짐 (시간을 빨리 돌림)
		for id in Incident.KINDS:
			await fresh(9)
			Engine.time_scale = 10.0
			begin(id)
			var t0 := Time.get_ticks_msec()
			while g._incident_on() and Time.get_ticks_msec() - t0 < 4000:
				await get_tree().process_frame
			Engine.time_scale = 1.0
			ok(id + ": 스스로 사라짐", not g._incident_on(), "%.0f초" % ((Time.get_ticks_msec() - t0) / 100.0))
		# 4) 모든 문구가 창 안에 들어감 (세 언어)
		for code in ["ko", "en", "ja"]:
			Settings.language = code
			Loc.set_language(code, false)
			await fresh(26)
			var over := []
			for id in ["lina", "chat", "wrong", "system", "arrest", "audit", "ink"]:
				var cnt: int = {"lina": Incident.LINA, "chat": Incident.CHAT, "wrong": Incident.WRONG, "system": Incident.SYSTEM,
					"arrest": Incident.ARREST, "audit": Incident.AUDIT, "ink": Incident.INK_LINES}[id].size()
				for v in cnt:
					g._stop_incident()
					begin(id, v)
					var l: Label = g.incident._text
					if id == "audit":
						l.text = "\n".join(Incident.AUDIT[v].map(func(x): return "> " + UI.t(x[1])))
					elif id == "arrest":
						l.text = "\n".join(Incident.ARREST[v][-1].map(func(x): return UI.t(x)))
					g.incident.set_process(false)
					await get_tree().process_frame
					await get_tree().process_frame
					if l.get_line_count() * l.get_line_height() > l.size.y + 1.0:
						over.append("%s%d(%d줄)" % [id, v, l.get_line_count()])
					for ch in l.text:
						if ch != "\n" and not l.get_theme_font("font").has_char(ch.unicode_at(0)):
							over.append("글자 없음 " + ch)
			ok(code + ": 문구가 창 안에 들어감", over.is_empty(), str(over))
		Settings.language = "ko"
		Loc.set_language("ko", false)
		# 4b) 민서를 신고했으면 민서의 메시지가 오지 않음
		await fresh(9, [{"at": 0, "id": "chat", "done": false}])
		var c1: bool = g._incident_slot().get("id", "") == "chat"
		g.state.friend_betrayed = true
		ok("민서를 신고하면 메시지가 끊김", c1 and g._incident_slot().is_empty())
		# 5) 메시지가 글을 읽는 동안 시작 · 수첩이 열려 있으면 기다림
		await fresh(9)
		g.state.incidents.list = [{"at": 0, "id": "lina", "done": false}]
		g.incident_wait = 0.2
		g._open_notebook()
		await wait(0.6)
		ok("수첩이 열려 있으면 시작하지 않음", not g._incident_on())
		g._close_desk_note()
		await wait(0.5)
		ok("닫으면 시작", g._incident_on() and g.incident.kind == "lina")
		# 5b) 빨리 판정해 못 나온 이벤트는 다음 글로 미뤄지고, 비워 둘 순번은 건너뜀
		await fresh(9, [{"at": 2, "id": "lina", "done": false}])
		g.state.incidents.bad = [4.0]
		var late := []
		for i in [1, 2, 3, 4, 5]:
			g.state.index = i
			late.append(not g._incident_slot().is_empty())
		ok("미뤄짐", late == [false, true, true, false, true], str(late))
		# 5c) 이벤트가 화면 전체를 씀 (크기 0 이면 창이 구석에 뭉개짐)
		await fresh(9)
		begin("lina")
		await wait(0.1)
		ok("이벤트 판이 화면 크기와 같음", g.incident.size.is_equal_approx(g.size) and g.size.x > 100, str(g.incident.size))
		# 6) 저장 → 불러오기: 같은 계획, 이미 나온 것은 다시 안 나옴
		await fresh(9)
		g.state.incidents.list = [{"at": 0, "id": "lina", "done": false}]
		g.incident_wait = 0.05
		await wait(0.4)
		var disk = Saves.read("auto")
		ok("저장에 '나온 이벤트' 가 남음", disk.incidents.list[0].done and int(disk.incident_seen.lina) == 1)
		Saves.pending_state = disk
		Saves.pending_new = null
		get_tree().change_scene_to_file("res://game.tscn")
		await wait(0.5)
		g = get_tree().current_scene
		ok("불러온 뒤 다시 나오지 않음", g._incident_slot().is_empty() and int(g.state.incidents.day) == 9)
		# 7) 이벤트 기능이 없던 때의 저장 파일
		disk.erase("incidents")
		disk.erase("incident_seen")
		Saves.pending_state = disk
		get_tree().change_scene_to_file("res://game.tscn")
		await wait(1.2)
		g = get_tree().current_scene
		ok("예전 저장 파일도 열림", g.state.has("incidents") and g.state.incidents.list.size() >= 1, str(g.state.get("incidents")))
		# 8) 일시 정지하면 멈춤
		await fresh(9)
		begin("system")
		await wait(0.2)
		g.open_pause()
		var tt: float = g.incident.t
		await wait(0.4)
		ok("일시 정지하면 이벤트도 멈춤", is_equal_approx(tt, g.incident.t))
		g.close_pause()
		# 9) 수첩 기록
		await fresh(15)
		begin("arrest")
		g._stop_incident()
		begin("wrong")
		ok("수첩에 남음", g.state.notes.any(func(x): return x.key == "ev:inc-arrest") and g.state.notes.any(func(x): return x.key == "ev:inc-wrong"))
		print("fails=", fails)
		get_tree().quit()

	func _shots(dir: String, code: String) -> void:
		await get_tree().process_frame
		Settings.booted = true
		Settings.language = code
		Loc.set_language(code, false)
		for spec in [["broadcast", 0, 4.5, 7], ["ink", 3, 2.6, 9], ["lina", 4, 3.2, 9], ["arrest", 0, 7.2, 15],
				["audit", 0, 9.0, 9], ["chat", 2, 1.5, 9], ["wrong", 4, 1.5, 19], ["system", 5, 1.5, 12]]:
			if OS.get_cmdline_user_args().size() > 3 and spec[0] != OS.get_cmdline_user_args()[3]:
				continue
			await fresh(spec[3])
			begin(spec[0], spec[1])
			await wait(spec[2])
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(dir.path_join("%s_%s.png" % [code, spec[0]]))
		get_tree().quit()


func _ready() -> void:
	get_tree().root.add_child.call_deferred(T.new())
