extends Node
## 타이틀 · 설정 · 불러오기 화면 확인용
class Shooter extends Node:
	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		var out: String = OS.get_cmdline_user_args()[0]
		Crt.auto_freq = 0
		Settings.booted = true
		get_tree().change_scene_to_file("res://title.tscn")
		var t := get_tree()
		await t.create_timer(2.5, true, false, true).timeout
		var ti = t.current_scene
		get_viewport().get_texture().get_image().save_png(out.path_join("t_title.png"))
		ti._open_settings()
		await t.create_timer(0.8, true, false, true).timeout
		get_viewport().get_texture().get_image().save_png(out.path_join("t_settings.png"))
		ti._open_load()
		await t.create_timer(0.8, true, false, true).timeout
		get_viewport().get_texture().get_image().save_png(out.path_join("t_load.png"))
		ti._open_new_game()
		await t.create_timer(0.8, true, false, true).timeout
		get_viewport().get_texture().get_image().save_png(out.path_join("t_new.png"))
		ti._open_conditions()
		await t.create_timer(0.8, true, false, true).timeout
		get_viewport().get_texture().get_image().save_png(out.path_join("t_cond.png"))
		ti._open_achievements()
		await t.create_timer(0.8, true, false, true).timeout
		get_viewport().get_texture().get_image().save_png(out.path_join("t_ach.png"))
		t.quit()
func _ready() -> void:
	get_tree().root.add_child.call_deferred(Shooter.new())
