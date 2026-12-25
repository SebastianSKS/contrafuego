class_name Movimiento
extends RefCounted
## Lleva a las unidades por su ruta sin que se encimen ni atraviesen muros.
##
## En cada tick: 1) cada una intenta avanzar, desviándose de quien tenga delante;
## 2) las que quedaron encimadas se empujan. Quien está quieto cede el paso y
## luego regresa a su puesto. Quien no avanza recalcula y se va apretando
## contra sus aliados hasta pasar: la orden siempre se cumple.

## Rutas que se enderezan por tick. Repartirlas evita congelar el juego.
const ENDEREZAR_POR_TICK := 6
## Distancia desde la que se esquiva a otra unidad.
const DISTANCIA_ESQUIVE := 1.5
const FUERZA_ESQUIVE := 0.9
const VUELTAS_DE_EMPUJE := 2
const EMPUJE_MAXIMO := 0.12
## Desde aquí se considera que ya pasó por un punto intermedio.
const CERCA := 1.6
const TICKS_REVISION := Simulacion.TICKS_POR_SEGUNDO
## Metros por segundo que debe acercarse para no contar como atascada.
const AVANCE_MINIMO := 0.3
## Segundos sin avanzar antes de apretarse. Hacer fila no es estar atascado.
const PACIENCIA := 5
const TAMANO_CASILLA := 1.5
## A esta distancia de un destino ocupado por otro ya se puede dar por llegado.
const LUGAR_OCUPADO := 1.5
## Metros que puede correrse, para acomodarse, quien se detuvo pegado a otros.
const ACOMODO_MAXIMO := 1.0

var _rutas: BuscadorRutas
var _vecindad: Dictionary[Vector2i, Array] = {}
var _listas: Dictionary[Vector2i, Array] = {}


func _init(rutas: BuscadorRutas) -> void:
	_rutas = rutas


func ir_a(unidad: Unidad, destino: Vector2) -> void:
	unidad.ruta = _rutas.ruta(unidad.posicion, destino)
	unidad.ruta_por_enderezar = unidad.ruta.size() > 1
	unidad.puesto = destino if unidad.se_mueve() else unidad.posicion
	unidad.puesto_flexible = false
	unidad.atasco = 0
	unidad.faltaba = INF


func detener(unidad: Unidad) -> void:
	unidad.ruta.clear()
	unidad.puesto = unidad.posicion
	unidad.puesto_flexible = true
	unidad.atasco = 0


func avanzar(unidades: Array[Unidad], tick: int) -> void:
	_enderezar_algunas(unidades)
	_ubicar(unidades)
	for unidad in unidades:
		unidad.posicion_anterior = unidad.posicion
	for unidad in unidades:
		if (tick + unidad.id) % TICKS_REVISION == 0:
			_revisar_atasco(unidad)
		if unidad.camina():
			_caminar(unidad)
		elif not unidad.se_mueve():
			_volver_al_puesto(unidad)
	for vuelta in VUELTAS_DE_EMPUJE:
		_ubicar(unidades)
		for unidad in unidades:
			_empujar_vecinas(unidad)


func _enderezar_algunas(unidades: Array[Unidad]) -> void:
	var hechas := 0
	for unidad in unidades:
		if unidad.ruta_por_enderezar:
			unidad.ruta_por_enderezar = false
			unidad.ruta = _rutas.enderezar(unidad.posicion, unidad.ruta)
			hechas += 1
			if hechas == ENDEREZAR_POR_TICK:
				return


func _caminar(unidad: Unidad) -> void:
	var paso := unidad.velocidad() * Simulacion.DURACION_TICK
	# En grupo nadie pisa justo la esquina: basta con ver ya el punto que sigue.
	while unidad.ruta.size() > 1 and (unidad.posicion.distance_to(unidad.ruta[0]) < 0.05
			or (unidad.posicion.distance_to(unidad.ruta[0]) < CERCA
			and _rutas.paso_libre(unidad.posicion, unidad.ruta[1]))):
		unidad.ruta.remove_at(0)
	var tramo := unidad.ruta[0] - unidad.posicion
	var largo := tramo.length()
	if largo <= paso:
		if unidad.ruta.size() == 1:
			_llegar(unidad)
		else:
			unidad.posicion = unidad.ruta[0]
			unidad.ruta.remove_at(0)
		return
	var directo := tramo / largo
	var vecinas := _cercanas(unidad.posicion)
	unidad.mirando = _esquivar(unidad, directo, vecinas) if largo > 0.6 else directo
	_desplazar(unidad, unidad.mirando * minf(paso, _espacio_delante(unidad, vecinas)))


func _llegar(unidad: Unidad) -> void:
	unidad.posicion = unidad.ruta[0]
	unidad.puesto = unidad.posicion
	unidad.ruta.clear()
	unidad.atasco = 0


func _volver_al_puesto(unidad: Unidad) -> void:
	var tramo := unidad.puesto - unidad.posicion
	var largo := tramo.length()
	if largo < 0.01:
		return
	var paso := unidad.velocidad() * 0.5 * Simulacion.DURACION_TICK
	if largo <= paso:
		_desplazar(unidad, tramo)
		return
	var directo := tramo / largo
	# Dos que regresan de frente se rodean en vez de empujarse para siempre.
	_desplazar(unidad, paso * (directo if largo < 0.6
		else _esquivar(unidad, directo, _cercanas(unidad.posicion))))


## Metros que puede avanzar sin meterse en la espalda de quien va delante.
func _espacio_delante(unidad: Unidad, vecinas: Array[Unidad]) -> float:
	var espacio := INF
	for otra in vecinas:
		# Solo frena la fila que va en el mismo sentido; a los demás se les empuja.
		if otra == unidad or not otra.camina() or otra.mirando.dot(unidad.mirando) < 0.3:
			continue
		var hacia := otra.posicion - unidad.posicion
		var distancia := hacia.length()
		if hacia.dot(unidad.mirando) > distancia * 0.8:
			espacio = minf(espacio, maxf(distancia - _radio(unidad) - _radio(otra), 0.0))
	return espacio


## Se abre hacia un lado cuando hay alguien delante. De frente, cada quien
## se abre a su derecha, como en una banqueta, y así no chocan.
func _esquivar(unidad: Unidad, directo: Vector2, vecinas: Array[Unidad]) -> Vector2:
	if unidad.atasco > PACIENCIA:
		return directo
	var lateral := 0.0
	var derecha := Vector2(-directo.y, directo.x)
	for otra in vecinas:
		if otra == unidad:
			continue
		var hacia := otra.posicion_anterior - unidad.posicion
		var distancia := hacia.length()
		if distancia > DISTANCIA_ESQUIVE or hacia.dot(directo) < distancia * 0.3:
			continue
		var viene_de_frente := otra.camina() and otra.mirando.dot(directo) < -0.3
		if otra.camina() and not viene_de_frente and otra.datos.velocidad >= unidad.datos.velocidad:
			continue
		var de_lado := hacia.dot(derecha)
		var hacia_donde := 1.0 if viene_de_frente or absf(de_lado) < 0.05 else -signf(de_lado)
		lateral += hacia_donde * (1.0 - distancia / DISTANCIA_ESQUIVE)
	if lateral == 0.0:
		return directo
	var desvio := (directo + derecha * clampf(lateral * 2.0, -1.0, 1.0) * FUERZA_ESQUIVE).normalized()
	# Esquivar contra un muro es quedarse ahí para siempre: mejor empujar de frente.
	return desvio if _rutas.cabe(unidad.posicion + desvio * unidad.datos.radio * 2.0) else directo


func _empujar_vecinas(unidad: Unidad) -> void:
	for otra in _cercanas(unidad.posicion):
		# Cada pareja se atiende una sola vez.
		if otra.id <= unidad.id:
			continue
		var separacion := otra.posicion - unidad.posicion
		var minima := _radio(unidad) + _radio(otra)
		var distancia := separacion.length()
		if distancia >= minima:
			continue
		# Justo encima una de otra: cualquier dirección sirve, pero siempre la misma.
		var hacia := separacion / distancia if distancia > 0.001 else Vector2.from_angle(unidad.id)
		var empuje := hacia * minf((minima - distancia) / 2.0, EMPUJE_MAXIMO)
		_desplazar(unidad, -empuje)
		_desplazar(otra, empuje)
		if not unidad.se_mueve() and not otra.se_mueve():
			for quieta: Unidad in [unidad, otra]:
				if quieta.puesto_flexible \
						and quieta.posicion.distance_to(quieta.ancla) < ACOMODO_MAXIMO:
					quieta.puesto = quieta.posicion


## Mueve hasta donde los muros lo permitan, resbalando a lo largo de ellos.
func _desplazar(unidad: Unidad, paso: Vector2) -> void:
	for intento: Vector2 in [paso, Vector2(paso.x, 0.0), Vector2(0.0, paso.y)]:
		if _rutas.cabe(unidad.posicion + intento):
			unidad.posicion += intento
			return


func _revisar_atasco(unidad: Unidad) -> void:
	if unidad.plantada:
		unidad.faltaba = INF
		return
	if not unidad.se_mueve():
		# La empujaron detrás de un muro: vuelve caminando.
		if not _rutas.paso_libre(unidad.posicion, unidad.puesto):
			ir_a(unidad, unidad.puesto)
			return
		var lejos := unidad.posicion.distance_to(unidad.puesto)
		unidad.atasco = 0 if lejos < 0.05 or unidad.faltaba - lejos >= AVANCE_MINIMO \
			else unidad.atasco + 1
		unidad.faltaba = lejos
		return
	var falta := unidad.posicion.distance_to(unidad.ruta[0])
	for i in range(1, unidad.ruta.size()):
		falta += unidad.ruta[i - 1].distance_to(unidad.ruta[i])
	if unidad.faltaba - falta >= AVANCE_MINIMO:
		unidad.atasco = maxi(unidad.atasco - 1, 0)
	else:
		unidad.atasco += 1
	if falta < LUGAR_OCUPADO and unidad.atasco > PACIENCIA + 3:
		# Alguien se detuvo justo en su lugar y no cede: llega al lado.
		unidad.ruta.clear()
		unidad.puesto = unidad.posicion
		unidad.puesto_flexible = true
		unidad.atasco = 0
		return
	var perdida := not _rutas.paso_libre(unidad.posicion, unidad.ruta[0])
	if perdida or unidad.atasco > 1:
		var atasco := unidad.atasco
		ir_a(unidad, unidad.ruta[-1])
		unidad.atasco = atasco
	unidad.faltaba = falta


## Una unidad atascada ocupa cada vez menos, hasta poder colarse.
func _radio(unidad: Unidad) -> float:
	return unidad.datos.radio * maxf(1.0 - 0.2 * maxi(unidad.atasco - PACIENCIA, 0), 0.3)


func _ubicar(unidades: Array[Unidad]) -> void:
	_vecindad.clear()
	_listas.clear()
	for unidad in unidades:
		var casilla := Vector2i((unidad.posicion / TAMANO_CASILLA).floor())
		if _vecindad.has(casilla):
			_vecindad[casilla].append(unidad)
		else:
			_vecindad[casilla] = [unidad]


## Las unidades de la casilla de "punto" y de las ocho de alrededor. No modificar
## la lista: se comparte entre todas las que están en la misma casilla.
func _cercanas(punto: Vector2) -> Array[Unidad]:
	var centro := Vector2i((punto / TAMANO_CASILLA).floor())
	if _listas.has(centro):
		return _listas[centro]
	var cercanas: Array[Unidad] = []
	for y in range(-1, 2):
		for x in range(-1, 2):
			var casilla: Variant = _vecindad.get(centro + Vector2i(x, y))
			if casilla:
				cercanas.append_array(casilla)
	_listas[centro] = cercanas
	return cercanas
