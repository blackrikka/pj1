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

	## 자막 카드: lines = [[글, 크기, 색, 글꼴], ...]. 게임의 도트 글꼴로 한 글자씩 타이핑되고 타자 소리가 남
	func show_card(lines: Array, hold: float, _unused := false) -> void:
		for c in card_box.get_children():
			c.queue_free()
		var labels := []
		for l in lines:
			var lb := UI.make_label(l[0], l[1], l[2], l[3])
			lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lb.autowrap_mode = TextServer.AUTOWRAP_OFF
			lb.visible_characters = 0
			card_box.add_child(lb)
			labels.append(lb)
		card.visible = true
		card.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(card, "modulate:a", 1.0, 0.25)
		await tw.finished
		for lb in labels:
			var text: String = lb.text
			for i in text.length():
				lb.visible_characters = i + 1
				if text[i] != " ":
					Sfx.play("key", -9.0, randf_range(0.85, 1.25))
				await wait(0.045 if text[i] != " " else 0.02)
			await wait(0.18)
		await wait(hold)
		var tw2 := create_tween()
		tw2.tween_property(card, "modulate:a", 0.0, 0.3)
		await tw2.finished
		card.visible = false

	## 게임 화면 전체(root)를 확대해 target 이 화면 가운데 오게 함 (카메라가 다가가는 느낌)
	func zoom_to(root: Control, target: Control, dur: float) -> void:
		var r := target.get_global_rect()
		var vp := get_viewport().get_visible_rect().size
		var f := minf(vp.x / r.size.x, vp.y / r.size.y) * 0.92
		var c := r.get_center()
		root.pivot_offset = c - root.global_position
		var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(root, "scale", Vector2(f, f), dur)
		tw.tween_property(root, "position", root.position + vp / 2 - c, dur)
		await tw.finished


	func line(t: String, size := 30, col := Color("e9eedf"), font: Font = null) -> Array:
		return [t, size, col, font if font else UI.F_PIXEL_B]

	func game_prep(day: int) -> Node:
		var g = scene()
		g.scale = Vector2.ONE
		g.position = Vector2.ZERO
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
		await wait(0.5)
		g.doc_content.visible_characters = -1
		g._finish_typing()
		await wait(read)
		var a: String = action if action != "" else g.expected_action(g.current_post()).action
		g.choose_action(a)
		await wait(1.1)

	func run() -> void:
		Crt.auto_freq = 1
		Settings.text_speed = 1
		Crt.set_context("cinematic")
		Crt.power = 0.0
		await wait(0.6)
		Crt.power_on(1.0)
		# 1. 세계
		await show_card([line("2089년, 유니타스 연방.", 33)], 1.0)
		await show_card([line("이 나라에서 맑은 공기는 배급품이고,", 27), line("말은 검열국 옴니코프의 허가가 필요합니다.", 27)], 1.4)
		# 2. 타이틀 부팅
		get_tree().change_scene_to_file("res://title.tscn")
		await wait(4.6)
		await show_card([line("당신은 옴니코프 제4지부 심사원.", 33), line("시민의 글을 승인하고, 기각하고, 고발합니다.", 22, Color("b9c4ad"), UI.F_PIXEL)], 1.3)
		# 3. 근무
		Saves.pending_new = {"difficulty": "medium", "campaign_days": 10, "tutorial": false}
		Saves.pending_state = null
		get_tree().change_scene_to_file("res://game.tscn")
		await wait(0.15)
		scene().prologue.visible = false
		await wait(0.35)
		var g = game_prep(4)
		Crt.set_context("play")
		await judge(g, 4, 1, "", 1.0)
		g._clear_modal()
		# 4. 바뀌는 규정
		await show_card([line("규정은 매일 바뀝니다.", 33), line("어제의 적이 오늘의 동맹이 되고,", 22, Color("b9c4ad"), UI.F_PIXEL), line("어제의 사람이 오늘은 존재하지 않습니다.", 22, Color("b9c4ad"), UI.F_PIXEL)], 1.4)
		g = game_prep(9)
		await judge(g, 9, 2, "", 1.2)
		# 5. 오판
		await judge(g, 9, 13, "APPROVE", 1.0)
		await wait(0.6)
		g._show_judgment_report(g.state.entries_today.size() - 1)
		await wait(2.0)
		g.close_report()
		# 6. 알 수 없는 번호
		await show_card([line("그리고 어느 날,", 33), line("알 수 없는 번호에서 메시지가 옵니다.", 22, Color("e07868"))], 1.1)
		g = game_prep(4)
		g.state.msgs_sent = []
		g.state.resist_contacted = false
		g.state.day = 4
		g.state.index = 3
		g.locked = false
		g.load_post()
		await wait(0.9)
		g._open_mail(g.state.inbox.size() - 1)
		await wait(0.2)
		await zoom_to(g, g.mail_box.get_parent(), 0.7)
		await wait(2.8)
		# 7. 생계
		await show_card([line("하루 벌어, 하루 삽니다.", 33), line("필터 · 난방 · 빵 · 집세 · 그리고 리나의 부탁.", 22, Color("b9c4ad"), UI.F_PIXEL)], 1.2)
		g = game_prep(6)
		g._set_tab("rules")
		g.state.cash = 31
		g.state.daughter_health = 72
		g.state.index = 0
		g.show_budget(6)
		await wait(0.9)
		if g.budget_rows.size() > 2:
			g.budget_rows[1].emit_signal("pressed")
			await wait(0.5)
			g.budget_rows[2].emit_signal("pressed")
			await wait(0.8)
		g.modal_buttons[0].emit_signal("pressed")
		await wait(0.6)
		Crt.set_context("cinematic")
		await wait(3.0)
		# 8. 엔딩
		await show_card([line("당신의 선택이, 기록이 됩니다.", 33), line("엔딩 15종 · 히든 엔딩 3종", 22, Color("dbb66d"), UI.F_PIXEL)], 1.2)
		for id in ["eye", "drawing", "normal", "ink", "silent", "filter"]:
			Saves.unlock_ending(id)
		get_tree().change_scene_to_file("res://title.tscn")
		await wait(0.3)
		scene().boot_skip = true
		await wait(1.0)
		scene()._open_endings()
		await wait(2.2)
		# 9. 마무리
		await show_card([line("THE MODERATOR", 66, UI.C_GREEN_B, UI.F_PIXEL_B), line("“침묵은 안전이다 · 망각은 평화다 · 감시는 사랑이다”", 22, Color("b9c4ad"), UI.F_PIXEL),
			line("", 10), line("오늘의 질서가 내일의 번영입니다.", 22, Color("dbb66d"), UI.F_PIXEL)], 2.4)
		card.visible = true
		card.modulate.a = 1.0
		for c in card_box.get_children():
			c.queue_free()
		var logo := UI.make_label("THE MODERATOR", 66, UI.C_GREEN_B, UI.F_PIXEL_B)
		logo.autowrap_mode = TextServer.AUTOWRAP_OFF
		card_box.add_child(logo)
		await wait(0.8)
		await Crt.power_off(0.6)
		await wait(1.2)
		get_tree().quit()


func _ready() -> void:
	get_tree().root.add_child.call_deferred(Director.new())
