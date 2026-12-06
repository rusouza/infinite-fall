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
	# Analógico só no mobile (nativo ou Web). No PC o clique não pode virar movimento.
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
