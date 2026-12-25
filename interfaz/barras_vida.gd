extends Control
## Sobre cada soldado: vida, supresión y si está a cubierto. Solo aparece en
## quien está herido, seleccionado o bajo fuego.

const ANCHO := 34.0
const ALTO := 5.0
const ALTURA := 2.15
## La barra de los edificios, más larga y alta que la de un soldado.
const TAMANO_EDIFICIO := Vector2(110.0, 9.0)
const COLOR_FONDO := Color(0.03, 0.04, 0.04, 0.85)
const COLOR_SANO := Color(0.42, 0.86, 0.45)
const COLOR_HERIDO := Color(0.95, 0.75, 0.25)
const COLOR_GRAVE := Color(0.95, 0.32, 0.25)
const COLOR_SUPRESION := Color(1.0, 0.85, 0.2)
const COLOR_ESCUDO := Color(0.6, 0.85, 1.0)
const ALTO_SUPRESION := 3.0
const ESCUDO: PackedVector2Array = [Vector2(-5, -6), Vector2(5, -6), Vector2(5, 1), Vector2(0, 7), Vector2(-5, 1)]

## Lo que toca dibujar: {lugar, vida, supresion, cobertura, flanqueada}.
var _barras: Array[Dictionary] = []
## De los edificios dañados: {lugar, vida}.
var _de_edificios: Array[Dictionary] = []


func actualizar(simulacion: Simulacion, elegidas: Seleccion, camara: Camera3D, fraccion: float) -> void:
	_barras.clear()
	for unidad in simulacion.unidades:
		var llena := unidad.vida / unidad.datos.vida
		if (llena >= 1.0 and unidad.supresion == 0.0 and not elegidas.contiene(unidad.id)) \
				or not VistaUnidades.la_ve_el_jugador(simulacion, unidad):
			continue
		var lugar := VistaUnidades.lugar_visible(unidad, fraccion)
		_barras.append({
			lugar = camara.unproject_position(Vector3(lugar.x, ALTURA, lugar.y)),
			vida = llena,
			supresion = unidad.supresion,
			# Caminando no se está a cubierto.
			cobertura = MapaSim.Cobertura.NINGUNA if unidad.camina()
				else simulacion.mapa.mejor_cobertura(Vector2i(unidad.posicion.floor())),
			mantiene = unidad.mantener and unidad.bando == 0,
			flanqueada = unidad.flanqueada_hasta >= simulacion.tick,
		})
	_de_edificios.clear()
	for edificio in simulacion.edificios:
		if edificio.vida > 0.0 and edificio.vida < edificio.datos.vida:
			var centro := edificio.centro()
			_de_edificios.append({
				lugar = camara.unproject_position(
					Vector3(centro.x, edificio.datos.altura + 2.0, centro.y)),
				vida = edificio.vida / edificio.datos.vida,
			})
	queue_redraw()


func barras_visibles() -> int:
	return _barras.size()


func barras_de_edificios() -> int:
	return _de_edificios.size()


func escudos_visibles() -> int:
	return _barras.filter(func(b: Dictionary) -> bool: return b.cobertura > 0).size()


func _draw() -> void:
	for barra in _barras:
		var llena: float = barra.vida
		var esquina: Vector2 = (barra.lugar - Vector2(ANCHO / 2.0, ALTO)).round()
		_barra(esquina, Vector2(ANCHO, ALTO), llena)
		if barra.supresion > 0.0:
			var abajo := esquina + Vector2(0.0, ALTO)
			draw_rect(Rect2(abajo, Vector2(ANCHO, ALTO_SUPRESION)), COLOR_FONDO)
			draw_rect(Rect2(abajo + Vector2(1.0, 0.0),
				Vector2((ANCHO - 2.0) * barra.supresion, ALTO_SUPRESION - 1.0)), COLOR_SUPRESION)
		if barra.mantiene:
			draw_rect(Rect2(esquina + Vector2(ANCHO + 4.0, -1.0), Vector2(7.0, 7.0)), Color.WHITE)
		if barra.cobertura:
			_escudo(esquina + Vector2(-9.0, ALTO / 2.0), barra.cobertura, barra.flanqueada)


	for barra in _de_edificios:
		_barra((barra.lugar - TAMANO_EDIFICIO / 2.0).round(), TAMANO_EDIFICIO, barra.vida)


func _barra(esquina: Vector2, tamano: Vector2, llena: float) -> void:
	var color := COLOR_SANO if llena > 0.6 else COLOR_HERIDO if llena > 0.3 else COLOR_GRAVE
	draw_rect(Rect2(esquina, tamano), COLOR_FONDO)
	draw_rect(Rect2(esquina + Vector2.ONE, Vector2((tamano.x - 2.0) * llena, tamano.y - 2.0)), color)


## Lleno para cobertura alta y medio lleno para la baja.
func _escudo(centro: Vector2, cobertura: MapaSim.Cobertura, flanqueada: bool) -> void:
	var color := COLOR_GRAVE if flanqueada else COLOR_ESCUDO
	var forma := Transform2D(0.0, centro) * ESCUDO
	draw_colored_polygon(forma, COLOR_FONDO)
	if cobertura == MapaSim.Cobertura.ALTA:
		draw_colored_polygon(forma, color)
	else:
		draw_colored_polygon(Transform2D(0.0, centro) * PackedVector2Array(
			[Vector2(-5, 0), Vector2(5, 0), Vector2(5, 1), Vector2(0, 7), Vector2(-5, 1)]), color)
	forma.append(forma[0])
	draw_polyline(forma, color, 1.5)
