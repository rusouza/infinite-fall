extends Node2D

const INITIAL_SPEED: float = 4.0
const SPEED_INCREMENT: float = 0.0006
const MAX_SPEED: float = 20.0
const SWAP_DURATION: float = 15.0
const MAX_LIVES: int = 10
# A tela inteira é a área de queda. O HUD fica por cima, nos cantos.
const BORDER_WIDTH: int = 0

var speed: float = INITIAL_SPEED
var game_over: bool = false
var lives: int = 4
var hit_cooldown: float = 0.0
var hit_cooldown_duration: float = 0.5  # invulnerabilidade após levar dano

const BIOME_SHIFT_COOLDOWN: float = 30.0
const BIOME_SHIFT_MAX_CHARGES: int = 1
var biome_shift_charges: int = 0
var biome_shift_cooldown_timer: float = BIOME_SHIFT_COOLDOWN

var bullets: Array = []
var shoot_cooldown: float = 0.0
const SHOOT_INTERVAL: float = 0.3
const BULLET_SPEED: float = 600.0
# Pedras sólidas do oceano
const PLAYER_FALL_BACK_SPEED: float = 320.0  # px/s para voltar à altura normal
const ROCK_LAND_TOLERANCE: float = 6.0       # folga para considerar "pousou em cima"
const ROCK_CRUSH_MARGIN: float = 8.0         # topo da tela onde o player é derrubado
const HUD_FONT: Font = preload("res://assets/fonts/PixelifySans[wght].ttf")

const BIRD_FLAP: Array[Texture2D] = [
	preload("res://assets/sprites/enemies/bird.png"),
	preload("res://assets/sprites/enemies/bird_flap_1.png"),
	preload("res://assets/sprites/enemies/bird_flap_2.png"),
	preload("res://assets/sprites/enemies/bird_flap_3.png"),
]
const ENEMY_FISH: Texture2D = preload("res://assets/sprites/enemies/fish.png")
const ENEMY_GHOST: Texture2D = preload("res://assets/sprites/enemies/ghost.png")
const ENEMY_FLAME: Texture2D = preload("res://assets/sprites/enemies/flame.png")
const BOSS_ALBATROZ_SCRIPT: GDScript = preload("res://scripts/enemies/boss_albatroz.gd")
const BOSS_KRAKEN_SCRIPT: GDScript = preload("res://scripts/enemies/boss_kraken.gd")
const BOSS_GOLEM_SCRIPT: GDScript = preload("res://scripts/enemies/boss_golem.gd")
const BOSS_DEMON_SCRIPT: GDScript = preload("res://scripts/enemies/boss_demon.gd")
const FX_SCRIPT: GDScript = preload("res://scripts/vfx/fx.gd")
const SHAFT_FRAME: GDScript = preload("res://scripts/gameplay/shaft_frame.gd")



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
var pause_menu: PauseMenu
var coin_draw: Node2D
var fx: Node2D

# Gancho do modo 3D. No 2D os dois ficam no padrão e este caminho não roda.
var render_world_2d: bool = true
var aim_screen_provider: Callable = Callable()

func _ready() -> void:
	# Sprites suaves. O filtro do projeto é nearest; filhos em CanvasLayer não herdam isto.
	texture_filter = TEXTURE_FILTER_LINEAR
	screen_size = get_viewport_rect().size
	var shaft: Control = SHAFT_FRAME.new() as Control
	shaft.name = "ShaftFrame"
	$CanvasLayer.add_child(shaft)
	$CanvasLayer.move_child(shaft, 0)
	shaft.call("setup", self)
	
	# Instancia componentes
	score_manager = preload("res://scripts/gameplay/score_manager.gd").new()
	add_child(score_manager)
	
	spawner = preload("res://scripts/gameplay/spawner.gd").new()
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
			
	# O poço é a faixa central. As laterais da tela ficam com o cenário fixo.
	var side: float = SHAFT_FRAME.side_width(screen_size.x)
	var top_margin: float = safe_margins.top
	var bottom_margin: float = safe_margins.bottom
	game_area = SHAFT_FRAME.well_rect(screen_size, top_margin, bottom_margin)
	if safe_margins.left > side or safe_margins.right > side:
		var left_margin: float = maxf(side, BORDER_WIDTH + safe_margins.left)
		var right_margin: float = maxf(side, BORDER_WIDTH + safe_margins.right)
		game_area = Rect2(
			left_margin,
			top_margin,
			screen_size.x - left_margin - right_margin,
			screen_size.y - top_margin - bottom_margin
		)
	
	hud.restart_game.connect(_on_restart)
	hud.exit_menu.connect(_on_exit_to_menu)
	hud.set_borders(BORDER_WIDTH, screen_size)
	biome.biome_changed.connect(_on_biome_changed)
	
	# Obtém referência ao UpgradeMenu que está dentro do HUD
	upgrade_menu = hud.get_node("UpgradeMenu") as UpgradeMenu
	upgrade_menu.upgrade_chosen.connect(_on_upgrade_chosen)
	pause_menu = hud.get_node("PauseMenu") as PauseMenu
	pause_menu.restart_requested.connect(_on_restart)
	pause_menu.exit_to_menu_requested.connect(_on_exit_to_menu)
	hud.pause_requested.connect(_try_open_pause)
	hud.biome_shift_requested.connect(_on_biome_shift_requested)
	# Analógico só no export mobile. No PC o clique não pode virar movimento.
	hud.set_touch_joystick_enabled(MobileDetector.is_mobile)
	
	# Posiciona player no centro da área de jogo
	player.setup(game_area)
	if not render_world_2d:
		player.visible = false
	coin_draw = preload("res://scripts/gameplay/coin_draw.gd").new()
	coin_draw.name = "CoinDraw"
	add_child(coin_draw)
	coin_draw.visible = render_world_2d
	fx = FX_SCRIPT.new()
	fx.name = "Fx"
	add_child(fx)
	fx.visible = render_world_2d

func _on_biome_changed(biome_name: String) -> void:
	hud.show_biome_notification(biome_name)
	queue_redraw()

func _on_restart() -> void:
	reset_game()
	
func _on_exit_to_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/menu.tscn")

func _process(delta: float) -> void:
	if game_over:
		player.visible = false
		if coin_draw:
			coin_draw.queue_redraw()
		if fx:
			fx.call("stop")
		hud.show_game_over(score_manager.get_total_score(), score_manager.fall_distance, int(score_manager.elapsed), score_manager.level, biome.get_current_name())
		queue_redraw()
		return
		

	
	hit_cooldown -= delta
	heart_flash_time -= delta
	_recharge_biome_shift(delta)
	shoot_cooldown -= delta
	
	# Disparo automático. No PC a mira segue o mouse. No mobile, o inimigo mais próximo.
	if shoot_cooldown <= 0.0:
		var player_center: Vector2 = player.position + Vector2(player.SIZE / 2.0, player.SIZE / 2.0)
		var aim_dir: Vector2 = _aim_direction(player_center)
		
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
	if Input.is_action_just_pressed("ui_select"):
		trigger_biome_shift()
	
	# No boss a queda trava. O bioma só troca quando ele morre.
	if biome.boss != null:
		score_manager.update(delta, 0.0)
		biome.boss.update(delta, screen_size, game_area, player.position, biome.biome_cycle)
		player.set_external_force(biome.boss.push_force)
	else:
		speed = min(speed + SPEED_INCREMENT * delta * 60.0, MAX_SPEED)
		var actual_speed: float = speed * biome.get_speed_mult()
		score_manager.update(delta, actual_speed)
		biome.update(score_manager.fall_distance, delta, screen_size, game_area, player.position)
		if biome.is_boss_due():
			_begin_boss_fight()
			player.set_external_force(0.0)
		else:
			if biome.should_take_heat_damage():
				take_heat_damage()
				biome.reset_heat_damage_timer()
			player.set_external_force(biome.get_current_force())
			spawner.rock_mode = biome.current_biome == biome.BiomeType.OCEANO
			spawner.update_spawns(delta, score_manager.fall_distance, biome.get_spawn_mult(), game_area, screen_size)
			spawner.update_obstacles(delta, actual_speed, biome.get_obstacle_speed())
			spawner.update_bg_lines(delta, actual_speed, game_area, screen_size)
	
	_sync_fx()
	_update_solid_rocks(delta)
	check_collisions()
	hud.update_hud(get_hud_data())
	hud.set_biome_shift_status(biome_shift_charges, BIOME_SHIFT_MAX_CHARGES)
	queue_redraw()
	if coin_draw:
		coin_draw.queue_redraw()

func _try_open_pause() -> void:
	if pause_menu == null or game_over or get_tree().paused:
		return
	if upgrade_menu != null and upgrade_menu.visible_menu:
		return
	pause_menu.show_menu()

func can_open_pause() -> bool:
	return not game_over and upgrade_menu != null and not upgrade_menu.visible_menu

func pause_status_text() -> String:
	var lines: PackedStringArray = []
	lines.append("Distância: %dm" % int(score_manager.fall_distance))
	var powers := _active_powerup_lines()
	if powers.is_empty():
		lines.append("Nenhum power-up")
	else:
		lines.append_array(powers)
	return "\n".join(lines)

func _active_powerup_lines() -> PackedStringArray:
	var lines: PackedStringArray = []
	if player_max_lives > 4:
		lines.append("Vida máxima +%d" % (player_max_lives - 4))
	if weapon_fire_rate_mult > 1.001:
		lines.append("Cadência +%d%%" % int(round((weapon_fire_rate_mult - 1.0) * 100.0)))
	if weapon_projectile_count > 1:
		lines.append("Tiros x%d" % weapon_projectile_count)
	if weapon_damage > 1:
		lines.append("Dano +%d" % (weapon_damage - 1))
	return lines

func _input(event: InputEvent) -> void:
	if game_over:
		return
	
	var is_double_click_or_tap: bool = false
	if event is InputEventMouseButton and event.pressed and event.double_click:
		is_double_click_or_tap = true
	elif event is InputEventScreenTouch and event.pressed and event.double_tap:
		is_double_click_or_tap = true
		
	if is_double_click_or_tap:
		trigger_biome_shift()

func apply_upgrade(type: String) -> void:
	match type:
		"vida":
			if player_max_lives < MAX_LIVES:
				player_max_lives += 1
				lives = min(lives + 1, player_max_lives)
		"velocidade_tiro":
			weapon_fire_rate_mult += 0.25
		"tiro_duplo":
			weapon_projectile_count += 1
		"dano":
			weapon_damage += 1

func _on_biome_shift_requested() -> void:
	trigger_biome_shift()

func _recharge_biome_shift(delta: float) -> void:
	if biome_shift_charges >= BIOME_SHIFT_MAX_CHARGES:
		return
	biome_shift_cooldown_timer -= delta
	if biome_shift_cooldown_timer <= 0.0:
		biome_shift_charges += 1
		biome_shift_cooldown_timer = 0.0

func trigger_biome_shift() -> void:
	if game_over or biome.boss != null or biome_shift_charges <= 0:
		return
	biome_shift_charges -= 1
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
		"lives": lives,
		"max_lives": player_max_lives,
		"last_hit_heart": last_hit_heart,
		"heart_flash_time": heart_flash_time,
		"distance": score_manager.fall_distance,
		"level": score_manager.level,
		"xp": score_manager.xp,
		"xp_needed": score_manager.xp_needed
	}

func _sync_fx() -> void:
	if fx == null:
		return
	if biome.boss != null:
		fx.call("sync_hazards", biome.boss.hazards)
	else:
		fx.call("sync_hazards", [])


func _fx_burst_pickup(obs, bad: bool) -> void:
	if fx == null:
		return
	var center := Vector2(float(obs.x) + float(obs.w) * 0.5, float(obs.y) + float(obs.h) * 0.5)
	fx.call("burst_coin", center, bad)


func check_collisions() -> void:
	if hit_cooldown > 0:
		return
		
	var player_rect: Rect2 = player.get_rect()
	if biome.boss != null and _boss_hits_player(player_rect):
		return
	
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
					_fx_burst_pickup(obs, false)
					score_manager.add_bonus(200)
					obstacles.remove_at(i)
				"badcoin":
					_fx_burst_pickup(obs, true)
					score_manager.activate_low_multiplier()
					obstacles.remove_at(i)
				"swap":
					player.swap_controls(SWAP_DURATION)
					obstacles.remove_at(i)
				"heart":
					if lives < player_max_lives:
						lives += 1
					obstacles.remove_at(i)
				"normal":
					take_damage()
					obstacles.remove_at(i)

func _begin_boss_fight() -> void:
	biome.clear_active_mobs()
	spawner.obstacles.clear()
	var start := Vector2(game_area.position.x + game_area.size.x * 0.5, screen_size.y + 90.0)
	var hp := biome.boss_hp()
	var boss_script: GDScript = BOSS_ALBATROZ_SCRIPT
	match biome.current_biome:
		biome.BiomeType.OCEANO:
			boss_script = BOSS_KRAKEN_SCRIPT
		biome.BiomeType.RUINS:
			boss_script = BOSS_GOLEM_SCRIPT
		biome.BiomeType.HELL:
			boss_script = BOSS_DEMON_SCRIPT
	biome.boss = boss_script.new(start, hp) as BossBase
	if biome.boss != null:
		hud.show_biome_notification(biome.boss.boss_name)

func _defeat_boss() -> void:
	var defeated: BossBase = biome.boss
	if defeated == null:
		return
	biome.boss = null
	score_manager.add_bonus(defeated.xp_value)
	if score_manager.add_xp(defeated.xp_value):
		trigger_level_up()
	biome.change_biome(score_manager.fall_distance)

func _boss_hits_player(player_rect: Rect2) -> bool:
	var boss := biome.boss
	if boss.body_rect().intersects(player_rect):
		take_damage(boss.damage)
		return true
	for hazard_variant in boss.hazards:
		var hazard: Dictionary = hazard_variant
		var damage := int(hazard["damage"])
		if damage <= 0:
			continue
		var rect: Rect2 = hazard["rect"]
		if rect.intersects(player_rect):
			take_damage(damage)
			return true
	return false

func check_bullet_enemy_collisions() -> void:
	if biome.boss != null:
		_damage_boss_with_bullets()
		return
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
			if distance < (enemy.size * 0.5 + 6.0):
				enemy.take_damage(weapon_damage)
				bullets.remove_at(i)
				
				if enemy.is_dead():
					score_manager.add_bonus(enemy.xp_value)
					if score_manager.add_xp(enemy.xp_value):
						trigger_level_up()
					enemies.remove_at(j)
				break

func _damage_boss_with_bullets() -> void:
	var boss := biome.boss
	for i in range(bullets.size() - 1, -1, -1):
		var bullet_pos: Vector2 = bullets[i].pos
		if bullet_pos.distance_to(boss.pos) >= boss.hit_radius() + 6.0:
			continue
		boss.take_damage(weapon_damage)
		bullets.remove_at(i)
		if boss.is_dead():
			_defeat_boss()
			return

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
	hud.show_game_over(score_manager.get_total_score(), score_manager.fall_distance, int(score_manager.elapsed), score_manager.level, biome.get_current_name())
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
	biome_shift_charges = 0
	biome_shift_cooldown_timer = BIOME_SHIFT_COOLDOWN
	
	player.position.x = screen_size.x / 2 - player.SIZE / 2
	player.position.y = player.home_y
	player.on_rock = false
	player.controls_swapped = false
	player.visible = render_world_2d
	
	score_manager.reset()
	spawner.reset()
	biome.reset()
	bullets.clear()
	if fx:
		fx.call("stop")
	
	hud.hide_game_over()

func get_aim_screen_position() -> Vector2:
	if aim_screen_provider.is_valid():
		return aim_screen_provider.call()
	return get_global_mouse_position()

func _current_enemies() -> Array:
	if biome.boss != null:
		return [biome.boss]
	match biome.current_biome:
		biome.BiomeType.SKY:
			return biome.get_birds()
		biome.BiomeType.OCEANO:
			return biome.get_fishes()
		biome.BiomeType.RUINS:
			return biome.get_ghosts()
		biome.BiomeType.HELL:
			return biome.get_flames()
	return []

func _aim_direction(player_center: Vector2) -> Vector2:
	if not MobileDetector.is_mobile:
		var aim_delta: Vector2 = get_aim_screen_position() - player_center
		if aim_delta.length_squared() > 1.0:
			return aim_delta.normalized()
		return Vector2.DOWN
	return _nearest_enemy_direction(player_center)

func _nearest_enemy_direction(from: Vector2) -> Vector2:
	var best_inside := Vector2.ZERO
	var best_inside_dist := INF
	var best_any := Vector2.ZERO
	var best_any_dist := INF
	for enemy_variant in _current_enemies():
		var enemy: EnemyBase = enemy_variant
		var to_enemy: Vector2 = enemy.pos - from
		var dist: float = to_enemy.length_squared()
		if dist <= 1.0:
			continue
		if dist < best_any_dist:
			best_any_dist = dist
			best_any = to_enemy
		if game_area.has_point(enemy.pos) and dist < best_inside_dist:
			best_inside_dist = dist
			best_inside = to_enemy
	if best_inside_dist < INF:
		return best_inside.normalized()
	if best_any_dist < INF:
		return best_any.normalized()
	return Vector2.DOWN

func _draw_hud_text(pos: Vector2, text: String, font_size: int, color: Color) -> void:
	if font_size >= 16:
		draw_string_outline(HUD_FONT, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, Color(0, 0, 0, 0.85))
	draw_string(HUD_FONT, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

func _draw_screen_overlay() -> void:
	hud.update_score_label(score_manager.get_total_score())
	hud.update_timer_label(int(score_manager.elapsed))
	if player.controls_swapped:
		_draw_hud_text(Vector2(screen_size.x / 2.0 - 80, 156), "INVERTIDO!", 24, Color.YELLOW)
	if score_manager.low_mult_active:
		var rem: float = ceil(score_manager.low_mult_end_time - score_manager.elapsed)
		_draw_hud_text(Vector2(screen_size.x / 2.0 - 100, 194), "SCORE LENTO! %ds" % rem, 24, Color.YELLOW)

func _draw() -> void:
	if game_over:
		if render_world_2d:
			draw_rect(Rect2(Vector2.ZERO, screen_size), Color(0, 0, 0, 1))
		hud.update_distancia_total_label(int(score_manager.fall_distance))
		return
	if not render_world_2d:
		_draw_screen_overlay()
		_draw_boss_bar()
		return
	# Fundo da coluna. As barras pretas do PC ficam fora deste viewport.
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
	if biome.boss != null:
		_draw_boss(biome.boss)
	
	# Obstacles
	var obstacle_color: Color = biome.get_obstacle_color()
	for obs in spawner.obstacles:
		if obs.type == "heart":
			# Desenha o coração com tamanho proporcional
			var heart_size: float = min(obs.w, obs.h)
			draw_heart(obs.x + obs.w / 2.0, obs.y + obs.h / 2.0, heart_size * 0.9, true, Color("#ff4a7d"))
			continue
		if obs.type == "coin" or obs.type == "badcoin":
			continue
			
		if obs.type == "rock":
			draw_ocean_rock(obs)
			continue
		var color: Color
		match obs.type:
			"swap": color = Color.PURPLE
			_: color = obstacle_color
		draw_rect(Rect2(obs.x, obs.y, obs.w, obs.h), color)
	
	# Desenha as balas
	for bullet in bullets:
		draw_circle(bullet.pos, 6.0, Color.YELLOW)
		
	# Desenha a linha de mira verde
	if not game_over:
		var player_center: Vector2 = player.position + Vector2(player.SIZE / 2.0, player.SIZE / 2.0)
		var aim_dir: Vector2 = _aim_direction(player_center)
		draw_line(player_center, player_center + aim_dir * 50.0, Color.GREEN, 3.0)
	
	# HUD
	hud.update_score_label(score_manager.get_total_score())
	hud.update_timer_label(int(score_manager.elapsed))
	
	# Avisos de debuff
	if player.controls_swapped:
		_draw_hud_text(Vector2(screen_size.x/2 - 80, 156), "INVERTIDO!", 24, Color.YELLOW)
	if score_manager.low_mult_active:
		var rem: float = ceil(score_manager.low_mult_end_time - score_manager.elapsed)
		_draw_hud_text(Vector2(screen_size.x/2 - 100, 194), "SCORE LENTO! %ds" % rem, 24, Color.YELLOW)
	_draw_boss_bar()

func draw_sky_gradient() -> void:
	var steps: int = 20
	var step_height: float = game_area.size.y / float(steps)
	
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
		var rect: Rect2 = Rect2(game_area.position.x, game_area.position.y + i * step_height, game_area.size.x, step_height + 1.0)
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

func draw_enemy_sprite(tex: Texture2D, at: Vector2, size: float, face: float, tint: Color) -> void:
	var side := size * 1.6
	draw_set_transform(at, 0.0, Vector2(face, 1.0))
	draw_texture_rect(tex, Rect2(-side * 0.5, -side * 0.5, side, side), false, tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func draw_flame(flame: FlameEnemy) -> void:
	var tint := Color(1.0, 0.72, 0.55, 0.95) if flame.color_shift > 0.5 else Color(1.0, 1.0, 1.0, 0.95)
	var flicker := 1.0 + sin(flame.flicker_time) * 0.08
	draw_enemy_sprite(ENEMY_FLAME, flame.pos, flame.size * flicker, 1.0, tint)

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
	draw_enemy_sprite(ENEMY_GHOST, ghost.pos, ghost.size, 1.0, Color(1.0, 1.0, 1.0, ghost.alpha))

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

func draw_ocean_rock(obs: Dictionary) -> void:
	var tex: Texture2D = spawner.OCEAN_ROCK_TEXTURES[int(obs.tex)]
	var vis_size: Vector2 = obs.vis_size
	var vis_pos: Vector2 = Vector2(obs.x, obs.y) + Vector2(obs.vis_off)
	var center: Vector2 = vis_pos + vis_size * 0.5
	var face: float = -1.0 if obs.flip else 1.0
	draw_set_transform(center, 0.0, Vector2(face, 1.0))
	draw_texture_rect(tex, Rect2(-vis_size * 0.5, vis_size), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# "Física" das pedras do oceano: o player apoia em cima, é barrado nas laterais
# e, sem apoio, volta a cair até a altura normal (home_y).
func _update_solid_rocks(delta: float) -> void:
	var size: float = float(player.SIZE)
	var p: Vector2 = player.position
	var was_y: float = p.y
	p.y = move_toward(p.y, player.home_y, PLAYER_FALL_BACK_SPEED * delta)
	var fall_step: float = maxf(p.y - was_y, 0.0)
	var standing: bool = false
	var support: Dictionary = {}
	var min_x: float = game_area.position.x
	var max_x: float = game_area.end.x - size
	
	for obs in spawner.obstacles:
		if obs.type != "rock" or not obs.solid:
			continue
		var r := Rect2(obs.x, obs.y, obs.w, obs.h)
		if not Rect2(p, Vector2(size, size)).intersects(r):
			continue
		var rise: float = float(obs.get("prev_y", obs.y)) - float(obs.y)
		var pen_top: float = (p.y + size) - r.position.y
		if pen_top <= rise + fall_step + ROCK_LAND_TOLERANCE:
			# Pousa em cima e é carregado junto com a pedra.
			p.y = r.position.y - size
			standing = true
			support = obs
		else:
			# Bateu na lateral: empurra para o lado mais próximo.
			var push_left: float = (p.x + size) - r.position.x
			var push_right: float = r.end.x - p.x
			if push_left < push_right:
				p.x -= push_left
			else:
				p.x += push_right
			p.x = clampf(p.x, min_x, max_x)
			# Espremido contra a parede do poço: sobe para o topo da pedra.
			if Rect2(p, Vector2(size, size)).intersects(r):
				p.y = r.position.y - size
				standing = true
				support = obs
	
	# Carregado até o topo da tela: toma dano e atravessa a pedra.
	if standing and p.y < game_area.position.y + ROCK_CRUSH_MARGIN:
		support["solid"] = false
		standing = false
		if hit_cooldown <= 0.0:
			take_damage(1)
	
	player.position = p
	player.on_rock = standing

func draw_fish(fish: FishEnemy) -> void:
	draw_enemy_sprite(ENEMY_FISH, fish.pos, fish.size, fish.direction, Color.WHITE)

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

func _draw_boss(boss: BossBase) -> void:
	for hazard_variant in boss.hazards:
		var hazard: Dictionary = hazard_variant
		var rect: Rect2 = hazard["rect"]
		var color: Color = hazard["color"]
		draw_rect(rect, color)
	if boss is BossAlbatroz:
		var albatroz := boss as BossAlbatroz
		var frame := posmod(int(albatroz.wing_time / TAU * BIRD_FLAP.size()), BIRD_FLAP.size())
		draw_enemy_sprite(BIRD_FLAP[frame], boss.pos, boss.size, boss.facing, Color.WHITE)
		return
	var tex := ENEMY_FISH
	if biome.current_biome == biome.BiomeType.RUINS:
		tex = ENEMY_GHOST
	elif biome.current_biome == biome.BiomeType.HELL:
		tex = ENEMY_FLAME
	draw_enemy_sprite(tex, boss.pos, boss.size, boss.facing, boss.tint)

func _draw_boss_bar() -> void:
	var boss := biome.boss
	if boss == null or game_over:
		return
	var width := 460.0
	var origin := Vector2(screen_size.x * 0.5 - width * 0.5, 168.0)
	draw_rect(Rect2(origin, Vector2(width, 18.0)), Color(0, 0, 0, 0.75))
	draw_rect(Rect2(origin, Vector2(width * boss.get_hp_ratio(), 18.0)), Color(0.92, 0.22, 0.28, 1))
	_draw_hud_text(origin + Vector2(0, -26), boss.boss_name, 22, Color(0.96, 0.92, 0.82))

func draw_bird(bird: BirdEnemy) -> void:
	var tex := BIRD_FLAP[0]
	if bird.chasing:
		var frame := posmod(int(bird.wing_time / TAU * BIRD_FLAP.size()), BIRD_FLAP.size())
		tex = BIRD_FLAP[frame]
	draw_enemy_sprite(tex, bird.pos, bird.size, bird.direction, Color.WHITE)
