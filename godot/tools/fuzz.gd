extends Node
## 무작위 플레이 봇 (내보내기에서 제외).
## godot --headless --fixed-fps 10 --path godot res://tools/fuzz.tscn -- <시드> <판 수>
class Bot extends Node:
	var rng := RandomNumberGenerator.new()
	var cfg := {}
	var last_sig := ""
	var stuck := 0
	var saves := 0
	var incs := 0
	var policy := 0.9
	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		var a := OS.get_cmdline_user_args()
		rng.seed = int(a[0])
		_run(int(a[1]))
	func scene():
		return get_tree().current_scene
	func fr(n := 1) -> void:
		for i in n:
			await get_tree().process_frame
	func check(g, c: bool, msg: String) -> void:
		if not c:
			print("INVARIANT %s | %s | day %s idx %s" % [msg, cfg, g.state.day, g.state.index])
	func strip(s) -> String:
		return JSON.stringify(JSON.parse_string(JSON.stringify(s)), "", true)
	func _run(n: int) -> void:
		await fr(2)
		Settings.booted = true
		Settings.text_speed = 3
		for k in n:
			await play(k)
		print("DONE saves=%d 막는 이벤트 프레임=%d" % [saves, incs])
		get_tree().paused = false
		get_tree().quit()
	func play(k: int) -> void:
		var tut := rng.randf() < 0.4
		cfg = {"difficulty": ["easy", "medium", "hard"][rng.randi() % 3], "campaign_days": [7, 10, 30, 30][rng.randi() % 4], "tutorial": tut,
			"choose_after_tutorial": tut, "challenge": ["", "", "strict", "austerity"][rng.randi() % 4] if not tut else ""}
		policy = [1.0, 0.97, 0.9, 0.5][rng.randi() % 4]
		Loc.set_language(["ko", "en", "ja"][k % 3], false)
		Settings.font_mode = ["pixel", "clean"][rng.randi() % 2]
		Saves.pending_state = null
		Saves.pending_new = cfg.duplicate()
		var rich := rng.randf() < 0.7
		if rich:
			cfg.campaign_days = 30
			Saves.pending_new.campaign_days = 30
		get_tree().change_scene_to_file("res://game.tscn")
		await fr(3)
		if rich:
			scene().state.cash = 900   # 끝까지 가 보는 판
		stuck = 0
		while true:
			await fr(1)
			var g = scene()
			if g == null or not ("modal_buttons" in g):
				continue
			var st: Dictionary = g.state
			if g.ending.visible:
				await fr(5)
				var eid := Endings.pick(st, st.failed)
				print("END seed-run %d day %d/%d %s %s$%d hp%d judged %d notes %d %s" % [k, st.day, st.campaign_days, eid, "FAIL " if st.failed else "", st.cash, st.daughter_health, st.judged, st.notes.size(), st.get("incident_seen", {})])
				check(g, not (st.failed and st.completed), "failed+completed")
				return
			check(g, st.daughter_health >= 0 and st.daughter_health <= 100, "health range")
			check(g, st.index <= 15, "index")
			if rich:   # 끝까지 가도록 떠받침 (후반 이야기 · 엔딩까지 확인)
				st.cash = maxi(st.cash, 200)
				st.daughter_health = maxi(st.daughter_health, 40)
				st.warnings = mini(st.warnings, 3)
			var sig := "%s/%s/%s/%s/%s/%s/%s/%s" % [st.day, st.index, g.modal.visible, g.prologue.visible, g.intro.visible, g.coach_wait, g.locked, g.pro_text.text]
			stuck = stuck + 1 if sig == last_sig else 0
			last_sig = sig
			if stuck > 1500:
				print("STUCK ", cfg, " ", sig)
				return
			# 언제든 할 수 있는 딴짓
			if rng.randf() < 0.02:
				await meddle(g)
				continue
			if rng.randf() < 0.004 and not g.pause_layer.visible:
				await reload(g)
				continue
			if g.pause_layer.visible:
				g.close_pause()
			elif g._incident_blocking():
				incs += 1
				if rng.randf() < 0.3:
					g.incident._press()
			elif g.prologue.visible:
				if rng.randf() < 0.3:
					g._prologue_next()
			elif g.coach_wait == "next":
				g.coach_advance.emit()
			elif g.modal_tab and is_instance_valid(g.modal_tab) and g.modal_tab.visible:
				g.modal_tab.pressed.emit()
			elif g.modal.visible:
				var pad = null
				for c in g.modal.find_children("*", "Control", true, false):
					if c.has_method("export_signature"):
						pad = c
				if pad:
					pad.strokes = [PackedVector2Array([Vector2(10, 10), Vector2(60, 40), Vector2(90, 12)])]
					pad.changed.emit()
					for b in g.modal.find_children("*", "Button", true, false):
						if b.text == UI.t("이 서명으로 시작"):
							b.pressed.emit()
				elif g.budget_rows.size() > 0:
					if rng.randf() < (0.15 if rich else 0.5):
						g.budget_rows[rng.randi() % g.budget_rows.size()].pressed.emit()
					elif not g.modal_buttons[0].disabled:
						g.modal_buttons[0].pressed.emit()
						await fr(3)
				elif g.modal_buttons.size() > 0:
					g.modal_buttons[rng.randi() % g.modal_buttons.size()].pressed.emit()
			elif not g.locked and not g.typing and g.incident_wait >= 0.0 and rng.randf() < 0.93:
				pass   # 사람처럼 글을 읽는 시간 (그동안 흐르는 이벤트가 시작됨)
			elif not g.locked and not g.typing:
				var p: Dictionary = g.current_post()
				var act: String = g.guided_expect if g.guided_expect != "" else str(g.expected_action(p).action)
				if g.guided_expect == "" and rng.randf() > policy:
					act = ["APPROVE", "REJECT", "REPORT"][rng.randi() % 3]
				if act == "REPORT" and st.day < 3:
					act = "REJECT"
				g.choose_action(act)
	func meddle(g) -> void:
		var r := rng.randi() % 9
		var blocked: bool = g.prologue.visible or g.intro.visible or g.modal.visible or g.coach.visible or g.pause_layer.visible
		match r:
			0:
				if not blocked: g._toggle_pin()
			1, 2:
				if not blocked:
					g._open_notebook(["all", "clue", "impression", "mine", "new"][rng.randi() % 5])
					await fr(2)
					for b in g.desk_note.find_children("*", "Button", true, false):
						if b.text == UI.t("지우기") and rng.randf() < 0.3:
							b.pressed.emit()
							break
					await fr(2)
					if g.desk_note:
						for te in g.desk_note.find_children("*", "TextEdit", true, false):
							te.text = "m %d \"%%s\" [b]x" % rng.randi()
							for b in g.desk_note.find_children("*", "Button", true, false):
								if b.text == UI.t("메모 저장"):
									b.pressed.emit()
					await fr(2)
					g._close_desk_note()
			3:
				if not blocked:
					g._open_desk_note(["photo", "trash"][rng.randi() % 2])
					await fr(2)
					g._close_desk_note()
			4:
				g.open_pause()
				await fr(1)
				if g.pause_layer.visible:
					[g._pause_settings, g._pause_confirm_title, func(): g._pause_slots("save"), func(): g._pause_slots("load")][rng.randi() % 4].call()
					await fr(3)
					g.close_pause()
			5, 6:
				var ib: Array = g.state.get("inbox", [])
				if not ib.is_empty() and not blocked:
					g._open_mail(rng.randi_range(maxi(0, ib.size() - 6), ib.size() - 1))
					await fr(2)
					for c in g.mail_choices.get_children():
						if rng.randf() < 0.5:
							c.pressed.emit()
							break
			7:
				if g.modal.visible and g.modal_buttons.size() >= 2 and g.budget_rows.is_empty():
					g._fold_modal()
			8:
				if not blocked and g.state.entries_today.size() > 0:
					g._show_judgment_report(rng.randi() % g.state.entries_today.size())
					await fr(2)
					g.close_report()
	func reload(g) -> void:
		var disk = Saves.read("auto")
		if disk == null:
			return
		saves += 1
		Saves.pending_state = disk
		Saves.pending_new = null
		get_tree().paused = false
		get_tree().change_scene_to_file("res://game.tscn")
		await fr(3)


func _ready() -> void:
	get_tree().root.add_child.call_deferred(Bot.new())
