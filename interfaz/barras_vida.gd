extends Control
## Barra de vida sobre quien está herido o seleccionado.

const ANCHO := 34.0
const ALTO := 5.0
const ALTURA := 2.15
const COLOR_FONDO := Color(0.03, 0.04, 0.04, 0.85)
const COLOR_SANO := Color(0.42, 0.86, 0.45)
const COLOR_HERIDO := Color(0.95, 0.75, 0.25)
const COLOR_GRAVE := Color(0.95, 0.32, 0.25)

## Lo que toca dibujar: [posición en pantalla, fracción de vida].
var _barras: Array[Array] = []


func actualizar(simulacion: Simulacion, elegidas: Seleccion, camara: Camera3D, fraccion: float) -> void:
	_barras.clear()
	for unidad in simulacion.unidades:
		var llena := unidad.vida / unidad.datos.vida
		if (llena >= 1.0 and not elegidas.contiene(unidad.id)) \
				or not VistaUnidades.la_ve_el_jugador(simulacion, unidad):
			continue
		var lugar := VistaUnidades.lugar_visible(unidad, fraccion)
		_barras.append([camara.unproject_position(Vector3(lugar.x, ALTURA, lugar.y)), llena])
	queue_redraw()


func barras_visibles() -> int:
	return _barras.size()


func _draw() -> void:
	for barra in _barras:
		var llena: float = barra[1]
		var esquina: Vector2 = (barra[0] - Vector2(ANCHO / 2.0, ALTO)).round()
		var color := COLOR_SANO if llena > 0.6 else COLOR_HERIDO if llena > 0.3 else COLOR_GRAVE
		draw_rect(Rect2(esquina, Vector2(ANCHO, ALTO)), COLOR_FONDO)
		draw_rect(Rect2(esquina + Vector2.ONE, Vector2((ANCHO - 2.0) * llena, ALTO - 2.0)), color)
