extends Node
## 상점용 플레이 영상 (내보내기에서 제외). 실제 게임을 사람처럼 마우스로 눌러 가며 진행하고 무비 메이커로 녹화합니다.
## godot --path godot --resolution 1920x1080 --fixed-fps 30 --write-movie a.avi res://tools/playthrough.tscn -- <a 첫날 | b 4일차 | c 7일차>
## 세 편을 따로 녹화해 이어 붙입니다: tools/make_playthrough.sh. "CUT 시작 끝" 줄은 쓸 구간(프레임)입니다.

class Player extends Node:
	var g
	var cur := Vector2(700, 430)
	var tip: TextureRect
	var black: ColorRect
	var cut_from := 0

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		var top := CanvasLayer.new()
		top.layer = 126
		add_child(top)
		tip = TextureRect.new()
		tip.texture = load("res://images/cursors/arrow.png")
		tip.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top.add_child(tip)
		black = ColorRect.new()
		black.color = Color.BLACK
		black.set_anchors_preset(Control.PRESET_FULL_RECT)
		black.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top.add_child(black)
		place(cur)
		seed(4)
		run.call_deferred()

	func _process(_d: float) -> void:
		var shape := "hand" if get_viewport().gui_get_hovered_control() != null and get_viewport().gui_get_hovered_control().mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND else "arrow"
		tip.texture = load("res://images/cursors/%s.png" % shape)
		tip.position = cur - (Vector2(9, 1) if shape == "hand" else Vector2(1, 1))

	# ------------------------------------------------------------ 손
	func wait(s: float) -> void:
		await get_tree().create_timer(s, true, false, true).timeout

	func place(p: Vector2) -> void:
		cur = p
		get_viewport().warp_mouse(p)
		var e := InputEventMouseMotion.new()
		e.position = p
		e.global_position = p
		get_viewport().push_input(e, true)

	## 살짝 휘어지는 길로 움직임
	func move(p: Vector2, speed := 1.0) -> void:
		var a := cur
		var d := a.distance_to(p)
		if d < 2.0:
			return
		var bend := (p - a).orthogonal().normalized() * d * randf_range(-0.07, 0.07)
		var n := maxi(4, int(clampf(0.22 + d / 1500.0, 0.25, 0.85) * 30.0 / speed))
		for i in range(1, n + 1):
			var t := smoothstep(0.0, 1.0, float(i) / n)
			place(a.lerp(p, t) + bend * sin(t * PI))
			await get_tree().process_frame

	func button(down: bool) -> void:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		e.pressed = down
		e.position = cur
		e.global_position = cur
		get_viewport().push_input(e, true)

	func click(p: Vector2) -> void:
		await move(p)
		await wait(0.12)
		button(true)
		await wait(0.07)
		button(false)
		await wait(0.1)

	func near(c: Control, k := 0.18) -> Vector2:
		var r := c.get_global_rect()
		return r.get_center() + Vector2(randf_range(-k, k) * r.size.x, randf_range(-k, k) * r.size.y)

	func hit(c: Control) -> void:
		await click(near(c))

	func key(code: int) -> void:
		for p in [true, false]:
			var e := InputEventKey.new()
			e.keycode = code
			e.physical_keycode = code
			e.pressed = p
			get_viewport().push_input(e, true)

	func btn(root: Node, t: String) -> Button:
		for b in root.find_children("*", "Button", true, false):
			if (t in b.text or ("caption" in b and t in b.caption)) and b.is_visible_in_tree() and not b.is_queued_for_deletion():
				return b
		print("버튼 없음: ", t)
		return null

	# ------------------------------------------------------------ 촬영
	func open_eyes(d := 0.5) -> void:
		cut_from = Engine.get_process_frames()
		await create_tween().tween_property(black, "modulate:a", 0.0, d).finished

	func close_eyes(d := 0.6) -> void:
		await create_tween().tween_property(black, "modulate:a", 1.0, d).finished
		await wait(0.15)
		print("CUT ", cut_from, " ", Engine.get_process_frames())

	func load_game(st: Dictionary) -> void:
		Saves.pending_new = null
		Saves.pending_state = st
		get_tree().change_scene_to_file("res://game.tscn")
		await wait(0.2)
		g = get_tree().current_scene

	## 정규 근무 상태. index 까지의 판정은 모두 맞힌 것으로 채움
	func shift_state(day: int, index: int, more := {}) -> Dictionary:
		await load_game({"version": 3, "day": day, "index": 14, "cash": 50, "warnings": 0, "daughter_health": 90, "earned_today": 0, "rescued_child": false,
			"reports_filed": 2, "entries_today": [], "events_seen": 3, "last_event_index": 10, "judged": 0, "accurate": 0, "completed": false, "failed": false,
			"started": true, "tutorial": false, "choose_after_tutorial": false, "inbox": [], "notes": [], "special_today": 0, "msgs_sent": [], "cscore": Citizen.START,
			"challenge": "", "friend": 0, "lina_seen": [], "perfect_pending": false, "resist_contacted": false, "resist_trust": 0, "resist_reported": false,
			"resist_promised": false, "resist_helped": false, "resist_wiped": false, "difficulty": "medium", "campaign_days": 30, "prologue_seen": true})
		var st: Dictionary = g.state.duplicate(true)
		st.entries_today = []
		for i in index:
			g.state.index = i
			var p: Dictionary = g.current_post()
			st.entries_today.append({"index": i + 1, "id": p.id, "title": p.title, "name": p.name, "action": g.expected_action(p).action, "correct": true, "rescue": false, "day": day})
		st.merge({"index": index, "earned_today": index * 2, "last_event_index": index - index % 5, "started": index > 0, "incidents": {}, "msgs_sent": [], "inbox": [], "notes": []}, true)
		st.merge(more, true)
		# 서명은 첫날에 그린 것과 같은 모양
		var pad := UI.SignaturePad.new()
		pad.size = Vector2(580, 190)
		var line := PackedVector2Array()
		for i in 66:
			line.append(ink(i / 65.0))
		pad.strokes = [line]
		st.signature = pad.export_signature()
		pad.free()
		return st

	func ink(t: float) -> Vector2:
		return Vector2(120 + t * 320 + sin(t * 26.0) * 17.0, 104 + cos(t * 26.0) * lerpf(40.0, 15.0, t) + t * 8.0)

	# ------------------------------------------------------------ 진행
	## 글이 다 나오고 안내 · 창이 뜨거나 판정할 수 있을 때까지
	func ready_to_judge(idx := -1) -> void:
		for i in 900:
			await get_tree().process_frame
			if g.modal.visible or g.report_layer.visible:
				return
			if g.state.index >= idx and not g.typing and (not g.locked or g.coach_wait != ""):
				return

	func stories(read := 2.6) -> void:
		for i in 2000:
			await get_tree().process_frame
			if not g.prologue.visible or (g.intro.visible and g.prologue.modulate.a < 1.0):
				return
			if g.pro_text.text != "" and g.pro_text.visible_ratio >= 1.0:
				await wait(read)
				await click(Vector2(1010, 560) + Vector2(randf_range(-30, 30), randf_range(-15, 15)))
				await wait(0.2)

	func until_modal() -> void:
		for i in 900:
			if g.modal.visible:
				break
			await get_tree().process_frame
		await wait(0.3)

	func norma(read := 1.7) -> void:
		for i in 12:
			if not g.modal.visible or g.modal_buttons.is_empty():
				return
			var face = null
			for c in g.modal.find_children("*", "Control", true, false):
				if c is Norma and not c.is_queued_for_deletion():
					face = c
			if face == null:
				return
			while face.talking:
				await get_tree().process_frame
			await wait(read)
			await hit(g.modal_buttons[0])
			await wait(0.1)

	func coach_next(read: float) -> void:
		await wait(read)
		await hit(g.coach_next)
		await wait(0.35)

	func act(a: String) -> void:
		await hit(g.action_buttons[g.ACTIONS.find(a)])
		await wait(0.2)

	## 본문에서 누를 수 있는 낱말의 자리
	func word_pos() -> Vector2:
		var got := [false]
		var f := func(_m): got[0] = true
		g.doc_content.meta_hover_started.connect(f)
		var r: Rect2 = g.doc_content.get_global_rect()
		var at := Vector2(-1, -1)
		var y := r.position.y + 4
		while y < r.end.y and at.x < 0:
			var x := r.position.x + 3
			while x < r.end.x:
				var e := InputEventMouseMotion.new()
				e.position = Vector2(x, y)
				e.global_position = e.position
				get_viewport().push_input(e, true)
				if got[0]:
					at = Vector2(x + 12, y + 5)
					break
				x += 7
			y += 6
		g.doc_content.meta_hover_started.disconnect(f)
		return at

	func sign_now() -> void:
		var pad = null
		for c in g.modal.find_children("*", "Control", true, false):
			if c.has_method("export_signature") and not c.is_queued_for_deletion():
				pad = c
		var o: Vector2 = pad.get_global_rect().position
		await move(o + ink(0.0))
		await wait(0.2)
		button(true)
		for i in 66:
			place(o + ink(i / 65.0))
			await get_tree().process_frame
		button(false)
		await wait(0.5)

	## 새 메시지가 오면 열어서 읽고(답할 것이 있으면 첫 번째로 답하고) 창을 닫음
	func read_message() -> void:
		if not g.notify_box.visible or not g.rules_open:
			return
		var hold := func(): g.incident_wait = maxf(g.incident_wait, 1.4) if g.incident_wait >= 0.0 else -1.0   # 읽는 동안 다른 일이 끼어들지 않게
		get_tree().process_frame.connect(hold)
		await wait(0.7)
		await click(g.mail_list.box.get_child(0).get_global_rect().position + Vector2(130, 14))
		await wait(3.4)
		if g.mail_choices.get_child_count() > 0:
			await hit(g.mail_choices.get_child(0))
			await wait(2.6)
		await hit(g.rules_chev)
		await move(near(g.zones.identity, 0.12))
		for i in 200:   # 알림이 사라질 때까지
			if not g.notify_box.visible and not g.rules_open:
				break
			await get_tree().process_frame
		get_tree().process_frame.disconnect(hold)

	## 문서를 눈으로 훑듯이 주소 → 본문을 짚고 판정. wrong: 일부러 틀림
	func judge(wrong := "", read := 1.5) -> void:
		var n: int = g.state.index
		await ready_to_judge(n)
		if g.modal.visible:
			return
		await read_message()
		await move(near(g.zones.identity, 0.12))
		await wait(0.45)
		await move(near(g.doc_content, 0.25))
		await wait(read + minf(1.4, g.doc_content.get_total_character_count() / 90.0))
		while g._incident_on():   # 끼어든 일이 끝날 때까지 지켜봄
			await get_tree().process_frame
		var a: String = wrong if wrong != "" else g.expected_action(g.current_post()).action
		print("판정 DAY ", g.state.day, " ", n + 1, " ", g.current_post().id, " ", a)
		await act(a)
		for i in 300:
			if g.state.index != n or g.state.day != 0 and not g.locked:
				break
			await get_tree().process_frame
		while g.state.index == n + 1 and g.locked and not g.typing and not g.modal.visible:
			await get_tree().process_frame

	func choose(i: int, read := 3.0) -> void:
		await until_modal()
		await wait(read)
		await move(near(g.modal_buttons[1 - i]))
		await wait(0.5)
		await hit(g.modal_buttons[i])

	func run() -> void:
		await get_tree().process_frame
		Loc.set_language("ko", false)
		var a := OS.get_cmdline_user_args()
		await {"a": first_day, "b": fourth_day, "c": seventh_day}[a[0] if a.size() > 0 else "a"].call()
		get_tree().quit()

	# ------------------------------------------------------------ 1편: 타이틀 → 첫날
	func first_day() -> void:
		Settings.booted = false
		get_tree().change_scene_to_file("res://title.tscn")
		await wait(0.3)
		await open_eyes(0.3)
		await wait(4.6)
		key(KEY_SPACE)
		await wait(4.2)
		await hit(btn(get_tree().root, "새 게임"))
		await wait(2.2)
		await hit(btn(get_tree().root, "예, 수습 기간부터"))
		while not ("prologue" in get_tree().current_scene):
			await get_tree().process_frame
		g = get_tree().current_scene
		for i in 300:
			if g.pro_text.text != "":
				break
			await get_tree().process_frame
		await stories(2.3)
		await until_modal()
		await norma()
		# 첫 글: 주소 → 금지어 → 서명 → 승인
		await ready_to_judge()
		await coach_next(3.0)
		await coach_next(2.8)
		await until_modal()
		await wait(0.8)
		await sign_now()
		await hit(btn(g.modal, "이 서명으로 등록"))
		await ready_to_judge()
		await wait(1.8)
		await act("APPROVE")
		# 둘째 글: 틀린 칸 찾기
		await ready_to_judge(1)
		await wait(2.4)
		await hit(g.zones.identity)
		await wait(2.6)
		await act("REJECT")
		# 셋째 글: 규정집
		await ready_to_judge(2)
		await wait(1.8)
		await hit(g.tab_rules)
		await wait(0.4)
		await coach_next(2.8)
		await judge("", 1.2)
		# 넷째 글: 금지어 찾기
		await ready_to_judge(3)
		await wait(2.2)
		await click(word_pos())
		await wait(2.4)
		await act("REJECT")
		# 다섯째 글부터 혼자
		await ready_to_judge(4)
		await coach_next(2.4)
		await judge("", 1.4)
		await choose(0, 3.2)
		await ready_to_judge(5)
		await coach_next(3.0)
		await wait(3.0)
		await close_eyes()

	# ------------------------------------------------------------ 2편: 4일차. 메일 → 판정 → 오답과 보고서 → 선택
	func fourth_day() -> void:
		var st := await shift_state(4, 0, {"cash": 47, "daughter_health": 100, "sig_seen": true})
		await load_game(st)
		await open_eyes()
		await until_modal()
		await wait(3.2)
		await hit(g.modal_buttons[0])
		await ready_to_judge()
		await hit(g.tab_mail)
		await wait(1.2)
		var rows: Array = g.mail_list.box.get_children()
		await click(rows[0].get_global_rect().position + Vector2(120, 16))
		await wait(3.2)
		await hit(g.tab_mail)
		await wait(0.5)
		print("사건 ", g.state.get("incidents"))
		for i in 5:
			var ex: String = g.expected_action(g.current_post()).action
			await judge(("APPROVE" if ex != "APPROVE" else "REJECT") if i == 2 else "")
			if i == 2:   # 틀린 이유를 기록부에서 열어 봄
				await ready_to_judge(3)
				await read_message()
				await wait(0.3)
				await click(g.ledger_text.box.get_child(0).get_global_rect().position + Vector2(90, 10))
				await wait(4.2)
				await click(Vector2(1180, 660))
				await wait(0.4)
		await choose(1, 3.2)
		await judge()
		await ready_to_judge(6)   # 다음은 이야기 글이라 여기까지
		await wait(0.6)
		await close_eyes()

	# ------------------------------------------------------------ 3편: 7일차 아침 → (건너뜀) → 마지막 글 → 배급소
	func seventh_day() -> void:
		var st := await shift_state(7, 0, {"cash": 41, "warnings": 1, "daughter_health": 88, "sig_seen": true})
		await load_game(st)
		await open_eyes()
		await until_modal()
		await wait(3.6)
		await hit(g.modal_buttons[0])
		await ready_to_judge()
		print("사건 ", g.state.get("incidents"))
		for i in 4:
			await judge()
		await ready_to_judge(4)
		await wait(0.4)
		await close_eyes()
		st = await shift_state(7, 12, {"cash": 66, "warnings": 1, "daughter_health": 88, "sig_seen": true})
		await load_game(st)
		await wait(1.0)
		await open_eyes()
		for i in 3:
			await judge()
		await until_modal()
		await wait(3.4)
		await hit(g.modal_buttons[0])
		for i in 200:
			if g.budget_rows.size() > 0:
				break
			await get_tree().process_frame
		var shop = g.modal_box
		await wait(2.4)
		await hit(shop.cards[1])
		await wait(1.3)
		await hit(shop.cards[1])
		await wait(1.0)
		await move(near(shop.cards[shop.cards.size() - 1]))
		await wait(1.0)
		await hit(shop.confirm)
		await wait(4.5)
		for i in 300:
			if g.prologue.visible and g.pro_text.text != "" or g.modal.visible:
				break
			await get_tree().process_frame
		await wait(5.0)
		await close_eyes(1.2)


func _ready() -> void:
	get_tree().root.add_child.call_deferred(Player.new())
