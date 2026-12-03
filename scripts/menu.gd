extends Control

func _ready() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

func _on_play_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/world.tscn")

func _on_play_3d_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/world_3d.tscn")

func _on_leaderboard_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/leaderboard.tscn")

func _on_opcao_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/settings.tscn")

func _on_sair_pressed() -> void:
	get_tree().quit()
