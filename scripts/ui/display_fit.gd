extends Node

# A base é 1080x1920. A janela do project.godot é 720x1280.
# No PC o aspecto fica keep. No celular em pé, o viewport cresce e preenche a tela.

func _enter_tree() -> void:
	apply_layout()


static func apply_layout() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var window := tree.root
	var mobile := OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
	if mobile:
		window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	else:
		window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	# A cor da barra fica fora do viewport. O fundo do jogo é desenhado por dentro.
	RenderingServer.set_default_clear_color(Color.BLACK)
