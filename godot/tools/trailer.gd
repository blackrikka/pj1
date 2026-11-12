extends Node
## 홍보 영상 연출 (내보내기에서 제외). 무비 메이커 모드로 녹화합니다.
## godot --path godot --write-movie out.avi --fixed-fps 30 res://tools/trailer.tscn
## 이후 tools/make_trailer.sh 가 음악 · 인코딩을 맡습니다.

class Director extends Node:
	var layer: CanvasLayer
	var card: ColorRect
	var card_box: VBoxContainer

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		layer = CanvasLayer.new()
		layer.layer = 90   # CRT(100) 아래: 자막 카드에도 브라운관 효과가 걸림
		add_child(layer)
		card = ColorRect.new()
		card.color = Color("050806")
		card.set_anchors_preset(Control.PRESET_FULL_RECT)
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.visible = false
		layer.add_child(card)
		var center := CenterContainer.new()
		center.set_anchors_preset(Control.PRESET_FULL_RECT)
		center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(center)
		card_box = VBoxContainer.new()
		card_box.add_theme_constant_override("separation", 14)
		center.add_child(card_box)
		run()

	func wait(s: float) -> void:
		await get_tree().create_timer(s, true, false, true).timeout

	func scene() -> Node:
		return get_tree().current_scene

	## 자막 카드: lines = [[글, 크기, 색, 글꼴], ...]
	func show_card(lines: Array, hold: float, type_first := false) -> void:
		for c in card_box.get_children():
			c.queue_free()
		var labels := []
		for l in lines:
			var lb := UI.make_label(l[0], l[1], l[2], l[3])
			lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lb.autowrap_mode = TextServer.AUTOWRAP_OFF
			card_box.add_child(lb)
			labels.append(lb)
		card.visible = true
		card.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(card, "modulate:a", 1.0, 0.35)
		if type_first and labels.size() > 0:
			var lb0: Label = labels[0]
			lb0.visible_characters = 0
			await tw.finished
			var n := lb0.text.length()
			for i in n:
				lb0.visible_characters = i + 1
				if lb0.text[i] != " ":
					Sfx.play("key", -12.0, randf_range(0.85, 1.2))
				await wait(0.055)
		else:
			await tw.finished
		await wait(hold)
		var tw2 := create_tween()
		tw2.tween_property(card, "modulate:a", 0.0, 0.3)
		await tw2.finished
		card.visible = false

	func line(t: String, size := 30, col := Color("e9eedf"), font: Font = null) -> Array:
		return [t, size, col, font if font else UI.F_BOLD]

	func game_prep(day: int) -> Node:
		var g = scene()
		g.prologue.visible = false
		g.intro.visible = false
		g._clear_modal()
		g.state.started = true
		g.state.prologue_seen = true
		g.state.day = day
		g.state.entries_today = []
		Crt.set_context("play")
		return g

	func judge(g, day: int, index: int, action := "", read := 1.6) -> void:
		g.state.day = day
		g.state.index = index
		g.locked = false
		g.load_post()
		await wait(0.9)
		g.doc_content.visible_characters = -1
		g._finish_typing()
		await wait(read)
		var a: String = action if action != "" else g.expected_action(g.current_post()).action
		g.choose_action(a)
		await wait(1.6)

	func run() -> void:
		Crt.auto_freq = 1
		Settings.text_speed = 1
		Crt.set_context("cinematic")
		Crt.power = 0.0
		await wait(0.6)
		Crt.power_on(1.0)
		# 1. 세계
		await show_card([line("2089년, 유니타스 연방.", 34)], 1.6, true)
		await show_card([line("이 나라에서 맑은 공기는 배급품이고,", 28), line("말은 검열국 옴니코프의 허가가 필요합니다.", 28)], 2.4)
		# 2. 타이틀 부팅
		get_tree().change_scene_to_file("res://title.tscn")
		await wait(5.8)
		await show_card([line("당신은 옴니코프 제4지부 심사원.", 30), line("시민의 글을 승인하고, 기각하고, 고발합니다.", 24, Color("b9c4ad"), UI.F_MED)], 2.2)
		# 3. 근무
		Saves.pending_new = {"difficulty": "medium", "campaign_days": 10, "tutorial": false}
		Saves.pending_state = null
		get_tree().change_scene_to_file("res://game.tscn")
		await wait(1.2)
		var g = game_prep(4)
		Crt.set_context("play")
		await judge(g, 4, 0)
		await judge(g, 4, 1, "", 1.2)
		await judge(g, 4, 4, "", 1.2)
		await wait(0.6)
		g._clear_modal()
		# 4. 바뀌는 규정
		await show_card([line("규정은 매일 바뀝니다.", 32), line("어제의 적이 오늘의 동맹이 되고,", 24, Color("b9c4ad"), UI.F_MED), line("어제의 사람이 오늘은 존재하지 않습니다.", 24, Color("b9c4ad"), UI.F_MED)], 2.4)
		g = game_prep(9)
		g._set_tab("rules")
		await judge(g, 9, 2, "", 2.2)
		# 5. 오판
		await judge(g, 9, 13, "APPROVE", 2.0)
		await wait(1.2)
		g._show_judgment_report(g.state.entries_today.size() - 1)
		await wait(3.2)
		g.close_report()
		# 6. 알 수 없는 번호
		await show_card([line("그리고 어느 날,", 30), line("알 수 없는 번호에서 메시지가 옵니다.", 26, Color("e07868"))], 1.8)
		g = game_prep(4)
		g.state.msgs_sent = []
		g.state.resist_contacted = false
		g.state.day = 4
		g.state.index = 3
		g.locked = false
		g.load_post()
		await wait(1.8)
		g._open_mail(g.state.inbox.size() - 1)
		await wait(3.2)
		g._set_tab("rules")
		# 7. 생계
		await show_card([line("하루 벌어, 하루 삽니다.", 32), line("필터 · 난방 · 빵 · 집세 · 그리고 리나의 부탁.", 24, Color("b9c4ad"), UI.F_MED)], 2.0)
		g = game_prep(6)
		g.state.cash = 31
		g.state.daughter_health = 72
		g.state.index = 0
		g.show_budget(6)
		await wait(1.6)
		if g.budget_rows.size() > 2:
			g.budget_rows[1].emit_signal("pressed")
			await wait(0.9)
			g.budget_rows[2].emit_signal("pressed")
			await wait(1.4)
		g.modal_buttons[0].emit_signal("pressed")
		await wait(1.0)
		Crt.set_context("cinematic")
		await wait(5.0)
		# 8. 엔딩
		await show_card([line("당신의 선택이, 기록이 됩니다.", 32), line("엔딩 15종 · 히든 엔딩 3종", 24, Color("dbb66d"), UI.F_MED)], 2.0)
		for id in ["eye", "drawing", "normal", "ink", "silent", "filter"]:
			Saves.unlock_ending(id)
		get_tree().change_scene_to_file("res://title.tscn")
		await wait(5.6)
		scene()._open_endings()
		await wait(3.0)
		scene()._close_panel()
		await wait(0.6)
		# 9. 마무리
		await show_card([line("THE MODERATOR", 72, UI.C_GREEN_B, UI.F_PIXEL_B), line("“침묵은 안전이다 · 망각은 평화다 · 감시는 사랑이다”", 22, Color("b9c4ad"), UI.F_MED),
			line("", 10), line("오늘의 질서가 내일의 번영입니다.", 20, Color("dbb66d"), UI.F_MED)], 3.6)
		card.visible = true
		card.modulate.a = 1.0
		for c in card_box.get_children():
			c.queue_free()
		var logo := UI.make_label("THE MODERATOR", 72, UI.C_GREEN_B, UI.F_PIXEL_B)
		logo.autowrap_mode = TextServer.AUTOWRAP_OFF
		card_box.add_child(logo)
		await wait(0.8)
		await Crt.power_off(0.6)
		await wait(1.2)
		get_tree().quit()


func _ready() -> void:
	get_tree().root.add_child.call_deferred(Director.new())
