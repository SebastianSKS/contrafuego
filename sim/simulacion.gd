class_name Simulacion
extends RefCounted
## La partida. Avanza a pasos fijos y solo cambia mediante órdenes:
## con el mismo mapa, semilla y órdenes, el resultado es siempre igual.

## Lo que pasó en un tick, para que la vista y el sonido lo muestren.
enum Evento { DISPARO, IMPACTO, BAJA }

const TICKS_POR_SEGUNDO := 20
const DURACION_TICK := 1.0 / TICKS_POR_SEGUNDO

var mapa: MapaSim
var rutas: BuscadorRutas
var movimiento: Movimiento
var combate: Combate
var ia_soldado := IASoldado.new()
var tick := 0
var unidades: Array[Unidad] = []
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
	unidades = unidades.filter(func(u: Unidad) -> bool: return u.vida > 0.0)


## Número que resume el estado. Dos partidas iguales dan la misma huella.
func huella() -> int:
	var estado: Array = [tick, combate.estado()]
	for actual in unidades:
		estado.append_array([actual.id, actual.bando, actual.vida, actual.posicion, actual.mirando,
			actual.ruta, actual.puesto, actual.atasco, actual.plantada, actual.objetivo,
			actual.disparos_restantes, actual.listo_en, actual.visto_hasta,
			actual.supresion, actual.bajo_fuego_en, actual.flanqueada_hasta,
			actual.ancla, actual.mantener, actual.recien_llegada,
			actual.tarea.resumen() if actual.tarea else [],
			actual.pendientes.map(func(t: Tarea) -> Array: return t.resumen())])
	return hash(estado)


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
