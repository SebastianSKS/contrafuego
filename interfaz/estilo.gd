class_name Estilo
## Aspecto común de los paneles y botones. En la partida: placas lisas casi negras, sin brillo ni
## adorno; el color se guarda para lo que hay que atender. En los menús: papel sucio, tinta y sello,
## sobre la foto de la portada. Los dos temas (tema.tres y papel.tres) salen de
## herramientas/interfaz/tema.gd, y las texturas, de herramientas/interfaz/papel.py.

const TITULAR := preload("res://arte/letra/SairaStencilOne-Regular.ttf")
const NEGRITA := preload("res://arte/letra/SairaSemiCondensed-Bold.ttf")

const TEMA_PAPEL := "res://interfaz/papel.tres"
const TINTA := Color(0.09, 0.085, 0.08)
const TINTA_SUAVE := Color(0.25, 0.23, 0.205)
const SELLO := Color(0.41, 0.07, 0.06)
const COLOR_PANEL := Color(0.05, 0.051, 0.049, 0.92)
const COLOR_CASILLA := Color(0.112, 0.114, 0.109)
const COLOR_BORDE := Color(0.235, 0.236, 0.222)
const HUESO := Color(0.865, 0.845, 0.785)
const SUAVE := Color(0.6, 0.59, 0.55)
## Suministros y lo que está elegido.
const AMARILLO := Color(0.82, 0.645, 0.31)
const COLOR_ALERTA := Color(0.79, 0.25, 0.18)
## Botón que ahora no se puede usar. Sigue respondiendo: al pulsarlo se explica por qué.
const COLOR_IMPEDIDO := Color(1.0, 1.0, 1.0, 0.45)
const COLOR_PREGUNTA := Color(1.6, 0.75, 0.65)
const CORTE := 0
const COLORES_BOTON: Dictionary[StringName, Array] = {
	&"normal": [Color(0.132, 0.134, 0.128), COLOR_BORDE],
	&"hover": [Color(0.2, 0.2, 0.188), Color(0.52, 0.505, 0.45)],
	&"pressed": [Color(0.235, 0.195, 0.115), AMARILLO],
	&"hover_pressed": [Color(0.285, 0.235, 0.135), AMARILLO],
	&"disabled": [Color(0.09, 0.091, 0.087), Color(0.165, 0.166, 0.157)],
}

## El color del ejército que se dirige. Lo ponen el inicio y la partida al abrirse.
static var acento := Color(0.17, 0.4, 0.45)


## Una placa lisa. Con "corte", dos esquinas salen en diagonal.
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
	fondo.border_width_top = 2
	fondo.border_color = acento.lerp(COLOR_BORDE, 0.55)
	return fondo


## Vuelve de papel ese panel y todo lo que lleva dentro.
static func de_papel(panel: Control) -> void:
	panel.theme = load(TEMA_PAPEL)


## Un recorte de papel que crece sin deformar la orilla: "normal", "encima", "elegido"...
static func ficha(cual: String) -> StyleBoxTexture:
	var nueva := StyleBoxTexture.new()
	nueva.texture = load("res://arte/interfaz/ficha_%s.png" % cual)
	nueva.set_texture_margin_all(12)
	nueva.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	nueva.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	nueva.set_content_margin_all(6)
	nueva.content_margin_left = 14
	nueva.content_margin_right = 14
	return nueva


static func fondo_boton(estado: StringName) -> StyleBoxFlat:
	var fondo := placa(COLORES_BOTON[estado][0], COLORES_BOTON[estado][1], CORTE, 6)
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


## Estas tres cambian el color solo si es otro. Volver a poner el mismo obliga a acomodar todo el
## panel, y se llaman en cada cuadro: así, el de la radio costaba 8 FPS.
static func entintar(letra: Label, color: Color) -> void:
	if letra.get_theme_color(&"font_color") != color:
		letra.add_theme_color_override(&"font_color", color)


static func rellenar(caja: StyleBoxFlat, color: Color) -> void:
	if caja.bg_color != color:
		caja.bg_color = color


static func orillar(caja: StyleBoxFlat, color: Color) -> void:
	if caja.border_color != color:
		caja.border_color = color


## El nombre de una parte de un panel.
static func seccion(texto: String, en: Node) -> Label:
	var nuevo := letrero(texto, 17, en)
	nuevo.add_theme_font_override(&"font", NEGRITA)
	nuevo.theme_type_variation = &"Seccion"
	return nuevo


## Lo que acompaña y no urge leer.
static func nota(texto: String, tamano: int, en: Node) -> Label:
	var nueva := letrero(texto, tamano, en)
	nueva.theme_type_variation = &"Nota"
	return nueva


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
