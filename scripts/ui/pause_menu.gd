extends Control
class_name PauseMenu

signal resume_requested
signal restart_requested
signal settings_requested
signal exit_to_menu_requested

const SettingsScript := preload("res://scripts/ui/settings.gd")

@onready var panel: Panel = $Panel
@onready var resume_button: Button = $Panel/VBox/ResumeButton
@onready var restart_button: Button = $Panel/VBox/RestartButton
@onready var settings_button: Button = $Panel/VBox/SettingsButton
@onready var exit_button: Button = $Panel/VBox/ExitButton
@onready var settings_panel: Panel = $SettingsPanel
@onready var fullscreen_check: CheckButton = $SettingsPanel/VBox/Fullscreen
@onready var status_label: Label = $Panel/VBox/StatusLabel

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	settings_panel.visible = false
	resume_button.pressed.connect(_on_resume_pressed)
	restart_button.pressed.connect(_on_restart_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	exit_button.pressed.connect(_on_exit_pressed)
	fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	$SettingsPanel/VBox/BackButton.pressed.connect(_on_settings_back)

func show_menu() -> void:
	_refresh_status()
	_show_settings(false)
	visible = true
	get_tree().paused = true
	resume_button.grab_focus()

func _refresh_status() -> void:
	var world := _find_world()
	if world != null and world.has_method("pause_status_text"):
		status_label.text = world.pause_status_text()

func hide_menu() -> void:
	_show_settings(false)
	visible = false
	get_tree().paused = false

func _on_resume_pressed() -> void:
	hide_menu()
	resume_requested.emit()

func _on_restart_pressed() -> void:
	hide_menu()
	restart_requested.emit()

func _on_settings_pressed() -> void:
	settings_requested.emit()
	fullscreen_check.set_pressed_no_signal(SettingsScript.is_fullscreen())
	_show_settings(true)

func _on_settings_back() -> void:
	_show_settings(false)
	resume_button.grab_focus()

func _on_fullscreen_toggled(enabled: bool) -> void:
	SettingsScript.set_fullscreen(enabled)

func _on_exit_pressed() -> void:
	hide_menu()
	exit_to_menu_requested.emit()

func _show_settings(open: bool) -> void:
	settings_panel.visible = open
	panel.visible = not open

func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if visible:
		if settings_panel.visible:
			_on_settings_back()
		else:
			hide_menu()
			resume_requested.emit()
		get_viewport().set_input_as_handled()
		return
	if get_tree().paused:
		return
	var world := _find_world()
	if world == null or not world.can_open_pause():
		return
	show_menu()
	get_viewport().set_input_as_handled()

func _find_world() -> Node:
	var node := get_parent()
	while node:
		if node.has_method("can_open_pause"):
			return node
		node = node.get_parent()
	return null
