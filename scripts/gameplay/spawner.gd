extends Node
class_name Spawner

const OBSTACLE_HEIGHT: float = 25.0
const COIN_SIZE: float = 36.0
const INITIAL_SPAWN_INTERVAL: float = 0.6
const MIN_SPAWN_INTERVAL: float = 0.2
const SPECIAL_INITIAL_INTERVAL: float = 15.0
const MIN_SPECIAL_INTERVAL: float = 4.0
const COIN_INITIAL_INTERVAL: float = 10.0
const MIN_COIN_INTERVAL: float = 4.0
const BAD_INITIAL_INTERVAL: float = 25.0
const MIN_BAD_INTERVAL: float = 12.0
const HEART_INITIAL_INTERVAL: float = 20.0
const MIN_HEART_INTERVAL: float = 10.0

var spawn_timer: float = 0.0
var special_timer: float = 0.0
var coin_timer: float = 0.0
var bad_timer: float = 0.0
var heart_timer: float = 0.0
var line_timer: float = 0.0

var obstacles: Array = []
var bg_lines: Array = []

func update_spawns(delta: float, fall_distance: float, spawn_mult: float, game_area: Rect2, screen_size: Vector2) -> void:
	spawn_timer += delta
	special_timer += delta
	coin_timer += delta
	bad_timer += delta
	heart_timer += delta
	
	var spawn_interval: float = max(MIN_SPAWN_INTERVAL, INITIAL_SPAWN_INTERVAL - fall_distance * 0.00008) * spawn_mult
	
	if spawn_timer > spawn_interval:
		spawn_obstacle("normal", game_area, screen_size)
		spawn_timer = 0.0
	
	if special_timer > max(MIN_SPECIAL_INTERVAL, SPECIAL_INITIAL_INTERVAL - fall_distance * 0.0001):
		spawn_obstacle("swap", game_area, screen_size)
		special_timer = 0.0
	
	if coin_timer > max(MIN_COIN_INTERVAL, COIN_INITIAL_INTERVAL - fall_distance * 0.00008):
		spawn_obstacle("coin", game_area, screen_size)
		coin_timer = 0.0
	
	if bad_timer > max(MIN_BAD_INTERVAL, BAD_INITIAL_INTERVAL - fall_distance * 0.00015):
		spawn_obstacle("badcoin", game_area, screen_size)
		bad_timer = 0.0
		
	if heart_timer > max(MIN_HEART_INTERVAL, HEART_INITIAL_INTERVAL - fall_distance * 0.0001):
		spawn_obstacle("heart", game_area, screen_size)
		heart_timer = 0.0

func spawn_obstacle(type: String, game_area: Rect2, screen_size: Vector2) -> void:
	var ow: float = 40.0 + randf() * 40.0
	var oh: float = OBSTACLE_HEIGHT
	if type == "coin" or type == "badcoin":
		ow = COIN_SIZE
		oh = COIN_SIZE
	obstacles.append({
		"x": game_area.position.x + randf() * (game_area.size.x - ow),
		"y": screen_size.y + oh,
		"w": ow,
		"h": oh,
		"type": type
	})

func update_obstacles(actual_speed: float, obstacle_speed_mult: float) -> void:
	for i in range(obstacles.size() - 1, -1, -1):
		obstacles[i].y -= actual_speed * obstacle_speed_mult
		if obstacles[i].y + obstacles[i].h < 0:
			obstacles.remove_at(i)

func update_bg_lines(delta: float, actual_speed: float, game_area: Rect2, screen_size: Vector2) -> void:
	line_timer += delta
	if line_timer > 0.06:
		bg_lines.append({
			"x": game_area.position.x + randf() * game_area.size.x,
			"y": screen_size.y
		})
		line_timer = 0.0
	
	for i in range(bg_lines.size() - 1, -1, -1):
		bg_lines[i].y -= actual_speed * 1.8
		if bg_lines[i].y < 0:
			bg_lines.remove_at(i)

func reset() -> void:
	spawn_timer = 0.0
	special_timer = 0.0
	coin_timer = 0.0
	bad_timer = 0.0
	heart_timer = 0.0
	line_timer = 0.0
	obstacles.clear()
	bg_lines.clear()
