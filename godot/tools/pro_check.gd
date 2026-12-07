extends Node
class Shooter extends Node:
	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		var out: String = OS.get_cmdline_user_args()[0]
		Saves.pending_new = {"difficulty": "medium", "campaign_days": 30, "tutorial": false}
		Saves.pending_state = null
		get_tree().change_scene_to_file("res://game.tscn")
		for i in 3:
			await get_tree().create_timer(2.5, true, false, true).timeout
			get_viewport().get_texture().get_image().save_png(out.path_join("pro_%d.png" % i))
		get_tree().quit()
func _ready() -> void:
	get_tree().root.add_child.call_deferred(Shooter.new())
