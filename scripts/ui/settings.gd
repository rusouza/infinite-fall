extends Control

const CONFIG_PATH := "user://settings.cfg"
const SECTION := "video"
const KEY_FULLSCREEN := "fullscreen"

@onready var _fullscreen: CheckButton = $Window/MarginContainer/VBoxContainer/Fullscreen

func _ready() -> void:
	var enabled := is_fullscreen()
	_fullscreen.set_pressed_no_signal(enabled)
	apply_fullscreen(enabled)

func _on_fullscreen_toggled(enabled: bool) -> void:
	set_fullscreen(enabled)

func _on_back_pressed() -> void:
	hide()

static func is_fullscreen() -> bool:
	var config := ConfigFile.new()
	if config.load(CONFIG_PATH) != OK:
		return true
	return bool(config.get_value(SECTION, KEY_FULLSCREEN, true))

static func set_fullscreen(enabled: bool) -> void:
	var config := ConfigFile.new()
	config.load(CONFIG_PATH)
	config.set_value(SECTION, KEY_FULLSCREEN, enabled)
	var err := config.save(CONFIG_PATH)
	if err != OK:
		push_warning("Could not save settings: %s" % error_string(err))
	apply_fullscreen(enabled)

static func apply_fullscreen(enabled: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if enabled else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)
