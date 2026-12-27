extends Label
## Avisos cortos arriba al centro: el objetivo al empezar y los ataques a la base.

const COLOR_AVISO := Estilo.HUESO
## Más largo que esto, sigue en otro renglón.
const ANCHO := 780.0
const LETRA := 18
const COLOR_ALARMA := Color(1.0, 0.45, 0.35)
const DURACION_OBJETIVO := 14.0
const DURACION_ALARMA := 5.0
const DURACION_AVISO := 4.0
const OBJETIVO := "Destruye el Puesto de Mando enemigo ({camara_base_enemiga}) y defiende el tuyo ({camara_inicio}).\nLos fusileros capturan las banderas, que dan suministros.\nClic en tu Puesto o en un Cuartel para reclutar. {ver_panel}: todos los controles."
const CONQUISTA := "Gana quien junte primero los puntos de la meta. Cada bandera suma; la central, el triple.\nTambién ganas si destruyes el Puesto de Mando enemigo. {camara_base_enemiga}: verlo. {camara_inicio}: el tuyo.\nLas banderas las capturan los fusileros, y además dan suministros. {ver_panel}: todos los controles."
const ZONAS := "Toma las %d zonas del mapa, una por una. Empiezas en la de tu base; las demás están cerradas.\nPrepárate sin prisa y pulsa «Desbloquear siguiente zona», arriba. Elimina a los defensores y aguanta en la bandera.\nPierdes si cae tu Puesto de Mando. {ver_panel}: todos los controles."
const ALARMA := "¡Atacan tu Puesto de Mando!   ({camara_inicio}: ir a verlo)"

var _restante := 0.0
var _fondo := Estilo.placa(Color(Estilo.COLOR_PANEL, 0.88), Estilo.COLOR_BORDE, Estilo.CORTE, 12)
var _es_alarma := false


func _ready() -> void:
	add_theme_stylebox_override(&"normal", _fondo)
	add_theme_font_size_override(&"font_size", LETRA)
	hide()


## Al empezar: qué hay que hacer y contra quién.
func presentar(rival: DatosFaccion, por_puntos: bool, zonas := 0) -> void:
	_mostrar("%s\nEnfrente, %s: %s" % [ZONAS % zonas if zonas else CONQUISTA if por_puntos else OBJETIVO, rival.nombre, rival.descripcion.left(1).to_lower() + rival.descripcion.substr(1).replace("\n", " ")], COLOR_AVISO, DURACION_OBJETIVO)


func actualizar(simulacion: Simulacion, delta: float) -> void:
	var propio := simulacion.nucleo(ControlOrdenes.BANDO)
	if propio and simulacion.tick - propio.atacado_en <= 1:
		_mostrar(ALARMA, COLOR_ALARMA, DURACION_ALARMA)
	_restante -= delta
	visible = _restante > 0.0


## No tapa una alarma que siga en pantalla.
func decir(que: String) -> void:
	if not _es_alarma or _restante <= 0.0:
		_mostrar(que, COLOR_AVISO, DURACION_AVISO)


func _mostrar(que: String, color: Color, segundos: float) -> void:
	text = Acciones.con_teclas(que)
	_es_alarma = que == ALARMA
	_fondo.border_color = COLOR_ALARMA if _es_alarma else Estilo.COLOR_BORDE
	# La placa se ajusta a lo que dice.
	var ancho := minf(get_theme_font(&"font").get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, LETRA).x + 30.0, ANCHO)
	size = Vector2.ZERO
	offset_left = -ancho / 2.0
	offset_right = ancho / 2.0
	offset_bottom = offset_top
	add_theme_color_override(&"font_color", color)
	_restante = segundos
