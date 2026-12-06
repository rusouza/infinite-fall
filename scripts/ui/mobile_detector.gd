extends Node

## Detecta se o jogo está rodando em dispositivo móvel.
## Usa as feature tags oficiais do Godot para Web exports.
var is_mobile: bool = false


func _ready() -> void:
	# Forma oficial recomendada pela documentação do Godot
	is_mobile = OS.has_feature("web_android") or OS.has_feature("web_ios")
	
	# Também considera exports nativos de mobile
	if not is_mobile:
		is_mobile = OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	
	print("MobileDetector: is_mobile = ", is_mobile)
