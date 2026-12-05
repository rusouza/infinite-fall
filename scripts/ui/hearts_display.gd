extends Control

var lives: int = 4
var max_lives: int = 4
var hit_index: int = -1
var hit_time: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_hearts(current: int, maximum: int, flash_index: int, flash_time: float) -> void:
	lives = maxi(current, 0)
	max_lives = maxi(maximum, 1)
	hit_index = flash_index
	hit_time = flash_time
	queue_redraw()

func _draw() -> void:
	var heart_size := 22.0
	var gap := 8.0
	var cols := mini(max_lives, 5)
	for i in max_lives:
		var col := i % cols
		var row := int(float(i) / float(cols))
		var x := 14.0 + float(col) * (heart_size + gap)
		var y := 14.0 + float(row) * (heart_size + 6.0)
		if i == hit_index and hit_time > 0.0:
			if int(hit_time * 10.0) % 2 == 0:
				_draw_heart(x, y, heart_size, true, Color.WHITE)
			else:
				_draw_heart(x, y, heart_size, false, Color.BLACK)
		else:
			_draw_heart(x, y, heart_size, i < lives, Color.WHITE)

func _draw_heart(x: float, y: float, heart_size: float, filled: bool, fill_color: Color) -> void:
	var points := PackedVector2Array()
	var steps := 20
	for i in range(steps + 1):
		var t := float(i) / float(steps) * TAU
		var hx := heart_size * 0.5 * (16.0 * pow(sin(t), 3.0)) / 16.0
		var hy := -heart_size * 0.5 * (13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)) / 16.0
		points.append(Vector2(x + hx, y + hy))
	draw_colored_polygon(points, fill_color if filled else Color.BLACK)
	for i in range(points.size() - 1):
		draw_line(points[i], points[i + 1], Color.WHITE, 2.0)
