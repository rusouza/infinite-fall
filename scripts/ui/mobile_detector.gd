extends Node

## Detecta se o jogo está rodando em dispositivo mobile (nativo ou Web).
## Usa as feature tags oficiais do Godot, especialmente importantes para export HTML5.
var is_mobile: bool = false

func _ready() -> void:
	_detect()
	print("MobileDetector: is_mobile = ", is_mobile)

func _detect() -> void:
	# Forma oficial recomendada pelo Godot para Web
	is_mobile = OS.has_feature("web_android") or OS.has_feature("web_ios")
	
	# Fallback para exports nativos (Android/iOS)
	if not is_mobile:
		is_mobile = OS.has_feature("mobile")
	
	# Extra safety: touchscreen disponível (pode ajudar em alguns casos)
	if not is_mobile and DisplayServer.is_touchscreen_available():
		# Só confia se não for emulação de mouse (config do projeto tem emulate_touch_from_mouse=true)
		# Então preferimos as feature tags. Deixamos comentado por enquanto.
		pass
