extends Node
## 홍보 영상 (모션 그래픽 · 내보내기에서 제외). 게임 화면을 녹화하지 않고, 게임의 요소(렌즈 · 서류 · 도장 ·
## 메시지 · 영수증 · 엔딩 칸)로 장면을 직접 만들어 무비 메이커로 녹화합니다.
## godot --path godot --write-movie out.avi --fixed-fps 30 res://tools/trailer.tscn
## 음악 · 인코딩은 tools/make_trailer.sh

const BG := Color("070b08")
const SOFT := Color("b9c4ad")
const PAPER := Color("e7e4d2")
const INK := Color("262d25")
const RED := Color("c4402f")
const GREEN := Color("4f8a3a")
const AMBER := Color("c98b1e")


class Director extends Node:
	var stage: Control
	var layer: CanvasLayer
	var fx: Node   # 영상 전용 효과음 (tools/trailer_sfx.gd)

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		fx = preload("res://tools/trailer_sfx.gd").new()
		add_child(fx)
		layer = CanvasLayer.new()
		layer.layer = 50
		add_child(layer)
		var bg := ColorRect.new()
		bg.color = BG
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		layer.add_child(bg)
		stage = Control.new()
		stage.set_anchors_preset(Control.PRESET_FULL_RECT)
		layer.add_child(stage)
		run()

	# ------------------------------------------------------------ 도우미
	## 줄바꿈 없는 라벨 (좁은 상자에서 글자가 세로로 꺾이지 않게)
	func lab(t: String, size: int, col: Color, font: Font) -> Label:
		var lb := UI.make_label(t, size, col, font)
		lb.autowrap_mode = TextServer.AUTOWRAP_OFF
		return lb

	func wait(s: float) -> void:
		await get_tree().create_timer(s, true, false, true).timeout

	func clear() -> void:
		# queue_free 만으로는 이번 프레임이 그려질 때까지 옛 화면이 남아, fade_out 직후 alpha 를 1 로 되돌리면
		# 옛 장면이 한 프레임 번쩍입니다. 먼저 트리에서 떼어 바로 사라지게 합니다.
		for c in stage.get_children():
			stage.remove_child(c)
			c.queue_free()
		stage.position = Vector2.ZERO

	func fade_out(d := 0.35) -> void:
		var tw := create_tween()
		tw.tween_property(stage, "modulate:a", 0.0, d)
		await tw.finished
		clear()
		stage.modulate.a = 1.0

	## 가운데 정렬 글자 (y: 화면 위에서의 위치)
	func text(t: String, size: int, col: Color, y: float, bold := true) -> Label:
		var lb := lab(t, size, col, UI.F_PIXEL_B if bold else UI.F_PIXEL)
		lb.autowrap_mode = TextServer.AUTOWRAP_OFF
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lb.size = Vector2(1280, size * 1.6)
		lb.position = Vector2(0, y)
		lb.visible_characters = 0
		stage.add_child(lb)
		return lb

	## 한 글자씩 타이핑 + 타자 소리
	## 한 글자씩 타이핑 + 실제 키보드처럼 타닥거리는 소리 (녹음된 스위치 소리, 간격 · 세기 · 높이를 조금씩 흔듦)
	const KEYS := ["switch16", "switch19", "switch20", "switch22", "switch23", "switch25"]
	var last_key := -1

	func key_sound(ch: String) -> void:
		if ch == " ":
			fx.play("switch35", -6.0, randf_range(0.95, 1.05))
			return
		var k := randi() % KEYS.size()
		if k == last_key:
			k = (k + 1) % KEYS.size()
		last_key = k
		fx.play(KEYS[k], randf_range(-7.0, -3.0), randf_range(0.94, 1.08))

	func type(lb: Label, speed := 0.045, bell := false) -> void:
		var t := lb.text
		lb.visible_characters = 0
		for i in t.length():
			lb.visible_characters = i + 1
			key_sound(t[i])
			var gap := speed * randf_range(0.7, 1.35)
			if t[i] == " " or t[i] == ",":
				gap += speed * 0.6
			await wait(gap)
		if bell:
			fx.play("select_003", -16.0, 0.8, true)

	func caption(t: String, y := 600.0, col := SOFT, size := 22) -> Label:
		var lb := text(t, size, col, y, size >= 30)
		await type(lb, 0.045, size >= 30)
		return lb

	func shake(amount := 10.0, n := 6) -> void:
		for i in n:
			stage.position = Vector2(randf_range(-amount, amount), randf_range(-amount, amount))
			await wait(0.025)
			amount *= 0.75
		stage.position = Vector2.ZERO

	func paper(w: float, h: float, pos: Vector2, rot: float) -> Panel:
		var p := Panel.new()
		var sb := UI.box(PAPER, Color(0, 0, 0, 0.2), 1, 2)
		sb.shadow_color = Color(0, 0, 0, 0.55)
		sb.shadow_size = 14
		sb.shadow_offset = Vector2(4, 6)
		p.add_theme_stylebox_override("panel", sb)
		p.size = Vector2(w, h)
		p.pivot_offset = p.size / 2
		p.position = pos - p.size / 2
		p.rotation_degrees = rot
		stage.add_child(p)
		return p

	func paper_line(p: Control, t: String, size: int, y: float, col := INK, bold := false) -> Label:
		var lb := lab(t, size, col, UI.F_PIXEL_B if bold else UI.F_PIXEL)
		lb.autowrap_mode = TextServer.AUTOWRAP_OFF
		lb.position = Vector2(26, y)
		p.add_child(lb)
		return lb

	## 게임과 같은 원형 도장 (크게 나타났다가 쾅)
	func stamp(word: String, col: Color, center: Vector2, diameter := 240.0, rot := -12.0) -> Panel:
		var s := Panel.new()
		s.add_theme_stylebox_override("panel", UI.box(Color(col, 0.12), col, 7, int(diameter / 2)))
		s.size = Vector2(diameter, diameter)
		s.pivot_offset = s.size / 2
		s.position = center - s.size / 2
		s.rotation_degrees = rot
		var lb := lab(word, 66 if diameter >= 220 else 44, col, UI.F_PIXEL_B)
		lb.autowrap_mode = TextServer.AUTOWRAP_OFF
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lb.size = s.size
		s.add_child(lb)
		stage.add_child(s)
		s.scale = Vector2(2.4, 2.4)
		s.modulate.a = 0.0
		var tw := create_tween().set_parallel(true)
		tw.tween_property(s, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(s, "modulate:a", 1.0, 0.08)
		return s

	func slam() -> void:
		await wait(0.12)
		# 쾅: 펀치 + 나무 + 둔탁한 금속판 + 저주파 폭발 몸통
		fx.play(["impactPunch_heavy_000", "impactPunch_heavy_001", "impactPunch_heavy_002"][randi() % 3], 0.0, randf_range(0.8, 0.88), true)
		fx.play("impactWood_heavy_000", -3.0, 0.7)
		fx.play("impactPlate_heavy_000", -9.0, 0.6)
		fx.play("explosionCrunch_000", -12.0, 0.55)
		fx.play("lowFrequency_explosion_001", -3.0, 0.9)
		Crt.glitch_burst(0.35, 0.12, false)
		await shake(12.0)

	# ------------------------------------------------------------ 장면
	func run() -> void:
		Crt.auto_freq = 1
		Crt.set_context("cinematic")
		Crt.power = 0.0
		await scene_boot()
		await scene_eye()
		await scene_papers()
		await scene_stamps()
		await scene_war()
		await scene_erase()
		await scene_message()
		await scene_receipt()
		await scene_endings()
		await scene_logo()
		get_tree().quit()

	## 0. 게임을 켤 때의 실제 부팅 화면 (브라운관 전원 · BIOS 타이핑). 메뉴가 뜨기 직전에 암전
	func scene_boot() -> void:
		layer.visible = false
		get_tree().change_scene_to_file("res://title.tscn")
		await get_tree().process_frame
		await get_tree().process_frame
		var t: Control = get_tree().current_scene
		t.scale = Vector2(1.55, 1.55)   # 작은 BIOS 글자를 영상에서 읽히게 확대
		t.position = Vector2(-60, -40)
		while is_instance_valid(t) and t.boot_layer.visible and t.boot_layer.modulate.a > 0.995:
			await get_tree().process_frame
		layer.visible = true
		get_tree().unload_current_scene()
		Crt.set_context("cinematic")
		await wait(0.8)


	## 1. 렌즈가 뜸
	func scene_eye() -> void:
		var eye := Control.new()
		eye.position = Vector2(640, 280)
		stage.add_child(eye)
		var lid := Panel.new()
		lid.add_theme_stylebox_override("panel", UI.box(Color(0.05, 0.08, 0.06), UI.C_GREEN_B, 3, 70))
		lid.size = Vector2(300, 140)
		lid.position = -lid.size / 2
		lid.pivot_offset = lid.size / 2
		lid.scale = Vector2(1, 0.02)
		eye.add_child(lid)
		var iris := Panel.new()
		iris.add_theme_stylebox_override("panel", UI.box(Color("0b120d"), UI.C_GREEN_B, 5, 50))
		iris.size = Vector2(100, 100)
		iris.position = Vector2(-50, -50)
		iris.modulate.a = 0.0
		eye.add_child(iris)
		var dot := Panel.new()
		dot.add_theme_stylebox_override("panel", UI.box(UI.C_GREEN_B, Color(0, 0, 0, 0), 0, 21))
		dot.size = Vector2(42, 42)
		dot.position = Vector2(29, 29)
		iris.add_child(dot)
		fx.play("forceField_000", -6.0, 0.8, true)
		fx.play("doorOpen_000", -9.0, 0.7)
		var tw := create_tween().set_parallel(true)
		tw.tween_property(lid, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_property(iris, "modulate:a", 1.0, 0.6).set_delay(0.4)
		await tw.finished
		fx.swell("computerNoise_000", -26.0, -40.0, 2.4)
		var look := create_tween()
		look.tween_property(iris, "position", Vector2(-110, -50), 0.7).set_trans(Tween.TRANS_SINE)
		look.tween_property(iris, "position", Vector2(10, -50), 1.0).set_trans(Tween.TRANS_SINE)
		look.tween_property(iris, "position", Vector2(-50, -50), 0.6).set_trans(Tween.TRANS_SINE)
		await caption("2089년, 유니타스 연방.", 450, UI.C_INK, 33)
		await wait(0.2)
		await caption("당신은 언제나 관찰 대상입니다.", 515, SOFT, 22)
		await wait(1.2)
		await fade_out()

	## 2. 서류가 쌓임
	func scene_papers() -> void:
		var posts := [
			["퇴근길 꽃가게", "동생이 작은 꽃을 사 줬어요.", "오늘의 질서가 내일의 번영입니다."],
			["이번 주 배급", "배급 우유가 물처럼 묽었습니다.", "오늘의 질서가 내일의 번영입니다."],
			["시장에 들어온 전복", "새벽부터 줄을 섰습니다.", "오늘의 질서가 내일의 번연입니다."],
		]
		var cap := text("당신은 검열국 옴니코프의 심사원입니다.", 33, UI.C_INK, 70)
		for i in posts.size():
			var target := Vector2(640 + (i - 1) * 40, 360 + (i - 1) * 14)
			var p := paper(520, 200, Vector2(640, 900), [-4.0, 3.0, -1.5][i])
			paper_line(p, "검토 문서  D%02d-%03d" % [4 + i, 3 + i * 4], 11, 14, Color("6b6f5f"))
			paper_line(p, posts[i][0], 22, 40, INK, true)
			paper_line(p, posts[i][1], 22, 90)
			paper_line(p, posts[i][2], 22, 130)
			fx.play("whoosh", -9.0, randf_range(0.9, 1.1))
			get_tree().create_timer(0.38, true, false, true).timeout.connect(func(): fx.play("impactSoft_heavy_000", -10.0, randf_range(1.0, 1.15)))
			var tw := create_tween()
			tw.tween_property(p, "position", target - p.size / 2, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			await wait(0.5)
		await type(cap)
		await caption("시민의 글을 읽고, 판정하십시오.", 600, SOFT, 22)
		await wait(0.5)

	## 3. 도장 몽타주 (서류 위에 그대로)
	func scene_stamps() -> void:
		var words := [["승인", GREEN, Vector2(470, 330), -14.0], ["기각", RED, Vector2(810, 390), 8.0], ["고발", AMBER, Vector2(640, 300), -6.0]]
		for w in words:
			stamp(w[0], w[1], w[2], 230, w[3])
			await slam()
			if w[0] == "고발":
				fx.play("airraid", -9.0, 1.0, true)
			await wait(0.45)
		await wait(0.6)
		await fade_out()

	## 4. 전쟁 상대가 바뀜
	func scene_war() -> void:
		var head := text("우리는 언제나", 33, UI.C_INK, 200)
		await type(head)
		var enemy := text("남부 연맹", 66, UI.C_RED, 265)
		await type(enemy, 0.08)
		var tail := text("과 전쟁 중이었다.", 33, UI.C_INK, 380)
		await type(tail)
		fx.swell("spaceEngineLow_000", -36.0, -18.0, 1.15)
		await wait(1.15)
		Crt.glitch_burst(0.9, 0.5, false)
		fx.play("glitch_002", -16.0, 0.8)
		for i in 8:
			enemy.text = ["남부 연맹", "동부 연맹", "■■ 연맹", "남부 ■■"][i % 4]
			enemy.position.x = randf_range(-16, 16)
			await wait(0.06)
		enemy.position.x = 0
		enemy.text = "동부 연맹"
		fx.play("impactSoft_heavy_000", -6.0, 0.7, true)
		fx.play("lowFrequency_explosion_001", -16.0, 0.85)
		await wait(0.6)
		await caption("어제의 진실은 오늘의 오류입니다.", 540, UI.C_AMBER, 22)
		await wait(1.1)
		await fade_out()

	## 5. 이름이 지워짐: 노이즈가 크게 끼고 글자가 뒤에서부터 깨져 사라짐
	func scene_erase() -> void:
		var name_lb := text("Ezra Hale", 66, UI.C_INK, 230)
		await type(name_lb, 0.09)
		var sub := text("USR-4417 · 구역 4 · 인쇄소 ‘한빛’", 22, SOFT, 330, false)
		await type(sub, 0.03)
		await wait(0.6)
		# RGB 가 어긋난 잔상 두 겹
		var ghosts := []
		for gc in [Color(1, 0.2, 0.2, 0.55), Color(0.2, 0.9, 1, 0.45)]:
			var gl := text(name_lb.text, 66, gc, 230)
			gl.visible_characters = -1
			ghosts.append(gl)
		var noise := "▓▒░█#%&@*"
		var src_name := name_lb.text
		var src_sub := sub.text
		Crt.glitch_burst(1.0, 1.8, false)
		fx.swell("computerNoise_002", -22.0, -34.0, 1.6)
		var steps := 22
		for k in steps:
			var gone := int(float(k) / (steps - 6) * src_name.length())   # 뒤에서부터 깨진 글자 수
			var out := ""
			for ci in src_name.length():
				var from_end := src_name.length() - 1 - ci
				if from_end < gone - 3:
					out += " "
				elif from_end < gone or randf() < 0.15:
					out += noise[randi() % noise.length()]
				else:
					out += src_name[ci]
			name_lb.text = out
			var so := ""
			for ci in src_sub.length():
				so += (noise[randi() % noise.length()] if randf() < float(k) / steps else src_sub[ci]) if src_sub[ci] != " " else " "
			sub.text = so
			name_lb.position.x = randf_range(-26, 26)
			name_lb.modulate.a = 1.0 if randf() > 0.25 else 0.35
			for gi in ghosts.size():
				var gl: Label = ghosts[gi]
				gl.text = out
				gl.position.x = name_lb.position.x + (8 if gi == 0 else -8) + randf_range(-6, 6)
				gl.position.y = 230 + randf_range(-4, 4)
			if k % 6 == 0:
				fx.play("glitch_00%d" % (randi() % 4 + 1), -18.0, randf_range(0.8, 1.0))
			if k % 6 == 3:
				await shake(8.0, 3)
			await wait(0.06)
		name_lb.text = ""
		sub.text = ""
		for gl in ghosts:
			gl.queue_free()
		Crt.glitch_burst(0.6, 0.25, false)
		await wait(0.6)   # 한순간 정적
		stamp("삭제", RED, Vector2(640, 280), 200, -10)
		await slam()
		await caption("그는 처음부터 없던 사람입니다.", 500, UI.C_INK, 33)
		await wait(1.1)
		await fade_out()

	## 6. 알 수 없는 번호
	func scene_message() -> void:
		var box := Panel.new()
		var sb := UI.box(Color("121a14"), Color("8a3a32"), 2, 6)
		sb.shadow_color = Color(0, 0, 0, 0.6)
		sb.shadow_size = 20
		box.add_theme_stylebox_override("panel", sb)
		box.size = Vector2(700, 230)
		box.position = Vector2(290, 760)
		stage.add_child(box)
		var head := lab("▶ 새 메시지   ·   알 수 없는 번호", 22, UI.C_RED, UI.F_PIXEL_B)
		head.position = Vector2(30, 24)
		box.add_child(head)
		fx.play("maximize_001", -6.0, 0.9)
		var tw := create_tween()
		tw.tween_property(box, "position", Vector2(290, 170), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await tw.finished
		await wait(0.35)
		fx.play("question_001", -5.0, 1.0, true)
		var l1 := lab("잉크 냄새, 아직 기억하나요?", 33, UI.C_INK, UI.F_PIXEL_B)
		l1.position = Vector2(30, 84)
		box.add_child(l1)
		await type(l1, 0.06)
		var l2 := lab("겁먹지 마세요. 우리는 같은 편입니다.", 22, SOFT, UI.F_PIXEL)
		l2.position = Vector2(30, 152)
		box.add_child(l2)
		await type(l2)
		await wait(0.4)
		await caption("응답할지는 당신의 선택입니다.", 480, UI.C_AMBER, 22)
		await wait(1.1)
		await fade_out()

	## 7. 영수증
	func scene_receipt() -> void:
		var p := paper(380, 480, Vector2(430, 360), -2.0)
		paper_line(p, "퇴근 후 가계부", 22, 18, INK, true)
		paper_line(p, "-----------------------", 22, 46, Color("8f927f"))
		var rows := [["일당", "+$15", GREEN], ["판정 수당", "+$24", GREEN], ["의료 필터", "-$20", INK], ["난방 연료", "-$10", INK],
			["식료품", "-$8", INK], ["집세", "-$25", RED]]
		var y := 76.0
		for r in rows:
			paper_line(p, r[0], 22, y)
			var b := paper_line(p, r[1], 22, y, r[2], true)
			b.position.x = 260
			fx.play("tick_004", -8.0, randf_range(0.7, 0.8))
			await wait(0.28)
			y += 40
		paper_line(p, "-----------------------", 22, y, Color("8f927f"))
		paper_line(p, "남은 돈       -$4", 33, y + 26, RED, true)
		fx.play("impactSoft_heavy_001", -3.0, 0.8, true)
		fx.play("error_003", -12.0, 0.9)
		await wait(0.4)
		paper_line(p, "리나의 부탁 · 크레파스 $3", 22, y + 80, Color("6b6f5f"))
		var strike := ColorRect.new()
		strike.color = RED
		strike.size = Vector2(0, 3)
		strike.position = Vector2(24, y + 93)
		p.add_child(strike)
		create_tween().tween_property(strike, "size:x", 300.0, 0.35)
		var h1 := text("하루 벌어,", 33, UI.C_INK, 290)
		h1.position.x = 330
		await type(h1)
		var h2 := text("하루 사는 삶입니다.", 33, UI.C_INK, 350)
		h2.position.x = 330
		await type(h2)
		await wait(1.2)
		await fade_out()

	## 8. 엔딩 칸
	func scene_endings() -> void:
		var cells := []
		for i in 18:
			var c := Panel.new()
			var hidden := i >= 15
			c.add_theme_stylebox_override("panel", UI.box(Color(0.07, 0.09, 0.08), Color(UI.C_AMBER, 0.5) if hidden else Color("2c352c"), 2, 3))
			c.size = Vector2(150, 64)
			c.position = Vector2(180 + (i % 6) * 155, 130 + int(i / 6) * 74)
			var lb := lab(("H%d  ???" % (i - 14)) if hidden else ("%02d  ???" % (i + 1)), 22, Color("6f7a6c"), UI.F_PIXEL_B)
			lb.position = Vector2(16, 18)
			c.add_child(lb)
			stage.add_child(c)
			cells.append([c, lb])
		await wait(0.4)
		for k in [2, 9, 13, 5, 16]:
			var c: Panel = cells[k][0]
			var lb: Label = cells[k][1]
			var col: Color = UI.C_AMBER if k >= 15 else UI.C_GREEN_B
			c.add_theme_stylebox_override("panel", UI.box(Color(0.11, 0.15, 0.12), col, 2, 3))
			lb.add_theme_color_override("font_color", col)
			lb.text = lb.text.replace("???", "■■■")
			fx.play("glass_001", -9.0, pow(2.0, [0, 3, 5, 7, 12][[2, 9, 13, 5, 16].find(k)] / 12.0) * 0.8, true)
			await wait(0.25)
		await caption("당신의 선택이 곧 기록입니다.", 400, UI.C_INK, 33)
		await wait(1.0)
		await fade_out()

	## 9. 로고
	func scene_logo() -> void:
		fx.swell("spaceEngineLow_000", -32.0, -4.0, 1.2)
		await wait(1.2)
		fx.play("lowFrequency_explosion_000", -1.0, 1.0)
		fx.play("impactBell_heavy_000", -6.0, 0.75, true)
		Crt.glitch_burst(0.5, 0.2, false)
		var logo := text("THE MODERATOR", 66, UI.C_GREEN_B, 240)
		await type(logo, 0.06)
		fx.play("impactBell_heavy_002", -16.0, 1.0, true)
		await caption("“심사받지 않은 글은 없다 · 허가받지 않은 말은 없다 · 예외는 없다”", 340, SOFT, 22)
		await wait(0.3)
		await caption("오늘의 질서가 내일의 번영입니다.", 410, UI.C_AMBER, 22)
		await wait(0.4)
		await caption("지금 근무를 시작하십시오.", 480, UI.C_INK, 33)
		await wait(1.6)
		await Crt.power_off(0.6)
		await wait(1.0)


func _ready() -> void:
	get_tree().root.add_child.call_deferred(Director.new())
