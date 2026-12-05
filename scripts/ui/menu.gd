extends Control

const SettingsScript := preload("res://scripts/ui/settings.gd")

func _ready() -> void:
	SettingsScript.apply_fullscreen(SettingsScript.is_fullscreen())
	$SettingsWindow.hide()
	var version := str(ProjectSettings.get_setting("application/config/version", "0.4.0"))
	$MarginContainer/VBoxContainer/VersionRow/Row/Version.text = "v" + version

func _on_play_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/gameplay/world.tscn")

func _on_play_3d_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/gameplay/world_3d.tscn")

func _on_leaderboard_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/leaderboard.tscn")

func _on_opcao_pressed() -> void:
	$SettingsWindow.show()

func _on_sair_pressed() -> void:
	get_tree().quit()
