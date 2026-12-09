extends EnemyBase
class_name GhostEnemy

var float_time: float = 0.0
var alpha: float = 0.7

func _init(p_pos: Vector2, p_speed: float, p_size: float) -> void:
	super(p_pos, p_speed, p_size)
	float_time = randf() * TAU
	alpha = 0.7
	hp = 2
	damage = 2
	xp_value = 25

func update(delta: float, _screen_size: Vector2, _game_area: Rect2, player_pos: Vector2, _biome_cycle: int = 0) -> void:
	var diff: Vector2 = player_pos - pos
	if diff.length() > 2.0:
		var dir: Vector2 = diff.normalized()
		pos += dir * speed * delta * 60.0
	
	float_time += delta * 3.0
	pos.x += sin(float_time) * 0.5 * delta * 60.0
	alpha -= delta * 0.1
