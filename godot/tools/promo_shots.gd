extends Node
## 홍보용 스크린샷 (내보내기에서 제외).
## godot --path godot --resolution 2560x1440 res://tools/promo_shots.tscn -- <출력 폴더>
## 실제 게임 화면을 장면별로 구성해 저장합니다. 글리치는 꺼서 깨끗한 프레임만 찍습니다.

class Shooter extends Node:
	var out := "user://"

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		var args := OS.get_cmdline_user_args()
		if args.size() > 0:
			out = args[0]
		_run()

	func shot(name: String) -> void:
		await get_tree().process_frame
		await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(out.path_join(name + ".png"))
		print("shot ", name)

	func wait(s: float) -> void:
		await get_tree().create_timer(s, true, false, true).timeout

	func game() -> Node:
		return get_tree().current_scene

	func show_post(g: Node, day: int, idx: int) -> void:
		g.state.day = day
		g.state.index = idx
		g.state.entries_today = []
		g.load_post()
		await wait(0.4)
		if g.typing:
			g.doc_content.visible_characters = -1
			g._finish_typing()
		await wait(0.6)

	func _run() -> void:
		Crt.auto_freq = 0
		await wait(0.8)
		# ---- 타이틀
		Settings.booted = true
		get_tree().change_scene_to_file("res://title.tscn")
		await wait(2.2)
		await shot("01_title")
		# ---- 게임 화면
		Saves.pending_new = {"difficulty": "medium", "campaign_days": 30, "tutorial": false}
		get_tree().change_scene_to_file("res://game.tscn")
		await wait(1.5)
		var g := game()
		g.state.started = true
		g.state.prologue_seen = true
		g.prologue.visible = false
		g.intro.visible = false
		g._clear_modal()
		g.state.cash = 340
		Crt.set_context("play")
		await show_post(g, 1, 0)
		await shot("02_work_day1")
		await show_post(g, 4, 7)
		await shot("03_work_citizen")
		await show_post(g, 9, 2)
		await shot("04_work_war")
		await show_post(g, 9, 13)
		await shot("05_work_unperson")
		await show_post(g, 8, 4)
		await shot("06_work_day8")
		# 판정: 도장이 찍히는 순간 / 판정 보고서
		await show_post(g, 4, 7)
		g.choose_action("REJECT")
		await wait(0.42)
		await shot("07_stamp_reject")
		await wait(3.2)
		g._show_judgment_report(0)
		await wait(1.6)
		await shot("08_report")
		g.close_report()
		await wait(0.3)
		# 메일 · 규정집
		g.state.day = 4
		g._deliver_day_mail()
		g._set_tab("mail")
		await wait(0.4)
		await shot("09_mail_list")
		g._open_mail(g.state.inbox.size() - 1)
		await wait(0.5)
		await shot("10_mail_open")
		g.state.day = 9
		g._set_tab("rules")
		await wait(0.4)
		await shot("11_rules")
		g._set_tab("mail")
		g._set_tab("rules")
		# 가계부 · 하루 브리핑
		g.state.day = 5
		g.show_budget(5)
		await wait(1.2)
		await shot("12_budget")
		g._clear_modal()
		g.show_daily_briefing()
		await wait(1.6)
		await shot("13_briefing")
		g._clear_modal()
		# 엔딩
		g.state.rescued_child = true
		g.state.reports_filed = 1
		g.state.ezra_reported = true
		g.show_ending(false)
		await wait(7.0)
		await shot("14_ending")
		get_tree().quit()


func _ready() -> void:
	get_tree().root.add_child.call_deferred(Shooter.new())
