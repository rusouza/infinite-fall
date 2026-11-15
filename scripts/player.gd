extends Node2D

var external_force: float = 0.0  # força externa (corrente, vento)

const SIZE = 30
var game_area: Rect2
var controls_swapped: bool = false
var swap_end_time: float = 0.0
var is_ready: bool = false
var hit_flash_time: float = 0.0
var is_flashing: bool = false

func set_external_force(force: float):
	external_force = force

func setup(area: Rect2):
	game_area = area
	reset_position()
	is_ready = true
	
func reset_position():
	position.x = game_area.position.x + game_area.size.x / 2 - SIZE / 2
	position.y = game_area.size.y / 2 - SIZE / 2

func _process(delta):
	if not is_ready:
		return
		
	var delta_x = 0.0
	if Input.is_action_pressed("ui_left"):
		delta_x += 6.0 if controls_swapped else -6.0
	if Input.is_action_pressed("ui_right"):
		delta_x += -6.0 if controls_swapped else 6.0
	
	# Aplica força externa (corrente/vento)
	delta_x += external_force
	
	var min_x = game_area.position.x
	var max_x = game_area.position.x + game_area.size.x - SIZE
	position.x = clamp(position.x + delta_x, min_x, max_x)
	
	# Atualiza flash de dano
	if is_flashing:
		hit_flash_time -= delta
		if hit_flash_time <= 0:
			is_flashing = false
		
	queue_redraw()

func show_hit_effect():
	is_flashing = true
	hit_flash_time = 0.5

func _draw():
	var color = Color.RED
	if is_flashing and int(hit_flash_time * 10) % 2 == 0:
		color = Color.WHITE
	draw_rect(Rect2(0, 0, SIZE, SIZE), color)

func get_rect() -> Rect2:
	return Rect2(position, Vector2(SIZE, SIZE))

func swap_controls(duration: float):
	controls_swapped = true
	await get_tree().create_timer(duration).timeout
	controls_swapped = false
