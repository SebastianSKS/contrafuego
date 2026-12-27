class_name Estilo
## Aspecto común de los paneles y botones del juego: placas oscuras con dos esquinas
## cortadas, letra de estarcido en los títulos y el color del ejército que diriges.
## Lo que no cambia con el bando está en tema.tres, que sale de herramientas/interfaz/tema.gd.

const TITULAR := preload("res://arte/letra/SairaStencilOne-Regular.ttf")
const NEGRITA := preload("res://arte/letra/SairaSemiCondensed-Bold.ttf")

const COLOR_PANEL := Color(0.066, 0.082, 0.086, 0.93)
const COLOR_CASILLA := Color(0.135, 0.162, 0.166)
const COLOR_BORDE := Color(0.27, 0.32, 0.32)
const HUESO := Color(0.93, 0.9, 0.83)
const SUAVE := Color(0.66, 0.67, 0.62)
## Suministros y lo que está elegido.
const AMARILLO := Color(0.94, 0.73, 0.27)
const COLOR_ALERTA := Color(0.87, 0.3, 0.22)
## Botón que ahora no se puede usar. Sigue respondiendo: al pulsarlo se explica por qué.
const COLOR_IMPEDIDO := Color(1.0, 1.0, 1.0, 0.45)
const COLOR_PREGUNTA := Color(1.6, 0.75, 0.65)
const CORTE := 9
const COLORES_BOTON: Dictionary[StringName, Array] = {
	&"normal": [Color(0.165, 0.198, 0.203), COLOR_BORDE],
	&"hover": [Color(0.235, 0.28, 0.284), Color(0.62, 0.62, 0.55)],
	&"pressed": [Color(0.3, 0.255, 0.14), AMARILLO],
	&"hover_pressed": [Color(0.36, 0.3, 0.16), AMARILLO],
	&"disabled": [Color(0.12, 0.14, 0.14), Color(0.2, 0.23, 0.23)],
}

## El color del ejército que se dirige. Lo ponen el inicio y la partida al abrirse.
static var acento := Color(0.1, 0.52, 0.56)


## Una placa con dos esquinas cortadas.
static func placa(relleno: Color, borde: Color, corte := CORTE, margen := 10) -> StyleBoxFlat:
	var nueva := StyleBoxFlat.new()
	nueva.bg_color = relleno
	nueva.border_color = borde
	nueva.set_border_width_all(1)
	# Con un solo tramo, la esquina redonda queda recta.
	nueva.corner_detail = 1
	nueva.corner_radius_top_left = corte
	nueva.corner_radius_bottom_right = corte
	nueva.set_content_margin_all(margen)
	return nueva


static func fondo_panel() -> StyleBoxFlat:
	var fondo := placa(COLOR_PANEL, COLOR_BORDE, CORTE, 12)
	fondo.border_width_top = 3
	fondo.border_color = acento.lerp(COLOR_BORDE, 0.25)
	return fondo


## Fondo de los menús: tapa del todo lo que hay detrás.
static func fondo_menu() -> StyleBoxFlat:
	var fondo := fondo_panel()
	fondo.bg_color = Color(COLOR_PANEL, 1.0)
	fondo.corner_radius_top_left = 18
	fondo.corner_radius_bottom_right = 18
	fondo.set_content_margin_all(26)
	return fondo


static func fondo_boton(estado: StringName) -> StyleBoxFlat:
	var fondo := placa(COLORES_BOTON[estado][0], COLORES_BOTON[estado][1], 7, 6)
	fondo.content_margin_left = 14
	fondo.content_margin_right = 14
	return fondo


static func boton(texto: String, al_pulsar: Callable) -> Button:
	var nuevo := Button.new()
	nuevo.text = texto
	nuevo.custom_minimum_size.y = 38
	# Con foco, Espacio lo pulsaría en vez de pausar.
	nuevo.focus_mode = Control.FOCUS_NONE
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
		uno.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		uno.set_pressed_no_signal(i == elegida)
		en.add_child(uno)


static func letrero(texto: String, tamano: int, en: Node) -> Label:
	var nuevo := Label.new()
	nuevo.text = texto
	nuevo.add_theme_font_size_override(&"font_size", tamano)
	en.add_child(nuevo)
	return nuevo


## Con letra de estarcido.
static func titulo(texto: String, tamano: int, en: Node) -> Label:
	var nuevo := letrero(texto, tamano, en)
	nuevo.add_theme_font_override(&"font", TITULAR)
	return nuevo


## El nombre de una parte de un panel.
static func seccion(texto: String, en: Node) -> Label:
	var nuevo := letrero(texto, 17, en)
	nuevo.add_theme_font_override(&"font", NEGRITA)
	nuevo.add_theme_color_override(&"font_color", AMARILLO)
	return nuevo


## Un símbolo del tamaño de la letra.
static func simbolo(cual: Texture2D, lado: float, color: Color, en: Node) -> TextureRect:
	var nuevo := TextureRect.new()
	nuevo.texture = cual
	nuevo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	nuevo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	nuevo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	nuevo.custom_minimum_size = Vector2(lado, lado)
	nuevo.modulate = color
	nuevo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	en.add_child(nuevo)
	return nuevo
