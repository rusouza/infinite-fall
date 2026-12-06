extends Control
class_name UpgradeMenu

signal upgrade_chosen(id: String)

# Catálogo completo de power-ups disponíveis no jogo.
# Para adicionar um novo upgrade: inclua uma entrada aqui e um ícone em upgrade_glyph.gd.
# "icon_path" fica reservado para arte futura.
const UPGRADES: Dictionary = {
	"vida": {
		"title": "VIDA MÁXIMA",
		"description": "+1 coração máximo",
		"icon_path": ""
	},
	"velocidade_tiro": {
		"title": "CADÊNCIA",
		"description": "+25% na velocidade de disparo",
		"icon_path": ""
	},
	"tiro_duplo": {
		"title": "TIRO DUPLO",
		"description": "Dispara +1 bala em cone",
		"icon_path": ""
	},
	"dano": {
		"title": "DANO EXTRA",
		"description": "+50% de dano de bala",
		"icon_path": ""
	},
}

# Igual ao expand_margin do estilo pressed da carta (upgrade_card.tscn).
const SINK := 8.0

var visible_menu: bool = false
var options: Array[String] = []

var _cards: Array[Button] = []
var _tweens: Array = [null, null, null]
var _body_top: float = 18.0
var _body_bottom: float = -26.0

func _ready() -> void:
	_cards = [
		get_node("Window/Margin/Column/Cards/Card0") as Button,
		get_node("Window/Margin/Column/Cards/Card1") as Button,
		get_node("Window/Margin/Column/Cards/Card2") as Button,
	]
	var body := _cards[0].get_node("Body") as Control
	_body_top = body.offset_top
	_body_bottom = body.offset_bottom
	for i in _cards.size():
		var card: Button = _cards[i]
		card.pressed.connect(_on_card_pressed.bind(i))
		card.mouse_entered.connect(_on_card_hover.bind(card, true))
		card.mouse_exited.connect(_on_card_hover.bind(card, false))
		card.button_down.connect(_sink_card.bind(card, true))
		card.button_up.connect(_sink_card.bind(card, false))
		card.resized.connect(_center_pivot.bind(card))
	# A cena abre visível no editor. No jogo ela só aparece no level up.
	visible = false
	visible_menu = false

func show_options(p_options: Array[String]) -> void:
	options = p_options
	visible_menu = true
	visible = true
	get_tree().paused = true
	for i in _cards.size():
		var card: Button = _cards[i]
		var show_card := i < options.size()
		card.visible = show_card
		if show_card:
			_fill_card(card, options[i])
			_reset_card_visual(card)

func hide_menu() -> void:
	visible_menu = false
	visible = false
	for card in _cards:
		if card.has_focus():
			card.release_focus()
		_reset_card_visual(card)
	get_tree().paused = false

func _fill_card(card: Button, id: String) -> void:
	var data: Dictionary = UPGRADES[id] if UPGRADES.has(id) else {}
	var title := card.get_node("Body/Title") as Label
	var description := card.get_node("Body/Description") as Label
	var glyph := card.get_node("Body/Glyph") as Control
	title.text = str(data.get("title", id))
	description.text = str(data.get("description", ""))
	glyph.set("icon_id", id)

func _on_card_pressed(index: int) -> void:
	if not visible_menu or index < 0 or index >= options.size():
		return
	var id: String = options[index]
	hide_menu()
	upgrade_chosen.emit(id)

func _on_card_hover(card: Button, hovered: bool) -> void:
	card.z_index = 1 if hovered else 0
	var target := Vector2(1.04, 1.04) if hovered else Vector2.ONE
	_animate_scale(card, target)

func _animate_scale(card: Button, target: Vector2) -> void:
	_center_pivot(card)
	var tween := _replace_tween(card)
	tween.tween_property(card, "scale", target, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _replace_tween(card: Button) -> Tween:
	var index := _cards.find(card)
	if index < 0:
		return create_tween()
	var current: Tween = _tweens[index] as Tween
	if current != null and current.is_valid():
		current.kill()
	var tween := create_tween()
	_tweens[index] = tween
	return tween

func _center_pivot(card: Button) -> void:
	card.pivot_offset = card.size * 0.5

func _sink_card(card: Button, down: bool) -> void:
	var body := card.get_node("Body") as Control
	var shift := SINK if down else 0.0
	body.offset_top = _body_top + shift
	body.offset_bottom = _body_bottom + shift

func _reset_card_visual(card: Button) -> void:
	var index := _cards.find(card)
	if index >= 0:
		var current: Tween = _tweens[index] as Tween
		if current != null and current.is_valid():
			current.kill()
	card.scale = Vector2.ONE
	card.modulate = Color.WHITE
	card.z_index = 0
	_sink_card(card, false)
	_center_pivot(card)
