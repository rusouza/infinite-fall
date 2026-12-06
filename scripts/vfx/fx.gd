extends Node2D

# Pool de CPUParticles2D. GPUParticles quebra no renderer Compatibility e no export web.
# O modo 3D esconde este nó e lê `feed` no frame seguinte.

const BURST_POOL := 12
const STREAM_POOL := 12
const FEED_CAP := 40
const COLUMN_MIN_HEIGHT := 480.0
const COIN_COLOR := Color(1.0, 0.84, 0.25, 1.0)
const BAD_COLOR := Color(0.35, 0.62, 1.0, 1.0)

var feed: Array = []

var _next_id: int = 1
var _clock: float = 0.0
var _burst_cursor: int = 0
var _bursts: Array[CPUParticles2D] = []
var _streams: Array[CPUParticles2D] = []
var _burst_at: Array[float] = []
var _stream_kind: PackedStringArray = PackedStringArray()
var _pixel: Texture2D
var _ramp: Gradient


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST
	z_index = 3
	_pixel = _make_pixel()
	_ramp = _make_ramp()
	for _i in STREAM_POOL:
		_streams.append(_make_particles(false))
		_stream_kind.append("")
	for _i in BURST_POOL:
		var burst := _make_particles(true)
		_tune_burst(burst)
		_bursts.append(burst)
		_burst_at.append(-1.0)


func _process(delta: float) -> void:
	_clock += delta


func burst_coin(pos: Vector2, bad: bool) -> void:
	burst(pos, BAD_COLOR if bad else COIN_COLOR)


func burst(pos: Vector2, color: Color) -> void:
	if not visible:
		_push_feed(pos, color)
		return
	if _burst_at[_burst_cursor] >= 0.0 and _clock - _burst_at[_burst_cursor] < 0.08:
		return
	var particles := _bursts[_burst_cursor]
	_burst_at[_burst_cursor] = _clock
	_burst_cursor = (_burst_cursor + 1) % BURST_POOL
	particles.position = pos
	particles.color = color
	particles.visible = true
	particles.restart()


func sync_hazards(hazards: Array) -> void:
	if not visible:
		_silence_streams()
		return
	var used := mini(hazards.size(), STREAM_POOL)
	for i in used:
		var item: Variant = hazards[i]
		if not (item is Dictionary):
			_silence(_streams[i])
			_stream_kind[i] = ""
			continue
		var hazard: Dictionary = item
		var rect: Rect2 = hazard.get("rect", Rect2())
		var color: Color = hazard.get("color", Color.WHITE)
		var damage := int(hazard.get("damage", 1))
		var column := rect.size.y >= COLUMN_MIN_HEIGHT
		var kind := ("c%d" if column else "b%d") % (1 if damage > 0 else 0)
		var particles := _streams[i]
		particles.position = rect.position + rect.size * 0.5
		particles.color = color
		particles.visible = true
		if _stream_kind[i] != kind or not particles.emitting:
			_stream_kind[i] = kind
			if column:
				_tune_column(particles, rect, damage)
			else:
				_tune_blob(particles, rect, damage)
			particles.restart()
		else:
			particles.emitting = true
	for i in range(used, STREAM_POOL):
		if _stream_kind[i] != "":
			_silence(_streams[i])
			_stream_kind[i] = ""


func stop() -> void:
	_silence_streams()


func _silence_streams() -> void:
	for i in _streams.size():
		if _stream_kind[i] != "" or _streams[i].emitting or _streams[i].visible:
			_silence(_streams[i])
			_stream_kind[i] = ""


func _silence(particles: CPUParticles2D) -> void:
	particles.emitting = false
	particles.visible = false


func _push_feed(pos: Vector2, color: Color) -> void:
	feed.append({
		"id": _next_id,
		"pos": pos,
		"color": color,
	})
	_next_id += 1
	var extra := feed.size() - FEED_CAP
	if extra > 0:
		feed = feed.slice(extra)


func _make_particles(one_shot: bool) -> CPUParticles2D:
	var particles := CPUParticles2D.new()
	particles.one_shot = one_shot
	particles.emitting = false
	particles.local_coords = true
	particles.texture = _pixel
	particles.color_ramp = _ramp
	particles.texture_filter = TEXTURE_FILTER_NEAREST
	# Godot 4.7: CPUParticles2D não tem visibility_rect. O emissor fica dentro da tela.
	add_child(particles)
	return particles


func _make_pixel() -> Texture2D:
	var image := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	return ImageTexture.create_from_image(image)


func _make_ramp() -> Gradient:
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 1))
	ramp.set_color(1, Color(1, 1, 1, 0))
	ramp.add_point(0.45, Color(1, 1, 1, 0.9))
	return ramp


func _tune_burst(particles: CPUParticles2D) -> void:
	particles.amount = 18
	particles.lifetime = 0.45
	particles.one_shot = true
	particles.explosiveness = 0.9
	particles.preprocess = 0.0
	particles.randomness = 0.45
	particles.lifetime_randomness = 0.2
	particles.direction = Vector2(0, -1)
	particles.spread = 180.0
	particles.gravity = Vector2(0, 280)
	particles.initial_velocity_min = 80.0
	particles.initial_velocity_max = 230.0
	particles.damping_min = 1.2
	particles.damping_max = 2.4
	particles.angular_velocity_min = -160.0
	particles.angular_velocity_max = 160.0
	particles.scale_amount_min = 1.5
	particles.scale_amount_max = 3.4


func _tune_column(particles: CPUParticles2D, rect: Rect2, damage: int) -> void:
	var extents := rect.size * 0.5
	var count := clampi(int(rect.size.x / 2.5), 32, 96)
	if damage <= 0:
		count = maxi(int(float(count) * 0.45), 8)
	particles.amount = count
	particles.lifetime = 0.95
	particles.one_shot = false
	particles.explosiveness = 0.0
	particles.preprocess = 0.4
	particles.randomness = 0.3
	particles.lifetime_randomness = 0.35
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	particles.emission_rect_extents = extents
	particles.direction = Vector2(0, -1)
	particles.spread = 16.0
	particles.gravity = Vector2(0, -28)
	particles.initial_velocity_min = 46.0 if damage > 0 else 22.0
	particles.initial_velocity_max = 130.0 if damage > 0 else 64.0
	particles.damping_min = 0.15
	particles.damping_max = 0.55
	particles.angular_velocity_min = -40.0
	particles.angular_velocity_max = 40.0
	particles.scale_amount_min = 1.8
	particles.scale_amount_max = 3.6


func _tune_blob(particles: CPUParticles2D, rect: Rect2, damage: int) -> void:
	var radius := maxf(rect.size.x, rect.size.y) * 0.5
	particles.amount = 16 if damage > 0 else 8
	particles.lifetime = 0.5
	particles.one_shot = false
	particles.explosiveness = 0.15
	particles.preprocess = 0.12
	particles.randomness = 0.4
	particles.lifetime_randomness = 0.25
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = radius
	particles.direction = Vector2(0, -1)
	particles.spread = 180.0
	particles.gravity = Vector2(0, 30)
	particles.initial_velocity_min = 18.0 if damage > 0 else 8.0
	particles.initial_velocity_max = 72.0 if damage > 0 else 32.0
	particles.damping_min = 0.6
	particles.damping_max = 1.4
	particles.angular_velocity_min = -90.0
	particles.angular_velocity_max = 90.0
	particles.scale_amount_min = 1.2
	particles.scale_amount_max = 2.6
