extends EnemyBase
class_name BossAlbatroz

var dive_timer: float = 0.0
var diving: bool = false
var wind_timer: float = 0.0
var wind_force: float = 0.0

func _init(p_pos: Vector2) -> void:
	super(p_pos, 0.0, 80.0)
	hp = 50
	xp_value = 200
	damage = 2

func update(delta: float, screen_size: Vector2, game_area: Rect2, player_pos: Vector2, biome_cycle: int = 0) -> void:
	dive_timer += delta
	wind_timer += delta
	
	if wind_timer > 4.0:
		wind_force = randf_range(-1.0, 1.0) * 3.0
		wind_timer = 0.0
	
	if not diving and dive_timer > 3.0:
		diving = true
		dive_timer = 0.0
	
	if diving:
		pos.y -= 250.0 * delta  # investida para cima
		if pos.y < game_area.position.y + 100:
			diving = false
			pos.y = screen_size.y - 50.0  # volta pra baixo
	else:
		# flutua no fundo
		pos.y = screen_size.y - 80.0 + sin(Time.get_ticks_msec() * 0.002) * 20.0
		pos.x = lerp(pos.x, player_pos.x, 0.5 * delta)
	
	pos.x = clamp(pos.x, game_area.position.x, game_area.position.x + game_area.size.x)
