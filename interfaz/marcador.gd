class_name Marcador
extends Control
## En conquista, arriba al centro: cuánto lleva cada bando, lo que suma y quién va a ganar.

const TAMANO := Vector2(560, 56)
const ALTO_BARRA := 12.0
## Con menos de estos segundos para que gane el rival, se avisa.
const APURO := 60.0

var texto := ""
var _colores: Array[Color] = []
var _tanteo: PackedInt32Array = [0, 0]
var _ritmo: PackedInt32Array = [0, 0]
var _meta := 1
var _fondo := Estilo.placa(Estilo.COLOR_PANEL, Estilo.COLOR_BORDE)


func preparar(facciones: Array[DatosFaccion]) -> void:
	for faccion in facciones:
		_colores.append(faccion.color.lightened(0.3))
	set_anchors_preset(PRESET_CENTER_TOP)
	custom_minimum_size = TAMANO
	offset_left = -TAMANO.x / 2.0
	offset_right = TAMANO.x / 2.0
	offset_top = 8.0
	offset_bottom = 8.0 + TAMANO.y


func actualizar(simulacion: Simulacion) -> void:
	var conquista := simulacion.conquista
	visible = conquista.activa
	if not visible:
		return
	var ritmo: PackedInt32Array = [conquista.ritmo(simulacion, 0), conquista.ritmo(simulacion, 1)]
	if _tanteo == conquista.tanteo and _ritmo == ritmo and not texto.is_empty():
		return
	_tanteo = conquista.tanteo.duplicate()
	_ritmo = ritmo
	_meta = conquista.meta
	var mio := conquista.le_falta(simulacion, 0)
	var suyo := conquista.le_falta(simulacion, 1)
	texto = "Desempate: gana quien se adelante" if conquista.desempate() \
		else "Captura banderas para sumar" if mio == INF and suyo == INF \
		else "Ganas en %s" % reloj(mio) if mio < suyo \
		else "El enemigo gana en %s" % reloj(suyo) if suyo < mio else "Van parejos"
	queue_redraw()


static func reloj(segundos: float) -> String:
	return "%d:%02d" % [int(segundos) / 60, int(segundos) % 60]


func _draw() -> void:
	draw_style_box(_fondo, Rect2(Vector2.ZERO, TAMANO))
	var medio := TAMANO.x / 2.0
	var largo := medio - 14.0
	for bando in 2:
		# Las dos crecen hacia el centro: gana la que lo toque.
		var parte := minf(float(_tanteo[bando]) / _meta, 1.0)
		var desde := 10.0 if bando == 0 else TAMANO.x - 10.0 - largo
		draw_rect(Rect2(desde, 34.0, largo, ALTO_BARRA), Color(1, 1, 1, 0.12))
		draw_rect(Rect2(desde if bando == 0 else desde + largo * (1.0 - parte), 34.0, largo * parte, ALTO_BARRA), _colores[bando])
	var letra := get_theme_default_font()
	draw_string(Estilo.NEGRITA, Vector2(12, 25), "%d   +%d" % [_tanteo[0], _ritmo[0]], HORIZONTAL_ALIGNMENT_LEFT, 150, 19, _colores[0])
	draw_string(Estilo.NEGRITA, Vector2(TAMANO.x - 162, 25), "+%d   %d" % [_ritmo[1], _tanteo[1]], HORIZONTAL_ALIGNMENT_RIGHT, 150, 19, _colores[1])
	draw_string(letra, Vector2(110, 24), "%s   (meta %d)" % [texto, _meta], HORIZONTAL_ALIGNMENT_CENTER, TAMANO.x - 220, 15, Estilo.HUESO)
