extends Node2D

var external_force: float = 0.0  # força externa (corrente, vento)

const SIZE = 30
# Sprite pixel art 64x64. Visual 64x64 separado da hitbox (SIZE = 30).
const VISUAL_SIDE: float = 64.0
const SPRITE: Texture2D = preload("res://assets/sprites/player/player.png")

var game_area: Rect2
var controls_swapped: bool = false
var swap_end_time: float = 0.0
var is_ready: bool = false
var hit_flash_time: float = 0.0
var is_flashing: bool = false
var facing: float = 1.0
var _flash_mat: ShaderMaterial

func set_external_force(force: float):
	external_force = force

func _ready() -> void:
	var shader := Shader.new()
	shader.code = "shader_type canvas_item;\nuniform float flash = 0.0;\nvoid fragment() {\n\tvec4 tex = texture(TEXTURE, UV);\n\tCOLOR = vec4(mix(tex.rgb, vec3(1.0), flash), tex.a);\n}\n"
	_flash_mat = ShaderMaterial.new()
	_flash_mat.shader = shader
	material = _flash_mat

func setup(area: Rect2):
	game_area = area
	reset_position()
	is_ready = true
	
# Altura "de queda" do player. Pedras do oceano podem empurrá-lo para cima;
# sem apoio ele volta a cair até aqui.
var home_y: float = 0.0
var on_rock: bool = false

func reset_position():
	position.x = game_area.position.x + game_area.size.x / 2 - SIZE / 2
	home_y = game_area.size.y / 2 - SIZE / 2
	position.y = home_y
	on_rock = false

func _process(delta):
	if not is_ready:
		return
	var world := get_parent()
	if world != null and bool(world.get("game_over")):
		return

	var input_x := 0.0
	# A/D no teclado. Setas e o analógico do mobile continuam em ui_left/ui_right.
	var move_left := Input.is_physical_key_pressed(KEY_A) or Input.is_action_pressed("ui_left")
	var move_right := Input.is_physical_key_pressed(KEY_D) or Input.is_action_pressed("ui_right")
	if move_left and not move_right:
		input_x = 6.0 if controls_swapped else -6.0
	elif move_right and not move_left:
		input_x = -6.0 if controls_swapped else 6.0
	if input_x < 0.0:
		facing = -1.0
	elif input_x > 0.0:
		facing = 1.0
	
	# Vento empurra, mas não vira o sprite.
	var delta_x := input_x + external_force
	
	var min_x = game_area.position.x
	var max_x = game_area.position.x + game_area.size.x - SIZE
	position.x = clamp(position.x + delta_x, min_x, max_x)
	
	# Atualiza flash de dano
	if is_flashing:
		hit_flash_time -= delta
		if hit_flash_time <= 0:
			is_flashing = false
	var flash_on := is_flashing and int(hit_flash_time * 10) % 2 == 0
	_flash_mat.set_shader_parameter("flash", 1.0 if flash_on else 0.0)
		
	queue_redraw()

func show_hit_effect():
	is_flashing = true
	hit_flash_time = 0.5

func _draw() -> void:
	var center := Vector2(SIZE * 0.5, SIZE * 0.5)
	draw_set_transform(center, 0.0, Vector2(facing, 1.0))
	draw_texture_rect(SPRITE, Rect2(-VISUAL_SIDE * 0.5, -VISUAL_SIDE * 0.5, VISUAL_SIDE, VISUAL_SIDE), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func get_rect() -> Rect2:
	return Rect2(position, Vector2(SIZE, SIZE))

func swap_controls(duration: float):
	controls_swapped = true
	await get_tree().create_timer(duration).timeout
	controls_swapped = false
