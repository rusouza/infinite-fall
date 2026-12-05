extends Node2D

const COIN_SPRITE: Texture2D = preload("res://assets/sprites/pickups/coin.png")
const BADCOIN_SPRITE: Texture2D = preload("res://assets/sprites/pickups/badcoin.png")
const SPRITE_SIZE: float = 32.0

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
	for obs in obstacles:
		if obs.type != "coin" and obs.type != "badcoin":
			continue
		var tex: Texture2D = COIN_SPRITE if obs.type == "coin" else BADCOIN_SPRITE
		var origin := Vector2(
			round(obs.x + (obs.w - SPRITE_SIZE) * 0.5),
			round(obs.y + (obs.h - SPRITE_SIZE) * 0.5)
		)
		draw_texture_rect(tex, Rect2(origin, Vector2(SPRITE_SIZE, SPRITE_SIZE)), false)
