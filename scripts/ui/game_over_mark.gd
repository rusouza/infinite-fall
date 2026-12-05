extends Control

@export var kind: String = "flag"
@export var color: Color = Color(0.35, 0.95, 1)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	if kind == "divider":
		_draw_divider()
		return
	var bits := _bits()
	var scale := 2
	var origin := Vector2(2, 2)
	for y in bits.size():
		var line: String = bits[y]
		for x in line.length():
			if line[x] != "1":
				continue
			draw_rect(Rect2(origin + Vector2(x * scale, y * scale), Vector2(scale, scale)), color)

func _draw_divider() -> void:
	var mid_y := size.y * 0.5
	var accent := Color(0.4, 0.9, 1, 0.9)
	draw_line(Vector2(0, mid_y), Vector2(size.x, mid_y), Color(0.35, 0.75, 0.9, 0.55), 2.0)
	var marks: Array[float] = [-22.0, 0.0, 22.0]
	for offset in marks:
		var c := Vector2(size.x * 0.5 + offset, mid_y)
		draw_colored_polygon(PackedVector2Array([
			c + Vector2(0, -5),
			c + Vector2(4, 0),
			c + Vector2(0, 5),
			c + Vector2(-4, 0),
		]), accent)

func _bits() -> Array[String]:
	match kind:
		"star":
			return [
				"00011000",
				"00111100",
				"11111111",
				"01111110",
				"00111100",
				"01100110",
			]
		"diamond":
			return [
				"00100",
				"01110",
				"11111",
				"01110",
				"00100",
			]
		"gem":
			return [
				"00111100",
				"01111110",
				"11111111",
				"11111111",
				"01111110",
				"00111100",
				"00011000",
			]
		"wave":
			return [
				"11001100",
				"11001100",
				"00110011",
				"00110011",
				"11001100",
				"11001100",
			]
		_:
			return [
				"11110000",
				"11111000",
				"11111100",
				"11111000",
				"11110000",
				"11000000",
				"11000000",
				"11000000",
			]
