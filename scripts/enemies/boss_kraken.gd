extends BossBase
class_name BossKraken

var tentacle_timer: float = 0.8
var bubble_timer: float = 0.4
var sway_time: float = 0.0
var tentacles: Array = []
var bubbles: Array = []

func _init(p_pos: Vector2, p_hp: int) -> void:
	super._init(p_pos, 114.0, p_hp, "KRAKEN ABISSAL")
	tint = Color(0.45, 0.85, 0.95, 1.0)

func _pattern(delta: float, _screen_size: Vector2, game_area: Rect2, player_pos: Vector2, _biome_cycle: int) -> void:
	_face(player_pos)
	sway_time += delta
	var sway := sin(sway_time * 1.6) * 18.0
	pos.x = lerpf(pos.x, player_pos.x + sway, clampf(delta * 0.8, 0.0, 1.0))
	pos.y = lerpf(pos.y, _hover_y(game_area), clampf(delta * 2.0, 0.0, 1.0))
	tentacle_timer += delta
	bubble_timer += delta
	if tentacle_timer > 2.3:
		tentacle_timer = 0.0
		var lane := game_area.position.x + randf() * (game_area.size.x - 78.0)
		tentacles.append({"x": lane, "age": 0.0})
	if bubble_timer > 1.7:
		bubble_timer = 0.0
		var aim := (player_pos - pos).normalized()
		if aim.length_squared() < 0.01:
			aim = Vector2.UP
		bubbles.append({
			"pos": pos + Vector2(0, -40),
			"vel": Vector2(aim.x * 90.0, -170.0),
			"life": 4.2,
		})
	_tick_tentacles(delta, game_area)
	_tick_bubbles(delta, game_area)

func _tick_tentacles(delta: float, area: Rect2) -> void:
	for i in range(tentacles.size() - 1, -1, -1):
		var tentacle: Dictionary = tentacles[i]
		var age: float = float(tentacle["age"]) + delta
		if age > 2.15:
			tentacles.remove_at(i)
			continue
		tentacle["age"] = age
		var hurting := age >= 0.55
		var color := Color(0.15, 0.55, 0.42, 0.9) if hurting else Color(0.4, 0.85, 0.7, 0.35)
		add_column(area, float(tentacle["x"]), 72.0, color, 1 if hurting else 0)

func _tick_bubbles(delta: float, area: Rect2) -> void:
	for i in range(bubbles.size() - 1, -1, -1):
		var bubble: Dictionary = bubbles[i]
		var life: float = float(bubble["life"]) - delta
		var bpos: Vector2 = bubble["pos"]
		var vel: Vector2 = bubble["vel"]
		bpos += vel * delta
		if life <= 0.0 or not area.grow(40.0).has_point(bpos):
			bubbles.remove_at(i)
			continue
		bubble["life"] = life
		bubble["pos"] = bpos
		add_blob(bpos, 26.0, Color(0.55, 0.9, 1.0, 0.75), 1)
