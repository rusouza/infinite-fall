extends Control
class_name HUD

var border_width: float
var screen_size: Vector2

@onready var left_panel: Control = $LeftPanel
@onready var right_panel: Control = $RightPanel

@onready var safe_area_margin_container: MarginContainer = $SafeAreaMarginContainer
@export var score_label : Label
@onready var timer_label: Label = $LeftPanel/TimerLabel
@onready var game_over_backdrop: ColorRect = $GameOverBackdrop
@onready var game_over_panel: ColorRect = $SafeAreaMarginContainer/GameOverPanel
@onready var virtual_joystick: Control = $"../Virtual Joystick"
@onready var biome_label: Label = $BiomeLabel
@onready var hearts: Control = $LeftPanel/VBoxLeft/LivesContainer/HeartsDisplay
@onready var distance_label: Label = $RightPanel/VBoxRight/DistanceLabel
@onready var xp_row: VBoxContainer = $XpRow
@onready var level_label: Label = $XpRow/LevelBadge/LevelLabel
@onready var xp_bar: ProgressBar = $XpRow/XpBar
@onready var xp_value: Label = $XpRow/XpBar/XpValue
@onready var biome_notification: Label = $BiomeNotification
@onready var biome_shift: TextureButton = $BiomeShift
@onready var biome_shift_time: Label = $BiomeShift/TimeLabel
@onready var biome_shift_ready: Label = $BiomeShift/ReadyLabel
var _biome_shift_ready: bool = false
@onready var damage_notification: Label = $LeftPanel/VBoxLeft/DamageNotification
@onready var score_total_label: Label = $SafeAreaMarginContainer/GameOverPanel/Card/Box/Stats/ScoreRow/ScoreTotalLabel
@onready var valor_score_total_label: Label = $SafeAreaMarginContainer/GameOverPanel/Card/Box/Stats/ScoreRow/Valor
@onready var valor_distancia_total_label: Label = $SafeAreaMarginContainer/GameOverPanel/Card/Box/Stats/DistanceRow/ValorLabel
@onready var game_over_level: Label = $SafeAreaMarginContainer/GameOverPanel/Card/Box/Stats/LevelRow/LevelValue
@onready var game_over_biome: Label = $SafeAreaMarginContainer/GameOverPanel/Card/Box/Stats/BiomeRow/BiomeValue
@onready var damage_label: Label = $SafeAreaMarginContainer/DamageLabel
@onready var distancia_total_label: Label = $SafeAreaMarginContainer/GameOverPanel/Card/Box/Stats/DistanceRow/DistanciaTotalLabel
@onready var pause_button: Button = $LeftPanel/VBoxLeft/PauseButton

var best_score: int = 0
var best_distance: float = 0.0
var _game_over_presented: bool = false
var _record_score: bool = false
var _record_distance: bool = false
var _touch_joystick_enabled: bool = false

signal restart_game
signal exit_menu
signal pause_requested
signal biome_shift_requested

func _ready() -> void:
	load_best_scores()
	game_over_backdrop.hide()
	game_over_panel.hide()
	biome_notification.visible = false
	damage_notification.visible = false
	# No PC o pause é o Esc. O botão fica só no export mobile.
	pause_button.visible = OS.has_feature("mobile")
	biome_shift.self_modulate = Color(0.45, 0.55, 0.7, 1)
	biome_shift_time.text = "0/1"

func set_touch_joystick_enabled(enabled: bool) -> void:
	_touch_joystick_enabled = enabled
	_apply_touch_joystick(enabled)

func _apply_touch_joystick(want_visible: bool) -> void:
	if virtual_joystick == null:
		return
	var show_stick := want_visible and _touch_joystick_enabled
	virtual_joystick.visible = show_stick
	virtual_joystick.set_process_input(show_stick)
	if not show_stick:
		virtual_joystick.mouse_filter = Control.MOUSE_FILTER_IGNORE

func load_best_scores():
	var config = ConfigFile.new()
	if config.load("user://scores.cfg") == OK:
		best_score = config.get_value("scores", "best_score", 0)
		best_distance = config.get_value("scores", "best_distance", 0)

func save_best_scores():
	var config = ConfigFile.new()
	config.set_value("scores", "best_score", best_score)
	config.set_value("scores", "best_distance", best_distance)
	config.save("user://scores.cfg")

func set_borders(_width: float, size: Vector2):
	border_width = _width
	screen_size = size

	# O HUD flutua nos cantos da tela inteira, no 2D e no 3D.
	left_panel.position = Vector2(16, 10)
	left_panel.size = Vector2(240, 200)

	var right_w := 230.0
	right_panel.position = Vector2(size.x - right_w - 16.0, 8.0)
	right_panel.size = Vector2(right_w, 160.0)

	var cluster_w := 460.0
	var cluster_x := (size.x - cluster_w) * 0.5
	xp_row.position = Vector2(cluster_x, 8.0)
	xp_row.size = Vector2(cluster_w, 100.0)
	biome_label.position = Vector2(cluster_x, 112.0)
	biome_label.size = Vector2(cluster_w, 36.0)

	var ability_side := 132.0
	biome_shift.position = Vector2(size.x - ability_side - 28.0, size.y - ability_side - 36.0)
	biome_shift.size = Vector2(ability_side, ability_side)
	queue_redraw()
	
	biome_notification.position = Vector2(size.x * 0.5 - 300.0, size.y * 0.42)
	biome_notification.size = Vector2(600.0, 48.0)
	#game_over_panel.position = Vector2(border_width, 0)
	#game_over_panel.size = Vector2(size.x - border_width * 2, size.y)

func set_biome_shift_status(charges: int, max_charges: int) -> void:
	_biome_shift_ready = charges > 0
	biome_shift_ready.visible = false
	biome_shift_time.text = "%d/%d" % [charges, max_charges]
	biome_shift_time.visible = true
	if _biome_shift_ready:
		biome_shift.self_modulate = Color.WHITE
	else:
		biome_shift.self_modulate = Color(0.45, 0.55, 0.7, 1)

func _on_biome_shift_pressed() -> void:
	if _biome_shift_ready:
		biome_shift_requested.emit()

func show_damage_notification():
	damage_notification.text = "❌ -1 VIDA"
	damage_notification.visible = true
	
	var tween = create_tween()
	tween.tween_property(damage_notification, "modulate:a", 1.0, 0.2)
	tween.tween_interval(0.8)
	tween.tween_property(damage_notification, "modulate:a", 0.0, 0.3)
	tween.tween_callback(func(): damage_notification.visible = false)

func update_hud(data: Dictionary):
	biome_label.text = data.biome
	distance_label.text = "%06dm" % int(data.get("distance", 0))
	level_label.text = "LVL %d" % int(data.get("level", 1))
	var needed := float(data.get("xp_needed", 100.0))
	if needed <= 0.0:
		needed = 1.0
	var current := int(data.get("xp", 0.0))
	xp_bar.max_value = needed
	xp_bar.value = float(current)
	xp_value.text = "XP %s / %s" % [_format_xp(current), _format_xp(int(needed))]
	hearts.call(
		"set_hearts",
		int(data.get("lives", 0)),
		int(data.get("max_lives", 4)),
		int(data.get("last_hit_heart", -1)),
		float(data.get("heart_flash_time", 0.0))
	)

func _format_xp(value: int, separator: String = ",") -> String:
	var digits := str(absi(value))
	var grouped := ""
	var count := 0
	for i in range(digits.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			grouped = separator + grouped
		grouped = digits[i] + grouped
		count += 1
	return grouped

func update_score_label(number: int):
	score_label.text = "%07d" % number
	valor_score_total_label.text = str(number)
	
func update_timer_label(number: int):
	timer_label.text = "Tempo: " + str(number)

func update_distancia_total_label(number: int):
	valor_distancia_total_label.text = _format_xp(number, ".") + "m"
	
func update_best_score_label(number: int):
		valor_score_total_label.text = str(number)
	
func hide_game_over():
	_game_over_presented = false
	_record_score = false
	_record_distance = false
	game_over_backdrop.hide()
	game_over_panel.hide()
	biome_shift.visible = true
	queue_redraw()
	_apply_touch_joystick(true)

func show_game_over(score: int, distance: float, _time: float, level: int = 1, biome_name: String = "") -> void:
	if not _game_over_presented:
		if score > best_score:
			best_score = score
			_record_score = true
		if distance > best_distance:
			best_distance = distance
			_record_distance = true
		if _record_score or _record_distance:
			save_best_scores()
			play_new_record_animation(_record_score, _record_distance)
		_game_over_presented = true
	
	distancia_total_label.text = "DISTÂNCIA FINAL"
	score_total_label.text = "PONTUAÇÃO"
	valor_distancia_total_label.text = _format_xp(int(distance), ".") + "m"
	valor_score_total_label.text = _format_xp(score, ".")
	game_over_level.text = str(level)
	game_over_biome.text = biome_name
	valor_distancia_total_label.modulate = Color(1, 0.86, 0.35) if _record_distance else Color.WHITE
	valor_score_total_label.modulate = Color(1, 0.86, 0.35) if _record_score else Color.WHITE
	
	game_over_backdrop.show()
	game_over_panel.show()
	biome_shift.visible = false
	queue_redraw()
	_apply_touch_joystick(false)

func spawn_confetti():
	var particles = CPUParticles2D.new()
	particles.emitting = true
	particles.one_shot = true
	particles.explosiveness = 0.8
	particles.amount = 60
	particles.lifetime = 2.5
	
	# Posição no topo central
	particles.position = Vector2(get_viewport().get_visible_rect().size.x / 2, 0)
	
	# Direção: cai pra baixo espalhando pros lados
	particles.direction = Vector2(0, 1)
	particles.spread = 60
	particles.initial_velocity_min = 200
	particles.initial_velocity_max = 400
	particles.gravity = Vector2(0, 400)
	
	# Tamanho e rotação
	particles.scale_amount_min = 4
	particles.scale_amount_max = 10
	particles.angular_velocity_min = -180
	particles.angular_velocity_max = 180
	
	# Cores variadas com fade out no final
	var gradient = Gradient.new()
	gradient.colors = [Color.GOLD, Color.RED, Color.GREEN, Color.BLUE, Color.MAGENTA, Color(0, 1, 1, 0)]
	gradient.offsets = [0.0, 0.2, 0.4, 0.6, 0.8, 1.0]
	particles.color_ramp = gradient
	
	game_over_panel.add_child(particles)
	
	# Remove após terminar
	var timer = get_tree().create_timer(3.0)
	timer.timeout.connect(particles.queue_free)

func play_new_record_animation(is_score_record: bool, is_distance_record: bool):
	# Confetti!
	spawn_confetti()
	
	# Confetti 3 vezes com intervalo de 1 segundo
	for i in range(3):
		var timer = get_tree().create_timer(i * 1.0)
		timer.timeout.connect(spawn_confetti)

func show_biome_notification(biome_name: String):
	biome_notification.text = ">>> %s <<<" % biome_name
	biome_notification.visible = true
	
	var tween = create_tween()
	tween.tween_property(biome_notification, "modulate:a", 1.0, 0.3)
	tween.tween_interval(2.0)
	tween.tween_property(biome_notification, "modulate:a", 0.0, 0.5)
	tween.tween_callback(func(): biome_notification.visible = false)

func _on_pause_button_pressed() -> void:
	pause_requested.emit()

func _on_play_again_pressed() -> void:
	restart_game.emit()

func _on_sair_pressed() -> void:
	exit_menu.emit()

func show_heat_notification():
	damage_label.text = "🔥 CALOR!"
	damage_label.modulate = Color.ORANGE
	damage_label.visible = true
	await get_tree().create_timer(1.0).timeout
	damage_label.visible = false
	damage_label.modulate = Color.WHITE
