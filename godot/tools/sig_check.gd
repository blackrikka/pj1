extends Node
## 서명 등록 확인용 (내보내기에서 제외). godot --path godot res://tools/sig_check.tscn -- <출력 폴더>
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
	func wait(s: float) -> void:
		await get_tree().create_timer(s, true, false, true).timeout
	func ev(pad: Control, pos: Vector2, pressed: bool, motion := false) -> void:
		if motion:
			var m := InputEventMouseMotion.new()
			m.position = pos
			pad._gui_input(m)
		else:
			var b := InputEventMouseButton.new()
			b.button_index = MOUSE_BUTTON_LEFT
			b.pressed = pressed
			b.position = pos
			pad._gui_input(b)
	func _run() -> void:
		await get_tree().process_frame
		Settings.crt_level = 0
		Settings.booted = true
		Saves.pending_new = {"difficulty": "medium", "campaign_days": 30, "tutorial": false}
		get_tree().change_scene_to_file("res://game.tscn")
		await wait(0.5)
		var g := get_tree().current_scene
		while not g.modal.visible:   # 이야기 → DAY 카드 다음에 서명
			if g.prologue.visible:
				g._prologue_next()
			await wait(0.1)
		await wait(0.5)
		var pad: Control = null
		for n in g.find_children("*", "Control", true, false):
			if n.has_method("export_signature"):
				pad = n
		print("pad ", pad != null)
		await shot("s1_empty")
		ev(pad, Vector2(40, 100), true)
		for i in 60:
			var t := i / 59.0
			ev(pad, Vector2(40 + 400 * t, 100 + 50 * sin(t * 12.0) - 40 * t), false, true)
		ev(pad, Vector2.ZERO, false)
		ev(pad, Vector2(60, 140), true)
		ev(pad, Vector2(300, 120), false, true)
		ev(pad, Vector2(500, 130), false, true)
		ev(pad, Vector2.ZERO, false)
		await wait(0.2)
		await shot("s2_drawn")
		print("has_ink ", pad.has_ink())
		g.sig_done.emit() if false else null
		# 버튼 누르기
		for b in g.find_children("*", "Button", true, false):
			if b.text.find("이 서명으로") != -1 or b.text.find("Start with") != -1:
				b.emit_signal("pressed")
		await wait(2.5)
		print("saved ", not Saves.signature().is_empty())
		g.prologue.visible = false
		g.intro.visible = false
		g._clear_modal()
		g.state.started = true
		g.state.day = 5
		g.state.index = 2
		g.state.entries_today = []
		g.load_post()
		await wait(0.5)
		g._finish_typing()
		await wait(1.0)
		g.choose_action("APPROVE")
		await wait(0.5)
		await shot("s3_stamp")
		await wait(1.0)
		await shot("s4_stamp_done")
		get_tree().quit()

func _ready() -> void:
	get_tree().root.add_child.call_deferred(Shooter.new())
