extends Node
## 부팅 연출 확인용 (내보내기에서 제외)
class Shooter extends Node:
	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		var out: String = OS.get_cmdline_user_args()[0]
		Crt.auto_freq = 0
		Settings.booted = false
		get_tree().change_scene_to_file("res://title.tscn")
		for i in 7:
			await get_tree().create_timer(2.2, true, false, true).timeout
			get_viewport().get_texture().get_image().save_png(out.path_join("boot_%d.png" % i))
			print("shot ", i)
		get_tree().quit()

func _ready() -> void:
	get_tree().root.add_child.call_deferred(Shooter.new())
