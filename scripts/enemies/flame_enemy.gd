extends EnemyBase
class_name FlameEnemy

var life: float = 0.0
var flicker_time: float = 0.0
var color_shift: float = 0.0

func _init(p_pos: Vector2, p_speed: float, p_size: float, p_life: float, p_flicker_time: float, p_color_shift: float) -> void:
	super(p_pos, p_speed, p_size)
	life = p_life
	flicker_time = p_flicker_time
	color_shift = p_color_shift
	hp = 1
	damage = 2
	xp_value = 20

func update(delta: float, _screen_size: Vector2, _game_area: Rect2, player_pos: Vector2, _biome_cycle: int = 0) -> void:
	pos.y -= speed * delta * 60.0
	
	var dx: float = player_pos.x - pos.x
	pos.x += sign(dx) * 25.0 * delta
	
	life -= delta
	flicker_time += delta * 15.0
	size *= pow(0.995, delta * 60.0)
