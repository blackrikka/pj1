extends Node
## 첨부 사진 점검 (내보내기에서 제외). 사진이 붙는 글을 하나씩 띄워 글이 칸 · 사진과 겹치지 않는지 봅니다. fails=0 이어야 합니다.
## godot --headless --path . res://tools/photo_check.tscn -- <언어> [스크린샷 폴더] [종류,종류…]   (스크린샷은 화면이 있어야 합니다)
class T extends Node:
	var fails := 0
	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		_run()
	func bad(id: String, what: String) -> void:
		fails += 1
		print("FAIL  %s  %s" % [id, what])
	func collect(o, into: Array) -> void:
		if o is Dictionary:
			if o.has("title") and o.has("content") and o.has("id"):
				into.append(o)
			else:
				for v in o.values():
					collect(v, into)
		elif o is Array:
			for v in o:
				collect(v, into)
	func _run() -> void:
		var a := OS.get_cmdline_user_args()
		var dir: String = a[1] if a.size() > 1 else ""
		var only: PackedStringArray = a[2].split(",") if a.size() > 2 else PackedStringArray()
		await get_tree().process_frame
		Loc.set_language(a[0] if a.size() > 0 else "ko", false)
		Settings.crt_level = 0
		Settings.booted = true
		Saves.pending_state = null
		Saves.pending_new = {"difficulty": "medium", "campaign_days": 30, "tutorial": false}
		get_tree().change_scene_to_file("res://game.tscn")
		for i in 5:
			await get_tree().process_frame
		var g = get_tree().current_scene
		g.state.merge({"sig_seen": true, "prologue_seen": true, "started": true, "index": 3}, true)
		g.prologue.visible = false
		g.intro.visible = false
		var posts := []
		for f in ["game_data", "world_posts", "citizen_posts"]:
			collect(JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % f)), posts)
		var seen := {}
		var shown := {}
		for p in posts:
			var day := int(str(p.id).substr(1, 2)) if str(p.id).length() == 7 else 5
			var pic := ExtraRules.attachment(p, day)
			var k: String = str(p.title) + str(p.content) + pic
			if seen.has(k) or not p.has("tags"):
				continue
			seen[k] = true
			if not only.is_empty() and not pic in only:
				continue
			g.state.day = maxi(day, 5)
			g.day_data().posts[3] = p
			g.locked = false
			g._clear_modal()
			g.load_post()
			g._finish_typing()
			g.rules_pop = 0.0
			g._set_rules_open(false)
			await get_tree().process_frame
			await get_tree().process_frame
			var tex: TextureRect = null
			for t in g.doc_deco.find_children("*", "TextureRect", true, false):
				if not t.is_queued_for_deletion() and t.custom_minimum_size == Vector2(192, 144):
					tex = t
			if tex == null:
				continue
			var kind: String = tex.texture.resource_path.get_file().get_basename()
			shown[kind] = shown.get(kind, 0) + 1
			if tex.texture.get_size() != Vector2(96, 72):
				bad(p.id, "사진 크기 %s" % tex.texture.get_size())
			var c: RichTextLabel = g.doc_content
			if c.get_content_height() > c.size.y + 2:
				bad(p.id, "본문 넘침 %d/%d (%s · %s)" % [c.get_content_height(), c.size.y, g.doc_template, kind])
			for cr in tex.get_parent().find_children("*", "ColorRect", true, false):
				if cr.size.x > 60:
					bad(p.id, "테이프가 사진을 덮음 %s" % cr.size)
			for lb in tex.find_children("*", "Label", true, false):
				if not Rect2(Vector2.ZERO, Vector2(192, 144)).grow(4).encloses(Rect2(lb.position, lb.size)):
					bad(p.id, "날짜가 사진 밖 %s %s" % [lb.position, lb.size])
			var frame: Rect2 = (tex.get_parent() as Control).get_global_rect()
			var tr := Rect2(g.doc_title.global_position, g.doc_title.size)
			if frame.grow(-4).intersects(Rect2(c.global_position, c.size)):
				bad(p.id, "본문이 사진과 겹침 (%s · %s)" % [g.doc_template, kind])
			if g.doc_title.get_line_count() * g.doc_title.get_line_height() > tr.size.y + 4:
				bad(p.id, "제목 넘침 (%s · %s)" % [g.doc_template, kind])
			if dir != "" and shown[kind] == 1:
				for i in 20:   # 등장 · 서랍 연출이 끝날 때까지
					await get_tree().process_frame
				get_viewport().get_texture().get_image().get_region(Rect2i(0, 0, 860, 720)).save_png(dir.path_join("%s.png" % kind))
		if dir != "":
			g._open_desk_note("photo")
			for i in 20:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(dir.path_join("family.png"))
		print("사진 종류 %d: %s" % [shown.size(), shown])
		print("fails=%d" % fails)
		get_tree().quit()

func _ready() -> void:
	var t := T.new()
	get_tree().root.add_child.call_deferred(t)
