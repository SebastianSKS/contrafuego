class_name Estilo
## Aspecto común de los paneles y botones del juego.

const COLOR_PANEL := Color(0.05, 0.07, 0.08, 0.78)
## Botón que ahora no se puede usar. Sigue respondiendo: al pulsarlo se explica por qué.
const COLOR_IMPEDIDO := Color(1.0, 1.0, 1.0, 0.5)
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
	return OS.get_keycode_string(Acciones.TECLAS[accion])
