extends Control

# Laterais fixas da tela. 18% de cada lado; o poço fica com 64% da largura.

const SIDE_RATIO := 0.18

var _world: Node
var _kind: int = -1
var _fill := Color(0.04, 0.05, 0.08, 1)
var _blob := Color(1, 1, 1, 0.28)
var _spark := Color(1, 1, 1, 0.85)
var _rise := true
var _blobs: Array[Rect2] = []
var _left_fx: CPUParticles2D
var _right_fx: CPUParticles2D


static func side_width(viewport_width: float) -> float:
	return viewport_width * SIDE_RATIO


static func well_rect(viewport: Vector2, top: float, bottom: float) -> Rect2:
	var side := side_width(viewport.x)
	var height := maxf(viewport.y - top - bottom, 64.0)
	return Rect2(side, top, maxf(viewport.x - side * 2.0, 64.0), height)


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST
	set_anchors_preset(PRESET_FULL_RECT)
	anchor_right = 1.0
	anchor_bottom = 1.0
	offset_left = 0.0
	offset_top = 0.0
	offset_right = 0.0
	offset_bottom = 0.0
	grow_horizontal = GROW_DIRECTION_BOTH
	grow_vertical = GROW_DIRECTION_BOTH
	var pixel := _make_pixel()
	var ramp := _make_ramp()
	_left_fx = _make_fx(pixel, ramp)
	_right_fx = _make_fx(pixel, ramp)
	resized.connect(_relayout)


func setup(world_node: Node) -> void:
	_world = world_node


func _process(_delta: float) -> void:
	if _world == null:
		return
	var biome := _world.get_node_or_null("biome")
	if biome == null:
		return
	var kind := int(biome.get("current_biome"))
	if kind == _kind:
		return
	var background: Color = biome.call("get_background_color")
	_apply_biome(kind, background)


func _apply_biome(kind: int, background: Color) -> void:
	_kind = kind
	_fill = background.darkened(0.45)
	_fill.a = 1.0
	_rise = true
	match kind:
		1:
			_blob = Color(0.25, 0.72, 0.78, 0.28)
			_spark = Color(0.55, 0.9, 0.95, 0.75)
		2:
			_blob = Color(0.45, 0.42, 0.36, 0.55)
			_spark = Color(0.72, 0.66, 0.52, 0.7)
			_rise = false
		3:
			_blob = Color(0.85, 0.16, 0.08, 0.45)
			_spark = Color(1.0, 0.42, 0.12, 0.9)
		_:
			_blob = Color(0.86, 0.9, 0.96, 0.34)
			_spark = Color(0.95, 0.97, 1.0, 0.8)
	_rebuild_blobs()
	_relayout()
	_retint(_left_fx)
	_retint(_right_fx)
	_left_fx.restart()
	_right_fx.restart()
	queue_redraw()


func _relayout() -> void:
	if _left_fx == null or size.x < 8.0:
		return
	var side := side_width(size.x)
	_place(_left_fx, side * 0.5, side)
	_place(_right_fx, size.x - side * 0.5, side)
	if _kind >= 0:
		_rebuild_blobs()
		queue_redraw()


func _place(particles: CPUParticles2D, center_x: float, side: float) -> void:
	particles.position = Vector2(center_x, size.y * 0.5)
	particles.emission_rect_extents = Vector2(maxf(side * 0.42, 8.0), maxf(size.y * 0.48, 8.0))
	particles.direction = Vector2(0, -1 if _rise else 1)
	particles.spread = 22.0
	particles.gravity = Vector2(0, -10.0 if _rise else 16.0)
	particles.initial_velocity_min = 6.0
	particles.initial_velocity_max = 26.0
	particles.scale_amount_min = 1.8
	particles.scale_amount_max = 4.6 if _kind == 3 else 3.4


func _retint(particles: CPUParticles2D) -> void:
	particles.color = _spark


func _rebuild_blobs() -> void:
	_blobs.clear()
	if size.x < 8.0 or size.y < 8.0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 4100 + _kind * 97
	var side := side_width(size.x)
	for lane in 2:
		var origin_x := 0.0 if lane == 0 else size.x - side
		var count := 7
		for _i in count:
			var blob_w := rng.randf_range(side * 0.38, side * 0.92)
			var blob_h := rng.randf_range(28.0, 86.0)
			var x := origin_x + rng.randf_range(4.0, maxf(side - blob_w - 4.0, 4.0))
			var y := rng.randf_range(220.0, maxf(size.y - blob_h - 24.0, 220.0))
			_push_blob(Rect2(x, y, blob_w, blob_h), origin_x, side)
			if _kind == 0 or _kind == 3:
				_push_blob(Rect2(x + blob_w * 0.18, y - blob_h * 0.35, blob_w * 0.62, blob_h * 0.55), origin_x, side)


func _push_blob(rect: Rect2, origin_x: float, side: float) -> void:
	var blob_w := minf(rect.size.x, maxf(side - 8.0, 4.0))
	var blob_h := maxf(rect.size.y, 4.0)
	var x := clampf(rect.position.x, origin_x + 2.0, origin_x + side - blob_w - 2.0)
	var y := clampf(rect.position.y, 4.0, maxf(size.y - blob_h - 4.0, 4.0))
	_blobs.append(Rect2(x, y, blob_w, blob_h))


func _draw() -> void:
	var side := side_width(size.x)
	if side < 4.0:
		return
	draw_rect(Rect2(0.0, 0.0, side, size.y), _fill)
	draw_rect(Rect2(size.x - side, 0.0, side, size.y), _fill)
	for blob in _blobs:
		draw_rect(blob, _blob)
	var edge := Color(0, 0, 0, 0.92)
	draw_rect(Rect2(side - 8.0, 0.0, 8.0, size.y), edge)
	draw_rect(Rect2(size.x - side, 0.0, 8.0, size.y), edge)


func _make_fx(pixel: Texture2D, ramp: Gradient) -> CPUParticles2D:
	var particles := CPUParticles2D.new()
	particles.texture = pixel
	particles.texture_filter = TEXTURE_FILTER_NEAREST
	particles.color_ramp = ramp
	particles.local_coords = true
	particles.emitting = true
	particles.one_shot = false
	particles.amount = 28
	particles.lifetime = 6.0
	particles.preprocess = 2.2
	particles.explosiveness = 0.0
	particles.randomness = 0.45
	particles.lifetime_randomness = 0.4
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	particles.z_index = 1
	add_child(particles)
	return particles


func _make_pixel() -> Texture2D:
	var image := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	return ImageTexture.create_from_image(image)


func _make_ramp() -> Gradient:
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0))
	ramp.set_color(1, Color(1, 1, 1, 0))
	ramp.add_point(0.2, Color(1, 1, 1, 0.9))
	ramp.add_point(0.75, Color(1, 1, 1, 0.45))
	return ramp
