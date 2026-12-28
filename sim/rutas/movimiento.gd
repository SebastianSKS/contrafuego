class_name Movimiento
extends RefCounted
## Lleva a las unidades por su ruta sin que se encimen ni atraviesen muros.
##
## En cada tick: 1) cada una intenta avanzar, desviándose de quien tenga delante;
## 2) las que quedaron encimadas se empujan. Quien está quieto cede el paso y
## luego regresa a su puesto. Quien no avanza recalcula y se va apretando
## contra sus aliados hasta pasar: la orden siempre se cumple.
##
## Un vehículo tiene peso (ver Conduccion): va hacia donde apunta su casco y aparta a los
## soldados casi sin frenarse. Nunca lo detiene la infantería, ni propia ni ajena.
##
## Un soldado brinca los muros bajos. Durante el brinco sigue contando de este lado y, a la
## mitad, del otro: así siempre está en un lugar que se puede pisar.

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
## Metros que debe crecer lo que le falta para creer que ahora va por otro camino.
const OTRO_CAMINO := 3.0
## Segundos sin avanzar antes de apretarse. Hacer fila no es estar atascado.
const PACIENCIA := 5
## Segundos sin avanzar antes de atravesar a un vehículo que tapa el paso.
const PACIENCIA_CON_VEHICULOS := 7
const TAMANO_CASILLA := 1.5
const LADOS_DEL_CASCO := 24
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
## Un soldado se quita del paso de un vehículo que le llega en menos de estos segundos, y
## deja este espacio entre él y el casco.
const LO_ALCANZA_EN := 1.3
const AL_PASAR := 0.2
## Más despacio que esto un vehículo no apura a nadie.
const APURA := 1.0
## Segundos que tarda en brincar un muro bajo quien corre a CORRE metros por segundo.
const BRINCO := 0.8
const CORRE := 4.0
## Desde esta distancia de donde tocaba brincar ya puede hacerlo por donde está.
const JUNTO_A_LA_BARDA := 1.6
## Dos no caen a la vez más cerca que esto.
const ENTRE_BRINCOS := 0.7

## Desde el centro de una casilla, hasta dónde puede importar un vehículo, y hasta dónde le
## importa a otro vehículo, que necesita más lugar para abrirse.
const ALCANCE_VEHICULO := 4.0
const ALCANCE_ENTRE_VEHICULOS := 9.0
## Segundos de camino a los que un vehículo empieza a abrirse para no topar con otro.
const PREVISION := 0.8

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
## Los que van andando, de los que hay que quitarse.
var _en_marcha: Array[Unidad] = []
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


## "peligro" es dónde está con quien pelea: un vehículo no le da la espalda si va cerca.
func ir_a(unidad: Unidad, destino: Vector2, peligro := Vector2.INF) -> void:
	# Buscar otra vez el mismo lugar no le hace cambiar de sentido.
	var ya_iba := unidad.se_mueve() and unidad.ruta[-1] == destino
	unidad.ruta = _ruta_compartida(_rutas_de(unidad), unidad.donde_pisa(), destino)
	if unidad.datos.es_vehiculo and not ya_iba:
		unidad.en_reversa = Conduccion.conviene_reversa(unidad, peligro)
	unidad.ruta_por_enderezar = unidad.ruta.size() > 1
	unidad.puesto = destino if unidad.se_mueve() else unidad.donde_pisa()
	unidad.puesto_flexible = false
	unidad.atasco = 0
	unidad.faltaba = INF
	unidad.compas = 0.0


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
	unidad.puesto = unidad.donde_pisa()
	unidad.puesto_flexible = true
	unidad.atasco = 0


func avanzar(unidades: Array[Unidad], tick: int) -> void:
	_viajes.clear()
	_enderezar_algunas(unidades)
	if tick % Compas.CADA == 0:
		Compas.acompasar(unidades, tick)
	_ubicar(unidades)
	_en_marcha = _vehiculos.filter(func(v: Unidad) -> bool: return absf(v.rapidez) > APURA)
	for unidad in unidades:
		unidad.posicion_anterior = unidad.posicion
	for unidad in unidades:
		if unidad.brinca:
			_brincar(unidad)
			continue
		if (tick + unidad.id) % TICKS_REVISION == 0:
			_revisar_atasco(unidad)
		if unidad.camina():
			if unidad.ruta.size() > 1 and not unidad.datos.es_vehiculo and _toca_brincar(unidad, unidades, tick):
				continue
			_caminar(unidad)
		elif unidad.rapidez != 0.0:
			_frenar(unidad)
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
			unidad.ruta = _rutas_de(unidad).enderezar(unidad.donde_pisa(), unidad.ruta)
			hechas += 1
			if hechas == ENDEREZAR_POR_TICK:
				return


## Si lo que sigue en su ruta es una barda y ya la tiene enfrente, empieza a brincarla por
## donde está, o espera a que termine quien va a caer en el mismo lugar.
func _toca_brincar(unidad: Unidad, unidades: Array[Unidad], tick: int) -> bool:
	var lado := _rutas.brinco(unidad.ruta[0], unidad.ruta[1])
	if lado == Vector2i.ZERO or unidad.posicion.distance_to(unidad.ruta[0]) > JUNTO_A_LA_BARDA:
		return false
	var celda := Vector2i(unidad.posicion.floor())
	if not _rutas.se_brinca(celda + lado) or _rutas.zona(celda + lado * 2) != _rutas.zona(celda):
		return false
	var cae := Vector2(celda + lado * 2) + Vector2(0.5, 0.5)
	# Conserva lo que iba a un lado del centro, para que un grupo no pase en fila.
	var de_lado := cae + (unidad.posicion - cae) * Vector2(lado.abs().y, lado.abs().x)
	if _rutas.cabe(de_lado):
		cae = de_lado
	for otra in unidades:
		if otra.brinca and otra.brinco_hasta.distance_to(cae) < ENTRE_BRINCOS:
			return true
	unidad.ruta.remove_at(0)
	unidad.brinco_dura = roundi(BRINCO * CORRE / unidad.datos.velocidad * Simulacion.TICKS_POR_SEGUNDO)
	unidad.brinca = unidad.brinco_dura
	unidad.brinco_desde = unidad.posicion
	unidad.brinco_hasta = cae
	unidad.mirando = Vector2(lado)
	unidad.listo_en = maxi(unidad.listo_en, tick + unidad.brinca)
	return true


func _brincar(unidad: Unidad) -> void:
	unidad.brinca -= 1
	if unidad.brinca != unidad.brinco_dura / 2:
		return
	if unidad.posicion == unidad.brinco_desde and _rutas.cabe(unidad.brinco_hasta):
		unidad.posicion = unidad.brinco_hasta
		return
	# Lo sacaron de ahí o pusieron algo donde iba a caer.
	unidad.brinca = 0
	if unidad.se_mueve():
		ir_a(unidad, unidad.ruta[-1])


func _caminar(unidad: Unidad) -> void:
	var paso := unidad.velocidad() * Simulacion.DURACION_TICK
	if not unidad.datos.blindado:
		paso *= _rutas.freno_en(unidad.posicion)
	elif unidad.datos.aplasta and _rutas_tanque.es_pesada(unidad.posicion):
		paso *= AL_APLASTAR
	if unidad.datos.es_vehiculo:
		paso *= _rutas.freno_de_vehiculos_en(unidad.posicion)
		# Lo que pisa lo frena de golpe: ni con vuelo pasa de largo una zanja.
		var tope := paso / Simulacion.DURACION_TICK
		if tope < unidad.velocidad():
			unidad.rapidez = clampf(unidad.rapidez, -tope, tope)
	# En grupo nadie pisa justo la esquina: basta con ver ya el punto que sigue.
	while unidad.ruta.size() > 1 and (unidad.posicion.distance_to(unidad.ruta[0]) < 0.05
			or (unidad.posicion.distance_to(unidad.ruta[0]) < CERCA
			and _rutas_de(unidad).atajo_libre(unidad.posicion, unidad.ruta[0], unidad.ruta[1]))):
		unidad.ruta.remove_at(0)
	if unidad.datos.es_vehiculo:
		_conducir(unidad, paso / Simulacion.DURACION_TICK)
		return
	var tramo := unidad.ruta[0] - unidad.posicion
	var largo := tramo.length()
	if largo <= paso:
		_alcanzar_punto(unidad)
		return
	var directo := tramo / largo
	var vecinas := _cercanas(unidad)
	var rumbo := _esquivar(unidad, directo, vecinas) if largo > 0.6 else directo
	unidad.mirando = rumbo
	_desplazar(unidad, rumbo * minf(paso, _espacio_delante(unidad, rumbo, vecinas)))


## Un vehículo va hacia donde apunta su casco, nunca de lado. Donde la curva no cabe se
## acomoda derecho al punto, como maniobrando.
func _conducir(unidad: Unidad, rapidez: float) -> void:
	var tramo := unidad.ruta[0] - unidad.posicion
	var largo := tramo.length()
	if largo < 0.01:
		_alcanzar_punto(unidad)
		return
	var directo := tramo / largo
	var vecinas := _cercanas(unidad)
	var rumbo := _esquivar(unidad, directo, vecinas) if largo > 0.6 else directo
	var sentido := -1.0 if unidad.en_reversa else 1.0
	if unidad.ruta.size() == 1 and largo < Conduccion.CERCA_DEL_PUNTO \
			and unidad.mirando.dot(rumbo) * sentido < 0.5:
		# Ya llegó salvo por unos centímetros: no da la vuelta entera por eso.
		unidad.rapidez = 0.0
		var poco := Conduccion.AL_ACOMODARSE * Simulacion.DURACION_TICK
		if largo <= poco:
			_llegar(unidad)
		else:
			_desplazar(unidad, directo * poco)
		return
	if unidad.en_reversa:
		rapidez *= unidad.datos.reversa
	girar(unidad, rumbo * sentido)
	# Con el casco de lado casi no avanza: primero gira.
	var de_frente := Conduccion.tope(unidad, rapidez) * maxf(unidad.mirando.dot(rumbo) * sentido, 0.0) ** 2
	var meta := de_frente
	if not unidad.datos.oruga and largo > Conduccion.CERCA_DEL_PUNTO:
		# Con ruedas no se gira sobre el lugar: da la vuelta andando.
		meta = maxf(meta, minf(minf(Conduccion.AL_VOLTEAR, rapidez), unidad.datos.giro * largo * 0.4))
	Conduccion.acelerar(unidad, meta * sentido)
	if largo <= absf(unidad.rapidez) * Simulacion.DURACION_TICK:
		_alcanzar_punto(unidad)
		return
	var avance := unidad.mirando * unidad.rapidez * Simulacion.DURACION_TICK
	if largo < Conduccion.CERCA_DEL_PUNTO or not _rutas_de(unidad).cabe(unidad.posicion + avance):
		avance = rumbo * minf(absf(unidad.rapidez), de_frente) * Simulacion.DURACION_TICK
	var antes := unidad.posicion
	_desplazar(unidad, avance.limit_length(_espacio_delante(unidad, rumbo, vecinas)))
	_ajustar_rapidez(unidad, antes)


## Si algo le estorbó, desde ahí vuelve a tomar velocidad.
func _ajustar_rapidez(unidad: Unidad, antes: Vector2) -> void:
	var hecha := antes.distance_to(unidad.posicion) / Simulacion.DURACION_TICK
	unidad.rapidez = clampf(unidad.rapidez, -hecha, hecha)


## Se quedó sin orden de andar o se paró a disparar: rueda lo que le falta para detenerse.
func _frenar(unidad: Unidad) -> void:
	Conduccion.acelerar(unidad, 0.0)
	var antes := unidad.posicion
	_desplazar(unidad, unidad.mirando * unidad.rapidez * Simulacion.DURACION_TICK)
	_ajustar_rapidez(unidad, antes)
	if not unidad.se_mueve():
		unidad.puesto = unidad.posicion


func _alcanzar_punto(unidad: Unidad) -> void:
	if unidad.ruta.size() == 1:
		_llegar(unidad)
	else:
		unidad.posicion = unidad.ruta[0]
		unidad.ruta.remove_at(0)


func _llegar(unidad: Unidad) -> void:
	unidad.rapidez = 0.0
	unidad.posicion = unidad.ruta[0]
	unidad.puesto = unidad.posicion
	unidad.ruta.clear()
	unidad.atasco = 0


func _volver_al_puesto(unidad: Unidad) -> void:
	if not unidad.datos.es_vehiculo:
		var se_quita := _del_paso(unidad)
		if se_quita != Vector2.ZERO:
			_desplazar(unidad, se_quita * unidad.velocidad() * Simulacion.DURACION_TICK)
			return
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


## Hacia qué lado se quita un soldado para dejar pasar a un vehículo que se le viene
## encima. Vector2.ZERO si a ninguno le estorba.
func _del_paso(unidad: Unidad) -> Vector2:
	for vehiculo in _en_marcha:
		var hacia := unidad.posicion - vehiculo.posicion
		var ancho := vehiculo.datos.radio + unidad.datos.radio + AL_PASAR
		var alcance := ancho + absf(vehiculo.rapidez) * LO_ALCANZA_EN
		if absf(hacia.x) > alcance or absf(hacia.y) > alcance:
			continue
		var marcha := vehiculo.marcha()
		var delante := hacia.dot(marcha)
		var derecha := Vector2(-marcha.y, marcha.x)
		var de_lado := hacia.dot(derecha)
		if delante > 0.0 and delante < alcance and absf(de_lado) < ancho:
			return derecha if de_lado >= 0.0 else -derecha
	return Vector2.ZERO


## Metros que puede avanzar sin meterse en la espalda de quien va delante.
func _espacio_delante(unidad: Unidad, rumbo: Vector2, vecinas: Array[Unidad]) -> float:
	var espacio := INF
	for otra in vecinas:
		# Solo frena la fila que va en el mismo sentido; a los demás se les empuja.
		if otra == unidad or not otra.camina() or otra.marcha().dot(rumbo) < 0.3:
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
	if not es_vehiculo and not _en_marcha.is_empty():
		var se_quita := _del_paso(unidad)
		if se_quita != Vector2.ZERO:
			var de_paso := (directo + se_quita).normalized()
			if _rutas.cabe(unidad.posicion + de_paso * unidad.datos.radio * 2.0):
				return de_paso
	var alcance := DISTANCIA_ESQUIVE
	var lateral := 0.0
	var derecha := Vector2(-directo.y, directo.x)
	for otra in vecinas:
		# Un vehículo no rodea soldados: ellos se apartan.
		if otra == unidad or (es_vehiculo and not otra.datos.es_vehiculo):
			continue
		if not _vehiculos.is_empty():
			alcance = DISTANCIA_ESQUIVE + unidad.datos.radio + otra.datos.radio - 2.0 * RADIO_SOLDADO
			if es_vehiculo:
				alcance += absf(unidad.rapidez) * PREVISION
		var hacia := otra.posicion_anterior - unidad.posicion
		var distancia := hacia.length()
		if distancia > alcance or hacia.dot(directo) < distancia * 0.3:
			continue
		var viene_de_frente := otra.camina() and otra.marcha().dot(directo) < -0.3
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
			var junto := otra if quieta == unidad else unidad
			if quieta.datos.es_vehiculo:
				if quieta.puesto_flexible:
					quieta.puesto = quieta.posicion
			elif quieta.puesto.distance_to(junto.posicion) < minima:
				quieta.puesto = _puesto_junto_a(quieta, junto, minima)


## Un vehículo se estacionó donde cuidaba ese soldado: el lugar más próximo a un lado del
## casco que no sea de nadie. Si dos quedaran en el mismo, se empujarían para siempre.
func _puesto_junto_a(soldado: Unidad, vehiculo: Unidad, minima: float) -> Vector2:
	var suyos := _cercanas(soldado)
	var mejor := soldado.posicion
	var cerca := INF
	for vuelta in 3:
		for i in LADOS_DEL_CASCO:
			var lugar := vehiculo.posicion + Vector2.from_angle(TAU * i / LADOS_DEL_CASCO) * (minima + 0.05 + vuelta * Formacion.SEPARACION)
			var lejos := lugar.distance_squared_to(soldado.posicion)
			if lejos >= cerca or not _rutas.cabe(lugar):
				continue
			if suyos.any(func(u: Unidad) -> bool: return u != soldado \
					and u.puesto.distance_to(lugar) < u.datos.radio + soldado.datos.radio + 0.05):
				continue
			cerca = lejos
			mejor = lugar
	return mejor


## Si ya esperó demasiado: pasa por encima de los vehículos hasta dejarlos atrás.
## Se ve menos mal que no llegar, y garantiza que toda orden se cumpla.
func _atraviesa(unidad: Unidad) -> bool:
	return unidad.atasco > PACIENCIA_CON_VEHICULOS and unidad.se_mueve()


## Mueve hasta donde los muros lo permitan, resbalando a lo largo de ellos.
func _desplazar(unidad: Unidad, paso: Vector2) -> void:
	if unidad.brinca:
		return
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
	var falta := unidad.por_recorrer()
	# Entre erizos un vehículo avanza a paso de tortuga: eso no es atorarse.
	var poco := AVANCE_MINIMO * (_rutas.freno_de_vehiculos_en(unidad.posicion) if unidad.datos.es_vehiculo else 1.0)
	if unidad.faltaba - falta >= poco:
		# Encima de un casco sigue igual hasta pasar; si no, lo echaría otra vez atrás.
		if unidad.atasco <= PACIENCIA_CON_VEHICULOS or not _junto_a_casco(unidad):
			unidad.atasco = maxi(unidad.atasco - 1, 0)
	else:
		unidad.atasco += 1
	# Se queda con lo menos que le ha faltado: encajada entre dos, su ruta sale a veces más
	# corta y a veces más larga sin que se mueva, y eso no es avanzar.
	var faltaba := falta if falta > unidad.faltaba + OTRO_CAMINO else minf(falta, unidad.faltaba)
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
	unidad.faltaba = faltaba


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
	var hasta := ALCANCE_ENTRE_VEHICULOS if unidad.datos.es_vehiculo else ALCANCE_VEHICULO + unidad.datos.radio
	for vehiculo in _vehiculos:
		if vehiculo.posicion.distance_to(medio) < hasta:
			cercanas.append(vehiculo)
	if not unidad.datos.es_vehiculo:
		_listas[centro] = cercanas
	return cercanas
