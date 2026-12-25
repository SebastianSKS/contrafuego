class_name Simulacion
extends RefCounted
## La partida. Avanza a pasos fijos y solo cambia mediante órdenes:
## con el mismo mapa, semilla y órdenes, el resultado es siempre igual.

## Lo que pasó en un tick, para que la vista y el sonido lo muestren.
enum Evento { DISPARO, IMPACTO, BAJA, DERRUMBE }
## Por qué terminó la partida.
enum Final { PUESTO_DESTRUIDO, SIN_TROPAS }

## Ganador cuando los dos bandos caen en el mismo tick.
const EMPATE := -1

const TICKS_POR_SEGUNDO := 20
const DURACION_TICK := 1.0 / TICKS_POR_SEGUNDO

var mapa: MapaSim
var rutas: BuscadorRutas
var movimiento: Movimiento
var combate: Combate
var ia_soldado := IASoldado.new()
var tick := 0
var unidades: Array[Unidad] = []
## Incluye los destruidos, que quedan como ruina y siguen estorbando.
var edificios: Array[Edificio] = []
## Vacío mientras se juega. Al terminar: {ganador, motivo, tick}.
var desenlace := {}
## Soldados que ha perdido cada bando.
var bajas: PackedInt32Array = [0, 0]
## Solo los del último tick.
var eventos: Array[Dictionary] = []

var _por_id: Dictionary[int, Unidad] = {}
var _siguiente_id := 1
var _ordenes: Array[Orden] = []


func _init(mapa_de_partida: MapaSim, semilla := 1) -> void:
	mapa = mapa_de_partida
	rutas = BuscadorRutas.new(mapa)
	movimiento = Movimiento.new(rutas)
	combate = Combate.new(semilla)


## Coloca una unidad en el lugar libre más cercano. Devuelve null si no hay ninguno.
func crear_unidad(datos: DatosUnidad, bando: int, cerca_de: Vector2) -> Unidad:
	var zona := rutas.zona(Vector2i(cerca_de.floor()))
	if zona == 0:
		return null
	var celda := rutas.celda_cercana(cerca_de, zona, _celdas_reservadas([]))
	if celda == BuscadorRutas.NINGUNA:
		return null
	var nueva := Unidad.new()
	nueva.id = _siguiente_id
	nueva.bando = bando
	nueva.datos = datos
	nueva.vida = datos.vida
	nueva.posicion = Vector2(celda) + Vector2(0.5, 0.5)
	nueva.posicion_anterior = nueva.posicion
	nueva.puesto = nueva.posicion
	nueva.ancla = nueva.posicion
	_siguiente_id += 1
	unidades.append(nueva)
	_por_id[nueva.id] = nueva
	return nueva


## Levanta un edificio con su primera celda en "esquina". Devuelve null si ahí no cabe.
func crear_edificio(datos: DatosEdificio, bando: int, esquina: Vector2i) -> Edificio:
	var zona := Rect2i(esquina, datos.tamano)
	for y in range(zona.position.y, zona.end.y):
		for x in range(zona.position.x, zona.end.x):
			if not mapa.es_transitable(Vector2i(x, y)):
				return null
	if unidades.any(func(u: Unidad) -> bool: return Rect2(zona).grow(0.5).has_point(u.posicion)):
		return null
	mapa.edificar(zona)
	rutas.revisar_mapa()
	ia_soldado.olvidar_sitios()
	var nuevo := Edificio.new()
	nuevo.id = -edificios.size() - 1
	nuevo.bando = bando
	nuevo.datos = datos
	nuevo.vida = datos.vida
	nuevo.zona = zona
	edificios.append(nuevo)
	return nuevo


## Devuelve null si no existe o ya fue destruido.
func edificio(id: int) -> Edificio:
	if id >= 0 or -id > edificios.size():
		return null
	var hallado := edificios[-id - 1]
	return hallado if hallado.vida > 0.0 else null


## El edificio que ese bando no puede perder, o null si no lo tiene en pie.
func nucleo(de_bando: int) -> Edificio:
	for actual in edificios:
		if actual.bando == de_bando and actual.datos.es_nucleo and actual.vida > 0.0:
			return actual
	return null


## A dónde se apunta para darle a una unidad o edificio. INF si ya no existe.
func punto_de_mira(id: int, desde: Vector2) -> Vector2:
	if id > 0:
		var viva := unidad(id)
		return viva.posicion if viva else Vector2.INF
	var en_pie := edificio(id)
	return en_pie.fachada(desde) if en_pie else Vector2.INF


## Devuelve null si no existe o ya murió.
func unidad(id: int) -> Unidad:
	return _por_id.get(id)


## Si el bando contrario sabe ahora mismo dónde está.
func es_visible(actual: Unidad) -> bool:
	return actual.visto_hasta >= tick


## La orden se aplica al empezar el siguiente tick, 50 ms después como máximo.
func ordenar(orden: Orden) -> void:
	_ordenes.append(orden)


## Dónde terminaría la unidad si se le ordena ir a ese punto. No cambia nada.
func destino_posible(id: int, punto: Vector2) -> Vector2:
	var ocupadas: Dictionary[Vector2i, bool] = {}
	return Formacion.repartir([_por_id[id]], punto, rutas, ocupadas)[id]


func avanzar() -> void:
	eventos.clear()
	for orden in _ordenes:
		_aplicar(orden)
	_ordenes.clear()
	movimiento.avanzar(unidades, tick)
	for actual in unidades:
		if actual.tarea and actual.tarea.tipo != Orden.Tipo.ATACAR \
				and not actual.se_mueve() and not actual.tarea.desviada:
			terminar_tarea(actual)
	combate.avanzar(self)
	ia_soldado.avanzar(self)
	_revisar_final()
	tick += 1


func anotar(evento: Dictionary) -> void:
	eventos.append(evento)


## Da por cumplida la tarea actual y empieza la que sigue, si hay.
func terminar_tarea(actual: Unidad) -> void:
	# Lo que cuida desde ahora: donde le dijeron ir o, tras un ataque, donde está.
	actual.ancla = actual.tarea.destino
	if actual.tarea.tipo == Orden.Tipo.ATACAR:
		actual.ancla = actual.posicion
		movimiento.detener(actual)
	actual.recien_llegada = true
	actual.tarea = null
	actual.plantada = false
	while actual.tarea == null and not actual.pendientes.is_empty():
		_empezar(actual, actual.pendientes.pop_front())


## Vuelve a la ruta ordenada tras cubrirse para combatir.
func retomar_ruta(actual: Unidad) -> void:
	actual.tarea.desviada = false
	movimiento.ir_a(actual, actual.tarea.destino)


## Camina hacia un punto que quizá esté ocupado, por ejemplo por un enemigo.
func acercar(actual: Unidad, punto: Vector2) -> void:
	var celda := rutas.celda_cercana(punto, rutas.zona(Vector2i(actual.posicion.floor())), {})
	if celda != BuscadorRutas.NINGUNA:
		movimiento.ir_a(actual, Vector2(celda) + Vector2(0.5, 0.5))
		actual.tarea.desviada = false


func retirar_bajas() -> void:
	if unidades.all(func(u: Unidad) -> bool: return u.vida > 0.0):
		return
	for actual in unidades:
		if actual.vida <= 0.0:
			anotar({tipo = Evento.BAJA, id = actual.id})
			_por_id.erase(actual.id)
			bajas[actual.bando] += 1
	unidades = unidades.filter(func(u: Unidad) -> bool: return u.vida > 0.0)


## Número que resume el estado. Dos partidas iguales dan la misma huella.
func huella() -> int:
	var estado: Array = [tick, combate.estado(), bajas, desenlace]
	for actual in edificios:
		estado.append_array([actual.id, actual.bando, actual.vida, actual.zona, actual.atacado_en])
	for actual in unidades:
		estado.append_array([actual.id, actual.bando, actual.vida, actual.posicion, actual.mirando,
			actual.ruta, actual.puesto, actual.atasco, actual.plantada, actual.objetivo,
			actual.disparos_restantes, actual.listo_en, actual.visto_hasta,
			actual.supresion, actual.bajo_fuego_en, actual.flanqueada_hasta,
			actual.ancla, actual.mantener, actual.recien_llegada,
			actual.tarea.resumen() if actual.tarea else [],
			actual.pendientes.map(func(t: Tarea) -> Array: return t.resumen())])
	return hash(estado)


## Se pierde al caer el Puesto de Mando y también al quedarse sin soldados:
## mientras no se pueda reclutar, ese bando ya no tiene cómo ganar.
func _revisar_final() -> void:
	if not desenlace.is_empty() or edificios.is_empty():
		return
	var quedan: PackedInt32Array = [0, 0]
	for actual in unidades:
		quedan[actual.bando] += 1
	var sin_puesto: PackedInt32Array = []
	var sin_tropas: PackedInt32Array = []
	for actual in edificios:
		if actual.datos.es_nucleo:
			if actual.vida <= 0.0:
				sin_puesto.append(actual.bando)
			elif quedan[actual.bando] == 0:
				sin_tropas.append(actual.bando)
	# Destruir el Puesto pesa más que quedarse sin nadie al hacerlo.
	for caso: Array in [[sin_puesto, Final.PUESTO_DESTRUIDO], [sin_tropas, Final.SIN_TROPAS]]:
		var pierden: PackedInt32Array = caso[0]
		if not pierden.is_empty():
			desenlace = {ganador = EMPATE if pierden.size() > 1 else 1 - pierden[0],
				motivo = caso[1], tick = tick}
			return


func _aplicar(orden: Orden) -> void:
	var obedecen: Array[Unidad] = []
	for id in orden.unidades:
		var candidata := unidad(id)
		# Nadie da órdenes a unidades del otro bando.
		if candidata and candidata.bando == orden.bando:
			obedecen.append(candidata)
	match orden.tipo:
		Orden.Tipo.ALTO, Orden.Tipo.MANTENER:
			for actual in obedecen:
				actual.pendientes.clear()
				actual.tarea = null
				actual.plantada = false
				actual.recien_llegada = false
				actual.mantener = orden.tipo == Orden.Tipo.MANTENER
				actual.ancla = actual.posicion
				movimiento.detener(actual)
		Orden.Tipo.MOVER, Orden.Tipo.AVANZAR:
			# Cada unidad recibe un lugar propio: dos nunca terminan encimadas.
			var destinos := Formacion.repartir(
				obedecen, orden.destino, rutas, _celdas_reservadas(obedecen))
			for actual in obedecen:
				_asignar(actual, Tarea.new(orden.tipo, destinos[actual.id]), orden.encadenar)
		Orden.Tipo.ATACAR:
			var construido := edificio(orden.objetivo)
			if construido:
				# No se mueve: no hace falta estar viéndolo para ir por él.
				if construido.bando != orden.bando:
					for actual in obedecen:
						_asignar(actual, Tarea.new(orden.tipo,
							construido.fachada(actual.posicion), construido.id), orden.encadenar)
				return
			var blanco := unidad(orden.objetivo)
			# Solo se ataca a enemigos que el bando está viendo.
			if blanco == null or blanco.bando == orden.bando or not es_visible(blanco):
				return
			for actual in obedecen:
				_asignar(actual, Tarea.new(orden.tipo, blanco.posicion, blanco.id), orden.encadenar)


func _asignar(actual: Unidad, tarea: Tarea, encadenar: bool) -> void:
	if encadenar and actual.tarea:
		actual.pendientes.append(tarea)
	else:
		actual.pendientes.clear()
		_empezar(actual, tarea)


func _empezar(actual: Unidad, tarea: Tarea) -> void:
	actual.plantada = false
	actual.mantener = false
	actual.recien_llegada = false
	actual.tarea = tarea
	if tarea.tipo == Orden.Tipo.ATACAR:
		# Sale de inmediato; Combate lo detiene cuando lo tenga a tiro.
		acercar(actual, tarea.destino)
		return
	movimiento.ir_a(actual, tarea.destino)
	if not actual.se_mueve():
		actual.tarea = null
		actual.ancla = actual.posicion


func _celdas_reservadas(excepto: Array[Unidad]) -> Dictionary[Vector2i, bool]:
	var fuera: Dictionary[int, bool] = {}
	for actual in excepto:
		fuera[actual.id] = true
	var reservadas: Dictionary[Vector2i, bool] = {}
	for actual in unidades:
		if not fuera.has(actual.id):
			Formacion.reservar(actual.destino_final(), reservadas)
	return reservadas
