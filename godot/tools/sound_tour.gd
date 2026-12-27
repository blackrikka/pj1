extends Node
## 소리 미리듣기: 실제 게임 화면을 차례로 움직이며 소리를 들려줌 (내보내기에서 제외).
## godot --path godot --resolution 1280x720 --fixed-fps 30 --write-movie out.avi res://tools/sound_tour.tscn -- [1 심사실 | 2 퇴근 후]
class Tour extends Node:
	var g
	var cap: Label
	var clock := 0.0

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		var cl := CanvasLayer.new()
		cl.layer = 120
		add_child(cl)
		cap = UI.make_label("", 20, Color("ffe9b0"), UI.F_PIXEL_B)
		cap.autowrap_mode = TextServer.AUTOWRAP_OFF
		cap.position = Vector2(24, 8)
		cap.add_theme_constant_override("outline_size", 8)
		cap.add_theme_color_override("font_outline_color", Color.BLACK)
		cl.add_child(cap)
		_run()

	func _process(d: float) -> void:
		clock += d

	func wait(s: float) -> void:
		await get_tree().create_timer(s, true, false, true).timeout

	func say(t: String) -> void:
		cap.text = t
		print("%5.1f  %s" % [clock, t])

	func post() -> void:
		var n := 0
		while (g.locked or g.modal.visible or g.incident != null) and n < 60:
			n += 1
			if g.modal.visible:
				g._clear_modal()
			await wait(0.1)
		g._finish_typing()
		await wait(0.4)

	func expected() -> String:
		return g.expected_action(g.current_post()).action

	## 조건에 맞는 글이 나올 때까지 순번을 옮겨 띄움
	func find(cond: Callable) -> void:
		for i in g.quota():
			g.state.index = i
			g.load_post()
			if cond.call():
				return

	func incident(id: String, cap_: String, sec: float, seen := 0) -> void:
		say(cap_)
		g.state.incident_seen = {id: seen}
		g._start_incident({"at": 0, "id": id, "done": false})
		await wait(sec)
		if g.incident != null and is_instance_valid(g.incident):
			g.incident._end()
		await wait(0.4)

	func _run() -> void:
		await get_tree().process_frame
		var a := OS.get_cmdline_user_args()
		Loc.set_language("ko", false)
		Crt.auto_freq = 0
		Settings.booted = true
		Saves.pending_state = null
		Saves.pending_new = {"difficulty": "medium", "campaign_days": 30, "tutorial": false}
		get_tree().change_scene_to_file("res://game.tscn")
		await wait(0.3)
		g = get_tree().current_scene
		g.state.prologue_seen = true
		g.state.started = true
		g.pro_skip = true
		g.prologue_advance.emit()
		await wait(0.1)
		g.prologue.visible = false
		g.intro.visible = false
		g.state.day = 9
		g.state.cash = 75
		g.state.index = 0
		g.state.incidents = {"day": 9, "list": [], "bad": []}
		g._clear_modal()
		if a.is_empty() or a[0] == "1":
			await _work()
		if a.is_empty() or a[0] == "2":
			await _after()
		print("TOUR END")
		get_tree().quit()

	func _work() -> void:
		say("하루 시작 · 안내음")
		await g.show_day_intro()
		g._clear_modal()
		g.locked = false
		say("공문 · 전신 타자기")
		await find(func(): return g.doc_template == "memo")
		await wait(2.6)
		say("손글씨 글 · 연필")
		await find(func(): return g.doc_template == "hand")
		await wait(2.8)
		for act in [["APPROVE", "승인 · 맞음 (글이 게시됨)"], ["REJECT", "기각 · 맞음 (글을 파쇄)"], ["REPORT", "고발 (촬영 · 철문 · 경보)"]]:
			await find(func(): return expected() == act[0])
			g._finish_typing()
			await wait(0.7)
			say(act[1])
			g.choose_action(act[0])
			await wait(2.6 if act[0] != "REPORT" else 4.2)
			g.state.warnings = 0
			await post()
		say("틀림 · 첫 경고")
		g.choose_action("REPORT" if expected() == "APPROVE" else "APPROVE")
		await wait(3.6)
		await post()
		g.state.warnings = 13
		g.render()
		say("경고 13회 · 긴장음이 깔림")
		await wait(3.5)
		say("틀림 · 해고 직전 (심장 소리)")
		g.choose_action("REJECT" if expected() == "APPROVE" else "APPROVE")
		await wait(5.5)
		g.state.warnings = 0
		g.state.reeducated = false
		g.render()
		await post()
		await incident("chat", "옆자리에서 똑똑", 2.4)
		await incident("wrong", "이전 사용자에게 온 전화", 2.8)
		await incident("audit", "감사국 원격 접속", 3.0)
		await incident("ink", "‘잉크’가 끼어듦", 2.6)
		g.state.day = 15
		await incident("arrest", "복도 · 군화가 멈추고 보온병이 구름", 9.0)

	func _after() -> void:
		say("근무 끝나는 종")
		Sfx.play("shift", -5.0)
		await wait(2.2)
		say("배급소 · 필터 · 연료 · 식료품 · 집세")
		g.show_budget(3)
		await wait(1.6)
		for i in g.modal_box.items.size():
			for k in 2:
				g.modal_box.cards[i].pressed.emit()
				await wait(0.6)
		say("계산 · 거스름돈")
		g.modal_box.pay()
		await wait(1.8)
		g._clear_modal()
		for sc in [["home_cold", "난방을 끊은 밤", "난방을 끊었다. 방에서도 입김이 난다."], ["home_red", "필터를 못 간 밤", "필터를 못 갈았다. 경고등이 빨갛다."],
				["underdoor", "집주인의 독촉장", "집주인이 문 밑으로 독촉장을 밀어 넣었다."], ["street", "구역 4의 거리", "골목마다 수호자 초상이 걸렸다."], ["song", "새 행진곡", "확성기 차가 새 행진곡을 튼다."]]:
			say(sc[1])
			g._play_pages([["퇴근 후", sc[2], sc[0]]], false)
			await wait(4.6)
			g.pro_skip = true
			g.prologue_advance.emit()
			await wait(0.2)
		g.prologue.visible = false
		for e in [["drawing", "엔딩 · 집"], ["ink", "엔딩 · 등사기"], ["loyal", "엔딩 · 연방"], ["reeducation", "엔딩 · 계약 종료"]]:
			say(e[1])
			g.show_ending(e[0] == "reeducation", e[0])
			await wait(5.0)

func _ready() -> void:
	get_tree().root.add_child.call_deferred(Tour.new())
