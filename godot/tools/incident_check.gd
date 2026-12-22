extends Node
## 돌발 이벤트 점검 (내보내기에서 제외).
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
				var bl := 0
				var ids := []
				for s in pl:
					seen[s.id] = int(seen.get(s.id, 0)) + 1
					tot[s.id] = int(tot.get(s.id, 0)) + 1
					bl += 1 if Incident.is_blocking(s.id) else 0
					if s.at % 5 == 0 or s.at in [4, 6] or day < Incident.KINDS[s.id][0] or s.id in ids:
						bad += 1
					ids.append(s.id)
				if bl > 1 or pl.is_empty():
					bad += 1
		ok("계획: 하루 1개 이상 · 막는 이벤트 하루 1개 이하 · 겹침 없음", bad == 0, "30일 평균 %.1f개 %s" % [total / 200.0, tot])
		# 2) 흐르는 이벤트: 판정을 막지 않고 스스로 끝남
		for id in ["lina", "broadcast", "moth", "arrest", "audit", "ink", "rush"]:
			await fresh(9)
			begin(id)
			await wait(0.3)
			ok(id + ": 판정 가능한 상태로 시작", g._incident_on() and not g.locked and not g._incident_blocking())
			judge_right()
			ok(id + ": 도중에 판정됨", g.state.entries_today.size() == 1)
			if id in ["ink", "rush"]:
				ok(id + ": 판정하면 사라짐", not g._incident_on())
		# 3) 긴급 문서: 제때 맞히면 +$2, 틀리면 없음
		for right in [true, false]:
			await fresh(9)
			var c0: int = g.state.cash
			begin("rush")
			await wait(0.1)
			var act: String = g.expected_action(g.current_post()).action
			g.choose_action(act if right else ("REJECT" if act != "REJECT" else "APPROVE"))
			ok("긴급 문서 " + ("정답" if right else "오답"), g.state.cash - c0 == (4 if right else 0), "%+d" % (g.state.cash - c0))
		# 4) 막는 이벤트: 실제 흐름(판정 → 이벤트 → 다음 글). 시간을 빨리 돌림
		for spec in [["gaze", ""], ["gaze", "key"], ["applause", "mash"], ["applause", ""], ["blackout", ""], ["blackout", "mash"]]:
			await fresh(9, [{"at": 1, "id": spec[0], "done": false}])
			var sc: int = g._cscore()
			Engine.time_scale = 6.0
			judge_right()
			var n := 0
			while not g._incident_blocking() and n < 400:
				n += 1
				await get_tree().process_frame
			var inc = g.incident
			ok("%s(%s): 판정 뒤에 시작" % spec, g._incident_blocking() and g.locked)
			var sc1: int = g._cscore()
			var t0 := Time.get_ticks_msec()
			while is_instance_valid(inc) and not inc.ended and Time.get_ticks_msec() - t0 < 9000:
				if spec[1] == "key" and inc._phase == 1:
					key(KEY_B)
				elif spec[1] == "mash":
					key(KEY_SPACE)
				if spec != ["gaze", ""]:
					key(KEY_A)   # 뒤에 있는 글이 판정되면 안 됨 (gaze 는 어떤 키든 움직임으로 봄)
				await wait(0.03)
			Engine.time_scale = 1.0
			await wait(0.3)
			var want: int = {"gaze": 1, "gazekey": -2, "applausemash": 1, "applause": -2, "blackout": 0, "blackoutmash": 0}[spec[0] + spec[1]]
			ok("%s(%s): 등급 점수" % spec, g._cscore() - sc1 == want, "%+d, 기대 %+d" % [g._cscore() - sc1, want])
			ok("%s(%s): 끝나고 다음 글" % spec, not g._incident_on() and g.state.index == 1 and g.state.entries_today.size() == 1 and g.doc_num.text.contains(str(g.current_post().id)),
				"%.1f초" % ((Time.get_ticks_msec() - t0) / 1000.0 * 6.0))
		# 4b) 시선 점검에서 가만히 있으면 통과
		await fresh(9)
		Engine.time_scale = 6.0
		begin("gaze")
		var gz = g.incident
		await wait(1.05)
		ok("가만히 있으면 통과", is_instance_valid(gz) and gz._phase == 2 and gz.success)
		Engine.time_scale = 1.0
		# 5) 흐르는 이벤트가 글을 읽는 동안 시작 · 수첩이 열려 있으면 기다림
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
			late.append(not g._incident_slot(false).is_empty())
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
		ok("불러온 뒤 다시 나오지 않음", g._incident_slot(false).is_empty() and int(g.state.incidents.day) == 9)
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
		begin("applause")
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
		begin("moth")
		ok("수첩에 남음", g.state.notes.any(func(x): return x.key == "ev:inc-arrest") and g.state.notes.any(func(x): return x.key == "ev:inc-moth"))
		print("fails=", fails)
		get_tree().quit()

	func _shots(dir: String, code: String) -> void:
		await get_tree().process_frame
		Settings.booted = true
		Settings.language = code
		Loc.set_language(code, false)
		for spec in [["gaze", 0, 3.0, 9], ["applause", 0, 1.0, 9], ["blackout", 0, 3.6, 9], ["broadcast", 0, 4.5, 7], ["ink", 3, 2.6, 9],
				["lina", 4, 3.2, 9], ["arrest", 0, 7.2, 15], ["audit", 0, 2.6, 9], ["moth", 0, 3.4, 9], ["rush", 0, 1.5, 9]]:
			if OS.get_cmdline_user_args().size() > 3 and spec[0] != OS.get_cmdline_user_args()[3]:
				continue
			await fresh(spec[3])
			begin(spec[0], spec[1])
			if spec[0] == "applause":
				for i in 5:
					g.incident._press()
					await wait(0.12)
			await wait(spec[2])
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(dir.path_join("%s_%s.png" % [code, spec[0]]))
		get_tree().quit()


func _ready() -> void:
	get_tree().root.add_child.call_deferred(T.new())
