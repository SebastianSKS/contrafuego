class_name Estilo
## Aspecto común de los paneles y botones del juego.

const COLOR_PANEL := Color(0.05, 0.07, 0.08, 0.78)
## Botón que ahora no se puede usar. Sigue respondiendo: al pulsarlo se explica por qué.
const COLOR_IMPEDIDO := Color(1.0, 1.0, 1.0, 0.5)
const COLOR_PREGUNTA := Color(1.6, 0.75, 0.65)
const COLORES_BOTON: Dictionary[StringName, Color] = {
	&"normal": Color(0.2, 0.27, 0.29),
	&"hover": Color(0.28, 0.38, 0.4),
	&"pressed": Color(0.14, 0.45, 0.45),
}


static func fondo_panel() -> StyleBoxFlat:
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = COLOR_PANEL
	fondo.set_corner_radius_all(4)
	fondo.set_content_margin_all(12)
	return fondo


static func boton(texto: String, al_pulsar: Callable) -> Button:
	var nuevo := Button.new()
	nuevo.text = texto
	nuevo.custom_minimum_size.y = 38
	# Con foco, Espacio lo pulsaría en vez de pausar.
	nuevo.focus_mode = Control.FOCUS_NONE
	for estado in COLORES_BOTON:
		var fondo := StyleBoxFlat.new()
		fondo.bg_color = COLORES_BOTON[estado]
		fondo.set_corner_radius_all(4)
		fondo.content_margin_left = 12
		fondo.content_margin_right = 12
		nuevo.add_theme_stylebox_override(estado, fondo)
	nuevo.pressed.connect(al_pulsar)
	return nuevo


static func tecla(accion: StringName) -> String:
	return Acciones.letrero(accion)


## Un botón que borra o abandona algo: el primer clic pregunta y el segundo lo hace.
## Al quitarle el ratón de encima, se arrepiente.
static func boton_seguro(texto: String, pregunta: String, al_confirmar: Callable) -> Button:
	var nuevo := boton(texto, func() -> void: pass)
	nuevo.pressed.connect(func() -> void:
		if nuevo.text == texto:
			nuevo.text = pregunta
			nuevo.self_modulate = COLOR_PREGUNTA
		else:
			al_confirmar.call())
	var calmar := func() -> void:
		nuevo.text = texto
		nuevo.self_modulate = Color.WHITE
	nuevo.mouse_exited.connect(calmar)
	nuevo.hidden.connect(calmar)
	return nuevo


## Botones de los que solo uno queda marcado. Avisa con su número.
static func opciones(en: Control, textos: Array, elegida: int, al_elegir: Callable) -> void:
	var grupo := ButtonGroup.new()
	for i in textos.size():
		var uno := boton(textos[i], al_elegir.bind(i))
		uno.toggle_mode = true
		uno.button_group = grupo
		uno.set_pressed_no_signal(i == elegida)
		en.add_child(uno)


static func letrero(texto: String, tamano: int, en: Node) -> Label:
	var nuevo := Label.new()
	nuevo.text = texto
	nuevo.add_theme_font_size_override(&"font_size", tamano)
	en.add_child(nuevo)
	return nuevo


## Fondo de los menús: tapa del todo lo que hay detrás.
static func fondo_menu() -> StyleBoxFlat:
	var fondo := fondo_panel()
	fondo.bg_color = Color(COLOR_PANEL, 1.0)
	fondo.set_content_margin_all(24)
	return fondo
