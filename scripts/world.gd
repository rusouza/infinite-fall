extends Node2D

const INITIAL_SPEED: float = 4.0
const SPEED_INCREMENT: float = 0.0006
const MAX_SPEED: float = 20.0
const SWAP_DURATION: float = 15.0
const MAX_LIVES: int = 4
const BORDER_WIDTH: int = 200

var speed: float = INITIAL_SPEED
var game_over: bool = false
var lives: int = MAX_LIVES
var hit_cooldown: float = 0.0
var hit_cooldown_duration: float = 0.5  # invulnerabilidade após levar dano

const BIOME_SHIFT_COOLDOWN: float = 30.0
var biome_shift_cooldown_timer: float = 0.0

var bullets: Array = []
var shoot_cooldown: float = 0.0
const SHOOT_INTERVAL: float = 0.3
const BULLET_SPEED: float = 600.0



var player_max_lives: int = 4
var weapon_fire_rate_mult: float = 1.0
var weapon_projectile_count: int = 1
var weapon_damage: int = 1

var screen_size: Vector2
var game_area: Rect2  # área jogável

var heart_flash_time: float = 0.0
var last_hit_heart: int = -1  # qual coração está piscando

var hud: HUD
var safe_margins: Dictionary = {"top": 0, "bottom": 0, "left": 0, "right": 0}

var score_manager: ScoreManager
var spawner: Spawner

@onready var player: Node2D = $Player
@onready var biome: Biome = $biome
var upgrade_menu: UpgradeMenu

func _ready() -> void:
	screen_size = get_viewport_rect().size
	
	# Instancia componentes
	score_manager = preload("res://scripts/score_manager.gd").new()
	add_child(score_manager)
	
	spawner = preload("res://scripts/spawner.gd").new()
	add_child(spawner)
	
	# Pega HUD pelo grupo
	hud = get_tree().get_first_node_in_group("hud")
	
	# Pega safe margins do HUD (se disponível)
	if hud.has_node("SafeAreaMargin"):
		var safe_container = hud.get_node("SafeAreaMargin")
		if safe_container.has_method("get_safe_margins"):
			# Aguarda um frame para as margens serem calculadas
			await get_tree().process_frame
			safe_margins = safe_container.get_safe_margins()
			
	# Ajusta game_area considerando safe area + bordas do HUD
	var left_margin: float = BORDER_WIDTH + safe_margins.left
	var right_margin: float = BORDER_WIDTH + safe_margins.right
	var top_margin: float = safe_margins.top
	var bottom_margin: float = safe_margins.bottom

	game_area = Rect2(
		left_margin,
		top_margin,
		screen_size.x - left_margin - right_margin,
		screen_size.y - top_margin - bottom_margin
	)
	
	RenderingServer.set_default_clear_color(Color("#0a0a0a"))
	hud.restart_game.connect(_on_restart)
	hud.exit_menu.connect(_on_exit_to_menu)
	hud.set_borders(BORDER_WIDTH, screen_size)
	biome.biome_changed.connect(_on_biome_changed)
	
	# Obtém referência ao UpgradeMenu que está dentro do HUD
	upgrade_menu = hud.get_node("UpgradeMenu") as UpgradeMenu
	upgrade_menu.upgrade_chosen.connect(_on_upgrade_chosen)
	
	# Posiciona player no centro da área de jogo
	player.setup(game_area)

func _on_biome_changed(biome_name: String) -> void:
	RenderingServer.set_default_clear_color(biome.get_background_color())
	hud.show_biome_notification(biome_name)

func _on_restart() -> void:
	reset_game()
	
func _on_exit_to_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/menu.tscn")

func _process(delta: float) -> void:
	if game_over:
		hud.show_game_over(score_manager.get_total_score(), score_manager.fall_distance, int(score_manager.elapsed))
		queue_redraw()
		return
		

	
	hit_cooldown -= delta
	heart_flash_time -= delta
	biome_shift_cooldown_timer -= delta
	shoot_cooldown -= delta
	
	# Disparo de bala
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and shoot_cooldown <= 0.0:
		var player_center: Vector2 = player.position + Vector2(player.SIZE / 2.0, player.SIZE / 2.0)
		var aim_dir: Vector2 = (get_global_mouse_position() - player_center).normalized()
		
		if weapon_projectile_count == 1:
			bullets.append({
				"pos": player_center,
				"dir": aim_dir
			})
		elif weapon_projectile_count == 2:
			var angle: float = 0.15
			bullets.append({
				"pos": player_center,
				"dir": aim_dir.rotated(-angle)
			})
			bullets.append({
				"pos": player_center,
				"dir": aim_dir.rotated(angle)
			})
		else:
			var angle: float = 0.25
			bullets.append({
				"pos": player_center,
				"dir": aim_dir.rotated(-angle)
			})
			bullets.append({
				"pos": player_center,
				"dir": aim_dir
			})
			bullets.append({
				"pos": player_center,
				"dir": aim_dir.rotated(angle)
			})
		shoot_cooldown = SHOOT_INTERVAL / weapon_fire_rate_mult
		
	# Atualização de balas
	for i in range(bullets.size() - 1, -1, -1):
		bullets[i].pos += bullets[i].dir * BULLET_SPEED * delta
		var bp: Vector2 = bullets[i].pos
		if bp.x < 0 or bp.x > screen_size.x or bp.y < 0 or bp.y > screen_size.y:
			bullets.remove_at(i)
	
	check_bullet_enemy_collisions()
	
	# Habilidade de mudar bioma
	if Input.is_action_just_pressed("ui_select") and biome_shift_cooldown_timer <= 0.0:
		trigger_biome_shift()
	
	# Progressão
	# Velocidade base + incremento + multiplicador do bioma
	speed = min(speed + SPEED_INCREMENT, MAX_SPEED)
	var actual_speed: float = speed * biome.get_speed_mult()
	
	score_manager.update(delta, actual_speed)
	
	biome.update(score_manager.fall_distance, delta, screen_size, game_area, player.position)
	
	# Dano por calor no inferno
	if biome.should_take_heat_damage():
		take_heat_damage()
		biome.reset_heat_damage_timer()
	
	# Aplica força externa do bioma ao player
	player.set_external_force(biome.get_current_force())
	
	# Atualiza componentes de spawn e movimento
	spawner.update_spawns(delta, score_manager.fall_distance, biome.get_spawn_mult(), game_area, screen_size)
	spawner.update_obstacles(actual_speed, biome.get_obstacle_speed())
	spawner.update_bg_lines(delta, actual_speed, game_area, screen_size)
	
	check_collisions()
	hud.update_hud(get_hud_data())
	queue_redraw()

func _input(event: InputEvent) -> void:
	if game_over:
		return
	
	var is_double_click_or_tap: bool = false
	if event is InputEventMouseButton and event.pressed and event.double_click:
		is_double_click_or_tap = true
	elif event is InputEventScreenTouch and event.pressed and event.double_tap:
		is_double_click_or_tap = true
		
	if is_double_click_or_tap and biome_shift_cooldown_timer <= 0.0:
		trigger_biome_shift()

func apply_upgrade(type: String) -> void:
	match type:
		"vida":
			player_max_lives += 1
			lives = min(lives + 1, player_max_lives)
		"velocidade_tiro":
			weapon_fire_rate_mult += 0.25
		"tiro_duplo":
			weapon_projectile_count += 1
		"dano":
			weapon_damage += 1

func trigger_biome_shift() -> void:
	biome_shift_cooldown_timer = BIOME_SHIFT_COOLDOWN
	biome.change_biome(score_manager.fall_distance)

func take_heat_damage() -> void:
	# Dano menor que colisão, mas constante
	lives -= 1
	last_hit_heart = lives
	heart_flash_time = 0.3
	hit_cooldown = 0.3
	player.show_hit_effect()
	hud.show_heat_notification()  # notificação diferente
	Input.vibrate_handheld(200)
	if lives <= 0:
		die()

func get_hud_data() -> Dictionary:
	return {
		"total_score": score_manager.get_total_score(),
		"elapsed": score_manager.elapsed,
		"best_score": score_manager.best_score,
		"best_time": score_manager.best_time,
		"controls_swapped": player.controls_swapped,
		"low_mult_active": score_manager.low_mult_active,
		"low_mult_remaining": ceil(score_manager.low_mult_end_time - score_manager.elapsed) if score_manager.low_mult_active else 0,
		"biome": biome.get_current_name(),
		"lives": lives
	}

func check_collisions() -> void:
	if hit_cooldown > 0:
		return
		
	var player_rect: Rect2 = player.get_rect()
	
	# Verifica colisão com criaturas (inimigos)
	var enemies: Array = []
	match biome.current_biome:
		biome.BiomeType.SKY:
			enemies = biome.get_birds()
		biome.BiomeType.OCEANO:
			enemies = biome.get_fishes()
		biome.BiomeType.RUINS:
			enemies = biome.get_ghosts()
		biome.BiomeType.HELL:
			enemies = biome.get_flames()
			
	for i in range(enemies.size() - 1, -1, -1):
		var enemy: EnemyBase = enemies[i]
		var enemy_rect := Rect2(enemy.pos.x - enemy.size * 0.4, enemy.pos.y - enemy.size * 0.4, enemy.size * 0.8, enemy.size * 0.8)
		if player_rect.intersects(enemy_rect):
			if hit_cooldown <= 0.0:
				take_damage(enemy.damage)
			enemies.remove_at(i)
	
	# Verifica colisão com zonas de colapso
	if biome.current_biome == biome.BiomeType.RUINS:
		for zone in biome.get_collapse_zones():
			if zone.collapsed and not zone.is_fake:
				var zone_rect: Rect2 = Rect2(zone.x, 0, zone.width, screen_size.y)
				if player_rect.intersects(zone_rect):
					take_damage()
					return  # só toma um dano por frame
	
	# Verifica colisão com lava (INFERNO)
	if biome.current_biome == biome.BiomeType.HELL:
		for zone in biome.get_lava_zones():
			if zone.active:
				var zone_rect: Rect2 = Rect2(zone.x, zone.y, zone.width, zone.height)
				if player_rect.intersects(zone_rect):
					take_damage()
					return
	
	var obstacles: Array = spawner.obstacles
	for i in range(obstacles.size() - 1, -1, -1):
		var obs = obstacles[i]
		var obs_rect: Rect2 = Rect2(obs.x, obs.y, obs.w, obs.h)
		if player_rect.intersects(obs_rect):
			match obs.type:
				"coin":
					score_manager.add_bonus(200)
					obstacles.remove_at(i)
				"badcoin":
					score_manager.activate_low_multiplier()
					obstacles.remove_at(i)
				"swap":
					player.swap_controls(SWAP_DURATION)
					obstacles.remove_at(i)
				"heart":
					if lives < MAX_LIVES:
						lives += 1
					obstacles.remove_at(i)
				"normal":
					take_damage()
					obstacles.remove_at(i)

func check_bullet_enemy_collisions() -> void:
	var enemies: Array = []
	match biome.current_biome:
		biome.BiomeType.SKY:
			enemies = biome.get_birds()
		biome.BiomeType.OCEANO:
			enemies = biome.get_fishes()
		biome.BiomeType.RUINS:
			enemies = biome.get_ghosts()
		biome.BiomeType.HELL:
			enemies = biome.get_flames()
			
	for i in range(bullets.size() - 1, -1, -1):
		var bullet = bullets[i]
		var bullet_pos: Vector2 = bullet.pos
		
		for j in range(enemies.size() - 1, -1, -1):
			var enemy: EnemyBase = enemies[j]
			var distance: float = bullet_pos.distance_to(enemy.pos)
			
			# Detecção de colisão circular
			if distance < (enemy.size * 0.5 + 5.0):
				enemy.take_damage(weapon_damage)
				bullets.remove_at(i)
				
				if enemy.is_dead():
					score_manager.add_bonus(enemy.xp_value)
					if score_manager.add_xp(enemy.xp_value):
						trigger_level_up()
					enemies.remove_at(j)
				break

func trigger_level_up() -> void:
	var all_upgrades: Array[String] = ["vida", "velocidade_tiro", "tiro_duplo", "dano"]
	all_upgrades.shuffle()
	var chosen: Array[String] = [all_upgrades[0], all_upgrades[1], all_upgrades[2]]
	upgrade_menu.show_options(chosen)

func _on_upgrade_chosen(id: String) -> void:
	apply_upgrade(id)

func take_damage(amount: int = -1) -> void:
	var damage: int = amount if amount > 0 else biome.get_damage()
	last_hit_heart = lives - 1  # guarda qual coração vai piscar
	heart_flash_time = 0.5
	lives -= damage
	hit_cooldown = hit_cooldown_duration
	player.show_hit_effect()
	hud.show_damage_notification()
	Input.vibrate_handheld(500)
	if lives <= 0:
		die()

func die() -> void:
	game_over = true
	hud.show_game_over(score_manager.get_total_score(), score_manager.fall_distance, int(score_manager.elapsed))
	score_manager.check_new_best_scores()

func reset_game() -> void:
	speed = INITIAL_SPEED
	game_over = false
	upgrade_menu.hide_menu()
	player_max_lives = 4
	weapon_fire_rate_mult = 1.0
	weapon_projectile_count = 1
	weapon_damage = 1
	lives = player_max_lives
	hit_cooldown = 0.0
	heart_flash_time = 0.0
	last_hit_heart = -1
	biome_shift_cooldown_timer = 0.0
	
	player.position.x = screen_size.x / 2 - player.SIZE / 2
	player.controls_swapped = false
	
	score_manager.reset()
	spawner.reset()
	biome.reset()
	bullets.clear()
	
	hud.hide_game_over()

func _draw() -> void:
	# Fundo da área de jogo
	if biome.current_biome == biome.BiomeType.SKY:
		draw_sky_gradient()
	else:
		draw_rect(game_area, biome.get_background_color())
	
	# Halo de luz atrás do player (só no SKY)
	if biome.current_biome == biome.BiomeType.SKY:
		draw_player_halo()
	
	# Efeito de visibilidade reduzida (névoa)
	var visibility: float = biome.get_visibility()
	if visibility < 1.0:
		var fog_alpha: float = (1.0 - visibility) * 0.6
		draw_rect(game_area, Color(0.05, 0.15, 0.25, fog_alpha))
	
	# Zonas de perigo (colapso/lava)
	if biome.current_biome == biome.BiomeType.RUINS:
		for zone in biome.get_collapse_zones():
			draw_collapse_zone(zone)
	elif biome.current_biome == biome.BiomeType.HELL:
		for zone in biome.get_lava_zones():
			draw_lava_zone(zone)
	
	# Background lines
	var line_color: Color = biome.get_line_color()
	for line in spawner.bg_lines:
		draw_line(
			Vector2(line.x, line.y - 40),
			Vector2(line.x, line.y + 40),
			line_color,
			4.0
		)
	
	# Mobs do bioma
	match biome.current_biome:
		biome.BiomeType.SKY:
			for bird in biome.get_birds():
				draw_bird(bird)
		biome.BiomeType.OCEANO:
			for fish in biome.get_fishes():
				draw_fish(fish)
			draw_current_indicator()
		biome.BiomeType.RUINS:
			for ghost in biome.get_ghosts():
				draw_ghost(ghost)
		biome.BiomeType.HELL:
			for flame in biome.get_flames():
				draw_flame(flame)
	
	# Obstacles
	var obstacle_color: Color = biome.get_obstacle_color()
	for obs in spawner.obstacles:
		if obs.type == "heart":
			# Desenha o coração com tamanho proporcional
			var heart_size: float = min(obs.w, obs.h)
			draw_heart(obs.x + obs.w / 2.0, obs.y + obs.h / 2.0, heart_size * 0.9, true, Color("#ff4a7d"))
			continue
			
		var color: Color
		match obs.type:
			"coin": color = Color.GOLD
			"badcoin": color = Color.BLUE
			"swap": color = Color.PURPLE
			_: color = obstacle_color
		draw_rect(Rect2(obs.x, obs.y, obs.w, obs.h), color)
	
	# Desenha as balas
	for bullet in bullets:
		draw_circle(bullet.pos, 5.0, Color.YELLOW)
		
	# Desenha a linha de mira verde
	if not game_over:
		var player_center: Vector2 = player.position + Vector2(player.SIZE / 2.0, player.SIZE / 2.0)
		var aim_dir: Vector2 = (get_global_mouse_position() - player_center).normalized()
		draw_line(player_center, player_center + aim_dir * 50.0, Color.GREEN, 3.0)
	
	# Bordas
	draw_rect(Rect2(0, 0, BORDER_WIDTH, screen_size.y), Color("#0a0a0a"))
	draw_rect(Rect2(screen_size.x - BORDER_WIDTH, 0, BORDER_WIDTH, screen_size.y), Color("#0a0a0a"))
	
	# Linhas divisórias
	draw_line(Vector2(BORDER_WIDTH, 0), Vector2(BORDER_WIDTH, screen_size.y), Color("#333333"), 2.0)
	draw_line(Vector2(screen_size.x - BORDER_WIDTH, 0), Vector2(screen_size.x - BORDER_WIDTH, screen_size.y), Color("#333333"), 2.0)
	
	# Vidas (corações)
	draw_lives()
	
	# Indicador da Habilidade de Mudar Bioma
	if biome_shift_cooldown_timer > 0.0:
		var cooldown_text: String = "BIOMA:\n%ds" % int(ceil(biome_shift_cooldown_timer))
		draw_string(ThemeDB.fallback_font, Vector2(40, 120), cooldown_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.RED)
	else:
		draw_string(ThemeDB.fallback_font, Vector2(40, 120), "BIOMA:\nPRONTO [ESPAÇO]", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.GREEN)
	
	# HUD
	hud.update_score_label(score_manager.get_total_score())
	hud.update_timer_label(int(score_manager.elapsed))
	
	# Avisos de debuff
	if player.controls_swapped:
		draw_string(ThemeDB.fallback_font, Vector2(screen_size.x/2 - 80, 92), "INVERTIDO!", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.YELLOW)
	if score_manager.low_mult_active:
		var rem: float = ceil(score_manager.low_mult_end_time - score_manager.elapsed)
		draw_string(ThemeDB.fallback_font, Vector2(screen_size.x/2 - 100, 122), "SCORE LENTO! %ds" % rem, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.YELLOW)
	
	# Tela de Game Over
	if game_over:
		# Fundo escuro
		draw_rect(Rect2(0, 0, screen_size.x, screen_size.y), Color(0, 0, 0, 0.7))
		hud.update_distancia_total_label(score_manager.fall_distance)
		
	# Desenha Barra de XP no topo do game_area
	var xp_bar_h: float = 12.0
	var xp_bar_y: float = game_area.position.y
	draw_rect(Rect2(game_area.position.x, xp_bar_y, game_area.size.x, xp_bar_h), Color("#1e293b"))
	var fill_pct: float = clamp(score_manager.xp / score_manager.xp_needed, 0.0, 1.0)
	draw_rect(Rect2(game_area.position.x, xp_bar_y, game_area.size.x * fill_pct, xp_bar_h), Color("#06b6d4"))
	var lvl_text: String = "LVL %d" % score_manager.level
	draw_string(ThemeDB.fallback_font, Vector2(game_area.position.x + 10.0, xp_bar_y + 10.0), lvl_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE)

func draw_sky_gradient() -> void:
	var steps: int = 20
	var step_height: float = game_area.size.y / steps
	
	# Cores do gradiente (topo claro → fundo escuro)
	var top_color: Color = Color("#4a90c2")     # azul claro
	var bottom_color: Color = Color("#1a3a5c")  # azul escuro
	
	# No loop, cores mais intensas
	if biome.biome_cycle > 0:
		top_color = Color("#3a7ab0")
		bottom_color = Color("#0f2840")
	
	for i in range(steps):
		var t: float = float(i) / steps
		var color: Color = top_color.lerp(bottom_color, t)
		var rect: Rect2 = Rect2(
			game_area.position.x,
			game_area.position.y + i * step_height,
			game_area.size.x,
			step_height + 1  # +1 evita gaps
		)
		draw_rect(rect, color)

func draw_player_halo() -> void:
	var player_pos: Vector2 = player.position + Vector2(player.SIZE / 2, player.SIZE / 2)
	var halo_radius: float = 50.0
	var halo_steps: int = 6
	
	for i in range(halo_steps, 0, -1):
		var t: float = float(i) / halo_steps
		var radius: float = halo_radius * t
		var alpha: float = (1.0 - t) * 0.06  # bem sutil
		var halo_color: Color = Color(1.0, 1.0, 0.95, alpha)
		draw_circle(player_pos, radius, halo_color)

func draw_heart(x: float, y: float, size: float, filled: bool, custom_color: Color = Color.WHITE) -> void:
	var fill_color: Color = custom_color if filled else Color.BLACK
	var stroke_color: Color = Color.WHITE
	
	# Coração usando pontos aproximados (bezier simulado)
	var points: PackedVector2Array = PackedVector2Array()
	var steps: int = 20
	
	for i in range(steps + 1):
		var t: float = float(i) / steps * TAU
		# Fórmula paramétrica do coração
		var hx: float = size * 0.5 * (16 * pow(sin(t), 3)) / 16.0
		var hy: float = -size * 0.5 * (13 * cos(t) - 5 * cos(2*t) - 2 * cos(3*t) - cos(4*t)) / 16.0
		points.append(Vector2(x + hx, y + hy))
	
	draw_polygon(points, [fill_color])
	
	# Borda
	for i in range(points.size() - 1):
		draw_line(points[i], points[i + 1], stroke_color, 2.0)

func draw_lives() -> void:
	var start_x: float = 55.0
	var start_y: float = 65.0
	var size: float = 22.0
	var gap: float = 8.0
	
	for i in range(player_max_lives):
		var x: float = start_x + i * (size + gap) 
		var y: float = start_y
		
		# Coração piscando
		if i == last_hit_heart and heart_flash_time > 0:
			if int(heart_flash_time * 10) % 2 == 0:
				draw_heart(x, y, size, true)  # branco
			else:
				draw_heart(x, y, size, false)  # preto
		else:
			draw_heart(x, y, size, i < lives)

func draw_flame(flame: FlameEnemy) -> void:
	var x: float = flame.pos.x
	var y: float = flame.pos.y
	var size: float = flame.size
	var flicker: float = sin(flame.flicker_time) * 0.3
	
	# Cor varia entre laranja e vermelho
	var base_color: Color
	if flame.color_shift > 0.5:
		base_color = Color(1.0, 0.4 + flicker, 0.1, 0.8)
	else:
		base_color = Color(1.0, 0.6 + flicker, 0.2, 0.8)
	
	# Chama principal (triângulo ondulado)
	var flame_points: PackedVector2Array = PackedVector2Array([
		Vector2(x, y - size),
		Vector2(x - size * 0.4 + sin(flame.flicker_time * 2) * 3, y),
		Vector2(x - size * 0.2, y + size * 0.3),
		Vector2(x + size * 0.2, y + size * 0.3),
		Vector2(x + size * 0.4 + sin(flame.flicker_time * 2 + 1) * 3, y)
	])
	draw_polygon(flame_points, [base_color])
	
	# Núcleo mais claro
	var core_color: Color = Color(1.0, 0.9, 0.5, 0.9)
	var core_size: float = size * 0.4
	var core_points: PackedVector2Array = PackedVector2Array([
		Vector2(x, y - core_size),
		Vector2(x - core_size * 0.3, y + core_size * 0.2),
		Vector2(x + core_size * 0.3, y + core_size * 0.2)
	])
	draw_polygon(core_points, [core_color])

func draw_lava_zone(zone: Dictionary) -> void:
	var zone_rect: Rect2 = Rect2(zone.x, zone.y, zone.width, zone.height)
	
	if zone.active:
		# Lava ativa - PERIGO!
		var lava_color: Color = Color(0.9, 0.3, 0.1, 0.7)
		draw_rect(zone_rect, lava_color)
		
		# Bolhas de lava
		for i in range(8):
			var bubble_x: float = zone.x + (hash(i) % int(zone.width))
			var bubble_y: float = zone.y + sin(zone.bubble_time * 3 + i) * 10 + zone.height * 0.5
			var bubble_size: float = 5.0 + (hash(i + 100) % 8)
			draw_circle(Vector2(bubble_x, bubble_y), bubble_size, Color(1.0, 0.5, 0.2, 0.8))
		
		# Brilho intenso
		var glow_color: Color = Color(1.0, 0.6, 0.2, 0.3)
		var glow_rect: Rect2 = Rect2(zone.x - 10, zone.y - 10, zone.width + 20, zone.height + 20)
		draw_rect(glow_rect, glow_color)
	else:
		# Aviso - pisca mais rápido no loop
		var flash_speed: float = 10.0 if biome.biome_cycle == 0 else 20.0
		var warning_alpha: float = 0.2 + sin(zone.timer * flash_speed) * 0.15
		var warning_color: Color = Color(1.0, 0.4, 0.1, warning_alpha)
		draw_rect(zone_rect, warning_color)
		
		# Ícone de perigo (só no primeiro ciclo)
		if biome.biome_cycle == 0:
			var center_x: float = zone.x + zone.width / 2
			var center_y: float = zone.y + zone.height / 2
			draw_string(ThemeDB.fallback_font, Vector2(center_x - 15, center_y), "🔥", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color.ORANGE)

func draw_ghost(ghost: GhostEnemy) -> void:
	var x: float = ghost.pos.x
	var y: float = ghost.pos.y
	var size: float = ghost.size
	var alpha: float = ghost.alpha
	
	# Corpo (oval fantasmagórico)
	var body_color: Color = Color(0.8, 0.8, 0.9, alpha * 0.6)
	draw_set_transform(Vector2(x, y), 0, Vector2(1.0, 1.3))
	draw_circle(Vector2.ZERO, size * 0.4, body_color)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	
	# "Cauda" ondulada
	var tail_color: Color = Color(0.7, 0.7, 0.85, alpha * 0.4)
	var wave: float = sin(ghost.float_time * 2) * 5
	var tail_points: PackedVector2Array = PackedVector2Array([
		Vector2(x - size * 0.3, y + size * 0.3),
		Vector2(x - size * 0.15 + wave, y + size * 0.6),
		Vector2(x, y + size * 0.4),
		Vector2(x + size * 0.15 + wave, y + size * 0.6),
		Vector2(x + size * 0.3, y + size * 0.3)
	])
	draw_polygon(tail_points, [tail_color])
	
	# Olhos vazios
	var eye_color: Color = Color(0.2, 0.2, 0.3, alpha)
	draw_circle(Vector2(x - size * 0.12, y - size * 0.1), 4, eye_color)
	draw_circle(Vector2(x + size * 0.12, y - size * 0.1), 4, eye_color)

func draw_collapse_zone(zone: Dictionary) -> void:
	var zone_rect: Rect2 = Rect2(zone.x, 0, zone.width, screen_size.y)
	
	if zone.collapsed:
		# Zona activa - perigo!
		if not zone.is_fake:
			var danger_color: Color = Color(0.8, 0.2, 0.1, 0.5)
			draw_rect(zone_rect, danger_color)
			# Pedras caindo
			for i in range(5):
				var rock_x: float = zone.x + randf() * zone.width
				var rock_y: float = randf() * screen_size.y
				draw_rect(Rect2(rock_x, rock_y, 15, 15), Color(0.4, 0.35, 0.3))
		else:
			# Falso colapso - só pisca
			var fake_color: Color = Color(0.5, 0.4, 0.3, 0.2)
			draw_rect(zone_rect, fake_color)
	else:
		# Aviso piscando
		var warning_alpha: float = 0.3 + sin(zone.timer * 10) * 0.2
		var warning_color: Color = Color(1.0, 0.8, 0.2, warning_alpha)
		draw_rect(zone_rect, warning_color)
		
		# Texto de aviso
		var center_x: float = zone.x + zone.width / 2
		draw_string(ThemeDB.fallback_font, Vector2(center_x - 30, screen_size.y / 2), "⚠️", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color.YELLOW)

func draw_fish(fish: FishEnemy) -> void:
	var x: float = fish.pos.x
	var y: float = fish.pos.y
	var size: float = fish.size
	var tail_offset: float = sin(fish.tail_time) * size * 0.2
	var dir: float = fish.direction
	
	# Corpo (oval)
	var body_color: Color = fish.color
	draw_set_transform(Vector2(x, y), 0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, size * 0.4, body_color)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	
	# Cauda
	var tail_color: Color = fish.color.darkened(0.2)
	var tail_points: PackedVector2Array = PackedVector2Array([
		Vector2(x - size * 0.35 * dir, y),
		Vector2(x - size * 0.7 * dir, y - size * 0.25 + tail_offset),
		Vector2(x - size * 0.7 * dir, y + size * 0.25 + tail_offset)
	])
	draw_polygon(tail_points, [tail_color])
	
	# Barbatana dorsal
	var fin_points: PackedVector2Array = PackedVector2Array([
		Vector2(x, y - size * 0.15),
		Vector2(x - size * 0.1 * dir, y - size * 0.35),
		Vector2(x - size * 0.2 * dir, y - size * 0.15)
	])
	draw_polygon(fin_points, [tail_color])
	
	# Olho
	draw_circle(Vector2(x + size * 0.2 * dir, y - size * 0.05), 4, Color.WHITE)
	draw_circle(Vector2(x + size * 0.22 * dir, y - size * 0.05), 2, Color.BLACK)

func draw_current_indicator() -> void:
	var force: float = biome.get_current_force()
	if abs(force) < 0.5:
		return
	
	# Desenha setas indicando direção da corrente
	var arrow_y: float = 80.0
	var arrow_color: Color = Color(0.4, 0.7, 0.9, 0.6)
	var arrow_dir: float = 1.0 if force > 0 else -1.0
	var num_arrows: int = int(abs(force))
	
	for i in range(num_arrows):
		var ax: float = game_area.position.x + game_area.size.x / 2 + (i - num_arrows/2) * 40
		draw_line(Vector2(ax, arrow_y), Vector2(ax + 15.0 * arrow_dir, arrow_y), arrow_color, 3.0)
		draw_line(Vector2(ax + 15.0 * arrow_dir, arrow_y), Vector2(ax + 10.0 * arrow_dir, arrow_y - 5.0), arrow_color, 3.0)
		draw_line(Vector2(ax + 15.0 * arrow_dir, arrow_y), Vector2(ax + 10.0 * arrow_dir, arrow_y + 5.0), arrow_color, 3.0)

func draw_bird(bird: BirdEnemy) -> void:
	var x: float = bird.pos.x
	var y: float = bird.pos.y
	var size: float = bird.size
	var wing_offset: float = sin(bird.wing_time) * size * 0.4
	var dir: float = bird.direction
	
	# Corpo (oval) - usando elipse transformada
	var body_color: Color = Color("#475569")
	draw_set_transform(Vector2(x, y), 0, Vector2(1.0, 0.66))
	draw_circle(Vector2.ZERO, size * 0.45, body_color)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)  # reset transform
	
	# Asa (curvada) - aproximação com polígono
	var wing_color: Color = Color("#64748b")
	var wing_points: PackedVector2Array = PackedVector2Array([
		Vector2(x - size * 0.1 * dir, y),
		Vector2(x - size * 0.5 * dir, y - size * 0.3 - wing_offset),
		Vector2(x - size * 0.3 * dir, y + size * 0.05)
	])
	draw_polygon(wing_points, [wing_color])
	
	# Bico (triângulo)
	var beak_color: Color = Color("#f59e0b")
	var beak_points: PackedVector2Array = PackedVector2Array([
		Vector2(x + size * 0.45 * dir, y - 4.0),
		Vector2(x + size * 0.65 * dir, y),
		Vector2(x + size * 0.45 * dir, y + 4.0)
	])
	draw_polygon(beak_points, [beak_color])
	
	# Olho branco
	draw_circle(Vector2(x + size * 0.2 * dir, y - size * 0.1), 4.0, Color.WHITE)
	
	# Pupila
	draw_circle(Vector2(x + size * 0.22 * dir, y - size * 0.1), 2.0, Color.BLACK)
