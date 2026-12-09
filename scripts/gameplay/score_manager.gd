extends Node
class_name ScoreManager

var fall_distance: float = 0.0
var bonus_score: int = 0
var score_mult: float = 1.0
var low_mult_active: bool = false
var low_mult_end_time: float = 0.0
var elapsed: float = 0.0
var best_score: int = 0
var best_time: int = 0

const LOWMULT_DURATION: float = 10.0

var level: int = 1
var xp: float = 0.0
var xp_needed: float = 100.0

func add_xp(amount: float) -> bool:
	xp += amount
	var leveled_up: bool = false
	while xp >= xp_needed:
		level += 1
		xp -= xp_needed
		xp_needed = xp_needed * 1.5
		leveled_up = true
	return leveled_up

func _ready() -> void:
	load_best_scores()

func update(delta: float, actual_speed: float) -> void:
	elapsed += delta
	
	# Desativa debuff score lento
	if low_mult_active and elapsed > low_mult_end_time:
		low_mult_active = false
		score_mult = 1.0
		
	fall_distance += actual_speed * score_mult / 16.0 * delta * 60.0

func get_total_score() -> int:
	return int(fall_distance + bonus_score)

func add_bonus(points: int) -> void:
	bonus_score += points

func activate_low_multiplier() -> void:
	low_mult_active = true
	score_mult = 0.5
	low_mult_end_time = elapsed + LOWMULT_DURATION

func reset() -> void:
	fall_distance = 0.0
	bonus_score = 0
	score_mult = 1.0
	low_mult_active = false
	elapsed = 0.0
	level = 1
	xp = 0.0
	xp_needed = 100.0

func load_best_scores() -> void:
	var config := ConfigFile.new()
	if config.load("user://scores.cfg") == OK:
		best_score = config.get_value("scores", "best_score", 0)
		best_time = config.get_value("scores", "best_time", 0)

func save_best_scores() -> void:
	var config := ConfigFile.new()
	config.set_value("scores", "best_score", best_score)
	config.set_value("scores", "best_time", best_time)
	config.save("user://scores.cfg")

func check_new_best_scores() -> void:
	var total_score := get_total_score()
	if total_score > best_score:
		best_score = total_score
	if int(elapsed) > best_time:
		best_time = int(elapsed)
	save_best_scores()
