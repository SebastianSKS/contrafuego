extends SceneTree
## Escribe interfaz/tema.tres, el tema de la partida, y interfaz/papel.tres, el de los menús.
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
	var foco := Estilo.placa(Color.TRANSPARENT, Estilo.HUESO)
	tema.set_stylebox(&"focus", &"Button", foco)
	tema.set_stylebox(&"panel", &"PanelContainer", Estilo.placa(Estilo.COLOR_PANEL, Estilo.COLOR_BORDE))
	tema.set_stylebox(&"panel", &"TooltipPanel", Estilo.placa(Color(0.04, 0.041, 0.039, 0.98), Estilo.COLOR_BORDE, Estilo.CORTE, 9))
	tema.set_color(&"font_color", &"TooltipLabel", Estilo.HUESO)
	tema.set_font_size(&"font_size", &"TooltipLabel", 15)
	var hueco := Color(0.026, 0.027, 0.025)
	tema.set_stylebox(&"normal", &"LineEdit", Estilo.placa(hueco, Estilo.COLOR_BORDE, Estilo.CORTE, 8))
	tema.set_stylebox(&"focus", &"LineEdit", Estilo.placa(Color.TRANSPARENT, Estilo.AMARILLO, Estilo.CORTE, 8))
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
	_variaciones(tema, Estilo.AMARILLO, Estilo.SUAVE)
	print(error_string(ResourceSaver.save(tema, "res://interfaz/tema.tres")))
	print(error_string(ResourceSaver.save(_papel(), Estilo.TEMA_PAPEL)))
	quit()


func _variaciones(tema: Theme, seccion: Color, nota: Color) -> void:
	for par: Array in [[&"Seccion", seccion], [&"Nota", nota]]:
		tema.set_type_variation(par[0], &"Label")
		tema.set_color(&"font_color", par[0], par[1])


func _papel() -> Theme:
	var tema := Theme.new()
	tema.default_font = load("res://arte/letra/SairaSemiCondensed-Medium.ttf")
	tema.default_font_size = 16
	tema.set_color(&"font_color", &"Label", Estilo.TINTA)
	tema.set_constant(&"line_spacing", &"Label", -5)
	_variaciones(tema, Estilo.SELLO, Estilo.TINTA_SUAVE)
	var hoja := StyleBoxTexture.new()
	hoja.texture = load("res://arte/interfaz/papel.png")
	hoja.set_texture_margin_all(40)
	hoja.set_content_margin_all(42)
	hoja.set_expand_margin_all(8)
	tema.set_stylebox(&"panel", &"PanelContainer", hoja)
	var estados := {normal = "normal", hover = "encima", pressed = "elegido", hover_pressed = "elegido", disabled = "apagado"}
	for estado: String in estados:
		tema.set_stylebox(estado, &"Button", Estilo.ficha(estados[estado]))
		tema.set_stylebox(estado, &"CheckButton", StyleBoxEmpty.new())
	tema.set_stylebox(&"focus", &"Button", StyleBoxEmpty.new())
	for clase: StringName in [&"Button", &"CheckButton"]:
		tema.set_color(&"font_color", clase, Estilo.TINTA)
		tema.set_color(&"font_hover_color", clase, Estilo.SELLO)
		tema.set_color(&"font_pressed_color", clase, Estilo.HUESO if clase == &"Button" else Estilo.TINTA)
		tema.set_color(&"font_hover_pressed_color", clase, Estilo.HUESO if clase == &"Button" else Estilo.SELLO)
		tema.set_color(&"font_focus_color", clase, Estilo.SELLO)
		tema.set_color(&"font_disabled_color", clase, Color(Estilo.TINTA_SUAVE, 0.7))
	tema.set_icon(&"checked", &"CheckButton", _interruptor(true))
	tema.set_icon(&"unchecked", &"CheckButton", _interruptor(false))
	tema.set_stylebox(&"normal", &"LineEdit", Estilo.ficha("hundido"))
	tema.set_stylebox(&"focus", &"LineEdit", StyleBoxEmpty.new())
	tema.set_color(&"font_color", &"LineEdit", Estilo.TINTA)
	tema.set_color(&"caret_color", &"LineEdit", Estilo.SELLO)
	tema.set_color(&"font_placeholder_color", &"LineEdit", Color(Estilo.TINTA_SUAVE, 0.7))
	var surco := Color(Estilo.TINTA, 0.28)
	tema.set_stylebox(&"slider", &"HSlider", _barra(surco, 3))
	for area: StringName in [&"grabber_area", &"grabber_area_highlight"]:
		tema.set_stylebox(area, &"HSlider", _barra(Estilo.SELLO, 3))
	for estado: StringName in [&"grabber", &"grabber_highlight", &"grabber_disabled"]:
		tema.set_icon(estado, &"HSlider", _cuadro(Vector2i(12, 22), Estilo.TINTA))
	tema.set_stylebox(&"scroll", &"VScrollBar", _barra(Color(Estilo.TINTA, 0.12), 4))
	for estado: StringName in [&"grabber", &"grabber_highlight", &"grabber_pressed"]:
		tema.set_stylebox(estado, &"VScrollBar", _barra(Color(Estilo.TINTA, 0.5 if estado == &"grabber" else 0.8), 4))
	var raya := StyleBoxLine.new()
	raya.color = Color(Estilo.TINTA, 0.45)
	tema.set_stylebox(&"separator", &"HSeparator", raya)
	return tema


func _cuadro(tamano: Vector2i, color: Color) -> ImageTexture:
	var imagen := Image.create_empty(tamano.x, tamano.y, false, Image.FORMAT_RGBA8)
	imagen.fill(color)
	return ImageTexture.create_from_image(imagen)


## Una casilla con su cruz, como en un formulario.
func _interruptor(marcado: bool) -> ImageTexture:
	const LADO := 24
	var imagen := Image.create_empty(LADO, LADO, false, Image.FORMAT_RGBA8)
	for y in LADO:
		for x in LADO:
			var orilla := mini(mini(x, y), LADO - 1 - maxi(x, y)) < 2
			var cruz := marcado and mini(absi(x - y), absi(x + y - LADO + 1)) < 3 and mini(mini(x, y), LADO - 1 - maxi(x, y)) > 3
			imagen.set_pixel(x, y, Estilo.SELLO if cruz else Estilo.TINTA if orilla else Color(1.0, 0.98, 0.9, 0.5))
	return ImageTexture.create_from_image(imagen)


func _barra(color: Color, medio := 0) -> StyleBoxFlat:
	var nueva := StyleBoxFlat.new()
	nueva.bg_color = color
	nueva.set_content_margin_all(medio)
	return nueva
