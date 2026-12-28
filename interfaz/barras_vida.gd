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
## Cuánto dice "Bajo fuego" un edificio propio desde el último golpe.
const TICKS_ALARMA := 4 * Simulacion.TICKS_POR_SEGUNDO
const COLOR_OBRA := Color(0.62, 0.74, 0.8)
const COLOR_DISPUTA := Color(0.85, 0.62, 0.26)
const TAMANO_PUNTO := Vector2(80.0, 8.0)
const COLOR_FONDO := Color(0.035, 0.035, 0.033, 0.85)
const COLOR_SANO := Color(0.52, 0.67, 0.42)
const COLOR_HERIDO := Color(0.84, 0.63, 0.26)
const COLOR_GRAVE := Color(0.8, 0.23, 0.16)
const COLOR_SUPRESION := Color(0.9, 0.74, 0.26)
const COLOR_ESCUDO := Color(0.62, 0.74, 0.8)
const TAMANO_LETRERO := 15
const ALTO_SUPRESION := 3.0
const RADIO_RELOJ := 10.0
## Metros sobre el suelo donde va la señal de un herido.
const ALTO_HERIDO := 1.3
const COLOR_GALON := Color(0.86, 0.7, 0.34)
## Cuánto se ve la barra de quien acaba de ascender.
const TICKS_ASCENSO := 4 * Simulacion.TICKS_POR_SEGUNDO
const ESCUDO: PackedVector2Array = [Vector2(-5, -6), Vector2(5, -6), Vector2(5, 1), Vector2(0, 7), Vector2(-5, 1)]

## Lo que toca dibujar por unidad.
var _barras: Array[Dictionary] = []
## De los heridos propios: {lugar, queda, atencion}.
var _de_heridos: Array[Dictionary] = []
## De los rendidos y prisioneros a la vista: {lugar, color}.
var _de_rendidos: Array[Dictionary] = []
## De edificios dañados o en obra, y de casas y puentes bajo fuego o en reparación: {lugar, vida, avance}.
var _de_edificios: Array[Dictionary] = []
## Gente que queda en cada fortín: {lugar, texto, color}.
var _de_fortines: Array[Dictionary] = []
## De puntos que se están capturando: {lugar, dominio, color}.
var _de_puntos: Array[Dictionary] = []
## De las banderas centrales, en conquista: {lugar, color}.
var _centrales: Array[Dictionary] = []
## De casas y transportes propios ocupados, o a los que apunta el cursor: {lugar, texto, color}.
var _de_casas: Array[Dictionary] = []
## De defensas propias en obra: {lugar, avance}.
var _de_defensas: Array[Dictionary] = []


## "senalada" es la casa o el transporte al que se puede entrar con un clic, o 0.
func actualizar(simulacion: Simulacion, facciones: Array[DatosFaccion], elegidas: Seleccion,
		camara: Camera3D, fraccion: float, senalada := 0, que_hara := "Entrar") -> void:
	_barras.clear()
	for unidad in simulacion.unidades:
		var llena := unidad.vida / unidad.datos.vida
		var recien_ascendido := simulacion.tick < unidad.ascendio_en + TICKS_ASCENSO
		if (llena >= 1.0 and unidad.supresion == 0.0 and not elegidas.contiene(unidad.id)
				and not recien_ascendido) \
				or not VistaUnidades.la_ve_el_jugador(simulacion, unidad):
			continue
		var pies := VistaUnidades.pies_de(simulacion, unidad, fraccion)
		_barras.append({
			lugar = camara.unproject_position(pies + Vector3.UP * (unidad.datos.altura + MARGEN)),
			vida = llena,
			rango = unidad.rango,
			ascenso = recien_ascendido,
			ancho = ANCHO_VEHICULO if unidad.datos.es_vehiculo else ANCHO,
			herido_por_detras = unidad.datos.es_vehiculo and unidad.flanqueada_hasta >= simulacion.tick,
			supresion = unidad.supresion,
			# Caminando no se está a cubierto.
			cobertura = MapaSim.Cobertura.NINGUNA if unidad.camina() or unidad.datos.es_vehiculo
				else simulacion.mapa.mejor_cobertura(Vector2i(unidad.posicion.floor())),
			mantiene = unidad.mantener and unidad.bando == 0,
			callado = unidad.sin_fuego and unidad.bando == 0,
			flanqueada = unidad.flanqueada_hasta >= simulacion.tick,
		})
	for nave in simulacion.aviacion.naves:
		if nave.vida < nave.datos.vida and VistaAire.la_ve_el_jugador(simulacion, nave):
			var va := nave.posicion_anterior.lerp(nave.posicion, fraccion)
			_barras.append({lugar = camara.unproject_position(Vector3(va.x, nave.datos.altura + 2.4, va.y)), vida = maxf(nave.vida, 0.0) / nave.datos.vida,
				rango = 0, ascenso = false, ancho = ANCHO_VEHICULO, herido_por_detras = false, supresion = 0.0,
				cobertura = MapaSim.Cobertura.NINGUNA, mantiene = false, callado = false, flanqueada = false})
	_de_heridos.clear()
	for caido in simulacion.heridos:
		if caido.bando == 0:
			_de_heridos.append({
				lugar = camara.unproject_position(Vector3(caido.posicion.x, ALTO_HERIDO, caido.posicion.y)),
				queda = clampf(float(caido.muere_en - simulacion.tick) / Sanidad.TICKS_DE_VIDA, 0.0, 1.0),
				atencion = float(caido.atencion) / Sanidad.TICKS_DE_ATENCION,
			})
	_de_rendidos.clear()
	for rendido in simulacion.rendidos:
		if rendido.bando == 0 or rendido.captor == 0 or simulacion.es_visible(rendido):
			var va := VistaUnidades.lugar_visible(rendido, fraccion)
			_de_rendidos.append({lugar = camara.unproject_position(Vector3(va.x, rendido.datos.altura + MARGEN, va.y)),
				color = COLOR_FONDO if rendido.captor < 0 else facciones[rendido.captor].color})
	_de_edificios.clear()
	_de_fortines.clear()
	for edificio in simulacion.edificios:
		if Fortines.es_fortin(edificio) and edificio.vida > 0.0 and edificio.terminado() and VistaEdificios.lo_conoce_el_jugador(edificio):
			_anotar_fortin(edificio, facciones, camara)
		if edificio.vida > 0.0 and edificio.vida < edificio.datos.vida \
				and VistaEdificios.lo_conoce_el_jugador(edificio):
			var centro := edificio.centro()
			_de_edificios.append({
				lugar = camara.unproject_position(
					Vector3(centro.x, edificio.datos.altura + 2.0, centro.y)),
				vida = edificio.vida / edificio.datos.vida,
				avance = edificio.avance,
				alarma = edificio.bando == 0 and simulacion.tick - edificio.atacado_en < TICKS_ALARMA,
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
	for puente in simulacion.puentes:
		if simulacion.tick < puente.atacado_en + TICKS_BARRA_CASA or simulacion.tick < puente.reparado_en + TICKS_BARRA_CASA:
			var centro := puente.centro()
			_de_edificios.append({lugar = camara.unproject_position(Vector3(centro.x, 2.5, centro.y)),
				vida = puente.vida / puente.vida_maxima(), avance = 1.0})
	_poner_letreros(simulacion, facciones, camara, senalada if senalada < 0 else 0, que_hara)
	_poner_pasajes(simulacion, facciones[0].color, camara, fraccion, senalada)
	_centrales.clear()
	for i in simulacion.conquista.centrales:
		var central := simulacion.economia.puntos[i]
		_centrales.append({lugar = camara.unproject_position(Vector3(central.lugar.x, 5.4, central.lugar.y)),
			color = Color.WHITE if central.bando == PuntoSuministro.NADIE else facciones[central.bando].color.lightened(0.4)})
	_de_puntos.clear()
	for punto in simulacion.economia.puntos:
		# Solo mientras cambia de manos.
		if punto.disputado or absf(punto.dominio) != (0.0 if punto.bando == PuntoSuministro.NADIE else 1.0):
			_de_puntos.append({
				lugar = camara.unproject_position(Vector3(punto.lugar.x, 4.8, punto.lugar.y)),
				dominio = absf(punto.dominio),
				texto = "En disputa" if punto.disputado else "Capturando" if _lo_toman(simulacion, punto) else "",
				color = COLOR_DISPUTA if punto.disputado
					else facciones[0 if punto.dominio > 0.0 else 1].color,
			})
	_de_defensas.clear()
	for defensa in simulacion.defensas:
		if defensa.bando == 0 and not defensa.terminada():
			_de_defensas.append({avance = defensa.avance(),
				lugar = camara.unproject_position(Vector3(defensa.centro().x, 1.4, defensa.centro().y))})
	queue_redraw()


## Cuántos hay dentro de cada casa y cuántos caben. De las del rival, solo los que se ven.
func _poner_letreros(simulacion: Simulacion, facciones: Array[DatosFaccion], camara: Camera3D, senalada: int, que_hara: String) -> void:
	_de_casas.clear()
	var cuantos: Dictionary[int, int] = {}
	var de_quien: Dictionary[int, int] = {}
	for unidad in simulacion.unidades:
		if unidad.dentro and VistaUnidades.la_ve_el_jugador(simulacion, unidad):
			cuantos[unidad.dentro] = cuantos.get(unidad.dentro, 0) + 1
			de_quien[unidad.dentro] = unidad.bando
	if senalada and not cuantos.has(senalada):
		cuantos[senalada] = 0
	for id in cuantos:
		var casa := simulacion.casa(id)
		var bando: int = de_quien.get(id, 0)
		var texto := "%d/%d" % [cuantos[id], casa.cupo()] if bando == 0 else "%d dentro" % cuantos[id]
		if casa.fortificada():
			texto += "   Fortificada"
		if id == senalada:
			texto += "   " + que_hara if bando == 0 else "   Asaltar"
		_de_casas.append({texto = texto, color = facciones[bando].color.lightened(0.45), lugar = camara.unproject_position(
			Vector3(casa.centro().x, VistaCasas.altura_de(casa.zona) + 1.2, casa.centro().y))})


## Cuántos lleva cada transporte propio y cuántos caben.
func _poner_pasajes(simulacion: Simulacion, color: Color, camara: Camera3D, fraccion: float, senalado: int) -> void:
	for vehiculo in simulacion.unidades:
		if vehiculo.bando != 0 or not Transporte.lleva_tropa(vehiculo.datos):
			continue
		var dentro := Transporte.pasajeros(simulacion, vehiculo).size()
		if dentro or vehiculo.id == senalado:
			_de_casas.append({color = color.lightened(0.45),
				texto = "%d/%d%s" % [dentro, vehiculo.datos.plazas, "   Subir" if vehiculo.id == senalado else ""],
				lugar = camara.unproject_position(VistaUnidades.pies_de(simulacion, vehiculo, fraccion)
					+ Vector3.UP * (vehiculo.datos.altura + 1.6))})


func letreros() -> PackedStringArray:
	return PackedStringArray(_de_casas.map(func(c: Dictionary) -> String: return c.texto))


func heridos_visibles() -> int:
	return _de_heridos.size()


func rendidos_visibles() -> int:
	return _de_rendidos.size()


func galones_visibles() -> int:
	return _barras.filter(func(b: Dictionary) -> bool: return b.rango > 0).size()


func barras_visibles() -> int:
	return _barras.size()


func barras_de_edificios() -> int:
	return _de_edificios.size()


func _anotar_fortin(edificio: Edificio, facciones: Array[DatosFaccion], camara: Camera3D) -> void:
	var centro := edificio.centro()
	var texto := "%s: %d de %d" % [edificio.datos.nombre, Fortines.gente(edificio), edificio.datos.dotacion]
	var color := facciones[edificio.bando].color.lightened(0.4)
	if edificio.bando == ControlOrdenes.BANDO and edificio.eslabon == 0:
		texto += ", aislado"
		color = COLOR_DISPUTA
	if Fortines.esta_vacio(edificio):
		texto = "%s vacío" % edificio.datos.nombre
		color = COLOR_DISPUTA
		if edificio.toma > 0:
			texto = "Ocupando" if edificio.lo_toma == 0 else "Lo ocupa el rival"
	_de_fortines.append({lugar = camara.unproject_position(Vector3(centro.x, edificio.datos.altura + 1.2, centro.y)),
		texto = texto, color = color})


func fortines_rotulados() -> PackedStringArray:
	return PackedStringArray(_de_fortines.map(func(f: Dictionary) -> String: return f.texto))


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
		if barra.rango:
			_galones(esquina + Vector2(ancho / 2.0, -5.0), barra.rango, 2.2 if barra.ascenso else 1.5)
		if barra.mantiene:
			draw_rect(Rect2(esquina + Vector2(ancho + 4.0, -1.0), Vector2(7.0, 7.0)), Color.WHITE)
		if barra.callado:
			# Un círculo tachado: no dispara.
			var centro := esquina + Vector2(ancho + (20.0 if barra.mantiene else 9.0), ALTO / 2.0)
			draw_circle(centro, 6.5, COLOR_FONDO)
			draw_arc(centro, 5.0, 0.0, TAU, 20, COLOR_GRAVE, 1.8, true)
			draw_line(centro - Vector2(3.5, 3.5), centro + Vector2(3.5, 3.5), COLOR_GRAVE, 1.8, true)
		if barra.cobertura:
			_escudo(esquina + Vector2(-9.0, ALTO / 2.0), barra.cobertura, barra.flanqueada)
	for herido in _de_heridos:
		_reloj(herido.lugar, herido.queda, herido.atencion)
	for rendido in _de_rendidos:
		_bandera_blanca(rendido.lugar, rendido.color)
	for barra in _de_edificios:
		var esquina: Vector2 = (barra.lugar - TAMANO_EDIFICIO / 2.0).round()
		_barra(esquina, TAMANO_EDIFICIO, barra.vida)
		if barra.avance < 1.0:
			_llenar(esquina + Vector2(0.0, TAMANO_EDIFICIO.y), Vector2(TAMANO_EDIFICIO.x, 6.0), barra.avance, COLOR_OBRA)
		if barra.get("alarma", false):
			_rotulo(barra.lugar - Vector2(0.0, 12.0), "Bajo fuego", COLOR_GRAVE)
	for fortin in _de_fortines:
		_rotulo(fortin.lugar, fortin.texto, fortin.color)
	var letra := get_theme_default_font()
	for letrero in _de_casas:
		var ancho := letra.get_string_size(letrero.texto, HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANO_LETRERO).x
		var marco := Rect2((letrero.lugar - Vector2(ancho / 2.0 + 8.0, 12.0)).round(), Vector2(ancho + 16.0, 24.0))
		draw_rect(marco, COLOR_FONDO)
		draw_rect(marco, letrero.color, false, 1.5)
		draw_string(letra, marco.position + Vector2(8.0, 17.0), letrero.texto, HORIZONTAL_ALIGNMENT_LEFT, -1,
			TAMANO_LETRERO, letrero.color)
	for barra in _de_defensas:
		_llenar((barra.lugar - TAMANO_PUNTO / 2.0).round(), TAMANO_PUNTO, barra.avance, COLOR_OBRA)
	for barra in _de_puntos:
		_llenar((barra.lugar - TAMANO_PUNTO / 2.0).round(), TAMANO_PUNTO, barra.dominio, barra.color)
		_rotulo(barra.lugar - Vector2(0.0, 10.0), barra.texto, barra.color.lightened(0.35))
	for central in _centrales:
		_rotulo(central.lugar - Vector2(0.0, 18.0), "Central: vale por %d" % (Conquista.POR_BANDERA + Conquista.POR_CENTRAL), central.color)


## Texto con filo, centrado sobre ese punto.
func _rotulo(abajo: Vector2, texto: String, color: Color) -> void:
	var letra := get_theme_default_font()
	var ancho := letra.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANO_LETRERO).x
	var esquina := (abajo - Vector2(ancho / 2.0, 0.0)).round()
	draw_string_outline(letra, esquina, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANO_LETRERO, 6, Color(0, 0, 0, 0.85))
	draw_string(letra, esquina, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANO_LETRERO, color)


## Si hay un propio tomándolo ahora mismo.
static func _lo_toman(simulacion: Simulacion, punto: PuntoSuministro) -> bool:
	return simulacion.unidades.any(func(u: Unidad) -> bool:
		return u.bando == 0 and u.datos.captura and punto.contiene(u.posicion))


## Un galón por ascenso, uno sobre otro. "abajo" es la punta de abajo del primero.
func _galones(abajo: Vector2, cuantos: int, escala: float) -> void:
	for i in cuantos:
		var centro := abajo - Vector2(0.0, i * 5.0 * escala)
		var forma: PackedVector2Array = [centro + Vector2(-6, 0) * escala,
			centro + Vector2(0, -4) * escala, centro + Vector2(6, 0) * escala]
		draw_polyline(forma, Color(COLOR_FONDO, 1.0), 4.6 * escala)
		draw_polyline(forma, COLOR_GALON, 2.4 * escala, true)


## La punta de abajo del asta va en "pie". El borde dice quién lo tomó prisionero.
func _bandera_blanca(pie: Vector2, borde: Color) -> void:
	var tela := Rect2(pie + Vector2(0.0, -22.0), Vector2(18.0, 12.0))
	draw_line(pie, pie + Vector2(0.0, -22.0), COLOR_FONDO, 4.0)
	draw_rect(tela.grow(2.0), Color(borde, 1.0))
	draw_rect(tela, Color.WHITE)
	draw_line(pie, pie + Vector2(0.0, -22.0), Color.WHITE, 1.5)


## Una cruz con el tiempo que le queda alrededor. Al atenderlo se llena de verde.
func _reloj(centro: Vector2, queda: float, atencion: float) -> void:
	draw_circle(centro, RADIO_RELOJ + 2.0, COLOR_FONDO)
	draw_rect(Rect2(centro - Vector2(5.0, 1.5), Vector2(10.0, 3.0)), Color.WHITE)
	draw_rect(Rect2(centro - Vector2(1.5, 5.0), Vector2(3.0, 10.0)), Color.WHITE)
	var color := COLOR_HERIDO if queda > 0.4 else COLOR_GRAVE
	draw_arc(centro, RADIO_RELOJ, -PI / 2.0, -PI / 2.0 + TAU * queda, 24, color, 3.0, true)
	if atencion > 0.0:
		draw_arc(centro, RADIO_RELOJ, -PI / 2.0, -PI / 2.0 + TAU * atencion, 24, COLOR_SANO, 3.0, true)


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
