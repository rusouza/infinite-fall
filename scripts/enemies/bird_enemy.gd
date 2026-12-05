extends EnemyBase
class_name BirdEnemy

var wing_time: float = 0.0
var direction: float = 1.0
var chasing: bool = false

func _init(p_pos: Vector2, p_speed: float, p_size: float, p_direction: float) -> void:
	super(p_pos, p_speed, p_size)
	direction = p_direction
	hp = 1
	damage = 1
	xp_value = 10

func update(delta: float, _screen_size: Vector2, _game_area: Rect2, player_pos: Vector2, biome_cycle: int = 0) -> void:
	var speed_mult: float = 1.0 if biome_cycle == 0 else 1.5
	
	var diff: Vector2 = player_pos - pos
	chasing = diff.length() > 2.0
	if chasing:
		var dir: Vector2 = diff.normalized()
		if dir.x > 0.0:
			direction = 1.0
		else:
			direction = -1.0
		pos += dir * speed * speed_mult * delta * 60.0
		wing_time += delta * 8.0
