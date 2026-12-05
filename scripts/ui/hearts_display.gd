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

const HEART_BITS: Array[String] = [
	"0110110",
	"1111111",
	"1111111",
	"0111110",
	"0011100",
	"0001000",
]

func _draw() -> void:
	var scale := 4
	var gap := 8.0
	var heart_w := 7.0 * scale
	var heart_h := 6.0 * scale
	var cols := mini(max_lives, 5)
	for i in max_lives:
		var col := i % cols
		var row := int(float(i) / float(cols))
		var x := 2.0 + float(col) * (heart_w + gap)
		var y := 2.0 + float(row) * (heart_h + 6.0)
		var filled := i < lives
		var color := Color(0.95, 0.18, 0.32)
		if not filled:
			color = Color(0.28, 0.1, 0.16)
		if i == hit_index and hit_time > 0.0 and int(hit_time * 10.0) % 2 == 0:
			color = Color(1, 0.75, 0.82)
		_draw_heart(x, y, scale, color)

func _draw_heart(x: float, y: float, scale: int, color: Color) -> void:
	for row in HEART_BITS.size():
		var line: String = HEART_BITS[row]
		for col in line.length():
			if line[col] != "1":
				continue
			var px := x + float(col * scale)
			var py := y + float(row * scale)
			draw_rect(Rect2(px, py, scale, scale), color)
