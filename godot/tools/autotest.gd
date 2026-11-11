extends Node
## 개발용 자동 플레이 테스트. 실행: godot --path godot res://tools/autotest.tscn -- <스크린샷 폴더>
## 3일 캠페인을 처음부터 끝까지 진행하며 화면을 저장합니다. (내보내기에서 제외됨)

var game
var out := "user://"

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	game = load("res://main.tscn").instantiate()
	add_child(game)
	_run()

func shot(name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("shot ", name)

func wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout

func press_modal(i: int) -> void:
	game.modal_buttons.get_child(i).emit_signal("pressed")

func key(k: int) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.pressed = true
	Input.parse_input_event(e)

func _run() -> void:
	await wait(0.6)
	game.sel_len = 3
	await shot("01_setup")
	press_modal(0)
	await wait(0.5)
	await shot("02_briefing")
	press_modal(0)
	await wait(0.4)
	await shot("03_typing")
	await wait(1.6)
	game.glitch_timer = 999.0
	await wait(0.6)
	game.glitch = 0.0
	game.crt_mat.set_shader_parameter("enabled", 0.0)
	await shot("04a_plain")
	game.crt_mat.set_shader_parameter("enabled", 1.0)
	if OS.get_environment("CRT_DEBUG") != "":
		var m: ShaderMaterial = game.crt_mat
		var base := {"aberration": 0.0, "scan_strength": 0.0, "mask_strength": 0.0, "noise_strength": 0.0, "jitter_amount": 0.0, "glow_amount": 0.0, "curvature": 0.0}
		for k in base: m.set_shader_parameter(k, base[k])
		await shot("dbg_none")
		for k in ["curvature", "jitter_amount", "glow_amount", "scan_strength", "noise_strength", "aberration"]:
			m.set_shader_parameter(k, {"curvature": 0.07, "jitter_amount": 1.0, "glow_amount": 1.0, "scan_strength": 0.22, "noise_strength": 0.045, "aberration": 1.4}[k])
			await shot("dbg_" + k)
			m.set_shader_parameter(k, base[k])
		get_tree().quit()
		return
	await shot("04_post")
	game.glitch_timer = 3.0
	key(KEY_R)  # 첫 글은 승인이 정답 → 오답 피드백 확인
	await wait(0.45)
	await shot("05_stamp_wrong")
	await wait(1.2)
	await shot("06_toast")
	Engine.time_scale = 6.0
	var guard := 0
	var shots := {}
	while guard < 400:
		guard += 1
		await wait(0.25)
		if game.modal.visible:
			var t: String = game.modal_title.text
			var tag := "m_%d_%s" % [game.state.day, t.left(6)]
			if not shots.has(tag) and shots.size() < 14:
				shots[tag] = true
				Engine.time_scale = 1.0
				await wait(0.4)
				await shot("%02d_%s" % [6 + shots.size(), tag.replace(" ", "_")])
				Engine.time_scale = 6.0
			if game.state.completed or game.state.failed:
				if t.find("결산") == -1:
					print("ENDING: ", t, " | ", game.modal_body.get_parsed_text().replace("\n", " "))
					break
			press_modal(0)
			continue
		if game.typing:
			key(KEY_SPACE)
			continue
		if not game.locked:
			var p = game.current_post()
			var a: String = game.expected_action(p).action
			if "childDilemma" in p.tags:
				a = "APPROVE"  # 구호 엔딩 분기 확인
			game.choose_action(a)
			if game.state.day == 2 and game.state.index == 4:
				Engine.time_scale = 1.0
				await wait(0.5)
				await shot("20_day2_board")
				Engine.time_scale = 6.0
	print("state: ", JSON.stringify(game.state).left(400))
	get_tree().quit()
