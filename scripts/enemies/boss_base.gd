extends EnemyBase
class_name BossBase

var boss_name: String = "Boss"
var max_hp: int = 40
var facing: float = 1.0
var tint: Color = Color.WHITE
var push_force: float = 0.0
var hazards: Array = []
var emerged: bool = false
var intro: float = 0.0

func _init(p_pos: Vector2, p_size: float, p_hp: int, p_name: String) -> void:
	super._init(p_pos, 0.0, p_size)
	hp = p_hp
	max_hp = p_hp
	xp_value = 200
	damage = 2
	boss_name = p_name

func get_hp_ratio() -> float:
	return clampf(float(hp) / float(maxi(max_hp, 1)), 0.0, 1.0)

func hit_radius() -> float:
	return size * 0.28

func body_rect() -> Rect2:
	var side := size * 0.46
	return Rect2(pos.x - side * 0.5, pos.y - side * 0.5, side, side)

func update(delta: float, screen_size: Vector2, game_area: Rect2, player_pos: Vector2, biome_cycle: int = 0) -> void:
	hazards.clear()
	push_force = 0.0
	if not emerged:
		intro += delta
		var target_y := _hover_y(game_area)
		pos.y = lerpf(pos.y, target_y, clampf(delta * 2.2, 0.0, 1.0))
		var mid_x := game_area.position.x + game_area.size.x * 0.5
		pos.x = lerpf(pos.x, mid_x, clampf(delta * 1.6, 0.0, 1.0))
		if intro >= 1.05 or absf(pos.y - target_y) < 14.0:
			emerged = true
			intro = 0.0
		_clamp_x(game_area)
		return
	_pattern(delta, screen_size, game_area, player_pos, biome_cycle)
	_clamp_x(game_area)

func _hover_y(game_area: Rect2) -> float:
	return game_area.position.y + game_area.size.y - size * 0.55

func _pattern(_delta: float, _screen_size: Vector2, _game_area: Rect2, _player_pos: Vector2, _biome_cycle: int) -> void:
	pass

func _clamp_x(game_area: Rect2) -> void:
	var margin := size * 0.2
	pos.x = clampf(pos.x, game_area.position.x + margin, game_area.end.x - margin)

func _face(player_pos: Vector2) -> void:
	facing = 1.0 if player_pos.x >= pos.x else -1.0

func add_column(area: Rect2, x: float, width: float, color: Color, damage: int) -> void:
	var left := clampf(x, area.position.x, area.end.x - width)
	hazards.append({
		"rect": Rect2(left, area.position.y, width, area.size.y),
		"color": color,
		"damage": damage,
	})

func add_blob(center: Vector2, radius: float, color: Color, damage: int) -> void:
	hazards.append({
		"rect": Rect2(center.x - radius, center.y - radius, radius * 2.0, radius * 2.0),
		"color": color,
		"damage": damage,
	})
