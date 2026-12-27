extends Node
## 모든 화면을 한 장씩 찍고, 칸을 넘친 글자를 찾음 (내보내기에서 제외).
## godot --path godot --resolution 1280x720 res://tools/ui_tour.tscn -- <출력 폴더> [ko|en|ja] [title|game]
class Tour extends Node:
	var out := "user://"
	var lang := "ko"
	var part := ""
	var over := {}

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		var a := OS.get_cmdline_user_args()
		if a.size() > 0:
			out = a[0]
		if a.size() > 1:
			lang = a[1]
		if a.size() > 2:
			part = a[2]
		_run()

	func wait(s: float) -> void:
		await get_tree().create_timer(s, true, false, true).timeout

	func shot(n: String) -> void:
		await get_tree().process_frame
		await get_tree().process_frame
		_scan(get_tree().root, n)
		get_viewport().get_texture().get_image().save_png(out.path_join("%s_%s.png" % [lang, n]))

	func _scan(node: Node, n: String) -> void:
		if node is CanvasItem and not node.visible:
			return
		if node is CanvasLayer and not node.visible:
			return
		var bad := ""
		if node is Label and node.text.strip_edges() != "" and node.is_inside_tree():
			var l: Label = node
			var h: float = l.get_line_count() * l.get_line_height()
			if h > l.size.y + 6.0:
				bad = "세로 %d>%d" % [h, l.size.y]
			elif l.autowrap_mode == TextServer.AUTOWRAP_OFF:
				var f := l.get_theme_font("font")
				var w := 0.0
				for ln in l.text.split("\n"):
					w = maxf(w, f.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x)
				if w > l.size.x + 2.0:
					bad = "가로 %d>%d" % [w, l.size.x]
		elif node is Button and node.text != "":
			var b: Button = node
			var w: float = b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x
			if w > b.size.x - 4.0 and b.autowrap_mode == TextServer.AUTOWRAP_OFF:
				bad = "단추 %d>%d" % [w, b.size.x]
		elif node is RichTextLabel and node.text != "" and not node.scroll_active:
			if node.get_content_height() > node.size.y + 6.0:
				bad = "본문 %d>%d" % [node.get_content_height(), node.size.y]
		if bad != "":
			var k := "%s|%s" % [bad, str(node.text).left(60).replace("\n", "⏎")]
			if not over.has(k):
				over[k] = true
				print("OVER ", lang, " ", n, " ", k)
		for c in node.get_children():
			_scan(c, n)

	func _run() -> void:
		await get_tree().process_frame
		Loc.set_language(lang, false)
		Crt.auto_freq = 0
		Settings.booted = true
		if part != "game":
			await _title()
		if part != "title":
			await _game()
		print("TOUR END ", lang, " over=", over.size())
		get_tree().quit()

	func _title() -> void:
		get_tree().change_scene_to_file("res://title.tscn")
		await wait(1.5)
		var t := get_tree().current_scene
		t.boot_skip = true
		await wait(3.0)
		await shot("t01_title")
		for p in [["t02_new", "_open_new_game"], ["t03_cond", "_open_conditions"], ["t04_load", "_open_load"],
				["t05_settings", "_open_settings"], ["t06_endings", "_open_endings"], ["t07_about", "_open_about"], ["t08_credits", "_open_credits"]]:
			t.call(p[1])
			await wait(0.5)
			await shot(p[0])
			if p[1] == "_open_settings":
				for tb in t.current_panel.find_children("*", "Button", true, false):
					if tb.text == UI.t("단축키"):
						tb.button_pressed = true
				await wait(0.4)
				await shot("t05b_keys")

	func _game() -> void:
		Saves.pending_state = null
		Saves.pending_new = {"difficulty": "medium", "campaign_days": 30, "tutorial": false}
		get_tree().change_scene_to_file("res://game.tscn")
		await wait(1.0)
		var g := get_tree().current_scene
		g.state.prologue_seen = true
		g.state.started = true
		g.pro_skip = true
		g.prologue_advance.emit()
		await wait(1.0)
		g.prologue.visible = false
		g.intro.visible = false
		g._clear_modal()
		g.state.cash = 52
		g.state.day = 9
		g.state.warnings = 2
		g.state.index = 0
		g.state.entries_today = []
		for id in g.events.size():
			pass
		g._deliver_day_mail()
		g.locked = false
		g.load_post()
		await wait(0.4)
		g._finish_typing()
		await wait(0.6)
		g.rules_pinned = false
		g._set_rules_open(false)
		await wait(0.5)
		await shot("g01_work")
		g.rules_pinned = true
		g._set_rules_open(true)
		g._set_tab("rules")
		await wait(0.6)
		await shot("g02_rules")
		g._set_tab("mail")
		await wait(0.4)
		await shot("g03_mail")
		g._open_mail(g.state.inbox.size() - 1)
		await wait(0.4)
		await shot("g04_mail_open")
		g._set_rules_open(false)
		await wait(0.4)
		g.choose_action("APPROVE" if g.expected_action(g.current_post()).action != "APPROVE" else "REJECT")
		await wait(1.0)
		await shot("g05_wrong")
		await wait(3.0)
		for i in 3:
			if g.modal.visible or g.locked:
				await wait(2.0)
			g._finish_typing()
			g.choose_action(g.expected_action(g.current_post()).action)
			await wait(2.0)
		g._finish_typing()
		await wait(0.3)
		await shot("g06_work_log")
		g._show_judgment_report(0)
		await wait(1.2)
		await shot("g07_report")
		g.close_report()
		await wait(0.3)
		for pid in Notebook.POST_NOTES:
			var d: Dictionary = Notebook.POST_NOTES[pid]
			Notebook.add(g.state, "p:" + pid, d.cat, d.title, d.body, {"ip": "401.12.88", "pids": [pid]})
		g._open_notebook()
		await wait(0.6)
		await shot("g08_notebook")
		g._close_desk_note()
		g._open_desk_note("photo")
		await wait(0.4)
		await shot("g09_photo")
		g._close_desk_note()
		g._open_desk_note("trash")
		await wait(0.4)
		await shot("g10_trash")
		g._close_desk_note()
		g._open_notebook("new")
		await wait(0.4)
		await shot("g10b_memo_new")
		g._close_desk_note()
		g.open_pause()
		await wait(0.4)
		await shot("g11_pause")
		g._pause_slots("save")
		await wait(0.4)
		await shot("g12_slots")
		g._save_to("1")
		await wait(0.4)
		await shot("g12b_saved")
		g._pause_confirm_slot("save", "1")
		await wait(0.4)
		await shot("g12c_overwrite")
		g._pause_confirm_slot("load", "1")
		await wait(0.4)
		await shot("g12d_load")
		g._pause_confirm_title()
		await wait(0.4)
		await shot("g13_quit")
		g.close_pause()
		g.show_interlude()
		await wait(0.6)
		await shot("g14_event")
		g._clear_modal()
		g.show_daily_briefing()
		await wait(0.6)
		await shot("g15_briefing")
		g._clear_modal()
		g._lina_event(LinaEvents.LIST[0], 5, func(): pass)
		await wait(0.8)
		await shot("g16_lina")
		g._clear_modal()
		g.state.day = 12
		g.state.rent_overdue = 1
		g.show_budget(12)
		await wait(0.9)
		await shot("g17_shop")
		g.budget_rows[0].emit_signal("pressed")
		await wait(0.3)
		await shot("g18_shop_skip")
		g._clear_modal()
		g.state.day = 16
		g.show_budget(16)
		await wait(0.9)
		await shot("g18b_shop_5")
		g._clear_modal()
		g.state.day = 9
		g.show_day_intro()
		await wait(1.4)
		await shot("g19_intro")
		await wait(1.6)
		g._clear_modal()
		g.show_evening(9)
		await wait(2.5)
		await shot("g20_evening")
		g.pro_skip = true
		g.prologue_advance.emit()
		await wait(1.0)
		g.prologue.visible = false
		g.show_ending(false)
		await wait(3.2)
		await shot("g21_ending")


func _ready() -> void:
	get_tree().root.add_child.call_deferred(Tour.new())
