extends Control

## Ícone desenhado da carta de level up. O menu troca icon_id ao abrir as opções.
@export var icon_id: String = "vida":
	set(value):
		icon_id = value
		queue_redraw()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.46
	if radius <= 1.0:
		return
	var accent := _accent(icon_id)
	draw_circle(center, radius, Color(accent.r, accent.g, accent.b, 0.18))
	draw_arc(center, radius, 0.0, TAU, 40, accent, 3.0)
	match icon_id:
		"vida":
			_draw_heart(center, radius * 0.62)
		"velocidade_tiro":
			_draw_bolt(center, radius * 0.62)
		"tiro_duplo":
			_draw_pair(center, radius * 0.62)
		"dano":
			_draw_burst(center, radius * 0.58)
		_:
			draw_circle(center, radius * 0.28, accent)

func _accent(id: String) -> Color:
	match id:
		"vida":
			return Color(0.95, 0.28, 0.38)
		"velocidade_tiro":
			return Color(1.0, 0.82, 0.28)
		"tiro_duplo":
			return Color(0.35, 0.86, 1.0)
		"dano":
			return Color(1.0, 0.48, 0.22)
		_:
			return Color(1.0, 0.84, 0.3)

func _draw_heart(center: Vector2, span: float) -> void:
	var col := Color(0.95, 0.24, 0.36)
	draw_circle(center + Vector2(-span * 0.36, -span * 0.18), span * 0.4, col)
	draw_circle(center + Vector2(span * 0.36, -span * 0.18), span * 0.4, col)
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(-span * 0.72, -span * 0.02),
		center + Vector2(span * 0.72, -span * 0.02),
		center + Vector2(0.0, span * 0.86),
	]), col)

func _draw_bolt(center: Vector2, span: float) -> void:
	var col := Color(1.0, 0.86, 0.3)
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(-span * 0.1, -span),
		center + Vector2(span * 0.42, -span),
		center + Vector2(span * 0.05, -span * 0.05),
		center + Vector2(-span * 0.42, -span * 0.05),
	]), col)
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(-span * 0.05, span * 0.02),
		center + Vector2(span * 0.48, span * 0.02),
		center + Vector2(-span * 0.22, span),
		center + Vector2(-span * 0.55, span * 0.28),
	]), col)

func _draw_pair(center: Vector2, span: float) -> void:
	var col := Color(0.4, 0.9, 1.0)
	_draw_capsule(center + Vector2(-span * 0.38, 0.0), span * 0.22, span * 0.92, col)
	_draw_capsule(center + Vector2(span * 0.38, 0.0), span * 0.22, span * 0.92, col)

func _draw_capsule(center: Vector2, radius: float, half_h: float, col: Color) -> void:
	var body_h := maxf(half_h - radius, 0.0)
	draw_rect(Rect2(center + Vector2(-radius, -body_h), Vector2(radius * 2.0, body_h * 2.0)), col)
	draw_circle(center + Vector2(0.0, -body_h), radius, col)
	draw_circle(center + Vector2(0.0, body_h), radius, col)

func _draw_burst(center: Vector2, span: float) -> void:
	var col := Color(1.0, 0.55, 0.2)
	var core := Color(1.0, 0.9, 0.45)
	for i in 4:
		var angle := float(i) * TAU / 4.0 - PI / 2.0
		var dir := Vector2(cos(angle), sin(angle))
		var side := Vector2(-dir.y, dir.x)
		draw_colored_polygon(PackedVector2Array([
			center + side * span * 0.22,
			center + dir * span,
			center - side * span * 0.22,
		]), col)
	draw_circle(center, span * 0.28, core)
