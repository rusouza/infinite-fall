extends EnemyBase
class_name BossBase

var boss_name: String = "Boss"
var max_hp: int = 50

func _init(p_pos: Vector2, p_size: float, p_hp: int = 50) -> void:
	super._init(p_pos, 0.0, p_size)
	hp = p_hp
	max_hp = p_hp
	xp_value = 150
	damage = 2

func get_hp_ratio() -> float:
	return float(hp) / float(max_hp)
