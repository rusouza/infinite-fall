extends MarginContainer

var safe_margins: Dictionary = {
	"top": 0,
	"bottom": 0,
	"left": 0,
	"right": 0
}

func _ready() -> void:
	var style = StyleBoxEmpty.new()
	add_theme_stylebox_override("panel", style)
	
	if OS.get_name() in ["Android", "iOS"]:
		update_margins()
		get_viewport().size_changed.connect(update_margins)
	else:
		# Margem padrão para desktop/debug
		add_theme_constant_override("margin_top", 0)
		add_theme_constant_override("margin_left", 0)
		add_theme_constant_override("margin_right", 0)
		add_theme_constant_override("margin_bottom", 0)

func update_margins() -> void:
	var safe_area: Rect2 = DisplayServer.get_display_safe_area()
	var screen_size = DisplayServer.screen_get_size()
	
	safe_margins.top = int(safe_area.position.y)
	safe_margins.left = int(safe_area.position.x)
	safe_margins.right = int(screen_size.x - safe_area.end.x)
	safe_margins.bottom = int(screen_size.y - safe_area.end.y)
	
	add_theme_constant_override("margin_top", safe_margins.top)
	add_theme_constant_override("margin_left", safe_margins.left)
	add_theme_constant_override("margin_right", safe_margins.right)
	add_theme_constant_override("margin_bottom", safe_margins.bottom)
	
	print("Safe margins: ", safe_margins)

func get_safe_margins() -> Dictionary:
	return safe_margins
