extends Node
## 모든 엔딩의 결산 화면이 1280×720 안에 들어가는지 확인 (내보내기에서 제외). 가장 긴 덧붙임 문구까지 켠 상태.
## godot --path godot --resolution 1280x720 --fixed-fps 10 res://tools/ending_check.tscn -- <스크린샷 폴더(선택)>
class Bot extends Node:
	func fr(n := 1) -> void:
		for i in n:
			await get_tree().process_frame

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		var a := OS.get_cmdline_user_args()
		var fails := 0
		get_tree().root.size = Vector2i(1280, 720)
		await fr(2)
		Settings.booted = true
		Crt.set_user_level(0)
		Crt.set_wobble(0)
		Crt.auto_freq = 0
		for code in ["ko", "en", "ja"]:
			Loc.set_language(code, false)
			Saves.pending_state = null
			Saves.pending_new = {"difficulty": "medium", "campaign_days": 30, "tutorial": false, "challenge": ""}
			get_tree().change_scene_to_file("res://game.tscn")
			await fr(40)
			var g = get_tree().current_scene
			g.state.merge({"judged": 450, "accurate": 400, "day": 30, "resist_wiped": true, "ezra_choice": "APPROVE", "warnings": 12, "cash": 1234}, true)
			for e in Endings.LIST:
				g.show_ending(e.get("fail", false), e.id)
				await fr(8)
				for c in g.ending.find_children("*", "PanelContainer", true, false):
					var r: Rect2 = c.get_global_rect()
					var good := r.position.y >= 24 and r.end.y <= 696 and r.position.x >= 0 and r.end.x <= 1280
					var pics: int = c.find_children("*", "TextureRect", true, false).size()
					if not good or pics == 0:
						fails += 1
						print("FAIL %s %s %s 그림 %d" % [code, e.id, r, pics])
					break
				if a.size() > 0:
					await fr(12)
					get_viewport().get_texture().get_image().save_png(a[0].path_join("%s_%s.png" % [code, e.id]))
		print("fails=", fails)
		get_tree().quit()


func _ready() -> void:
	get_tree().root.add_child.call_deferred(Bot.new())
