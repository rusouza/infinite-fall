extends RefCounted
class_name EnemyBase

var hp: int = 1
var damage: int = 1
var xp_value: int = 10
var pos: Vector2
var speed: float = 0.0
var size: float = 0.0

func _init(p_pos: Vector2, p_speed: float, p_size: float) -> void:
	pos = p_pos
	speed = p_speed
	size = p_size

func update(_delta: float, _screen_size: Vector2, _game_area: Rect2, _player_pos: Vector2, _biome_cycle: int = 0) -> void:
	pass

func take_damage(amount: int) -> void:
	hp -= amount

func is_dead() -> bool:
	return hp <= 0
