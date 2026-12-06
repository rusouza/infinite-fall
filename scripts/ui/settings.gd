extends Control

const CONFIG_PATH := "user://settings.cfg"
const SECTION := "video"
const KEY_FULLSCREEN := "fullscreen"
const FULLSCREEN_INDEX := 1

@onready var _screen_mode: OptionButton = $Window/MarginContainer/VBoxContainer/ScreenMode

func _ready() -> void:
	prepare_screen_mode(_screen_mode)
	apply_fullscreen(is_fullscreen())

func _on_screen_mode_selected(index: int) -> void:
	set_fullscreen(index == FULLSCREEN_INDEX)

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

static func prepare_screen_mode(option: OptionButton) -> void:
	if option.item_count < 2:
		option.clear()
		option.add_item("Janela", 0)
		option.add_item("Tela cheia", FULLSCREEN_INDEX)
	_style_popup(option)
	option.set_block_signals(true)
	option.select(FULLSCREEN_INDEX if is_fullscreen() else 0)
	option.set_block_signals(false)

static func _style_popup(option: OptionButton) -> void:
	var popup := option.get_popup()
	popup.process_mode = Node.PROCESS_MODE_ALWAYS
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.101961, 0.101961, 0.141176, 0.98)
	panel.border_color = Color(1, 1, 1, 0.9)
	panel.set_border_width_all(3)
	panel.set_corner_radius_all(12)
	panel.content_margin_left = 8.0
	panel.content_margin_right = 8.0
	panel.content_margin_top = 6.0
	panel.content_margin_bottom = 6.0
	var hover := StyleBoxFlat.new()
	hover.bg_color = Color(1, 0.84, 0.28, 1)
	hover.set_corner_radius_all(8)
	hover.content_margin_left = 8.0
	hover.content_margin_right = 8.0
	popup.add_theme_stylebox_override("panel", panel)
	popup.add_theme_stylebox_override("hover", hover)
	popup.add_theme_font_override("font", option.get_theme_font("font"))
	popup.add_theme_font_size_override("font_size", option.get_theme_font_size("font_size"))
	popup.add_theme_color_override("font_color", Color(0.95, 0.95, 0.97, 1))
	popup.add_theme_color_override("font_hover_color", Color(0.1, 0.1, 0.14, 1))
	popup.add_theme_constant_override("v_separation", 6)

static func apply_fullscreen(enabled: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if enabled else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)
	preload("res://scripts/ui/display_fit.gd").apply_layout()
