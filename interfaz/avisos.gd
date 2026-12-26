extends Label
## Avisos cortos arriba al centro: el objetivo al empezar y los ataques a la base.

const COLOR_AVISO := Color.WHITE
const COLOR_ALARMA := Color(1.0, 0.45, 0.35)
const DURACION_OBJETIVO := 14.0
const DURACION_ALARMA := 5.0
const DURACION_AVISO := 4.0
const OBJETIVO := "Destruye el Puesto de Mando enemigo y defiende el tuyo.\nPara verlos: Fin, el suyo. Inicio, el tuyo.\nLos fusileros capturan las banderas, que dan suministros.\nClic en tu Puesto o en un Cuartel para reclutar."
const ALARMA := "¡Atacan tu Puesto de Mando!   (Inicio: ir a verlo)"

var _restante := 0.0


## Al empezar: qué hay que hacer y contra quién.
func presentar(rival: DatosFaccion) -> void:
	_mostrar("%s\n\nEnfrente, el %s\n%s" % [OBJETIVO, rival.nombre, rival.descripcion], COLOR_AVISO, DURACION_OBJETIVO)


func actualizar(simulacion: Simulacion, delta: float) -> void:
	var propio := simulacion.nucleo(ControlOrdenes.BANDO)
	if propio and simulacion.tick - propio.atacado_en <= 1:
		_mostrar(ALARMA, COLOR_ALARMA, DURACION_ALARMA)
	_restante -= delta
	visible = _restante > 0.0


## No tapa una alarma que siga en pantalla.
func decir(que: String) -> void:
	if text != ALARMA or _restante <= 0.0:
		_mostrar(que, COLOR_AVISO, DURACION_AVISO)


func _mostrar(que: String, color: Color, segundos: float) -> void:
	text = que
	add_theme_color_override(&"font_color", color)
	_restante = segundos
