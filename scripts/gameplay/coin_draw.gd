extends Node2D

const COIN_SPRITE: Texture2D = preload("res://assets/sprites/pickups/coin.png")
const BADCOIN_SPRITE: Texture2D = preload("res://assets/sprites/pickups/badcoin.png")
const SPRITE_SIZE: float = 32.0
# Larguras pares, em pixels. O sinal negativo mostra o outro lado da moeda.
const SPIN_WIDTHS: Array[int] = [32, 22, 12, 4, -4, -12, -22, -32, -22, -12, -4, 4, 12, 22]
const SPIN_SECONDS: float = 0.85

func _ready() -> void:
	# O mundo usa filtro linear. A moeda pixel precisa de nearest para não borrar.
	texture_filter = TEXTURE_FILTER_NEAREST

func _draw() -> void:
	var world := get_parent()
	if world == null or bool(world.get("game_over")) or not bool(world.get("render_world_2d")):
		return
	var spawner: Node = world.get("spawner")
	if spawner == null:
		return
	var obstacles: Array = spawner.get("obstacles")
	var now := float(Time.get_ticks_msec()) / 1000.0
	for obs in obstacles:
		if obs.type != "coin" and obs.type != "badcoin":
			continue
		var tex: Texture2D = COIN_SPRITE if obs.type == "coin" else BADCOIN_SPRITE
		var origin := Vector2(
			round(obs.x + (obs.w - SPRITE_SIZE) * 0.5),
			round(obs.y + (obs.h - SPRITE_SIZE) * 0.5)
		)
		var width := _spin_width(now, obs.x, obs.y)
		var center := origin + Vector2(SPRITE_SIZE, SPRITE_SIZE) * 0.5
		draw_set_transform(center, 0.0, Vector2(float(width) / SPRITE_SIZE, 1.0))
		draw_texture_rect(tex, Rect2(-SPRITE_SIZE * 0.5, -SPRITE_SIZE * 0.5, SPRITE_SIZE, SPRITE_SIZE), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _spin_width(now: float, x: float, y: float) -> int:
	var offset := fposmod(float(int(x) * 13 + int(y) * 7), 997.0) / 997.0
	var phase := fposmod(now / SPIN_SECONDS + offset, 1.0)
	var index := int(phase * SPIN_WIDTHS.size())
	if index >= SPIN_WIDTHS.size():
		index = 0
	return SPIN_WIDTHS[index]
