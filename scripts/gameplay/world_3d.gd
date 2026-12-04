extends Node

# Sobe a mesma cena 2D com o desenho do mundo desligado e um palco 3D ao lado.
# Vida, tiro, bioma e upgrade continuam em world.gd.

const WORLD_SCENE := preload("res://scenes/gameplay/world.tscn")
const VIEW_SCRIPT := preload("res://scripts/gameplay/view3d/fall_view_3d.gd")

func _ready() -> void:
	var view = VIEW_SCRIPT.new()
	view.name = "FallView"
	add_child(view)

	var world = WORLD_SCENE.instantiate()
	world.render_world_2d = false
	world.aim_screen_provider = Callable(view, "aim_screen_position")
	add_child(world)
	view.setup(world)
	_add_mode_tag()

func _add_mode_tag() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	var tag := Label.new()
	tag.text = "3D LOWPOLY"
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.add_theme_color_override("font_color", Color(1, 1, 1, 0.75))
	tag.add_theme_font_size_override("font_size", 18)
	tag.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	tag.offset_left = -170.0
	tag.offset_right = -16.0
	tag.offset_top = -42.0
	tag.offset_bottom = -14.0
	layer.add_child(tag)
