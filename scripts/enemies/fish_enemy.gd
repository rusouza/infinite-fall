extends EnemyBase
class_name FishEnemy

var tail_time: float = 0.0
var direction: float = 1.0
var color: Color

func _init(p_pos: Vector2, p_speed: float, p_size: float, p_direction: float, p_color: Color) -> void:
	super(p_pos, p_speed, p_size)
	direction = p_direction
	color = p_color
	hp = 2
	damage = 1
	xp_value = 15

func update(delta: float, _screen_size: Vector2, _game_area: Rect2, player_pos: Vector2, biome_cycle: int = 0) -> void:
	var speed_mult: float = 1.0 if biome_cycle == 0 else 1.8
	
	var diff: Vector2 = player_pos - pos
	if diff.length() > 2.0:
		var dir: Vector2 = diff.normalized()
		if dir.x > 0.0:
			direction = 1.0
		else:
			direction = -1.0
		pos += dir * speed * speed_mult * delta * 60.0
	
	tail_time += delta * 10.0
