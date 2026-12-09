extends BossBase
class_name BossGolem

var slam_timer: float = 1.0
var slam_age: float = -1.0
var slam_x: float = 0.0
var rock_timer: float = 0.5
var rocks: Array = []

func _init(p_pos: Vector2, p_hp: int) -> void:
	super._init(p_pos, 120.0, p_hp, "GOLEM DE PEDRA")
	tint = Color(0.72, 0.68, 0.58, 1.0)

func _pattern(delta: float, _screen_size: Vector2, game_area: Rect2, player_pos: Vector2, _biome_cycle: int) -> void:
	_face(player_pos)
	pos.y = lerpf(pos.y, _hover_y(game_area), clampf(delta * 2.0, 0.0, 1.0))
	pos.x = lerpf(pos.x, game_area.position.x + game_area.size.x * 0.5, clampf(delta * 1.5, 0.0, 1.0))
	slam_timer += delta
	rock_timer += delta
	if slam_age < 0.0 and slam_timer > 3.2:
		slam_timer = 0.0
		slam_age = 0.0
		var width := game_area.size.x * 0.4
		var mid_x := game_area.position.x + game_area.size.x * 0.5
		slam_x = game_area.position.x if player_pos.x < mid_x else game_area.end.x - width
	if slam_age >= 0.0:
		slam_age += delta
		if slam_age > 1.55:
			slam_age = -1.0
		else:
			var hurting := slam_age >= 0.75
			var color := Color(0.55, 0.5, 0.42, 0.92) if hurting else Color(1.0, 0.78, 0.28, 0.4)
			add_column(game_area, slam_x, game_area.size.x * 0.4, color, 2 if hurting else 0)
	if rock_timer > 1.9:
		rock_timer = 0.0
		var target := Vector2(player_pos.x, game_area.position.y + 80.0)
		var vel := (target - pos).normalized() * 240.0
		if vel.y > -40.0:
			vel.y = -180.0
		rocks.append({"pos": pos, "vel": vel, "life": 3.4})
	_tick_rocks(delta, game_area)

func _tick_rocks(delta: float, area: Rect2) -> void:
	for i in range(rocks.size() - 1, -1, -1):
		var rock: Dictionary = rocks[i]
		var life: float = float(rock["life"]) - delta
		var rpos: Vector2 = rock["pos"]
		var vel: Vector2 = rock["vel"]
		rpos += vel * delta
		if life <= 0.0 or not area.grow(30.0).has_point(rpos):
			rocks.remove_at(i)
			continue
		rock["life"] = life
		rock["pos"] = rpos
		add_blob(rpos, 24.0, Color(0.48, 0.44, 0.38, 0.95), 1)
