extends Node
class_name Biome

signal biome_changed(biome_name: String)

enum BiomeType { SKY, OCEANO, RUINS, HELL }

var current_biome: BiomeType = BiomeType.SKY
var previous_biome: BiomeType = BiomeType.HELL  # para não repetir
var biome_cycle: int = 0  # quantas vezes completou o ciclo
var distance_in_current_biome: float = 0.0
var last_biome_change_distance: float = 0.0

var birds: Array = []
var bird_timer: float = 0.0
var fishes: Array = []
var fish_timer: float = 0.0
var ghosts: Array = []
var ghost_timer: float = 0.0
var collapse_zones: Array = []  # zonas que vão "colapsar"
var collapse_timer: float = 0.0
var flames: Array = []
var flame_timer: float = 0.0
var lava_zones: Array = []  # zonas de lava (dano contínuo)
var lava_timer: float = 0.0
var heat_damage_timer: float = 0.0  # dano por calor ao longo do tempo
var boss: BossBase = null

var wind_force: float = 0.0
var wind_timer: float = 0.0
var current_force: float = 0.0  # força da corrente lateral
var current_timer: float = 0.0
var visibility: float = 1.0  # 1.0 = total, 0.0 = nenhuma

# Duração base de cada bioma (aumenta a cada ciclo)
const BASE_BIOME_DURATION = 1500.0
const CYCLE_DURATION_INCREASE = 1000.0  # cada ciclo fica mais longo

# Pesos para seleção aleatória (maior = mais chance)
const BIOME_WEIGHTS = {
	BiomeType.SKY: 30,
	BiomeType.OCEANO: 30,
	BiomeType.RUINS: 25,
	BiomeType.HELL: 15
}

# Chance de pular bioma (0.0 a 1.0)
const SKIP_BIOME_CHANCE = 0.15

# Ordem inicial (primeiro ciclo)
const INITIAL_ORDER = [BiomeType.SKY, BiomeType.OCEANO, BiomeType.RUINS, BiomeType.HELL]
var is_first_cycle: bool = true
var first_cycle_index: int = 0

const BIOME_THRESHOLDS = {
	BiomeType.SKY: 0,
	BiomeType.OCEANO: 1000,
	BiomeType.RUINS: 2500,
	BiomeType.HELL: 5000
}

# 📊 DIFICULDADE POR BIOMA
const BIOME_DIFFICULTY = {
	BiomeType.SKY: {
		"speed_mult": 1.0,
		"spawn_mult": 1.0,        # multiplicador de spawn (menor = mais obstáculos)
		"obstacle_speed": 1.0,
		"damage": 1,
		"mobile_obstacle_chance": 0.1,
		"free_space": 1.3,        # multiplicador de espaço livre
		# Loop (ciclo > 0)
		"loop_speed_mult": 1.2,
		"loop_spawn_mult": 0.85,
		"loop_wind_chance": 0.3,
		"wind_strength": 0.0,         # sem vento no primeiro ciclo
		"wind_change_time": 4.0,
		"loop_wind_strength": 1.5,    # vento leve no loop
	},
	BiomeType.OCEANO: {
		"speed_mult": 1.1,
		"spawn_mult": 0.9,
		"obstacle_speed": 1.2,
		"damage": 1,
		"mobile_obstacle_chance": 0.25,
		"free_space": 1.1,
		"current_strength": 2.0,      # força da corrente
		"current_change_time": 3.0,   # tempo para mudar direção
		# Loop
		"loop_speed_mult": 1.3,
		"loop_spawn_mult": 0.75,
		"loop_wind_chance": 0.0,
		"loop_current_strength": 4.0,
		"loop_visibility": 0.6,       # visibilidade reduzida
		"loop_damage": 2
	},
	BiomeType.RUINS: {
		"speed_mult": 1.2,
		"spawn_mult": 0.7,           # mais obstáculos
		"obstacle_speed": 1.4,
		"damage": 2,
		"mobile_obstacle_chance": 0.4,
		"free_space": 0.85,
		"collapse_chance": 0.3,      # chance de colapso
		"collapse_warning": 1.5,     # tempo de aviso antes de colapsar
		# Loop
		"loop_speed_mult": 1.5,
		"loop_spawn_mult": 0.5,
		"loop_collapse_chance": 0.5,
		"loop_collapse_warning": 0.8,  # menos tempo de reação
		"loop_fake_collapse": 0.2,     # padrões enganosos
	},
	BiomeType.HELL: {
		"speed_mult": 1.35,
		"spawn_mult": 0.5,            # muito mais obstáculos
		"obstacle_speed": 1.6,
		"damage": 2,
		"mobile_obstacle_chance": 0.55,
		"free_space": 0.7,
		"heat_damage_interval": 8.0,  # dano por calor a cada X segundos
		"lava_chance": 0.25,
		"lava_warning": 1.2,
		"lava_duration": 3.0,
		# Loop
		"loop_speed_mult": 1.6,
		"loop_spawn_mult": 0.35,
		"loop_damage": 3,
		"loop_heat_damage_interval": 5.0,
		"loop_lava_chance": 0.4,
		"loop_lava_warning": 0.5,     # quase sem aviso
		"loop_lava_duration": 4.0,
	}
}

const BIOME_COLORS = {
	BiomeType.SKY: {
		"background": Color("3e519dff"),
		"lines": Color(0.4, 0.6, 1.0, 0.5),
		"obstacle": Color("#2d2d2d")
	},
	BiomeType.OCEANO: {
		"background": Color("0a0035ff"),
		"lines": Color(0.619, 0.871, 0.858, 0.5),
		"obstacle": Color("#3d2b1f")
	},
	BiomeType.RUINS: {
		"background": Color("#1a1a1a"),
		"lines": Color(0.5, 0.5, 0.4, 0.5),
		"obstacle": Color("#4a4a3a")
	},
	BiomeType.HELL: {
		"background": Color("241010ff"),
		"lines": Color(1.0, 0.3, 0.1, 0.6),
		"obstacle": Color("280606ff")
	}
}

const BIOME_NAMES = {
	BiomeType.SKY: "CÉU",
	BiomeType.OCEANO: "OCEANO",
	BiomeType.RUINS: "RUÍNAS",
	BiomeType.HELL: "INFERNO"
}

# Getters para inferno
func get_heat_damage_interval() -> float:
	if current_biome != BiomeType.HELL:
		return 999.0
	if biome_cycle > 0:
		return BIOME_DIFFICULTY[BiomeType.HELL].loop_heat_damage_interval - biome_cycle * 0.5
	return BIOME_DIFFICULTY[BiomeType.HELL].heat_damage_interval

func get_lava_chance() -> float:
	if current_biome != BiomeType.HELL:
		return 0.0
	if biome_cycle > 0:
		return BIOME_DIFFICULTY[BiomeType.HELL].loop_lava_chance + biome_cycle * 0.05
	return BIOME_DIFFICULTY[BiomeType.HELL].lava_chance

func get_lava_warning() -> float:
	if biome_cycle > 0:
		return BIOME_DIFFICULTY[BiomeType.HELL].loop_lava_warning
	return BIOME_DIFFICULTY[BiomeType.HELL].lava_warning

func get_lava_duration() -> float:
	if biome_cycle > 0:
		return BIOME_DIFFICULTY[BiomeType.HELL].loop_lava_duration
	return BIOME_DIFFICULTY[BiomeType.HELL].lava_duration

# Getters para ruínas
func get_collapse_chance() -> float:
	if current_biome != BiomeType.RUINS:
		return 0.0
	if biome_cycle > 0:
		return BIOME_DIFFICULTY[BiomeType.RUINS].loop_collapse_chance + biome_cycle * 0.05
	return BIOME_DIFFICULTY[BiomeType.RUINS].collapse_chance
	
func get_collapse_warning() -> float:
	if biome_cycle > 0:
		return BIOME_DIFFICULTY[BiomeType.RUINS].loop_collapse_warning
	return BIOME_DIFFICULTY[BiomeType.RUINS].collapse_warning

func get_fake_collapse_chance() -> float:
	if biome_cycle > 0:
		return BIOME_DIFFICULTY[BiomeType.RUINS].loop_fake_collapse
	return 0.0

func get_wind_strength() -> float:
	if current_biome != BiomeType.SKY:
		return 0.0
	if biome_cycle > 0:
		return BIOME_DIFFICULTY[BiomeType.SKY].loop_wind_strength + (biome_cycle - 1) * 0.3
	return 0.0

func get_current_strength() -> float:
	if current_biome != BiomeType.OCEANO:
		return 0.0
	var base = BIOME_DIFFICULTY[BiomeType.OCEANO]
	if biome_cycle > 0:
		return base.loop_current_strength + biome_cycle * 0.5
	return base.current_strength

func get_visibility() -> float:
	if current_biome != BiomeType.OCEANO:
		return 1.0
	if biome_cycle > 0:
		return BIOME_DIFFICULTY[BiomeType.OCEANO].loop_visibility - biome_cycle * 0.05
	return 1.0

# Getters de dificuldade (considera ciclo)
func get_speed_mult() -> float:
	var base = BIOME_DIFFICULTY[current_biome]
	if biome_cycle > 0:
		return base.loop_speed_mult + (biome_cycle - 1) * 0.1
	return base.speed_mult

func get_spawn_mult() -> float:
	var base = BIOME_DIFFICULTY[current_biome]
	if biome_cycle > 0:
		return base.loop_spawn_mult - (biome_cycle - 1) * 0.05
	return base.spawn_mult

func get_obstacle_speed() -> float:
	return BIOME_DIFFICULTY[current_biome].obstacle_speed + biome_cycle * 0.1
	
func get_damage() -> int:
	var base = BIOME_DIFFICULTY[current_biome]
	if biome_cycle > 0:
		if current_biome == BiomeType.OCEANO:
			return base.loop_damage
		elif current_biome == BiomeType.HELL:
			return base.loop_damage
	return base.damage

func should_take_heat_damage() -> bool:
	return current_biome == BiomeType.HELL and heat_damage_timer <= 0

func reset_heat_damage_timer():
	heat_damage_timer = get_heat_damage_interval()

func get_mobile_chance() -> float:
	return BIOME_DIFFICULTY[current_biome].mobile_obstacle_chance + biome_cycle * 0.05
	
func get_free_space() -> float:
	return BIOME_DIFFICULTY[current_biome].free_space - biome_cycle * 0.05
	
func get_wind_chance() -> float:
	if biome_cycle > 0:
		return BIOME_DIFFICULTY[current_biome].loop_wind_chance
	return 0.0

func get_current_biome_duration() -> float:
	return BASE_BIOME_DURATION + (biome_cycle * CYCLE_DURATION_INCREASE)

func select_next_biome() -> BiomeType:
	# Primeiro ciclo segue ordem fixa
	if is_first_cycle:
		first_cycle_index += 1
		if first_cycle_index >= INITIAL_ORDER.size():
			is_first_cycle = false
			biome_cycle += 1
			return select_random_biome()
		return INITIAL_ORDER[first_cycle_index]
	
	# Chance de pular bioma
	if randf() < SKIP_BIOME_CHANCE:
		biome_cycle += 1  # conta como progresso
	
	return select_random_biome()

func select_random_biome() -> BiomeType:
	# Cria lista de biomas possíveis (exclui o atual)
	var possible_biomes: Array = []
	var total_weight: int = 0
	
	for biome in BIOME_WEIGHTS.keys():
		if biome != current_biome:  # nunca repete o último
			possible_biomes.append(biome)
			total_weight += BIOME_WEIGHTS[biome]
	
	# Seleção por peso
	var roll = randi() % total_weight
	var cumulative: int = 0
	
	for biome in possible_biomes:
		cumulative += BIOME_WEIGHTS[biome]
		if roll < cumulative:
			return biome
	
	return possible_biomes[0]  # fallback

func get_biome_for_distance(distance: float) -> BiomeType:
	var biome = BiomeType.SKY
	for type in BIOME_THRESHOLDS:
		if distance >= BIOME_THRESHOLDS[type]:
			biome = type
	return biome

func is_boss_due() -> bool:
	return boss == null and distance_in_current_biome >= get_current_biome_duration()

func boss_hp() -> int:
	return 40 + biome_cycle * 16

func clear_active_mobs() -> void:
	birds.clear()
	fishes.clear()
	ghosts.clear()
	flames.clear()
	collapse_zones.clear()
	lava_zones.clear()

func update(distance: float, delta: float, screen_size: Vector2, game_area: Rect2, player_pos: Vector2):
	distance_in_current_biome = distance - last_biome_change_distance
	# O boss trava a troca. O mundo só chama change_biome quando ele morre.
	if boss != null or is_boss_due():
		return
	
	# Atualiza mobs do bioma
	match current_biome:
		BiomeType.SKY:
			update_birds(delta, screen_size, game_area, player_pos)
		BiomeType.OCEANO:
			update_ocean(delta, screen_size, game_area, player_pos)
		BiomeType.RUINS:
			update_ruins(delta, screen_size, game_area, player_pos)
		BiomeType.HELL:
			update_hell(delta, screen_size, game_area, player_pos)

func change_biome(distance: float):
	previous_biome = current_biome
	current_biome = select_next_biome()
	last_biome_change_distance = distance
	distance_in_current_biome = 0.0
	
	# Limpa mobs
	clear_active_mobs()
	boss = null
	bird_timer = 0.0
	fishes.clear()
	fish_timer = 0.0
	current_force = 0.0
	current_timer = 0.0
	ghosts.clear()
	ghost_timer = 0.0
	collapse_zones.clear()
	collapse_timer = 0.0
	wind_force = 0.0
	wind_timer = 0.0
	flames.clear()
	flame_timer = 0.0
	lava_zones.clear()
	lava_timer = 0.0
	heat_damage_timer = get_heat_damage_interval()
	
	biome_changed.emit(BIOME_NAMES[current_biome])
	print("Bioma: %s | Ciclo: %d | Speed: %.2f" % [BIOME_NAMES[current_biome], biome_cycle, get_speed_mult()])

func update_hell(delta: float, screen_size: Vector2, game_area: Rect2, player_pos: Vector2):
	# Timer de dano por calor
	heat_damage_timer -= delta
	
	# Atualiza chamas decorativas
	flame_timer += delta
	var spawn_interval: float = 0.15 if biome_cycle == 0 else 0.08
	
	if flame_timer > spawn_interval:
		spawn_flame(screen_size, game_area)
		flame_timer = 0.0
	
	for i in range(flames.size() - 1, -1, -1):
		var flame: FlameEnemy = flames[i]
		flame.update(delta, screen_size, game_area, player_pos, biome_cycle)
		
		if flame.pos.y < -30 or flame.life <= 0:
			flames.remove_at(i)
	
	# Atualiza zonas de lava
	lava_timer += delta
	var lava_interval = 5.0 if biome_cycle == 0 else 3.0
	
	if lava_timer > lava_interval and randf() < get_lava_chance():
		spawn_lava_zone(game_area)
		lava_timer = 0.0
	
	for i in range(lava_zones.size() - 1, -1, -1):
		var zone = lava_zones[i]
		zone.timer -= delta
		
		if zone.timer <= 0 and not zone.active:
			zone.active = true
			zone.active_timer = get_lava_duration()
		
		if zone.active:
			zone.active_timer -= delta
			zone.bubble_time += delta
			if zone.active_timer <= 0:
				lava_zones.remove_at(i)

func spawn_flame(screen_size: Vector2, game_area: Rect2):
	# Chamas sobem das bordas e do fundo
	var from_bottom: bool = randf() > 0.3
	var start_x: float
	var start_y: float
	
	if from_bottom:
		start_x = game_area.position.x + randf() * game_area.size.x
		start_y = screen_size.y + 20.0
	else:
		# Das laterais
		start_x = game_area.position.x if randf() > 0.5 else game_area.position.x + game_area.size.x
		start_y = randf() * screen_size.y
	
	var flame_speed: float = randf_range(2.0, 5.0)
	var flame_size: float = randf_range(30.0, 42.0)
	var flame_life: float = randf_range(2.0, 4.0)
	var flame_flicker_time: float = randf() * TAU
	var flame_color_shift: float = randf()
	
	var flame := FlameEnemy.new(Vector2(start_x, start_y), flame_speed, flame_size, flame_life, flame_flicker_time, flame_color_shift)
	flames.append(flame)

func spawn_lava_zone(game_area: Rect2):
	# Lava surge de baixo ou dos lados
	var from_side = randf() > 0.6
	var zone: Dictionary
	
	if from_side:
		var from_left = randf() > 0.5
		zone = {
			"x": game_area.position.x if from_left else game_area.position.x + game_area.size.x - 60,
			"y": 0,
			"width": 60,
			"height": game_area.size.y,
			"timer": get_lava_warning(),
			"active": false,
			"active_timer": 0.0,
			"bubble_time": 0.0,
			"type": "side"
		}
	else:
		var zone_width = game_area.size.x * randf_range(0.25, 0.45)
		zone = {
			"x": game_area.position.x + randf() * (game_area.size.x - zone_width),
			"y": game_area.size.y - 80,
			"width": zone_width,
			"height": 80,
			"timer": get_lava_warning(),
			"active": false,
			"active_timer": 0.0,
			"bubble_time": 0.0,
			"type": "bottom"
		}
	
	lava_zones.append(zone)

func get_flames() -> Array:
	return flames

func get_lava_zones() -> Array:
	return lava_zones

func update_ruins(delta: float, screen_size: Vector2, game_area: Rect2, player_pos: Vector2):
	# Atualiza fantasmas decorativos
	ghost_timer += delta
	var spawn_interval: float = 1.5 if biome_cycle == 0 else 0.8
	
	if ghost_timer > randf_range(spawn_interval, spawn_interval + 2.0):
		spawn_ghost(screen_size, game_area)
		ghost_timer = 0.0
	
	for i in range(ghosts.size() - 1, -1, -1):
		var ghost: GhostEnemy = ghosts[i]
		ghost.update(delta, screen_size, game_area, player_pos, biome_cycle)
		
		if ghost.pos.y < -50 or ghost.alpha <= 0:
			ghosts.remove_at(i)
	
	# Atualiza zonas de colapso
	collapse_timer += delta
	var collapse_interval = 4.0 if biome_cycle == 0 else 2.0
	
	if collapse_timer > collapse_interval and randf() < get_collapse_chance():
		spawn_collapse_zone(game_area)
		collapse_timer = 0.0
	
	for i in range(collapse_zones.size() - 1, -1, -1):
		var zone = collapse_zones[i]
		zone.timer -= delta
		
		if zone.timer <= 0 and not zone.collapsed:
			zone.collapsed = true
			zone.active_timer = 1.5  # tempo que fica ativo
		
		if zone.collapsed:
			zone.active_timer -= delta
			if zone.active_timer <= 0:
				collapse_zones.remove_at(i)

func spawn_ghost(screen_size: Vector2, game_area: Rect2):
	var start_x: float = game_area.position.x + randf() * game_area.size.x
	var start_y: float = screen_size.y + 30.0
	var ghost_speed: float = randf_range(1.5, 3.0)
	var ghost_size: float = randf_range(35.0, 45.0)
	
	var ghost := GhostEnemy.new(Vector2(start_x, start_y), ghost_speed, ghost_size)
	ghosts.append(ghost)

func spawn_collapse_zone(game_area: Rect2):
	var zone_width = game_area.size.x * randf_range(0.3, 0.5)
	var zone_x = game_area.position.x + randf() * (game_area.size.x - zone_width)
	
	# Chance de ser falso colapso (só pisca mas não causa dano)
	var is_fake = randf() < get_fake_collapse_chance()
	
	collapse_zones.append({
		"x": zone_x,
		"width": zone_width,
		"timer": get_collapse_warning(),
		"collapsed": false,
		"active_timer": 0.0,
		"is_fake": is_fake
	})

func get_ghosts() -> Array:
	return ghosts

func get_collapse_zones() -> Array:
	return collapse_zones

func update_ocean(delta: float, screen_size: Vector2, game_area: Rect2, player_pos: Vector2):
	# Atualiza corrente
	current_timer += delta
	var change_time: float = BIOME_DIFFICULTY[BiomeType.OCEANO].current_change_time
	if biome_cycle > 0:
		change_time *= 0.7  # muda mais rápido no loop
	
	if current_timer > change_time:
		# Muda direção da corrente aleatoriamente
		current_force = randf_range(-1.0, 1.0) * get_current_strength()
		current_timer = 0.0
	
	# Atualiza peixes
	fish_timer += delta
	var spawn_interval: float = 1.2 if biome_cycle == 0 else 0.6
	
	if fish_timer > randf_range(spawn_interval, spawn_interval + 1.5):
		spawn_fish(screen_size, game_area)
		fish_timer = 0.0
	
	for i in range(fishes.size() - 1, -1, -1):
		var fish: FishEnemy = fishes[i]
		fish.update(delta, screen_size, game_area, player_pos, biome_cycle)
		
		if fish.pos.x < game_area.position.x - 80.0 or fish.pos.x > game_area.end.x + 80.0:
			fishes.remove_at(i)

func spawn_fish(_screen_size: Vector2, game_area: Rect2):
	var from_left: bool = randf() > 0.5
	var base_speed: float = 2.0 if biome_cycle == 0 else 4.0
	
	var start_x: float = game_area.position.x - 40.0 if from_left else game_area.end.x + 40.0
	var start_y: float = randf_range(game_area.position.y + 80.0, game_area.end.y - 120.0)
	var fish_speed: float = randf_range(base_speed, base_speed + 3.0)
	var fish_direction: float = 1.0 if from_left else -1.0
	var fish_size: float = randf_range(35.0, 48.0)
	var fish_color: Color = Color("#3a7ca5") if randf() > 0.3 else Color("#5fb0e0")
	
	var fish := FishEnemy.new(Vector2(start_x, start_y), fish_speed, fish_size, fish_direction, fish_color)
	fishes.append(fish)
	
func get_fishes() -> Array:
	return fishes
	
func get_current_force() -> float:
	match current_biome:
		BiomeType.SKY:
			return wind_force
		BiomeType.OCEANO:
			return current_force
	return 0.0

func update_birds(delta: float, screen_size: Vector2, game_area: Rect2, player_pos: Vector2):
	bird_timer += delta
	
	# Vento lateral no loop
	if biome_cycle > 0:
		wind_timer += delta
		var change_time = BIOME_DIFFICULTY[BiomeType.SKY].wind_change_time
		if wind_timer > change_time:
			wind_force = randf_range(-1.0, 1.0) * get_wind_strength()
			wind_timer = 0.0
	else:
		wind_force = 0.0
	
	# Spawna pássaros
	var spawn_interval = 1.5 if biome_cycle == 0 else 0.8
	if bird_timer > randf_range(spawn_interval, spawn_interval + 2.0):
		spawn_bird(screen_size, game_area)
		bird_timer = 0.0
	
	# Atualiza pássaros
	for i in range(birds.size() - 1, -1, -1):
		var bird: BirdEnemy = birds[i]
		bird.update(delta, screen_size, game_area, player_pos, biome_cycle)
		
		if bird.pos.x < game_area.position.x - 70.0 or bird.pos.x > game_area.end.x + 70.0:
			birds.remove_at(i)
			
func spawn_bird(_screen_size: Vector2, game_area: Rect2):
	var from_left = randf() > 0.5
	var start_x: float = game_area.position.x - 30.0 if from_left else game_area.end.x + 30.0
	var start_y: float = randf_range(game_area.position.y + 40.0, game_area.end.y - 80.0)
	var bird_speed: float = randf_range(2.0, 5.0)
	var bird_direction: float = 1.0 if from_left else -1.0
	var bird_size: float = randf_range(36.0, 50.0)
	
	var bird := BirdEnemy.new(Vector2(start_x, start_y), bird_speed, bird_size, bird_direction)
	birds.append(bird)

func get_birds() -> Array:
	return birds

func get_background_color() -> Color:
	return BIOME_COLORS[current_biome].background

func get_line_color() -> Color:
	return BIOME_COLORS[current_biome].lines

func get_obstacle_color() -> Color:
	return BIOME_COLORS[current_biome].obstacle

func get_current_name() -> String:
	return BIOME_NAMES[current_biome]

func reset():
	current_biome = BiomeType.SKY
	previous_biome = BiomeType.HELL
	biome_cycle = 0
	distance_in_current_biome = 0.0
	last_biome_change_distance = 0.0
	is_first_cycle = true
	first_cycle_index = 0
	boss = null
	birds.clear()
	bird_timer = 0.0
	fishes.clear()
	fish_timer = 0.0
	current_force = 0.0
	current_timer = 0.0
	ghosts.clear()
	ghost_timer = 0.0
	collapse_zones.clear()
	collapse_timer = 0.0
	wind_force = 0.0
	wind_timer = 0.0
	flames.clear()
	flame_timer = 0.0
	lava_zones.clear()
	lava_timer = 0.0
	heat_damage_timer = 0.0
