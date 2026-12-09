extends Node
class_name Spawner

const OBSTACLE_HEIGHT: float = 32.0
const COIN_SIZE: float = 36.0
const HEART_SIZE: float = 34.0
const INITIAL_SPAWN_INTERVAL: float = 0.6
const MIN_SPAWN_INTERVAL: float = 0.2
const SPECIAL_INITIAL_INTERVAL: float = 15.0
const MIN_SPECIAL_INTERVAL: float = 4.0
const COIN_INITIAL_INTERVAL: float = 10.0
const MIN_COIN_INTERVAL: float = 4.0
const BAD_INITIAL_INTERVAL: float = 25.0
const MIN_BAD_INTERVAL: float = 12.0
const HEART_INITIAL_INTERVAL: float = 20.0
const MIN_HEART_INTERVAL: float = 10.0

# Pedras do bioma OCEANO: sólidas, não dão dano, servem de apoio.
const OCEAN_ROCK_TEXTURES: Array[Texture2D] = [
	preload("res://assets/sprites/obstacles/ocean_rock_1.png"),
	preload("res://assets/sprites/obstacles/ocean_rock_2.png"),
	preload("res://assets/sprites/obstacles/ocean_rock_3.png"),
	preload("res://assets/sprites/obstacles/ocean_rock_4.png"),
	preload("res://assets/sprites/obstacles/ocean_rock_small_1.png"),
	preload("res://assets/sprites/obstacles/ocean_rock_small_2.png"),
	preload("res://assets/sprites/obstacles/ocean_rock_small_3.png"),
	preload("res://assets/sprites/obstacles/ocean_rock_small_4.png"),
]
# Escala de desenho (pixels do sprite -> tela). Grandes: 256px, pequenas: 128px.
const ROCK_SCALE_MIN: float = 0.38
const ROCK_SCALE_MAX: float = 0.5
# Pedras são plataformas, então aparecem menos que obstáculos normais.
const ROCK_INTERVAL_MULT: float = 2.4

# Ligado pelo world quando o bioma atual é OCEANO.
var rock_mode: bool = false
# Corpo sólido de cada textura (em pixels do sprite), calculado uma vez.
var _rock_bodies: Array[Rect2] = []

var spawn_timer: float = 0.0
var special_timer: float = 0.0
var coin_timer: float = 0.0
var bad_timer: float = 0.0
var heart_timer: float = 0.0
var line_timer: float = 0.0

var obstacles: Array = []
var bg_lines: Array = []

func update_spawns(delta: float, fall_distance: float, spawn_mult: float, game_area: Rect2, screen_size: Vector2) -> void:
	spawn_timer += delta
	special_timer += delta
	coin_timer += delta
	bad_timer += delta
	heart_timer += delta
	
	var spawn_interval: float = max(MIN_SPAWN_INTERVAL, INITIAL_SPAWN_INTERVAL - fall_distance * 0.00008) * spawn_mult
	if rock_mode:
		spawn_interval *= ROCK_INTERVAL_MULT
	
	if spawn_timer > spawn_interval:
		if rock_mode:
			spawn_rock(game_area, screen_size)
		else:
			spawn_obstacle("normal", game_area, screen_size)
		spawn_timer = 0.0
	
	if special_timer > max(MIN_SPECIAL_INTERVAL, SPECIAL_INITIAL_INTERVAL - fall_distance * 0.0001):
		spawn_obstacle("swap", game_area, screen_size)
		special_timer = 0.0
	
	if coin_timer > max(MIN_COIN_INTERVAL, COIN_INITIAL_INTERVAL - fall_distance * 0.00008):
		spawn_obstacle("coin", game_area, screen_size)
		coin_timer = 0.0
	
	if bad_timer > max(MIN_BAD_INTERVAL, BAD_INITIAL_INTERVAL - fall_distance * 0.00015):
		spawn_obstacle("badcoin", game_area, screen_size)
		bad_timer = 0.0
		
	if heart_timer > max(MIN_HEART_INTERVAL, HEART_INITIAL_INTERVAL - fall_distance * 0.0001):
		spawn_obstacle("heart", game_area, screen_size)
		heart_timer = 0.0

func spawn_obstacle(type: String, game_area: Rect2, screen_size: Vector2) -> void:
	var ow: float = 64.0 + randf() * 48.0
	var oh: float = OBSTACLE_HEIGHT
	if type == "coin" or type == "badcoin":
		ow = COIN_SIZE
		oh = COIN_SIZE
	elif type == "heart":
		ow = HEART_SIZE
		oh = HEART_SIZE
	obstacles.append({
		"x": game_area.position.x + randf() * (game_area.size.x - ow),
		"y": screen_size.y + oh,
		"w": ow,
		"h": oh,
		"type": type
	})

func spawn_rock(game_area: Rect2, screen_size: Vector2) -> void:
	var idx: int = randi() % OCEAN_ROCK_TEXTURES.size()
	var tex: Texture2D = OCEAN_ROCK_TEXTURES[idx]
	var body: Rect2 = get_rock_body(idx)
	var s: float = randf_range(ROCK_SCALE_MIN, ROCK_SCALE_MAX)
	var flip: bool = randf() < 0.5
	var tex_size: Vector2 = tex.get_size()
	var body_left: float = body.position.x
	if flip:
		body_left = tex_size.x - body.end.x
	var bw: float = body.size.x * s
	var bh: float = body.size.y * s
	# Deslocamento do canto do sprite em relação ao canto do corpo sólido.
	var vis_off := Vector2(-body_left * s, -body.position.y * s)
	var vis_size: Vector2 = tex_size * s
	var bx: float = game_area.position.x + randf() * maxf(game_area.size.x - bw, 0.0)
	obstacles.append({
		"x": bx,
		"y": screen_size.y - vis_off.y,  # nasce com o sprite inteiro fora da tela
		"prev_y": screen_size.y - vis_off.y,
		"w": bw,
		"h": bh,
		"type": "rock",
		"tex": idx,
		"flip": flip,
		"vis_off": vis_off,
		"vis_size": vis_size,
		"cull_h": vis_off.y + vis_size.y,  # parte de baixo do sprite (gotas)
		"solid": true
	})

func get_rock_body(idx: int) -> Rect2:
	if _rock_bodies.is_empty():
		for tex in OCEAN_ROCK_TEXTURES:
			_rock_bodies.append(_compute_rock_body(tex))
	return _rock_bodies[idx]

# Acha o "corpo" da pedra no sprite: ignora corais em cima e gotas embaixo,
# usando só as linhas largas (topo de musgo até o meio da rocha).
func _compute_rock_body(tex: Texture2D) -> Rect2:
	var img: Image = tex.get_image()
	if img == null:
		return Rect2(Vector2.ZERO, tex.get_size())
	if img.is_compressed():
		img.decompress()
	var w: int = img.get_width()
	var h: int = img.get_height()
	var lefts: PackedInt32Array = []
	var rights: PackedInt32Array = []
	var max_span: int = 0
	for y in h:
		var l: int = -1
		var r: int = -1
		for x in w:
			if img.get_pixel(x, y).a > 0.5:
				if l < 0:
					l = x
				r = x
		lefts.append(l)
		rights.append(r)
		if l >= 0:
			max_span = maxi(max_span, r - l + 1)
	var top: int = -1
	var bottom: int = -1
	var left: int = w
	var right: int = 0
	for y in h:
		if lefts[y] < 0:
			continue
		var span: int = rights[y] - lefts[y] + 1
		if top < 0 and span >= max_span * 0.6:
			top = y
		if top >= 0 and span >= max_span * 0.7:
			bottom = y
			left = mini(left, lefts[y])
			right = maxi(right, rights[y])
	if top < 0 or bottom < top:
		return Rect2(Vector2.ZERO, tex.get_size())
	return Rect2(left, top, right - left + 1, bottom - top + 1)

func update_obstacles(delta: float, actual_speed: float, obstacle_speed_mult: float) -> void:
	var step: float = actual_speed * obstacle_speed_mult * delta * 60.0
	for i in range(obstacles.size() - 1, -1, -1):
		obstacles[i]["prev_y"] = obstacles[i].y
		obstacles[i].y -= step
		if obstacles[i].y + obstacles[i].get("cull_h", obstacles[i].h) < 0:
			obstacles.remove_at(i)

func update_bg_lines(delta: float, actual_speed: float, game_area: Rect2, screen_size: Vector2) -> void:
	line_timer += delta
	if line_timer > 0.06:
		bg_lines.append({
			"x": game_area.position.x + randf() * game_area.size.x,
			"y": screen_size.y
		})
		line_timer = 0.0
	
	var line_step: float = actual_speed * 1.8 * delta * 60.0
	for i in range(bg_lines.size() - 1, -1, -1):
		bg_lines[i].y -= line_step
		if bg_lines[i].y < 0:
			bg_lines.remove_at(i)

func reset() -> void:
	spawn_timer = 0.0
	special_timer = 0.0
	coin_timer = 0.0
	bad_timer = 0.0
	heart_timer = 0.0
	line_timer = 0.0
	obstacles.clear()
	bg_lines.clear()
