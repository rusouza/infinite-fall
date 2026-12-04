extends Node2D
class_name UpgradeMenu

signal upgrade_chosen(id: String)

# Catálogo completo de power-ups disponíveis no jogo.
# Para adicionar um novo upgrade: apenas inclua uma entrada aqui.
# "icon_path" fica reservado para arte futura.
const UPGRADES: Dictionary = {
	"vida": {
		"title": "VIDA MÁXIMA",
		"description": "+1 Coração\nMáximo",
		"icon_path": ""
	},
	"velocidade_tiro": {
		"title": "CADÊNCIA",
		"description": "+25%\nVelocidade de\nDisparo",
		"icon_path": ""
	},
	"tiro_duplo": {
		"title": "TIRO DUPLO",
		"description": "Dispara +1\nbala em cone",
		"icon_path": ""
	},
	"dano": {
		"title": "DANO EXTRA",
		"description": "+50%\nDano de bala",
		"icon_path": ""
	},
}

var visible_menu: bool = false
var options: Array[String] = []
var card_rects: Array[Rect2] = []

const CARD_W: float = 140.0
const CARD_H: float = 200.0
const CARD_GAP: float = 20.0

func show_options(p_options: Array[String]) -> void:
	options = p_options
	visible_menu = true
	get_tree().paused = true
	_build_card_rects()
	queue_redraw()

func hide_menu() -> void:
	visible_menu = false
	get_tree().paused = false
	queue_redraw()

func _build_card_rects() -> void:
	card_rects.clear()
	var screen_size: Vector2 = get_viewport_rect().size
	var total_w: float = (CARD_W * 3.0) + (CARD_GAP * 2.0)
	var start_x: float = screen_size.x / 2.0 - total_w / 2.0
	var card_y: float = screen_size.y / 2.0 - CARD_H / 2.0
	for i in range(3):
		card_rects.append(Rect2(start_x + i * (CARD_W + CARD_GAP), card_y, CARD_W, CARD_H))

func _input(event: InputEvent) -> void:
	if not visible_menu:
		return
	var click_pos: Vector2
	var is_press: bool = false
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		is_press = mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT
		click_pos = mouse_event.position
	elif event is InputEventScreenTouch:
		var touch_event := event as InputEventScreenTouch
		is_press = touch_event.pressed
		click_pos = touch_event.position
	if not is_press:
		return
	for i in range(card_rects.size()):
		if card_rects[i].has_point(click_pos):
			hide_menu()
			upgrade_chosen.emit(options[i])
			get_viewport().set_input_as_handled()
			break

func _draw() -> void:
	if not visible_menu:
		return

	var screen_size: Vector2 = get_viewport_rect().size
	var font: Font = ThemeDB.fallback_font

	# Fundo escuro semi-transparente
	draw_rect(Rect2(Vector2.ZERO, screen_size), Color(0, 0, 0, 0.78))

	# Título
	draw_string(font, Vector2(screen_size.x / 2.0 - 80.0, screen_size.y / 2.0 - 130.0),
		"LEVEL UP!", HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color.GOLD)
	draw_string(font, Vector2(screen_size.x / 2.0 - 110.0, screen_size.y / 2.0 - 95.0),
		"ESCOLHA UMA MELHORIA", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)

	# Cartas
	var mouse_pos: Vector2 = get_local_mouse_position()
	for i in range(options.size()):
		var opt: String = options[i]
		var rect: Rect2 = card_rects[i]
		var hovered: bool = rect.has_point(mouse_pos)

		# Sombra da carta
		draw_rect(Rect2(rect.position + Vector2(4, 4), rect.size), Color(0, 0, 0, 0.4))

		# Fundo da carta
		var bg_color: Color = Color("#1e293b").lightened(0.08) if hovered else Color("#1e293b")
		draw_rect(rect, bg_color)

		# Borda (dourada se hover, cinza se não)
		var border_color: Color = Color.GOLD if hovered else Color("#475569")
		draw_rect(Rect2(rect.position - Vector2(2, 2), rect.size + Vector2(4, 4)), border_color, false, 2.0)

		# Ícone placeholder (círculo centralizado no topo da carta)
		var icon_center: Vector2 = Vector2(rect.position.x + rect.size.x / 2.0, rect.position.y + 38.0)
		draw_circle(icon_center, 22.0, Color("#0f172a"))
		draw_arc(icon_center, 22.0, 0, TAU, 32, border_color, 2.0)

		if UPGRADES.has(opt):
			var data: Dictionary = UPGRADES[opt]

			# Título do card
			draw_string(font, Vector2(rect.position.x + 10.0, rect.position.y + 82.0),
				data["title"], HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 20.0, 13, Color.GOLD)

			# Linha separadora
			draw_line(
				Vector2(rect.position.x + 10.0, rect.position.y + 90.0),
				Vector2(rect.position.x + rect.size.x - 10.0, rect.position.y + 90.0),
				Color("#334155"), 1.0)

			# Descrição
			draw_string(font, Vector2(rect.position.x + 10.0, rect.position.y + 110.0),
				data["description"], HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 20.0, 12, Color.WHITE)
