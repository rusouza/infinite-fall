extends BossBase
class_name BossAlbatroz

var wing_time: float = 0.0
var direction: float = 1.0
var dive_timer: float = 0.6
var diving: bool = false
var wind_timer: float = 1.2
var gust_left: float = 0.0
var wind_sign: float = 1.0

func _init(p_pos: Vector2, p_hp: int) -> void:
	super._init(p_pos, 108.0, p_hp, "O GRANDE ALBATROZ")

func _pattern(delta: float, screen_size: Vector2, game_area: Rect2, player_pos: Vector2, _biome_cycle: int) -> void:
	_face(player_pos)
	direction = facing
	wing_time += delta * (12.0 if diving else 4.0)
	_blow(delta, game_area, player_pos)
	if diving:
		pos.y -= 520.0 * delta
		if pos.y < game_area.position.y + 80.0:
			diving = false
			dive_timer = 0.0
			emerged = false
			intro = 0.0
			pos.y = screen_size.y + size * 0.4
		return
	dive_timer += delta
	var hover_y := _hover_y(game_area)
	pos.y = lerpf(pos.y, hover_y, clampf(delta * 3.0, 0.0, 1.0))
	pos.x = lerpf(pos.x, player_pos.x, clampf(delta * 1.3, 0.0, 1.0))
	if dive_timer > 2.6:
		diving = true
		dive_timer = 0.0

func _blow(delta: float, game_area: Rect2, player_pos: Vector2) -> void:
	if gust_left > 0.0:
		gust_left -= delta
		push_force = wind_sign * 4.5
		var hurting := gust_left < 1.45
		var spike_color := Color(0.93, 0.96, 1.0, 0.92) if hurting else Color(0.7, 0.84, 1.0, 0.38)
		var spike_damage := 1 if hurting else 0
		add_column(game_area, game_area.position.x, 46.0, spike_color, spike_damage)
		add_column(game_area, game_area.end.x - 46.0, 46.0, spike_color, spike_damage)
		return
	wind_timer += delta
	if wind_timer < 4.2:
		return
	wind_timer = 0.0
	gust_left = 1.9
	var mid_x := game_area.position.x + game_area.size.x * 0.5
	wind_sign = -1.0 if player_pos.x < mid_x else 1.0
