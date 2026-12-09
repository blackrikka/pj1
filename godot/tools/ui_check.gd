extends Node
## UI 개편 확인용 스크린샷 (내보내기에서 제외). godot --path godot --resolution 1920x1080 res://tools/ui_check.tscn -- <출력 폴더>
class Shooter extends Node:
	var out := "user://"
	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		var a := OS.get_cmdline_user_args()
		if a.size() > 0:
			out = a[0]
		_run()
	func shot(n: String) -> void:
		await get_tree().process_frame
		await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(out.path_join(n + ".png"))
		print("shot ", n)
	func wait(s: float) -> void:
		await get_tree().create_timer(s, true, false, true).timeout
	func _run() -> void:
		await get_tree().process_frame
		Crt.auto_freq = 0
		Settings.crt_level = 0
		Settings.booted = true
		Saves.pending_new = {"difficulty": "medium", "campaign_days": 30, "tutorial": false}
		get_tree().change_scene_to_file("res://game.tscn")
		await wait(1.5)
		var g := get_tree().current_scene
		g.state.started = true
		g.state.prologue_seen = true
		g.prologue.visible = false
		g.intro.visible = false
		g._clear_modal()
		g.state.cash = 52
		g.state.day = 5
		g.state.index = 2
		g.state.entries_today = []
		g.load_post()
		await wait(0.5)
		g.doc_content.visible_characters = -1
		g._finish_typing()
		await wait(1.0)
		print("WATCH ", g.watcher, " ", g.watcher.size, " ", g.watcher.visible, " ", g.watcher.get_index(), " ", g.get_child_count(), " ", g.watcher.get_parent())
		await shot("a_work")
		await shot("a1_closed")
		g._pop_drawer("mail", 8.0)
		await wait(0.6)
		await shot("a2_open")
		await wait(0.3)
		g.rules_pop = 0.0
		g._set_rules_open(false)
		await wait(0.4)
		g.choose_action("APPROVE")
		await wait(0.9)
		await shot("a3_judge")
		await wait(3.5)
		g.choose_action("REPORT")
		await wait(1.1)
		await shot("a4_wrong")
		await wait(3.5)
		g._show_judgment_report(0)
		await wait(1.6)
		await shot("a5_report")
		g.close_report()
		await wait(0.3)
		g.watcher.audit(5)
		await wait(0.6)
		await shot("b_audit")
		g.show_budget(5)
		await wait(1.0)
		await shot("c_shop")
		g.budget_rows[0].emit_signal("pressed")
		g.budget_rows[1].emit_signal("pressed")
		await wait(0.4)
		await shot("d_shop_skip")
		g.show_modal("TEST", "대화상자", "본문 확인", [{"label": "확인"}, {"label": "취소", "style": 1}])
		await wait(0.6)
		await shot("e_modal")
		g._clear_modal()
		g.show_day_intro()
		await wait(1.2)
		await shot("f_intro")
		await wait(1.6)
		g.show_ending(false)
		await wait(3.2)
		await shot("g_ending")
		g.ending.visible = false
		g.state.completed = false
		g.state.failed = false
		g.locked = false
		g._lina_event(LinaEvents.LIST[0], 5, func(): print("lina-next"))
		await wait(0.8)
		await shot("h_lina")
		g.modal_buttons[0].emit_signal("pressed")
		await wait(0.8)
		await shot("i_lina_result")
		g.modal_buttons[0].emit_signal("pressed")
		g.state.day = 4
		g.state.index = 3
		g.state.tutorial = false
		g._check_messages()
		await wait(0.6)
		g._open_mail(g.state.inbox.size() - 1)
		await wait(0.6)
		await shot("j_chat")
		print("cscore ", g.state.cscore, " cash ", g.state.cash, " health ", g.state.daughter_health)
		print("ach ", Achievements.queue)
		get_tree().quit()
	

func _ready() -> void:
	get_tree().root.add_child.call_deferred(Shooter.new())
