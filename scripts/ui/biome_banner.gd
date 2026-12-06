extends Label

# Rótulo do bioma no HUD: nome colorido + ícone pixel art + linhas laterais.
# A cor e o ícone mudam conforme o bioma (identificado pelo nome em Biome.BIOME_NAMES).

const PIXEL_SCALE: int = 3
const ICON_TOP: float = 40.0

const STYLES: Dictionary = {
	"CÉU": {"color": Color("8fd0ff"), "icon": "cloud"},
	"OCEANO": {"color": Color("2f8fe0"), "icon": "wave"},
	"RUÍNAS": {"color": Color("c9b88a"), "icon": "column"},
	"INFERNO": {"color": Color("ff3b2a"), "icon": "flame"},
}

const ICONS: Dictionary = {
	"cloud": [
		"0001110000",
		"0011111000",
		"0111111110",
		"1111111111",
		"0111111110",
	],
	"wave": [
		"0110001100",
		"1001110010",
		"0000000000",
		"0110001100",
		"1001110010",
	],
	"column": [
		"1111111111",
		"0011111100",
		"0011111100",
		"0011111100",
		"0011111100",
		"1111111111",
	],
	"flame": [
		"00010000",
		"00110000",
		"01111000",
		"01111100",
		"11111110",
		"11111110",
		"01111100",
	],
}

var _tint: Color = Color("8fd0ff")
var _icon: String = "cloud"
var _settings: LabelSettings

func _ready() -> void:
	if label_settings != null:
		_settings = label_settings.duplicate() as LabelSettings
		label_settings = _settings
	vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_apply_style()

func set_biome(biome_name: String) -> void:
	if text == biome_name and _settings != null:
		return
	text = biome_name
	_apply_style()

func _apply_style() -> void:
	var style: Dictionary = STYLES.get(text, STYLES["CÉU"])
	_tint = style.color
	_icon = style.icon
	if _settings != null:
		_settings.font_color = _tint
	queue_redraw()

func _draw() -> void:
	var rows: Array = ICONS[_icon]
	var cols: int = (rows[0] as String).length()
	var icon_size := Vector2(cols, rows.size()) * PIXEL_SCALE
	var origin := Vector2((size.x - icon_size.x) * 0.5, ICON_TOP)
	for y in rows.size():
		var line: String = rows[y]
		for x in line.length():
			if line[x] == "1":
				draw_rect(Rect2(origin + Vector2(x, y) * PIXEL_SCALE, Vector2(PIXEL_SCALE, PIXEL_SCALE)), _tint)
	# Linhas laterais com ponto na ponta
	var mid_y: float = origin.y + icon_size.y * 0.5
	var gap: float = 14.0
	var line_len: float = minf(size.x * 0.28, 90.0)
	var line_color := Color(_tint, 0.7)
	var left_end: float = origin.x - gap
	var right_start: float = origin.x + icon_size.x + gap
	draw_line(Vector2(left_end - line_len, mid_y), Vector2(left_end, mid_y), line_color, 2.0)
	draw_line(Vector2(right_start, mid_y), Vector2(right_start + line_len, mid_y), line_color, 2.0)
	draw_rect(Rect2(left_end - line_len - 8.0, mid_y - 1.5, 3.0, 3.0), line_color)
	draw_rect(Rect2(right_start + line_len + 5.0, mid_y - 1.5, 3.0, 3.0), line_color)
