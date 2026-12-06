extends Node3D

# Espelha a simulação 2D num plano vertical, o mesmo eixo da tela do modo 2D.
# X é o strafe, Y é a queda. Z só dá espessura aos blocos.

const RIB_COUNT := 14
const CAMERA_POS := Vector3(0.7, 0.0, 10.0)
const LOOK_AT := Vector3(0, 0, 0)
const CAMERA_FOV := 36.0
const PLANE_Z := 0.0
const BIRD_SCENE := preload("res://assets/models/passaro.glb")
const CoinDraw := preload("res://scripts/gameplay/coin_draw.gd")
# Maior eixo do passaro.glb. O sprite 2D ocupa size * 1.6 px.
const BIRD_LENGTH := 1.11

var world = null
var world_env: Environment
var rig_built: bool = false
var props: Node3D
var player_mesh: MeshInstance3D
var laser: MeshInstance3D
var abyss: MeshInstance3D
var ribs: Array[Node3D] = []
var slots: Array[MeshInstance3D] = []
var used_count: int = 0
var scale_factor: float = 0.0
var shaft_scroll: float = 0.0
var fitted_viewport := Vector2.ZERO

var box_mesh: BoxMesh
var sphere_mesh: SphereMesh
var coin_mesh: CylinderMesh
var flame_mesh: CylinderMesh
var materials: Dictionary = {}
var bird_template: Node3D
var bird_rigs: Array[Node3D] = []
var bird_used: int = 0
var bird_near_rest := Vector3.ZERO
var bird_far_rest := Vector3.ZERO

const FX_BURST_POOL := 12
const FX_STREAM_POOL := 12
const FX_COLUMN_MIN_HEIGHT := 480.0
var _fx_ready: bool = false
var _fx_bursts: Array[CPUParticles3D] = []
var _fx_streams: Array[CPUParticles3D] = []
var _fx_burst_cursor: int = 0
var _fx_stream_kind: PackedStringArray = PackedStringArray()
var _fx_mesh: QuadMesh
var _fx_material: StandardMaterial3D
var _fx_ramp: Gradient

func setup(world_node) -> void:
	world = world_node

func _ready() -> void:
	_build_meshes()
	_build_rig()

func _build_meshes() -> void:
	box_mesh = BoxMesh.new()
	sphere_mesh = SphereMesh.new()
	sphere_mesh.radial_segments = 6
	sphere_mesh.rings = 3
	coin_mesh = CylinderMesh.new()
	coin_mesh.top_radius = 0.5
	coin_mesh.bottom_radius = 0.5
	coin_mesh.height = 0.22
	coin_mesh.radial_segments = 6
	flame_mesh = CylinderMesh.new()
	flame_mesh.top_radius = 0.0
	flame_mesh.bottom_radius = 0.5
	flame_mesh.height = 1.0
	flame_mesh.radial_segments = 5
	_build_bird_template()

func _build_rig() -> void:
	if rig_built or get_node_or_null("FallCamera") != null:
		rig_built = true
		return
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.08, 0.1, 0.16)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy = 0.65
	env.ambient_light_color = Color(0.55, 0.62, 0.75)
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_density = 0.006
	env.fog_light_color = env.background_color
	world_env = env
	var we := WorldEnvironment.new()
	we.name = "FallEnvironment"
	we.environment = env
	add_child(we)

	var fall_camera := Camera3D.new()
	fall_camera.name = "FallCamera"
	fall_camera.fov = CAMERA_FOV
	fall_camera.near = 0.05
	fall_camera.far = 90.0
	fall_camera.current = true
	fall_camera.position = CAMERA_POS
	add_child(fall_camera)
	fall_camera.look_at(LOOK_AT, Vector3.UP)
	rig_built = true

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-22, 28, 0)
	key.light_energy = 1.25
	key.shadow_enabled = false
	add_child(key)

	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(8, 170, 0)
	fill.light_energy = 0.55
	fill.shadow_enabled = false
	add_child(fill)

	props = Node3D.new()
	props.name = "Props"
	add_child(props)

	player_mesh = _make_box()
	add_child(player_mesh)
	laser = _make_box()
	add_child(laser)
	abyss = _make_box()
	add_child(abyss)

	for i in RIB_COUNT:
		var rib := Node3D.new()
		rib.name = "Rib%d" % i
		add_child(rib)
		rib.add_child(_make_box())
		rib.add_child(_make_box())
		ribs.append(rib)

func _make_box() -> MeshInstance3D:
	var inst := MeshInstance3D.new()
	inst.mesh = box_mesh
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return inst

func _process(_delta: float) -> void:
	if world == null:
		return
	var player = world.player
	if player == null or not player.is_ready:
		return
	if world.game_area.size.x <= 1.0:
		return
	if not rig_built:
		_build_rig()
	_ensure_scale()
	if not world.game_over and world.biome.boss == null:
		var step: float = world.speed * world.biome.get_speed_mult() * world.biome.get_obstacle_speed()
		shaft_scroll += step * scale_factor
	_sync_environment()
	_sync_shaft()
	_begin()
	_sync_lines()
	_sync_obstacles()
	_sync_enemies()
	_sync_zones()
	_sync_bullets()
	_end()
	_sync_player_and_laser()
	_sync_fx()

func aim_screen_position() -> Vector2:
	var fall_camera := _fall_camera()
	if world == null or fall_camera == null or scale_factor <= 0.0:
		return get_viewport().get_mouse_position()
	var player = world.player
	if player == null or not player.is_ready:
		return get_viewport().get_mouse_position()
	var mouse := get_viewport().get_mouse_position()
	var origin := fall_camera.project_ray_origin(mouse)
	var dir := fall_camera.project_ray_normal(mouse)
	if absf(dir.z) < 0.00001:
		return mouse
	var t := (PLANE_Z - origin.z) / dir.z
	if t < 0.0:
		return mouse
	var hit := origin + dir * t
	var screen := _unmap(hit)
	var vp := get_viewport().get_visible_rect().size
	screen.x = clampf(screen.x, -300.0, vp.x + 300.0)
	screen.y = clampf(screen.y, -600.0, vp.y + 900.0)
	return screen

func _ensure_scale() -> void:
	var vp := get_viewport().get_visible_rect().size
	if scale_factor > 0.0 and vp == fitted_viewport:
		return
	fitted_viewport = vp
	var distance: float = maxf(CAMERA_POS.z, 1.0)
	var half_h: float = distance * tan(deg_to_rad(CAMERA_FOV) * 0.5)
	scale_factor = (half_h * 2.0) / maxf(vp.y, 1.0)

func _sync_environment() -> void:
	var biome = world.biome
	var bg: Color = biome.get_background_color()
	if world_env == null:
		return
	world_env.background_color = bg.lightened(0.06)
	world_env.fog_light_color = bg
	world_env.ambient_light_color = bg.lightened(0.35)
	var visibility: float = biome.get_visibility()
	world_env.fog_density = lerpf(0.004, 0.028, 1.0 - visibility)
	if biome.current_biome == Biome.BiomeType.HELL:
		world_env.ambient_light_color = Color(0.55, 0.16, 0.1)
		world_env.fog_density += 0.015
	elif biome.current_biome == Biome.BiomeType.SKY:
		world_env.ambient_light_color = Color(0.62, 0.74, 0.9)
		world_env.background_color = bg.lightened(0.18)

func _fall_camera() -> Camera3D:
	return get_node_or_null("FallCamera") as Camera3D

func _sync_shaft() -> void:
	var area: Rect2 = world.game_area
	var spacing: float = 150.0 * scale_factor
	var scroll := fposmod(shaft_scroll, spacing)
	var world_h: float = world.screen_size.y * scale_factor
	var left_x: float = _map(Vector2(area.position.x, 0)).x - 0.08
	var right_x: float = _map(Vector2(area.position.x + area.size.x, 0)).x + 0.08
	var wall: Color = world.biome.get_background_color().lightened(0.32)
	var wall_mat := _material(wall, false, 0.0)
	for i in ribs.size():
		var rib := ribs[i]
		var y: float = -world_h * 0.5 - spacing + float(i) * spacing + scroll
		rib.position = Vector3(0, y, 0)
		var left := rib.get_child(0) as MeshInstance3D
		var right := rib.get_child(1) as MeshInstance3D
		left.position = Vector3(left_x, 0, 0.12)
		left.scale = Vector3(0.22, spacing * 0.82, 0.34)
		left.material_override = wall_mat
		right.position = Vector3(right_x, 0, 0.12)
		right.scale = Vector3(0.22, spacing * 0.82, 0.34)
		right.material_override = wall_mat
	var bg: Color = world.biome.get_background_color()
	var mid := _map(area.position + area.size * 0.5)
	abyss.position = Vector3(mid.x, mid.y, -0.4)
	abyss.scale = Vector3(area.size.x * scale_factor * 1.04, area.size.y * scale_factor * 1.04, 0.06)
	abyss.material_override = _material(bg, false, 0.0)

func _sync_lines() -> void:
	var mat := _material(world.biome.get_line_color(), true, 0.0)
	for line in world.spawner.bg_lines:
		var p := _map(Vector2(line.x, line.y), 0.05)
		var inst := _take(box_mesh, mat)
		inst.position = p
		inst.scale = Vector3(0.03, 0.55, 0.03)

func _sync_obstacles() -> void:
	var obstacle_color: Color = world.biome.get_obstacle_color()
	for obs in world.spawner.obstacles:
		var center := Vector2(obs.x + obs.w * 0.5, obs.y + obs.h * 0.5)
		var sx: float = maxf(obs.w * scale_factor, 0.08)
		var sy: float = maxf(obs.h * scale_factor, 0.08)
		var mesh: Mesh = box_mesh
		var col := obstacle_color
		var emit := 0.0
		var face_camera := false
		match String(obs.type):
			"coin":
				mesh = coin_mesh
				col = Color(0.95, 0.78, 0.18)
				emit = 0.35
				face_camera = true
			"badcoin":
				mesh = sphere_mesh
				col = Color(0.25, 0.42, 0.95)
			"swap":
				col = Color(0.58, 0.28, 0.92)
			"heart":
				mesh = sphere_mesh
				col = Color(1.0, 0.29, 0.49)
				emit = 0.25
		var inst := _take(mesh, _material(col, false, emit))
		var s: float = maxf(sx, sy)
		var depth: float = maxf(minf(sx, sy) * 0.7, 0.1)
		inst.position = _map(center, depth * 0.5)
		if obs.type == "coin" or obs.type == "badcoin":
			var span := absi(CoinDraw.spin_width(float(Time.get_ticks_msec()) / 1000.0, obs.x, obs.y))
			var squash := maxf(float(span) / CoinDraw.SPRITE_SIZE, 0.08)
			inst.scale = Vector3(s * squash, s, s)
		elif obs.type == "heart":
			inst.scale = Vector3(s, s, s)
		else:
			inst.scale = Vector3(sx, sy, depth)
		if face_camera:
			inst.rotation_degrees = Vector3(90, 0, 0)

func _sync_enemies() -> void:
	var biome = world.biome
	bird_used = 0
	match biome.current_biome:
		Biome.BiomeType.SKY:
			for bird in biome.get_birds():
				_place_bird(bird)
		Biome.BiomeType.OCEANO:
			for fish in biome.get_fishes():
				_place_actor(fish.pos, fish.size, box_mesh, fish.color, 1.55, 0.6, 0.4)
		Biome.BiomeType.RUINS:
			for ghost in biome.get_ghosts():
				var tint := Color(0.85, 0.9, 1.0, clampf(ghost.alpha, 0.15, 0.85))
				_place_actor(ghost.pos, ghost.size, sphere_mesh, tint, 1.0, 1.0, 1.0)
		Biome.BiomeType.HELL:
			for flame in biome.get_flames():
				var hot := Color(1.0, 0.42, 0.12) if flame.color_shift > 0.5 else Color(1.0, 0.72, 0.28)
				var flicker: float = 1.0 + sin(flame.flicker_time) * 0.12
				_place_actor(flame.pos, flame.size * flicker, flame_mesh, hot, 0.7, 1.25, 0.7, 0.45)
	_sync_boss(biome)
	_end_birds()

func _sync_zones() -> void:
	var biome = world.biome
	if biome.current_biome == Biome.BiomeType.RUINS:
		for zone in biome.get_collapse_zones():
			var col := Color(0.85, 0.22, 0.12, 0.32)
			if not zone.collapsed:
				col = Color(1.0, 0.78, 0.2, 0.16 + absf(sin(zone.timer * 8.0)) * 0.12)
			elif zone.is_fake:
				col = Color(0.45, 0.4, 0.32, 0.16)
			_place_column(zone.x, zone.width, col)
	elif biome.current_biome == Biome.BiomeType.HELL:
		for zone in biome.get_lava_zones():
			var col := Color(1.0, 0.34, 0.08, 0.5) if zone.active else Color(1.0, 0.45, 0.12, 0.16)
			if String(zone.type) == "side":
				_place_column(zone.x, zone.width, col)
			else:
				var center := Vector2(zone.x + zone.width * 0.5, zone.y + zone.height * 0.5)
				var inst := _take(box_mesh, _material(col, true, 0.4 if zone.active else 0.0))
				inst.position = _map(center, 0.08)
				inst.scale = Vector3(maxf(zone.width * scale_factor, 0.12), maxf(zone.height * scale_factor, 0.12), 0.16)

func _sync_bullets() -> void:
	var mat := _material(Color(1.0, 0.88, 0.25), false, 0.85)
	var s: float = maxf(14.0 * scale_factor, 0.1)
	for bullet in world.bullets:
		var inst := _take(sphere_mesh, mat)
		inst.position = _map(bullet.pos, 0.12)
		inst.scale = Vector3(s, s, s)

func _sync_player_and_laser() -> void:
	var player = world.player
	var center: Vector2 = player.position + Vector2(player.SIZE, player.SIZE) * 0.5
	var s: float = maxf(player.SIZE * scale_factor, 0.12)
	var flashing: bool = player.is_flashing and int(player.hit_flash_time * 10.0) % 2 == 0
	var body := Color.WHITE if flashing else Color(0.9, 0.14, 0.12)
	player_mesh.material_override = _material(body, false, 0.15)
	player_mesh.position = _map(center, s * 0.45)
	player_mesh.scale = Vector3(s, s, s * 0.7)
	if world.game_over:
		player_mesh.visible = false
		laser.visible = false
		return
	player_mesh.visible = true
	var aim: Vector2 = aim_screen_position()
	var a: Vector3 = player_mesh.position
	var b: Vector3 = _map(aim, a.z)
	var delta := b - a
	var length := delta.length()
	if length < 0.05:
		laser.visible = false
		return
	length = minf(length, world.screen_size.length() * scale_factor)
	var dir := delta.normalized()
	var up := Vector3(0, 0, 1)
	if absf(dir.dot(up)) > 0.95:
		up = Vector3.UP
	laser.visible = true
	laser.material_override = _material(Color(0.35, 1.0, 0.48), false, 0.7)
	laser.transform = Transform3D(Basis.looking_at(dir, up).scaled(Vector3(0.035, 0.035, length)), a + dir * length * 0.5)

func _build_bird_template() -> void:
	bird_template = BIRD_SCENE.instantiate() as Node3D
	bird_template.name = "BirdTemplate"
	_prepare_bird_meshes(bird_template)
	var near := bird_template.find_child("WingNear", true, false) as Node3D
	var far := bird_template.find_child("WingFar", true, false) as Node3D
	if near != null:
		bird_near_rest = near.rotation
	if far != null:
		bird_far_rest = far.rotation

func _prepare_bird_meshes(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := mesh_node.get_active_material(0) as BaseMaterial3D
		if mat != null:
			var copy := mat.duplicate() as BaseMaterial3D
			copy.cull_mode = BaseMaterial3D.CULL_DISABLED
			mesh_node.set_surface_override_material(0, copy)
	for child in node.get_children():
		_prepare_bird_meshes(child)

func _sync_boss(biome) -> void:
	var boss = biome.boss
	if boss == null:
		return
	if boss is BossAlbatroz:
		_place_bird(boss)
	elif biome.current_biome == Biome.BiomeType.HELL:
		_place_actor(boss.pos, boss.size, flame_mesh, boss.tint, 0.85, 1.2, 0.7, 0.35)
	elif biome.current_biome == Biome.BiomeType.RUINS:
		_place_actor(boss.pos, boss.size, box_mesh, boss.tint, 1.15, 1.05, 0.8, 0.05)
	else:
		_place_actor(boss.pos, boss.size, sphere_mesh, boss.tint, 1.3, 0.7, 0.7, 0.15)
	for hazard_variant in boss.hazards:
		var hazard: Dictionary = hazard_variant
		var rect: Rect2 = hazard["rect"]
		var color: Color = hazard["color"]
		if rect.size.y >= world.screen_size.y * 0.65:
			_place_column(rect.position.x, rect.size.x, color)
		else:
			var center := rect.position + rect.size * 0.5
			_place_actor(center, maxf(rect.size.x, rect.size.y), sphere_mesh, color, 1.0, 1.0, 0.7, 0.25)

func _place_bird(bird) -> void:
	if bird_template == null or props == null:
		return
	var rig: Node3D
	if bird_used < bird_rigs.size():
		rig = bird_rigs[bird_used]
	else:
		rig = bird_template.duplicate() as Node3D
		rig.name = "Bird%d" % bird_used
		props.add_child(rig)
		bird_rigs.append(rig)
	bird_used += 1
	var s: float = maxf(bird.size * 1.6 * scale_factor / BIRD_LENGTH, 0.08)
	var flap := sin(bird.wing_time)
	var face := 1.0 if bird.direction >= 0.0 else -1.0
	rig.visible = true
	rig.position = _map(bird.pos, s * 0.35) + Vector3(0.0, flap * s * 0.06, 0.0)
	rig.scale = Vector3(s * face, s, s)
	var near := rig.find_child("WingNear", true, false) as Node3D
	var far := rig.find_child("WingFar", true, false) as Node3D
	if near != null:
		near.rotation = Vector3(bird_near_rest.x, bird_near_rest.y, bird_near_rest.z + flap * 0.45)
	if far != null:
		far.rotation = Vector3(bird_far_rest.x, bird_far_rest.y, bird_far_rest.z + flap * 0.3)

func _end_birds() -> void:
	for i in range(bird_used, bird_rigs.size()):
		bird_rigs[i].visible = false

func _place_actor(pos: Vector2, size_px: float, mesh: Mesh, color: Color, long_x: float, tall: float, depth_mul: float, emit: float = 0.0) -> void:
	var s: float = maxf(size_px * scale_factor, 0.08)
	var inst := _take(mesh, _material(color, color.a < 0.99, emit))
	inst.position = _map(pos, s * 0.35)
	inst.scale = Vector3(s * long_x, s * tall, s * depth_mul)

func _place_column(x: float, width: float, color: Color) -> void:
	var cx: float = x + width * 0.5
	var inst := _take(box_mesh, _material(color, true, 0.2))
	var p := _map(Vector2(cx, world.screen_size.y * 0.5), 0.1)
	inst.position = p
	inst.scale = Vector3(maxf(width * scale_factor, 0.12), world.screen_size.y * scale_factor, 0.2)

func _map(screen: Vector2, depth: float = 0.0) -> Vector3:
	var vp := get_viewport().get_visible_rect().size
	var x: float = (screen.x - vp.x * 0.5) * scale_factor
	var y: float = (vp.y * 0.5 - screen.y) * scale_factor
	return Vector3(x, y, depth)

func _unmap(p: Vector3) -> Vector2:
	var vp := get_viewport().get_visible_rect().size
	return Vector2(vp.x * 0.5 + p.x / scale_factor, vp.y * 0.5 - p.y / scale_factor)

func _begin() -> void:
	used_count = 0

func _end() -> void:
	for i in range(used_count, slots.size()):
		slots[i].visible = false

func _take(mesh: Mesh, material: Material) -> MeshInstance3D:
	var inst: MeshInstance3D
	if used_count < slots.size():
		inst = slots[used_count]
	else:
		inst = MeshInstance3D.new()
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		props.add_child(inst)
		slots.append(inst)
	used_count += 1
	inst.visible = true
	inst.mesh = mesh
	inst.material_override = material
	inst.transform = Transform3D.IDENTITY
	return inst

func _material(color: Color, transparent: bool, emission: float) -> StandardMaterial3D:
	var q := color
	q.a = snappedf(color.a, 0.05)
	var key := "%d,%d,%d,%d,%d,%.1f" % [int(q.r * 255.0), int(q.g * 255.0), int(q.b * 255.0), int(q.a * 20.0), int(transparent), emission]
	if materials.has(key):
		return materials[key]
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	mat.roughness = 1.0
	mat.metallic = 0.0
	mat.albedo_color = q
	if transparent or q.a < 0.99:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
	if emission > 0.0:
		mat.emission_enabled = true
		mat.emission = Color(q.r, q.g, q.b)
		mat.emission_energy_multiplier = emission
	materials[key] = mat
	return mat


func _sync_fx() -> void:
	if world == null or scale_factor <= 0.0:
		return
	_ensure_fx()
	var fx_node: Node = world.get_node_or_null("Fx")
	if fx_node != null:
		var pending: Variant = fx_node.get("feed")
		if pending is Array:
			var items: Array = pending
			if not items.is_empty():
				for item_variant in items:
					if item_variant is Dictionary:
						var item: Dictionary = item_variant
						var pos: Vector2 = item.get("pos", Vector2.ZERO)
						var color: Color = item.get("color", Color.WHITE)
						_spawn_fx_burst(pos, color)
				fx_node.set("feed", [])
	var boss_alive: bool = not world.game_over and world.biome != null and world.biome.boss != null
	if not boss_alive:
		_silence_fx_streams()
		return
	var hazards: Array = world.biome.boss.hazards
	var used := mini(hazards.size(), FX_STREAM_POOL)
	for i in used:
		var item: Variant = hazards[i]
		if not (item is Dictionary):
			_silence_fx_stream(i)
			continue
		var hazard: Dictionary = item
		var rect: Rect2 = hazard.get("rect", Rect2())
		var color: Color = hazard.get("color", Color.WHITE)
		var damage := int(hazard.get("damage", 1))
		var column := rect.size.y >= FX_COLUMN_MIN_HEIGHT
		var kind := ("c%d" if column else "b%d") % (1 if damage > 0 else 0)
		var particles := _fx_streams[i]
		var center := rect.position + rect.size * 0.5
		particles.position = _map(center, 0.28)
		particles.color = color
		particles.visible = true
		if _fx_stream_kind[i] != kind or not particles.emitting:
			_fx_stream_kind[i] = kind
			if column:
				_tune_fx_column(particles, rect, damage)
			else:
				_tune_fx_blob(particles, rect, damage)
			particles.restart()
		else:
			particles.emitting = true
	for i in range(used, FX_STREAM_POOL):
		if _fx_stream_kind[i] != "":
			_silence_fx_stream(i)


func _ensure_fx() -> void:
	if _fx_ready:
		return
	_fx_mesh = QuadMesh.new()
	_fx_mesh.size = Vector2(0.16, 0.16)
	_fx_material = StandardMaterial3D.new()
	_fx_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_fx_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_fx_material.vertex_color_use_as_albedo = true
	_fx_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_fx_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_fx_material.albedo_color = Color.WHITE
	_fx_mesh.material = _fx_material
	_fx_ramp = Gradient.new()
	_fx_ramp.set_color(0, Color(1, 1, 1, 1))
	_fx_ramp.set_color(1, Color(1, 1, 1, 0))
	_fx_ramp.add_point(0.45, Color(1, 1, 1, 0.9))
	for i in FX_STREAM_POOL:
		_fx_streams.append(_make_fx_particles(false, "FxStream%d" % i))
		_fx_stream_kind.append("")
	for i in FX_BURST_POOL:
		var burst := _make_fx_particles(true, "FxBurst%d" % i)
		_tune_fx_burst(burst)
		_fx_bursts.append(burst)
	_fx_ready = true


func _make_fx_particles(one_shot: bool, node_name: String) -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	particles.name = node_name
	particles.one_shot = one_shot
	particles.emitting = false
	particles.visible = false
	particles.local_coords = true
	particles.mesh = _fx_mesh
	particles.material_override = _fx_material
	particles.color_ramp = _fx_ramp
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(particles)
	return particles


func _spawn_fx_burst(pos: Vector2, color: Color) -> void:
	var particles := _fx_bursts[_fx_burst_cursor]
	_fx_burst_cursor = (_fx_burst_cursor + 1) % FX_BURST_POOL
	particles.position = _map(pos, 0.28)
	particles.color = color
	particles.visible = true
	particles.restart()


func _silence_fx_streams() -> void:
	for i in _fx_streams.size():
		if _fx_stream_kind[i] != "" or _fx_streams[i].emitting or _fx_streams[i].visible:
			_silence_fx_stream(i)


func _silence_fx_stream(index: int) -> void:
	var particles := _fx_streams[index]
	particles.emitting = false
	particles.visible = false
	_fx_stream_kind[index] = ""


func _tune_fx_burst(particles: CPUParticles3D) -> void:
	particles.amount = 18
	particles.lifetime = 0.45
	particles.one_shot = true
	particles.explosiveness = 0.9
	particles.preprocess = 0.0
	particles.randomness = 0.45
	particles.lifetime_randomness = 0.2
	particles.direction = Vector3(0, 1, 0)
	particles.spread = 180.0
	particles.gravity = Vector3(0, -280.0 * scale_factor, 0)
	particles.initial_velocity_min = 80.0 * scale_factor
	particles.initial_velocity_max = 230.0 * scale_factor
	particles.damping_min = 1.2
	particles.damping_max = 2.4
	particles.scale_amount_min = 0.4
	particles.scale_amount_max = 0.9
	particles.visibility_aabb = AABB(Vector3(-1.2, -1.2, -0.4), Vector3(2.4, 2.4, 0.8))


func _tune_fx_column(particles: CPUParticles3D, rect: Rect2, damage: int) -> void:
	var count := clampi(int(rect.size.x / 2.5), 32, 96)
	if damage <= 0:
		count = maxi(int(float(count) * 0.45), 8)
	var half := rect.size * scale_factor * 0.5
	particles.amount = count
	particles.lifetime = 0.95
	particles.one_shot = false
	particles.explosiveness = 0.0
	particles.preprocess = 0.4
	particles.randomness = 0.3
	particles.lifetime_randomness = 0.35
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	particles.emission_box_extents = Vector3(maxf(half.x, 0.02), maxf(half.y, 0.02), 0.04)
	particles.direction = Vector3(0, 1, 0)
	particles.spread = 16.0
	particles.gravity = Vector3(0, 28.0 * scale_factor, 0)
	var slow := 22.0 if damage <= 0 else 46.0
	var fast := 64.0 if damage <= 0 else 130.0
	particles.initial_velocity_min = slow * scale_factor
	particles.initial_velocity_max = fast * scale_factor
	particles.damping_min = 0.15
	particles.damping_max = 0.55
	particles.scale_amount_min = 0.45
	particles.scale_amount_max = 0.95
	var pad := Vector3(0.35, 0.9, 0.2)
	var box := Vector3(maxf(half.x, 0.02), maxf(half.y, 0.02), 0.04) + pad
	particles.visibility_aabb = AABB(-box, box * 2.0)


func _tune_fx_blob(particles: CPUParticles3D, rect: Rect2, damage: int) -> void:
	var radius := maxf(rect.size.x, rect.size.y) * 0.5 * scale_factor
	particles.amount = 16 if damage > 0 else 8
	particles.lifetime = 0.5
	particles.one_shot = false
	particles.explosiveness = 0.15
	particles.preprocess = 0.12
	particles.randomness = 0.4
	particles.lifetime_randomness = 0.25
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = maxf(radius, 0.03)
	particles.direction = Vector3(0, 1, 0)
	particles.spread = 180.0
	particles.gravity = Vector3(0, -30.0 * scale_factor, 0)
	var slow := 8.0 if damage <= 0 else 18.0
	var fast := 32.0 if damage <= 0 else 72.0
	particles.initial_velocity_min = slow * scale_factor
	particles.initial_velocity_max = fast * scale_factor
	particles.damping_min = 0.6
	particles.damping_max = 1.4
	particles.scale_amount_min = 0.35
	particles.scale_amount_max = 0.75
	var reach := maxf(radius, 0.03) + 0.55
	particles.visibility_aabb = AABB(Vector3(-reach, -reach, -0.3), Vector3(reach * 2.0, reach * 2.0, 0.6))
