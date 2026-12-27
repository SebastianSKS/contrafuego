class_name Movimiento
extends RefCounted
## Lleva a las unidades por su ruta sin que se encimen ni atraviesen muros.
##
## En cada tick: 1) cada una intenta avanzar, desviándose de quien tenga delante;
## 2) las que quedaron encimadas se empujan. Quien está quieto cede el paso y
## luego regresa a su puesto. Quien no avanza recalcula y se va apretando
## contra sus aliados hasta pasar: la orden siempre se cumple.
##
## Un vehículo avanza igual, pero gira el casco poco a poco y aparta a los
## soldados casi sin frenarse. Nunca lo detiene la infantería, ni propia ni ajena.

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
## Segundos sin avanzar antes de atravesar a un vehículo que tapa el paso.
const PACIENCIA_CON_VEHICULOS := 7
const TAMANO_CASILLA := 1.5
## A esta distancia de un destino ocupado por otro ya se puede dar por llegado.
const LUGAR_OCUPADO := 1.5
## Metros que puede correrse, para acomodarse, quien se detuvo pegado a otros.
const ACOMODO_MAXIMO := 1.0
## Metros que se hace a un lado quien tiene orden de mantener su posición.
const CEDE_AL_MANTENER := 0.7
## Parte del empuje que le toca a un vehículo contra un soldado.
const PARTE_VEHICULO := 0.1
const EMPUJE_DE_VEHICULO := 0.25
## Radio de un soldado. Lo que un vehículo mida de más se suma a las distancias.
const RADIO_SOLDADO := 0.35
## Desde el centro de una casilla, hasta dónde puede importar un vehículo.
const ALCANCE_VEHICULO := 4.0

## Desde esta distancia, los de un grupo comparten la parte larga del camino.
const VIAJE_LARGO := 90.0
## Hasta dónde pueden estar uno de otro, al salir y al llegar, para compartirla.
const GRUPO_JUNTO := 14.0
## Celdas del principio y del final que cada uno busca por su cuenta.
const TRAMO_PROPIO := 20
## Parte de su velocidad a la que va un tanque mientras rompe algo.
const AL_APLASTAR := 0.5

var _rutas: BuscadorRutas
var _rutas_vehiculo: BuscadorRutas
var _rutas_tanque: BuscadorRutas
var _vecindad: Dictionary[Vector2i, Array] = {}
var _listas: Dictionary[Vector2i, Array] = {}
var _vehiculos: Array[Unidad] = []
## Caminos largos hallados en este tick. Se olvidan al avanzar: no hay que guardarlos.
var _viajes: Array[Dictionary] = []


func _init(rutas: BuscadorRutas, rutas_vehiculo: BuscadorRutas, rutas_tanque: BuscadorRutas) -> void:
	_rutas_tanque = rutas_tanque
	_rutas = rutas
	_rutas_vehiculo = rutas_vehiculo


func _rutas_de(unidad: Unidad) -> BuscadorRutas:
	if unidad.datos.aplasta:
		return _rutas_tanque
	return _rutas_vehiculo if unidad.datos.es_vehiculo else _rutas


## Gira el casco hacia esa dirección, lo que alcance en un tick.
static func girar(vehiculo: Unidad, hacia: Vector2) -> void:
	var tope := vehiculo.datos.giro * Simulacion.DURACION_TICK
	vehiculo.mirando = vehiculo.mirando.rotated(
		clampf(vehiculo.mirando.angle_to(hacia), -tope, tope)).normalized()


func ir_a(unidad: Unidad, destino: Vector2) -> void:
	unidad.ruta = _ruta_compartida(_rutas_de(unidad), unidad.posicion, destino)
	unidad.ruta_por_enderezar = unidad.ruta.size() > 1
	unidad.puesto = destino if unidad.se_mueve() else unidad.posicion
	unidad.puesto_flexible = false
	unidad.atasco = 0
	unidad.faltaba = INF


## Buscar un camino que cruza un mapa grande cuesta casi 1 ms por soldado. Los de un
## grupo salen y llegan casi al mismo lugar: el primero lo busca entero y los demás
## solo cómo entrar en él y cómo salir.
func _ruta_compartida(rutas: BuscadorRutas, desde: Vector2, hasta: Vector2) -> PackedVector2Array:
	if desde.distance_to(hasta) < VIAJE_LARGO:
		return rutas.ruta(desde, hasta)
	for viaje in _viajes:
		var puntos: PackedVector2Array = viaje.puntos
		if viaje.rutas != rutas or viaje.cambios != rutas.cambios \
				or viaje.desde.distance_to(desde) > GRUPO_JUNTO or viaje.hasta.distance_to(hasta) > GRUPO_JUNTO:
			continue
		var entrada := rutas.ruta(desde, puntos[TRAMO_PROPIO])
		var salida := rutas.ruta(puntos[-1 - TRAMO_PROPIO], hasta)
		# Un rodeo largo quiere decir que hay algo en medio: mejor su propio camino.
		if entrada.is_empty() or salida.is_empty() or entrada.size() > TRAMO_PROPIO * 3 or salida.size() > TRAMO_PROPIO * 3:
			continue
		entrada.append_array(puntos.slice(TRAMO_PROPIO + 1, -1 - TRAMO_PROPIO))
		entrada.append_array(salida)
		return entrada
	var completa := rutas.ruta(desde, hasta)
	if completa.size() > TRAMO_PROPIO * 3:
		_viajes.append({rutas = rutas, cambios = rutas.cambios, desde = desde, hasta = hasta, puntos = completa})
	return completa


func detener(unidad: Unidad) -> void:
	unidad.ruta.clear()
	unidad.puesto = unidad.posicion
	unidad.puesto_flexible = true
	unidad.atasco = 0


func avanzar(unidades: Array[Unidad], tick: int) -> void:
	_viajes.clear()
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
			unidad.ruta = _rutas_de(unidad).enderezar(unidad.posicion, unidad.ruta)
			hechas += 1
			if hechas == ENDEREZAR_POR_TICK:
				return


func _caminar(unidad: Unidad) -> void:
	var paso := unidad.velocidad() * Simulacion.DURACION_TICK
	if not unidad.datos.blindado:
		paso *= _rutas.freno_en(unidad.posicion)
	elif unidad.datos.aplasta and _rutas_tanque.es_pesada(unidad.posicion):
		paso *= AL_APLASTAR
	if unidad.datos.es_vehiculo:
		paso *= _rutas.freno_de_vehiculos_en(unidad.posicion)
	# En grupo nadie pisa justo la esquina: basta con ver ya el punto que sigue.
	while unidad.ruta.size() > 1 and (unidad.posicion.distance_to(unidad.ruta[0]) < 0.05
			or (unidad.posicion.distance_to(unidad.ruta[0]) < CERCA
			and _rutas_de(unidad).atajo_libre(unidad.posicion, unidad.ruta[1]))):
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
	var vecinas := _cercanas(unidad)
	var rumbo := _esquivar(unidad, directo, vecinas) if largo > 0.6 else directo
	if unidad.datos.es_vehiculo:
		girar(unidad, rumbo)
		# Con el casco de lado casi no avanza: primero gira.
		paso *= maxf(unidad.mirando.dot(rumbo), 0.0) ** 2
	else:
		unidad.mirando = rumbo
	_desplazar(unidad, rumbo * minf(paso, _espacio_delante(unidad, rumbo, vecinas)))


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
		else _esquivar(unidad, directo, _cercanas(unidad))))


## Metros que puede avanzar sin meterse en la espalda de quien va delante.
func _espacio_delante(unidad: Unidad, rumbo: Vector2, vecinas: Array[Unidad]) -> float:
	var espacio := INF
	for otra in vecinas:
		# Solo frena la fila que va en el mismo sentido; a los demás se les empuja.
		if otra == unidad or not otra.camina() or otra.mirando.dot(rumbo) < 0.3:
			continue
		var hacia := otra.posicion - unidad.posicion
		var distancia := hacia.length()
		if hacia.dot(rumbo) > distancia * 0.8:
			espacio = minf(espacio, maxf(distancia - _radio(unidad) - _radio(otra), 0.0))
	return espacio


## Se abre hacia un lado cuando hay alguien delante. De frente, cada quien
## se abre a su derecha, como en una banqueta, y así no chocan.
func _esquivar(unidad: Unidad, directo: Vector2, vecinas: Array[Unidad]) -> Vector2:
	if unidad.atasco > PACIENCIA:
		return directo
	var es_vehiculo := unidad.datos.es_vehiculo
	var alcance := DISTANCIA_ESQUIVE
	var lateral := 0.0
	var derecha := Vector2(-directo.y, directo.x)
	for otra in vecinas:
		# Un vehículo no rodea soldados: ellos se apartan.
		if otra == unidad or (es_vehiculo and not otra.datos.es_vehiculo):
			continue
		if not _vehiculos.is_empty():
			alcance = DISTANCIA_ESQUIVE + unidad.datos.radio + otra.datos.radio - 2.0 * RADIO_SOLDADO
		var hacia := otra.posicion_anterior - unidad.posicion
		var distancia := hacia.length()
		if distancia > alcance or hacia.dot(directo) < distancia * 0.3:
			continue
		var viene_de_frente := otra.camina() and otra.mirando.dot(directo) < -0.3
		if otra.camina() and not viene_de_frente and otra.datos.velocidad >= unidad.datos.velocidad:
			continue
		var de_lado := hacia.dot(derecha)
		var hacia_donde := 1.0 if viene_de_frente or absf(de_lado) < 0.05 else -signf(de_lado)
		lateral += hacia_donde * (1.0 - distancia / alcance)
	if lateral == 0.0:
		return directo
	var desvio := (directo + derecha * clampf(lateral * 2.0, -1.0, 1.0) * FUERZA_ESQUIVE).normalized()
	# Esquivar contra un muro es quedarse ahí para siempre: mejor empujar de frente.
	return desvio if _rutas_de(unidad).cabe(unidad.posicion + desvio * unidad.datos.radio * 2.0) else directo


func _empujar_vecinas(unidad: Unidad) -> void:
	var lugar := unidad.posicion
	var radio := _radio(unidad)
	var hay_vehiculos := not _vehiculos.is_empty()
	for otra in _cercanas(unidad):
		# Cada pareja se atiende una sola vez.
		if otra.id <= unidad.id:
			continue
		var separacion := otra.posicion - lugar
		if hay_vehiculos and (unidad.datos.es_vehiculo or otra.datos.es_vehiculo):
			_apartar(unidad, otra, separacion)
			lugar = unidad.posicion
			continue
		var distancia := separacion.length()
		var minima := radio + _radio(otra)
		if distancia >= minima:
			continue
		# Justo encima una de otra: cualquier dirección sirve, pero siempre la misma.
		var hacia := separacion / distancia if distancia > 0.001 else Vector2.from_angle(unidad.id)
		var empuje := hacia * minf((minima - distancia) / 2.0, EMPUJE_MAXIMO)
		var firme := _aguanta(unidad, -empuje, otra)
		var firme_otra := _aguanta(otra, empuje, unidad)
		if firme == firme_otra:
			_desplazar(unidad, -empuje)
			_desplazar(otra, empuje)
		elif firme:
			_desplazar(otra, empuje * 2.0)
		else:
			_desplazar(unidad, -empuje * 2.0)
		lugar = unidad.posicion
		if not unidad.se_mueve() and not otra.se_mueve():
			for quieta: Unidad in [unidad, otra]:
				if quieta.puesto_flexible \
						and quieta.posicion.distance_to(quieta.ancla) < ACOMODO_MAXIMO:
					quieta.puesto = quieta.posicion


## Quien mantiene su posición se hace a un lado para que pasen, pero no se deja
## arrastrar por un grupo. Ante alguien atascado sí cede: todos deben poder pasar.
func _aguanta(unidad: Unidad, empuje: Vector2, contra: Unidad) -> bool:
	return unidad.mantener and not unidad.se_mueve() and contra.atasco <= PACIENCIA \
		and (unidad.posicion + empuje).distance_to(unidad.ancla) > CEDE_AL_MANTENER


## Un vehículo y alguien más. Si es un soldado, casi todo lo cede él. Entre dos
## vehículos tiene la preferencia el más antiguo: si ninguno cediera, dos que
## llegan juntos a un paso estrecho se taparían para siempre.
func _apartar(unidad: Unidad, otra: Unidad, separacion: Vector2) -> void:
	var minima := unidad.datos.radio + otra.datos.radio
	var distancia := separacion.length()
	if distancia >= minima or (_atraviesa(unidad) and otra.datos.es_vehiculo) \
			or (_atraviesa(otra) and unidad.datos.es_vehiculo):
		return
	var hacia := separacion / distancia if distancia > 0.001 else Vector2.from_angle(unidad.id)
	var empuje := hacia * minf(minima - distancia, EMPUJE_DE_VEHICULO)
	var parte := PARTE_VEHICULO if unidad.datos.es_vehiculo else 1.0 - PARTE_VEHICULO
	if not unidad.se_mueve() and not otra.se_mueve() and otra.datos.es_vehiculo == unidad.datos.es_vehiculo:
		parte = 0.5
	_desplazar(unidad, -empuje * parte)
	_desplazar(otra, empuje * (1.0 - parte))
	if not unidad.se_mueve() and not otra.se_mueve():
		# Los dos ya están donde les toca: quien cedió cuida desde al lado.
		for quieta: Unidad in [unidad, otra]:
			if not quieta.datos.es_vehiculo or quieta.puesto_flexible:
				quieta.puesto = quieta.posicion


## Si ya esperó demasiado: pasa por encima de los vehículos hasta dejarlos atrás.
## Se ve menos mal que no llegar, y garantiza que toda orden se cumpla.
func _atraviesa(unidad: Unidad) -> bool:
	return unidad.atasco > PACIENCIA_CON_VEHICULOS and unidad.se_mueve()


## Mueve hasta donde los muros lo permitan, resbalando a lo largo de ellos.
func _desplazar(unidad: Unidad, paso: Vector2) -> void:
	var suyas := _rutas_de(unidad)
	# Casi siempre cabe a la primera.
	if suyas.cabe(unidad.posicion + paso):
		unidad.posicion += paso
		return
	for intento: Vector2 in [Vector2(paso.x, 0.0), Vector2(0.0, paso.y)]:
		if suyas.cabe(unidad.posicion + intento):
			unidad.posicion += intento
			return


func _revisar_atasco(unidad: Unidad) -> void:
	if unidad.plantada:
		unidad.faltaba = INF
		return
	if not unidad.se_mueve():
		# La empujaron detrás de un muro: vuelve caminando.
		if not _rutas_de(unidad).paso_libre(unidad.posicion, unidad.puesto):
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
	# Entre erizos un vehículo avanza a paso de tortuga: eso no es atorarse.
	var poco := AVANCE_MINIMO * (_rutas.freno_de_vehiculos_en(unidad.posicion) if unidad.datos.es_vehiculo else 1.0)
	if unidad.faltaba - falta >= poco:
		# Encima de un casco sigue igual hasta pasar; si no, lo echaría otra vez atrás.
		if unidad.atasco <= PACIENCIA_CON_VEHICULOS or not _junto_a_casco(unidad):
			unidad.atasco = maxi(unidad.atasco - 1, 0)
	else:
		unidad.atasco += 1
	var lugar_ocupado := LUGAR_OCUPADO + unidad.datos.radio - RADIO_SOLDADO
	if not _vehiculos.is_empty():
		lugar_ocupado += 1.0
	if falta < lugar_ocupado and unidad.atasco > PACIENCIA + 3:
		# Alguien se detuvo justo en su lugar y no cede: llega al lado.
		unidad.ruta.clear()
		unidad.puesto = unidad.posicion
		unidad.puesto_flexible = true
		unidad.atasco = 0
		return
	var perdida := not _rutas_de(unidad).paso_libre(unidad.posicion, unidad.ruta[0])
	if perdida or unidad.atasco > 1:
		var atasco := unidad.atasco
		ir_a(unidad, unidad.ruta[-1])
		unidad.atasco = atasco
	unidad.faltaba = falta


## Si toca a otro que sea vehículo.
func _junto_a_casco(unidad: Unidad) -> bool:
	return _vehiculos.any(func(v: Unidad) -> bool: return v != unidad \
		and v.posicion.distance_to(unidad.posicion) < v.datos.radio + unidad.datos.radio)


## Una unidad atascada ocupa cada vez menos, hasta poder colarse.
func _radio(unidad: Unidad) -> float:
	if unidad.atasco <= PACIENCIA or unidad.datos.es_vehiculo:
		return unidad.datos.radio
	return unidad.datos.radio * maxf(1.0 - 0.2 * (unidad.atasco - PACIENCIA), 0.3)


func _ubicar(unidades: Array[Unidad]) -> void:
	_vecindad.clear()
	_listas.clear()
	_vehiculos.clear()
	for unidad in unidades:
		if unidad.datos.es_vehiculo:
			_vehiculos.append(unidad)
			continue
		var casilla := Vector2i((unidad.posicion / TAMANO_CASILLA).floor())
		if _vecindad.has(casilla):
			_vecindad[casilla].append(unidad)
		else:
			_vecindad[casilla] = [unidad]


## Las unidades de la casilla de la unidad y de las ocho de alrededor, y los
## vehículos próximos. No modificar la lista: se comparte entre todas las que
## están en la misma casilla.
func _cercanas(unidad: Unidad) -> Array[Unidad]:
	var centro := Vector2i((unidad.posicion / TAMANO_CASILLA).floor())
	var casillas := 1
	if unidad.datos.es_vehiculo:
		casillas = 2
	elif _listas.has(centro):
		return _listas[centro]
	var cercanas: Array[Unidad] = []
	for y in range(-casillas, casillas + 1):
		for x in range(-casillas, casillas + 1):
			var casilla: Variant = _vecindad.get(centro + Vector2i(x, y))
			if casilla:
				cercanas.append_array(casilla)
	var medio := (Vector2(centro) + Vector2(0.5, 0.5)) * TAMANO_CASILLA
	for vehiculo in _vehiculos:
		if vehiculo.posicion.distance_to(medio) < ALCANCE_VEHICULO + unidad.datos.radio:
			cercanas.append(vehiculo)
	if not unidad.datos.es_vehiculo:
		_listas[centro] = cercanas
	return cercanas
