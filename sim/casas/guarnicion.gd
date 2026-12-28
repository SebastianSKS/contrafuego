class_name Guarnicion
extends RefCounted
## Soldados dentro de casas y bodegas (DISENO.md, "Entrar a casas").
##
## Quien entra se asoma a una ventana: su posición es ese punto de la fachada, y
## desde ahí ve, dispara y le disparan. Por dentro cambia de ventana según a quién
## le tire. Una casa solo la ocupa un bando; al rival primero hay que sacarlo.

## A esta distancia de la pared ya puede entrar.
const ALCANCE := 1.2
## Desde aquí se tira por la puerta o la ventana: la pared ya no protege.
const JUNTO_A_LA_PARED := 2.0
## De un impacto que lo alcanzaría, los que para la casa entera y la destrozada.
const PROTECCION := 0.8
const PROTECCION_DANADA := 0.6
## Las mismas dos si un ingeniero la fortificó, y lo que para entonces con el tirador en la puerta.
const PROTECCION_FORTIFICADA := 0.9
const PROTECCION_FORTIFICADA_DANADA := 0.75
const PROTECCION_EN_LA_PUERTA := 0.5
## El pretil de la azotea, solo o con costales. Ahí nadie se esconde.
const PROTECCION_AZOTEA := 0.5
const PROTECCION_AZOTEA_FORTIFICADA := 0.65
## Segundos que tarda en subir o bajar, sin disparar.
const SUBIR := 2.0
## Lo que hace una granada que cae en el techo a quien está debajo.
const BAJO_TECHO := 0.5
## Sin disparar, solo lo descubren desde más cerca que esto.
const SIGILO := 14.0
## Segundos que tarda en acomodarse en otra ventana, además de lo que camina.
const ACOMODARSE := 0.4
## De la ventana al centro de la celda de afuera.
const UMBRAL := 0.45


## Los vehículos no caben, y a un mortero le hace falta el cielo abierto.
static func puede_entrar(datos: DatosUnidad) -> bool:
	return not datos.es_vehiculo and not datos.arma.indirecta


## Los que están dentro, de cualquier bando.
static func ocupantes(sim: Simulacion, casa: Casa) -> Array[Unidad]:
	var suyos: Array[Unidad] = []
	for unidad in sim.unidades:
		if unidad.dentro == casa.id:
			suyos.append(unidad)
	return suyos


## Los de ese bando que están dentro o van para allá.
static func destinados(sim: Simulacion, casa: Casa, bando: int) -> Array[Unidad]:
	var suyos: Array[Unidad] = []
	for unidad in sim.unidades:
		if unidad.bando == bando and (unidad.dentro == casa.id or _va_a(unidad, casa)):
			suyos.append(unidad)
	return suyos


static func _va_a(unidad: Unidad, casa: Casa) -> bool:
	return unidad.tarea != null and unidad.tarea.tipo == Orden.Tipo.ENTRAR and unidad.tarea.objetivo == casa.id


## Lo que la casa protege a quien está dentro de un tirador.
static func proteccion(sim: Simulacion, unidad: Unidad, tirador: Vector2) -> float:
	var casa := sim.casa(unidad.dentro)
	if unidad.en_azotea:
		return PROTECCION_AZOTEA_FORTIFICADA if casa.fortificada() else PROTECCION_AZOTEA
	if junto_a(casa, tirador):
		return PROTECCION_EN_LA_PUERTA if casa.fortificada() else 0.0
	if casa.fortificada():
		return PROTECCION_FORTIFICADA if casa.estado() == Casa.Estado.ENTERA else PROTECCION_FORTIFICADA_DANADA
	return PROTECCION if casa.estado() == Casa.Estado.ENTERA else PROTECCION_DANADA


static func junto_a(casa: Casa, lugar: Vector2) -> bool:
	return casa.fachada(lugar).distance_to(lugar) <= JUNTO_A_LA_PARED


## Reparte la orden: entran los más próximos mientras haya lugar y los demás se
## quedan junto a la casa. Devuelve a los que no entran.
func mandar(sim: Simulacion, unidades: Array[Unidad], casa: Casa, encadenar: bool) -> Array[Unidad]:
	var van: Array[Unidad] = []
	var fuera: Array[Unidad] = []
	for unidad in unidades:
		if puede_entrar(unidad.datos):
			van.append(unidad)
		else:
			fuera.append(unidad)
	van.sort_custom(func(a: Unidad, b: Unidad) -> bool:
		var lejos_a := -1.0 if a.dentro == casa.id else a.posicion.distance_squared_to(casa.centro())
		var lejos_b := -1.0 if b.dentro == casa.id else b.posicion.distance_squared_to(casa.centro())
		return a.id < b.id if lejos_a == lejos_b else lejos_a < lejos_b)
	var lugares := casa.cupo()
	for unidad in destinados(sim, casa, van[0].bando if not van.is_empty() else 0):
		lugares -= int(not van.has(unidad))
	for i in van.size():
		if i < lugares:
			sim.asignar(van[i], Tarea.new(Orden.Tipo.ENTRAR, puerta(sim, casa, van[i]), casa.id), encadenar)
		else:
			fuera.append(van[i])
	return fuera


## La celda de afuera, junto a una ventana, a la que llega más pronto.
func puerta(sim: Simulacion, casa: Casa, unidad: Unidad) -> Vector2:
	var mejor := Vector2.INF
	var zona := sim.rutas.zona(Vector2i(unidad.posicion.floor()))
	for ventana in casa.ventanas():
		var umbral := _umbral(casa, ventana)
		if sim.rutas.cabe(umbral) and sim.rutas.zona(Vector2i(umbral.floor())) == zona \
				and umbral.distance_squared_to(unidad.posicion) < mejor.distance_squared_to(unidad.posicion):
			mejor = umbral
	return mejor if mejor != Vector2.INF else casa.fachada(unidad.posicion)


func avanzar(sim: Simulacion) -> void:
	for unidad in sim.unidades:
		if unidad.tarea and unidad.tarea.tipo == Orden.Tipo.ENTRAR:
			_acercarse(sim, unidad)
		if unidad.en_azotea and not sim.casa(unidad.dentro).con_azotea():
			# Parte del techo se vino abajo.
			unidad.en_azotea = false


## Sube a la azotea o baja a las ventanas. Solo si está dentro y hay a dónde subir.
func subir(sim: Simulacion, unidad: Unidad, arriba: bool) -> void:
	if unidad.dentro == 0 or unidad.en_azotea == arriba or (arriba and not sim.casa(unidad.dentro).con_azotea()):
		return
	unidad.en_azotea = arriba
	unidad.listo_en = maxi(unidad.listo_en, sim.tick + roundi(SUBIR * Simulacion.TICKS_POR_SEGUNDO))


func _acercarse(sim: Simulacion, unidad: Unidad) -> void:
	var casa := sim.casa(unidad.tarea.objetivo)
	if casa.vida <= 0.0 or unidad.dentro == casa.id:
		_terminar(sim, unidad)
	elif casa.fachada(unidad.posicion).distance_to(unidad.posicion) <= ALCANCE:
		if unidad.se_mueve():
			sim.movimiento.detener(unidad)
		var hay := ocupantes(sim, casa)
		if not hay.is_empty() and hay[0].bando != unidad.bando:
			# Los oye adentro: antes de pasar hay que sacarlos, aunque trajera orden de no tirar.
			unidad.sin_fuego = false
			for rival in hay:
				rival.visto_hasta = maxi(rival.visto_hasta, sim.tick + Combate.TICKS_RECUERDO)
			return
		if hay.size() < casa.cupo():
			_meter(unidad, casa, hay)
		_terminar(sim, unidad)
	elif not unidad.se_mueve():
		if unidad.tarea.buscando:
			# Ya lo intentó: no hay por dónde llegar.
			_terminar(sim, unidad)
			return
		unidad.tarea.buscando = true
		sim.movimiento.ir_a(unidad, unidad.tarea.destino)


func _terminar(sim: Simulacion, unidad: Unidad) -> void:
	unidad.tarea.destino = unidad.posicion
	sim.terminar_tarea(unidad)


## Toma la ventana libre más alejada de sus compañeros, para cubrir todos los lados.
func _meter(unidad: Unidad, casa: Casa, hay: Array[Unidad]) -> void:
	var elegida := Vector2.INF
	var mejor := -INF
	for ventana in casa.ventanas():
		var vale := -unidad.posicion.distance_to(ventana) * 0.01
		var separada := INF
		for otra in hay:
			separada = minf(separada, otra.posicion.distance_to(ventana))
		if separada < 0.1:
			continue
		vale += separada if separada != INF else 0.0
		if vale > mejor:
			mejor = vale
			elegida = ventana
	unidad.dentro = casa.id
	unidad.en_azotea = false
	_poner(unidad, casa, elegida)


func _poner(unidad: Unidad, casa: Casa, ventana: Vector2) -> void:
	unidad.posicion = ventana
	unidad.posicion_anterior = ventana
	unidad.puesto = ventana
	unidad.ancla = ventana
	unidad.mirando = casa.hacia_afuera(ventana)


## Sale por donde está asomado. A quien ya está fuera no le hace nada.
func salir(sim: Simulacion, unidad: Unidad) -> void:
	if unidad.dentro == 0:
		return
	var casa := sim.casa(unidad.dentro)
	unidad.dentro = 0
	unidad.en_azotea = false
	var salida := _umbral(casa, unidad.posicion)
	if not sim.rutas.cabe(salida):
		salida = puerta(sim, casa, unidad)
	unidad.posicion = salida
	unidad.posicion_anterior = salida
	unidad.puesto = salida
	unidad.puesto_flexible = true
	unidad.ancla = salida
	unidad.atasco = 0


static func _umbral(casa: Casa, ventana: Vector2) -> Vector2:
	return ventana + casa.hacia_afuera(ventana) * UMBRAL


## La ventana, la suya u otra libre, desde la que puede tirarle a eso. INF si no hay.
func ventana_para(sim: Simulacion, unidad: Unidad, blanco: int) -> Vector2:
	if _alcanza(sim, unidad, unidad.posicion, blanco):
		return unidad.posicion
	var casa := sim.casa(unidad.dentro)
	var tomadas: PackedVector2Array = []
	for otra in ocupantes(sim, casa):
		tomadas.append(otra.posicion)
	var mejor := Vector2.INF
	var cerca := INF
	var hacia := sim.punto_de_mira(blanco, casa.centro())
	for ventana in casa.ventanas():
		var lejos := ventana.distance_squared_to(hacia)
		if lejos < cerca and not tomadas.has(ventana) and _alcanza(sim, unidad, ventana, blanco):
			mejor = ventana
			cerca = lejos
	return mejor


## La ventana, la suya u otra libre, desde la que ve ese lugar y lo alcanza. INF si no hay.
func ventana_hacia(sim: Simulacion, unidad: Unidad, lugar: Vector2) -> Vector2:
	var casa := sim.casa(unidad.dentro)
	var tomadas: PackedVector2Array = []
	for otra in ocupantes(sim, casa):
		if otra != unidad:
			tomadas.append(otra.posicion)
	var mejor := Vector2.INF
	for ventana in casa.ventanas():
		var lejos := ventana.distance_to(lugar)
		if lejos <= unidad.alcance() and not tomadas.has(ventana) and sim.mapa.vista_libre(ventana, lugar) \
				and (ventana == unidad.posicion or mejor == Vector2.INF or (mejor != unidad.posicion and lejos < mejor.distance_to(lugar))):
			mejor = ventana
	return mejor


static func _alcanza(sim: Simulacion, unidad: Unidad, ventana: Vector2, blanco: int) -> bool:
	var punto := sim.punto_de_mira(blanco, ventana)
	return punto != Vector2.INF and ventana.distance_to(punto) <= unidad.alcance() \
		and (sim.volador(blanco) != null or sim.mapa.vista_libre(ventana, punto))


## Pasa a la ventana desde la que puede tirarle. Mientras camina no dispara.
func asomarse(sim: Simulacion, unidad: Unidad, blanco: int) -> void:
	pasar_a(sim, unidad, ventana_para(sim, unidad, blanco))


## Lo mismo a una ventana en particular. A la que ya tiene, o a ninguna, no hace nada.
func pasar_a(sim: Simulacion, unidad: Unidad, ventana: Vector2) -> void:
	if ventana == Vector2.INF or ventana == unidad.posicion:
		return
	var espera := ACOMODARSE + unidad.posicion.distance_to(ventana) / unidad.datos.velocidad
	unidad.listo_en = maxi(unidad.listo_en, sim.tick + roundi(espera * Simulacion.TICKS_POR_SEGUNDO))
	_poner(unidad, sim.casa(unidad.dentro), ventana)


## Pasa a la ventana libre que mejor da a ese lado.
func mirar_a(sim: Simulacion, unidad: Unidad, hacia: Vector2) -> void:
	var casa := sim.casa(unidad.dentro)
	var tomadas: PackedVector2Array = []
	for otra in ocupantes(sim, casa):
		tomadas.append(otra.posicion)
	var mejor := casa.hacia_afuera(unidad.posicion).dot(hacia) + 0.01
	var elegida := unidad.posicion
	for ventana in casa.ventanas():
		var da := casa.hacia_afuera(ventana).dot(hacia)
		if da > mejor and not tomadas.has(ventana):
			mejor = da
			elegida = ventana
	if elegida != unidad.posicion:
		_poner(unidad, casa, elegida)


## La casa se vino abajo: los que estaban dentro quedan heridos entre los escombros.
func aplastar(sim: Simulacion, casa: Casa) -> void:
	var hay := ocupantes(sim, casa)
	for unidad in hay:
		unidad.vida = 0.0
		unidad.sin_remedio = false
	if not hay.is_empty():
		sim.retirar_bajas()
