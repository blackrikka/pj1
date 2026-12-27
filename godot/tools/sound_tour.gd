extends Node
## 소리 미리듣기: 실제 게임 화면을 차례로 움직이며 소리를 들려줌 (내보내기에서 제외).
## godot --path godot --resolution 1280x720 --fixed-fps 30 --write-movie out.avi res://tools/sound_tour.tscn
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

	func _run() -> void:
		await get_tree().process_frame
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
		g.state.day = 9
		g.state.cash = 60
		g.state.index = 0
		g.state.incidents = {"day": 9, "list": [], "bad": []}
		say("브라운관 켜짐")
		Crt.power_on(1.0)
		await wait(2.4)
		say("하루 시작 · 안내음")
		await g.show_day_intro()
		g._clear_modal()
		g.locked = false
		g.load_post()
		say("심사실 공간음 · 서류 · 타자")
		await wait(4.5)
		for a in [["APPROVE", "승인"], ["REJECT", "기각"], ["REPORT", "고발 · 경보"]]:
			await post()
			say(a[1])
			g.choose_action(a[0])
			await wait(4.2 if a[0] == "REPORT" else 3.0)
		await post()
		say("새 메일")
		g._notify_mail(g.state.inbox[-1]) if g.has_method("_notify_mail") else Sfx.play("mail", -4.0)
		await wait(1.6)
		say("단추 · 창 열기")
		for i in 3:
			Sfx.play("hover", -10.0)
			await wait(0.18)
			Sfx.play("confirm", -6.0)
			await wait(0.45)
		g.open_pause()
		await wait(0.7)
		say("저장")
		g._save_to("3")
		await wait(1.0)
		g.close_pause()
		for k in [["broadcast", "구내 방송", 5.0], ["arrest", "복도 발소리", 5.0], ["audit", "원격 접속", 4.0]]:
			say(k[1])
			g._start_incident({"at": 0, "id": k[0], "done": false})
			await wait(k[2])
			if g.incident != null and is_instance_valid(g.incident):
				g.incident._end()
			await wait(0.3)
		say("근무 보고서 · 프린터")
		g._show_judgment_report(0)
		await wait(2.4)
		g.close_report()
		await wait(0.4)
		say("배급소 공간음 · 번호판")
		g.show_budget(4)
		await wait(4.5)
		say("계산 · 거스름돈")
		g.modal_box.pay()
		await wait(1.6)
		say("집 · 퇴근 후")
		g._play_pages([["퇴근 후", "바람이 창틈으로 들어온다.\n라디에이터가 식으면서 딱딱거린다.", "home_sleep"]], false)
		await wait(6.0)
		say("브라운관 꺼짐")
		await Crt.power_off()
		await wait(1.0)
		Saves.delete("3")
		print("TOUR END")
		get_tree().quit()

func _ready() -> void:
	get_tree().root.add_child.call_deferred(Tour.new())
