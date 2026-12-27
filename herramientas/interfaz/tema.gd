extends SceneTree
## Escribe interfaz/tema.tres, el tema de todo el juego, con los colores de Estilo.
## Uso, desde la raíz:  godot --headless --path . -s herramientas/interfaz/tema.gd


func _initialize() -> void:
	var tema := Theme.new()
	tema.default_font = load("res://arte/letra/SairaSemiCondensed-Medium.ttf")
	tema.default_font_size = 16
	tema.set_color(&"font_color", &"Label", Estilo.HUESO)
	# Esta letra trae mucho aire arriba y abajo.
	tema.set_constant(&"line_spacing", &"Label", -5)
	for clase: StringName in [&"Button", &"CheckButton"]:
		tema.set_color(&"font_color", clase, Estilo.HUESO)
		tema.set_color(&"font_hover_color", clase, Color.WHITE)
		tema.set_color(&"font_pressed_color", clase, Estilo.AMARILLO if clase == &"Button" else Estilo.HUESO)
		tema.set_color(&"font_hover_pressed_color", clase, Estilo.AMARILLO if clase == &"Button" else Color.WHITE)
	for estado in Estilo.COLORES_BOTON:
		tema.set_stylebox(estado, &"Button", Estilo.fondo_boton(estado))
		tema.set_stylebox(estado, &"CheckButton", StyleBoxEmpty.new())
	var foco := Estilo.placa(Color.TRANSPARENT, Estilo.HUESO, 7)
	tema.set_stylebox(&"focus", &"Button", foco)
	tema.set_stylebox(&"panel", &"PanelContainer", Estilo.placa(Estilo.COLOR_PANEL, Estilo.COLOR_BORDE))
	tema.set_stylebox(&"panel", &"TooltipPanel", Estilo.placa(Color(0.05, 0.062, 0.066, 0.98), Estilo.SUAVE, 7, 9))
	tema.set_color(&"font_color", &"TooltipLabel", Estilo.HUESO)
	tema.set_font_size(&"font_size", &"TooltipLabel", 15)
	var hueco := Color(0.04, 0.05, 0.053)
	tema.set_stylebox(&"normal", &"LineEdit", Estilo.placa(hueco, Estilo.COLOR_BORDE, 7, 8))
	tema.set_stylebox(&"focus", &"LineEdit", Estilo.placa(Color.TRANSPARENT, Estilo.AMARILLO, 7, 8))
	tema.set_color(&"font_color", &"LineEdit", Estilo.HUESO)
	tema.set_stylebox(&"background", &"ProgressBar", _barra(hueco))
	tema.set_stylebox(&"fill", &"ProgressBar", _barra(Estilo.AMARILLO))
	tema.set_stylebox(&"slider", &"HSlider", _barra(hueco, 3))
	tema.set_stylebox(&"grabber_area", &"HSlider", _barra(Estilo.AMARILLO, 3))
	tema.set_stylebox(&"grabber_area_highlight", &"HSlider", _barra(Estilo.AMARILLO, 3))
	tema.set_stylebox(&"scroll", &"VScrollBar", _barra(hueco, 4))
	for estado: StringName in [&"grabber", &"grabber_highlight", &"grabber_pressed"]:
		tema.set_stylebox(estado, &"VScrollBar", _barra(Estilo.COLOR_BORDE if estado == &"grabber" else Estilo.SUAVE, 4))
	var raya := StyleBoxLine.new()
	raya.color = Estilo.COLOR_BORDE
	tema.set_stylebox(&"separator", &"HSeparator", raya)
	print(error_string(ResourceSaver.save(tema, "res://interfaz/tema.tres")))
	quit()


func _barra(color: Color, medio := 0) -> StyleBoxFlat:
	var nueva := StyleBoxFlat.new()
	nueva.bg_color = color
	nueva.set_content_margin_all(medio)
	return nueva
