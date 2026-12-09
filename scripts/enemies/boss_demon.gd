extends BossBase
class_name BossDemon

var wall_timer: float = 0.6
var wall_age: float = -1.0
var wall_x: float = 0.0
var rain_timer: float = 0.2
var drops: Array = []

func _init(p_pos: Vector2, p_hp: int) -> void:
	super._init(p_pos, 104.0, p_hp, "LORDE DEMÔNIO")
	tint = Color(1.0, 0.48, 0.22, 1.0)

func _pattern(delta: float, _screen_size: Vector2, game_area: Rect2, player_pos: Vector2, _biome_cycle: int) -> void:
	_face(player_pos)
	pos.y = lerpf(pos.y, _hover_y(game_area) + 20.0, clampf(delta * 2.0, 0.0, 1.0))
	pos.x = lerpf(pos.x, player_pos.x, clampf(delta * 0.7, 0.0, 1.0))
	wall_timer += delta
	rain_timer += delta
	if wall_age < 0.0 and wall_timer > 2.8:
		wall_timer = 0.0
		wall_age = 0.0
		var width := 96.0
		var mid_x := game_area.position.x + game_area.size.x * 0.5
		wall_x = game_area.position.x + 24.0 if player_pos.x > mid_x else game_area.end.x - width - 24.0
	if wall_age >= 0.0:
		wall_age += delta
		if wall_age > 1.7:
			wall_age = -1.0
		else:
			var hurting := wall_age >= 0.4
			var color := Color(1.0, 0.28, 0.08, 0.88) if hurting else Color(1.0, 0.55, 0.15, 0.35)
			add_column(game_area, wall_x, 96.0, color, 1 if hurting else 0)
	if rain_timer > 1.35:
		rain_timer = 0.0
		for _i in 4:
			var drop_x := game_area.position.x + randf() * game_area.size.x
			drops.append({
				"pos": Vector2(drop_x, game_area.position.y - 16.0),
				"life": 3.6,
			})
	_tick_drops(delta, game_area)

func _tick_drops(delta: float, area: Rect2) -> void:
	for i in range(drops.size() - 1, -1, -1):
		var drop: Dictionary = drops[i]
		var life: float = float(drop["life"]) - delta
		var dpos: Vector2 = drop["pos"]
		dpos.y += 260.0 * delta
		if life <= 0.0 or dpos.y > area.end.y + 20.0:
			drops.remove_at(i)
			continue
		drop["life"] = life
		drop["pos"] = dpos
		add_blob(dpos, 16.0, Color(1.0, 0.42, 0.08, 0.9), 1)
