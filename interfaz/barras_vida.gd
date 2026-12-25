extends Control
## Sobre cada soldado: vida, supresión y si está a cubierto. Solo aparece en
## quien está herido, seleccionado o bajo fuego.

const ANCHO := 34.0
const ALTO := 5.0
## Metros sobre la cabeza.
const MARGEN := 0.4
const ANCHO_VEHICULO := 64.0
## La barra de los edificios, más larga y alta que la de un soldado.
const TAMANO_EDIFICIO := Vector2(110.0, 9.0)
## Cuánto se ve la barra de una casa desde el último golpe.
const TICKS_BARRA_CASA := 8 * Simulacion.TICKS_POR_SEGUNDO
const COLOR_OBRA := Color(0.55, 0.8, 1.0)
const COLOR_DISPUTA := Color(1.0, 0.72, 0.25)
const TAMANO_PUNTO := Vector2(80.0, 8.0)
const COLOR_FONDO := Color(0.03, 0.04, 0.04, 0.85)
const COLOR_SANO := Color(0.42, 0.86, 0.45)
const COLOR_HERIDO := Color(0.95, 0.75, 0.25)
const COLOR_GRAVE := Color(0.95, 0.32, 0.25)
const COLOR_SUPRESION := Color(1.0, 0.85, 0.2)
const COLOR_ESCUDO := Color(0.6, 0.85, 1.0)
const ALTO_SUPRESION := 3.0
const ESCUDO: PackedVector2Array = [Vector2(-5, -6), Vector2(5, -6), Vector2(5, 1), Vector2(0, 7), Vector2(-5, 1)]

## Lo que toca dibujar por unidad.
var _barras: Array[Dictionary] = []
## De edificios dañados o en obra y de casas bajo fuego: {lugar, vida, avance}.
var _de_edificios: Array[Dictionary] = []
## De puntos que se están capturando: {lugar, dominio, color}.
var _de_puntos: Array[Dictionary] = []


func actualizar(simulacion: Simulacion, facciones: Array[DatosFaccion], elegidas: Seleccion,
		camara: Camera3D, fraccion: float) -> void:
	_barras.clear()
	for unidad in simulacion.unidades:
		var llena := unidad.vida / unidad.datos.vida
		if (llena >= 1.0 and unidad.supresion == 0.0 and not elegidas.contiene(unidad.id)) \
				or not VistaUnidades.la_ve_el_jugador(simulacion, unidad):
			continue
		var lugar := VistaUnidades.lugar_visible(unidad, fraccion)
		_barras.append({
			lugar = camara.unproject_position(Vector3(lugar.x, unidad.datos.altura + MARGEN, lugar.y)),
			vida = llena,
			ancho = ANCHO_VEHICULO if unidad.datos.es_vehiculo else ANCHO,
			herido_por_detras = unidad.datos.es_vehiculo and unidad.flanqueada_hasta >= simulacion.tick,
			supresion = unidad.supresion,
			# Caminando no se está a cubierto.
			cobertura = MapaSim.Cobertura.NINGUNA if unidad.camina() or unidad.datos.es_vehiculo
				else simulacion.mapa.mejor_cobertura(Vector2i(unidad.posicion.floor())),
			mantiene = unidad.mantener and unidad.bando == 0,
			flanqueada = unidad.flanqueada_hasta >= simulacion.tick,
		})
	_de_edificios.clear()
	for edificio in simulacion.edificios:
		if edificio.vida > 0.0 and edificio.vida < edificio.datos.vida \
				and VistaEdificios.lo_conoce_el_jugador(edificio):
			var centro := edificio.centro()
			_de_edificios.append({
				lugar = camara.unproject_position(
					Vector3(centro.x, edificio.datos.altura + 2.0, centro.y)),
				vida = edificio.vida / edificio.datos.vida,
				avance = edificio.avance,
			})
	for casa in simulacion.casas:
		if casa.vida > 0.0 and simulacion.tick < casa.atacado_en + TICKS_BARRA_CASA:
			var centro := casa.centro()
			_de_edificios.append({
				lugar = camara.unproject_position(
					Vector3(centro.x, VistaCasas.altura_de(casa.zona) + 2.0, centro.y)),
				vida = casa.vida / casa.vida_maxima(),
				avance = 1.0,
			})
	_de_puntos.clear()
	for punto in simulacion.economia.puntos:
		# Solo mientras cambia de manos.
		if punto.disputado or absf(punto.dominio) != (0.0 if punto.bando == PuntoSuministro.NADIE else 1.0):
			_de_puntos.append({
				lugar = camara.unproject_position(Vector3(punto.lugar.x, 4.8, punto.lugar.y)),
				dominio = absf(punto.dominio),
				color = COLOR_DISPUTA if punto.disputado
					else facciones[0 if punto.dominio > 0.0 else 1].color,
			})
	queue_redraw()


func barras_visibles() -> int:
	return _barras.size()


func barras_de_edificios() -> int:
	return _de_edificios.size()


func barras_de_puntos() -> int:
	return _de_puntos.size()


func escudos_visibles() -> int:
	return _barras.filter(func(b: Dictionary) -> bool: return b.cobertura > 0).size()


func _draw() -> void:
	for barra in _barras:
		var llena: float = barra.vida
		var ancho: float = barra.ancho
		var esquina: Vector2 = (barra.lugar - Vector2(ancho / 2.0, ALTO)).round()
		_barra(esquina, Vector2(ancho, ALTO), llena)
		if barra.supresion > 0.0:
			var abajo := esquina + Vector2(0.0, ALTO)
			draw_rect(Rect2(abajo, Vector2(ancho, ALTO_SUPRESION)), COLOR_FONDO)
			draw_rect(Rect2(abajo + Vector2(1.0, 0.0),
				Vector2((ancho - 2.0) * barra.supresion, ALTO_SUPRESION - 1.0)), COLOR_SUPRESION)
		if barra.herido_por_detras:
			draw_rect(Rect2(esquina, Vector2(ancho, ALTO)).grow(2.0), COLOR_GRAVE, false, 2.0)
		if barra.mantiene:
			draw_rect(Rect2(esquina + Vector2(ancho + 4.0, -1.0), Vector2(7.0, 7.0)), Color.WHITE)
		if barra.cobertura:
			_escudo(esquina + Vector2(-9.0, ALTO / 2.0), barra.cobertura, barra.flanqueada)


	for barra in _de_edificios:
		var esquina: Vector2 = (barra.lugar - TAMANO_EDIFICIO / 2.0).round()
		_barra(esquina, TAMANO_EDIFICIO, barra.vida)
		if barra.avance < 1.0:
			_llenar(esquina + Vector2(0.0, TAMANO_EDIFICIO.y), Vector2(TAMANO_EDIFICIO.x, 6.0), barra.avance, COLOR_OBRA)
	for barra in _de_puntos:
		_llenar((barra.lugar - TAMANO_PUNTO / 2.0).round(), TAMANO_PUNTO, barra.dominio, barra.color)


func _barra(esquina: Vector2, tamano: Vector2, llena: float) -> void:
	_llenar(esquina, tamano, llena,
		COLOR_SANO if llena > 0.6 else COLOR_HERIDO if llena > 0.3 else COLOR_GRAVE)


func _llenar(esquina: Vector2, tamano: Vector2, llena: float, color: Color) -> void:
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
