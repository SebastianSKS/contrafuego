class_name Zonas
extends RefCounted
## Modo por zonas (DISENO.md, "Conquista por zonas"): el mapa se toma por partes.
##
## Cada celda es de la zona cuyo centro queda más cerca caminando. Las cerradas no se
## pisan: para las rutas son un muro, así que ninguna orden mete a nadie. En preparación
## no pasa nada hasta que el jugador desbloquea una vecina; mientras la ataca llegan
## oleadas a su punto y contraataques a lo que ya era suyo.
##
## El rival no construye ni recluta: sus tropas llegan de aquí y de aquí reciben órdenes.

enum Fase { PREPARACION, ATAQUE }
const JUGADOR := 0
const RIVAL := 1
const SIN_ZONA := 255
const TICKS_POR_REVISION := 5
## Cada cuánto se empuja a quien se quedó sin nada que hacer.
const TICKS_ENTRE_ORDENES := 2 * Simulacion.TICKS_POR_SEGUNDO
## El enemigo no aparece más cerca que esto de tus soldados, si hay otro lugar.
const SIN_TESTIGOS := 28.0
const RUMBOS := 12
## Defensores que se meten en cada casa junto al punto, y hasta dónde se buscan casas.
const POR_CASA := 2
const RADIO_CASAS := 24.0
## Las de un mapa que no trae las suyas: las dos bases y banderas entre ellas.
const CUANTAS := 6
const SIN_NOMBRE: Array[String] = ["La entrada", "El caserío", "El crucero", "La salida"]
const BASE_PROPIA := "Tu base"
const BASE_ENEMIGA := "Base enemiga"

var activa := false
var datos: DatosZonas = preload("res://datos/zonas/ajustes.tres")
## De qué ejército son las tropas del rival, y cuántas trae: 1 es lo normal.
var rival: DatosFaccion
var fuerza := 1.0
var lista: Array[Zona] = []
## La zona del Puesto de Mando del jugador.
var base := 0
var fase := Fase.PREPARACION
## La que se está atacando, o -1.
var atacada := -1
## Cuántas se han tomado. Las reconquistas no cuentan.
var conquistas := 0
## Lo producido en esta preparación.
var producido := 0
## El contraataque avisado: {zona, llega, desde}. Vacío si no hay.
var contraataque := {}
var contraataque_en := 0


## Las zonas de ese mapa: nombre y centro. Si no trae, las dos bases y las banderas que
## mejor se reparten entre ellas.
static func de_mapa(mapa: DatosMapa) -> Dictionary[String, Vector2]:
	if not mapa.zonas.is_empty():
		return mapa.zonas
	var centros: Array[Vector2] = [Vector2(mapa.inicio_jugador), Vector2(mapa.inicio_enemigo)]
	var quedan := Array(mapa.puntos_suministro)
	while centros.size() < CUANTAS and not quedan.is_empty():
		var mejor: Vector2 = quedan[0]
		for punto: Vector2 in quedan:
			if _al_mas_cercano(punto, centros) > _al_mas_cercano(mejor, centros):
				mejor = punto
		quedan.erase(mejor)
		centros.append(mejor)
	var salen: Dictionary[String, Vector2] = {BASE_PROPIA: centros[0]}
	var medias := centros.slice(2)
	medias.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		return a.distance_to(centros[0]) < b.distance_to(centros[0]))
	for i in medias.size():
		salen[SIN_NOMBRE[i]] = medias[i]
	salen[BASE_ENEMIGA] = centros[1]
	return salen


static func _al_mas_cercano(lugar: Vector2, otros: Array[Vector2]) -> float:
	var cerca := INF
	for otro in otros:
		cerca = minf(cerca, lugar.distance_to(otro))
	return cerca


## Con los Puestos y las banderas ya en su lugar, y antes de poner tropas.
func empezar(sim: Simulacion, centros: Dictionary[String, Vector2], del_rival: DatosFaccion, cuanta := 1.0) -> void:
	activa = true
	rival = del_rival
	fuerza = cuanta
	for nombre in centros:
		var nueva := Zona.new()
		nueva.nombre = nombre
		nueva.lugar = centros[nombre]
		lista.append(nueva)
	repartir(sim.mapa, sim.edificios)
	_buscar_vecinas(sim)
	base = zona_en(sim.mapa, sim.nucleo(JUGADOR).centro())
	lista[base].estado = Zona.Estado.PROPIA
	for i in lista.size():
		if i == base:
			continue
		var zona := lista[i]
		for k in sim.economia.puntos.size():
			if sim.economia.puntos[k].contiene(zona.lugar):
				zona.punto = k
		if zona.punto == -1:
			var nuevo := PuntoSuministro.new()
			nuevo.lugar = zona.lugar
			zona.punto = sim.economia.puntos.size()
			sim.economia.puntos.append(nuevo)
	for i in lista.size():
		_dar_puntos(sim, i, JUGADOR if i == base else RIVAL)
	_cerrar_paso(sim.mapa)
	sim.releer_rutas()
	_buscar_entradas(sim, base)


## A qué zona pertenece cada celda. Depende solo del terreno y de los centros: al cargar
## sale igual. Lo que no se pisa es de la zona que tenga junto.
func repartir(mapa: MapaSim, edificios: Array[Edificio] = []) -> void:
	mapa.zonas_cerradas = []
	var pisa := mapa.pisables()
	for edificio in edificios:
		for y in range(edificio.zona.position.y, edificio.zona.end.y):
			for x in range(edificio.zona.position.x, edificio.zona.end.x):
				pisa[y * mapa.ancho + x] = 1
	var de: PackedByteArray = []
	de.resize(pisa.size())
	de.fill(SIN_ZONA)
	var cola: PackedInt32Array = []
	for i in lista.size():
		var centro := Vector2i(lista[i].lugar.floor())
		de[centro.y * mapa.ancho + centro.x] = i
		cola.append(centro.y * mapa.ancho + centro.x)
	cola = _extender(de, cola, pisa, mapa.ancho)
	pisa.fill(1)
	_extender(de, cola, pisa, mapa.ancho)
	mapa.zona_de = de


## Reparte desde esas celdas hacia las que valen 1. Devuelve todas las que ya tienen zona.
static func _extender(de: PackedByteArray, cola: PackedInt32Array, pisa: PackedByteArray, ancho: int) -> PackedInt32Array:
	var total := de.size()
	var i := 0
	while i < cola.size():
		var celda := cola[i]
		i += 1
		var suya := de[celda]
		var x := celda % ancho
		if x > 0 and de[celda - 1] == SIN_ZONA and pisa[celda - 1]:
			de[celda - 1] = suya
			cola.append(celda - 1)
		if x < ancho - 1 and de[celda + 1] == SIN_ZONA and pisa[celda + 1]:
			de[celda + 1] = suya
			cola.append(celda + 1)
		if celda >= ancho and de[celda - ancho] == SIN_ZONA and pisa[celda - ancho]:
			de[celda - ancho] = suya
			cola.append(celda - ancho)
		if celda + ancho < total and de[celda + ancho] == SIN_ZONA and pisa[celda + ancho]:
			de[celda + ancho] = suya
			cola.append(celda + ancho)
	return cola


## Dos zonas son vecinas si, abiertas solo esas dos, un vehículo va del punto de una al de la
## otra. Así, en el orden que se abran, siempre hay camino desde la base.
func _buscar_vecinas(sim: Simulacion) -> void:
	var pisa := sim.rutas_vehiculo.zonas()
	var de := sim.mapa.zona_de
	var ancho := sim.mapa.ancho
	var orilla: PackedByteArray = []
	orilla.resize(de.size())
	var pares: Dictionary[Vector2i, bool] = {}
	for i in de.size() - ancho - 1:
		for otra: int in [i + 1, i + ancho, i + ancho + 1]:
			if de[otra] != de[i]:
				orilla[i] = 1
				orilla[otra] = 1
				if pisa[i] and pisa[otra]:
					pares[Vector2i(mini(de[i], de[otra]), maxi(de[i], de[otra]))] = true
		if de[i + 1] != de[i + ancho]:
			orilla[i + 1] = 1
			orilla[i + ancho] = 1
	for par in pares:
		if _se_comunican(sim, par.x, par.y, orilla):
			lista[par.x].vecinas.append(par.y)
			lista[par.y].vecinas.append(par.x)
	for zona in lista:
		zona.vecinas.sort()


func _se_comunican(sim: Simulacion, a: int, b: int, orilla: PackedByteArray) -> bool:
	var pisa := sim.rutas_vehiculo.zonas()
	var de := sim.mapa.zona_de
	var ancho := sim.mapa.ancho
	var desde := _celda_transitable(sim.rutas_vehiculo, lista[a].lugar)
	var hasta := _celda_transitable(sim.rutas_vehiculo, lista[b].lugar)
	if desde == BuscadorRutas.NINGUNA or hasta == BuscadorRutas.NINGUNA:
		return false
	var meta := hasta.y * ancho + hasta.x
	var vistas: PackedByteArray = []
	vistas.resize(de.size())
	var cola: PackedInt32Array = [desde.y * ancho + desde.x]
	vistas[cola[0]] = 1
	var k := 0
	while k < cola.size():
		var celda := cola[k]
		k += 1
		if celda == meta:
			return true
		# En la orilla del mapa no cabe ningún vehículo: de aquí nunca se sale.
		for otra: int in [celda - 1, celda + 1, celda - ancho, celda + ancho]:
			if vistas[otra] or pisa[otra] == 0:
				continue
			vistas[otra] = 1
			if orilla[otra] == 0 or _cabe_entre(de, otra, ancho, a, b):
				cola.append(otra)
	return false


## Si alrededor de esa celda todo es de una de esas dos zonas.
static func _cabe_entre(de: PackedByteArray, celda: int, ancho: int, a: int, b: int) -> bool:
	for fila: int in [celda - ancho, celda, celda + ancho]:
		for i in range(fila - 1, fila + 2):
			if de[i] != a and de[i] != b:
				return false
	return true


func _cerrar_paso(mapa: MapaSim) -> void:
	var cerradas: PackedByteArray = []
	for zona in lista:
		cerradas.append(int(zona.estado == Zona.Estado.CERRADA))
	mapa.zonas_cerradas = cerradas


static func zona_en(mapa: MapaSim, lugar: Vector2) -> int:
	var celda := Vector2i(lugar.floor())
	return mapa.zona_de[celda.y * mapa.ancho + celda.x] if mapa.contiene(celda) and mapa.zona_de else -1


## Las que se pueden desbloquear ahora: cerradas y pegadas a una propia.
func disponibles() -> PackedInt32Array:
	var salen: PackedInt32Array = []
	if activa and fase == Fase.PREPARACION:
		for i in lista.size():
			if lista[i].estado == Zona.Estado.CERRADA and Array(lista[i].vecinas).any(func(v: int) -> bool:
					return lista[v].estado == Zona.Estado.PROPIA):
				salen.append(i)
	return salen


func en(estado: Zona.Estado) -> PackedInt32Array:
	var salen: PackedInt32Array = []
	for i in lista.size():
		if lista[i].estado == estado:
			salen.append(i)
	return salen


## Ticks que hay que aguantar en su punto.
func hace_falta(zona: Zona) -> int:
	return (datos.segundos_de_reconquista if zona.estado == Zona.Estado.PERDIDA else datos.segundos_de_dominio) \
		* Simulacion.TICKS_POR_SEGUNDO


## Segundos del contador que faltan para la siguiente oleada, o -1 si ya no hay más.
func falta_oleada(zona: Zona) -> float:
	if zona.estado != Zona.Estado.ATACADA or zona.oleada >= datos.oleadas_en.size():
		return -1.0
	return maxf(datos.oleadas_en[zona.oleada] - float(zona.avance) / Simulacion.TICKS_POR_SEGUNDO, 0.0)


## Los defensores que siguen en pie.
func quedan(sim: Simulacion, zona: Zona) -> int:
	return _vivos(sim, zona.defensores).size()


## Lo que de verdad entra de esa ganancia: en preparación hay un tope.
func permitir(bando: int, cuanto: int) -> int:
	if not activa or bando != JUGADOR or fase != Fase.PREPARACION:
		return cuanto
	var entra := clampi(datos.tope_de_produccion - producido, 0, cuanto)
	producido += entra
	return entra


## El Puesto del jugador solo lo atacan los contraataques que van por él: desde la zona de
## al lado se alcanza a ver, y un tropiezo ahí acabaría la partida.
func a_salvo(edificio: Edificio) -> bool:
	return activa and edificio.bando == JUGADOR and edificio.datos.es_nucleo and lista[base].atacantes.is_empty()


## Si el jugador sigue produciendo.
func produce() -> bool:
	return not activa or fase != Fase.PREPARACION or producido < datos.tope_de_produccion


## Abre una zona vecina y empieza el ataque. No hace nada si no se puede.
func desbloquear(sim: Simulacion, cual: int) -> void:
	if not disponibles().has(cual):
		return
	fase = Fase.ATAQUE
	atacada = cual
	contraataque = {}
	contraataque_en = sim.tick + datos.segundos_primer_contraataque * Simulacion.TICKS_POR_SEGUNDO
	lista[cual].estado = Zona.Estado.ATACADA
	_cerrar_paso(sim.mapa)
	sim.releer_rutas()
	_buscar_entradas(sim, cual)
	_poner_defensores(sim, cual)
	sim.anotar({tipo = Simulacion.Evento.ZONA_ABIERTA, zona = cual})


func avanzar(sim: Simulacion) -> void:
	if not activa or not sim.desenlace.is_empty():
		return
	if sim.tick % TICKS_POR_REVISION == 0:
		_revisar_puntos(sim)
		if sim.desenlace.is_empty() and fase == Fase.ATAQUE and atacada != -1:
			_contraatacar(sim)
	if sim.tick % TICKS_ENTRE_ORDENES == 0:
		_empujar(sim)


func _revisar_puntos(sim: Simulacion) -> void:
	var mios: PackedInt32Array = []
	var suyos: PackedInt32Array = []
	mios.resize(lista.size())
	suyos.resize(lista.size())
	for unidad in sim.unidades:
		var i := zona_en(sim.mapa, unidad.posicion)
		if i >= 0 and lista[i].punto >= 0 and unidad.vida > 0.0 and sim.economia.puntos[lista[i].punto].contiene(unidad.posicion):
			if unidad.bando == JUGADOR:
				mios[i] += 1
			else:
				suyos[i] += 1
	for i in lista.size():
		var zona := lista[i]
		if zona.punto == -1 or zona.estado == Zona.Estado.CERRADA:
			continue
		_despedir(sim, zona)
		zona.en_disputa = mios[i] > 0 and suyos[i] > 0
		if zona.estado == Zona.Estado.PROPIA:
			_cuidar(sim, i, suyos[i] > 0 and mios[i] == 0)
		else:
			_tomar(sim, i, mios[i], suyos[i])
		_pintar_punto(sim, zona)
		if not sim.desenlace.is_empty():
			return


## Una zona propia: si el enemigo se queda solo en el punto, se pierde.
func _cuidar(sim: Simulacion, i: int, invadida: bool) -> void:
	var zona := lista[i]
	zona.asedio = maxi(zona.asedio + (TICKS_POR_REVISION if invadida else -TICKS_POR_REVISION), 0)
	if zona.asedio < datos.segundos_para_perder * Simulacion.TICKS_POR_SEGUNDO:
		return
	zona.estado = Zona.Estado.PERDIDA
	_reiniciar(zona)
	zona.limpia = false
	zona.rematan = false
	zona.atacantes = []
	zona.defensores = []
	for unidad in sim.unidades:
		if unidad.bando == RIVAL and zona_en(sim.mapa, unidad.posicion) == i:
			zona.defensores.append(unidad.id)
	_dar_puntos(sim, i, RIVAL)
	sim.informe.capturas[RIVAL] += 1
	sim.anotar({tipo = Simulacion.Evento.ZONA_PERDIDA, zona = i})


func _tomar(sim: Simulacion, i: int, mios: int, suyos: int) -> void:
	var zona := lista[i]
	if not zona.limpia:
		var vivos := _vivos(sim, zona.defensores)
		if vivos.is_empty():
			zona.limpia = true
			_dar_tregua(zona)
			sim.anotar({tipo = Simulacion.Evento.ZONA_SIN_DEFENSORES, zona = i})
		elif vivos.size() <= datos.ultimos_defensores and not zona.rematan:
			# Que nadie tenga que buscar casa por casa al último.
			zona.rematan = true
			sim.ordenar(Orden.avanzar(RIVAL, vivos, zona.lugar))
		return
	_revisar_oleada(sim, i)
	if zona.atacantes:
		_esperar_contraataque()
	if mios > 0:
		zona.sola = 0
		if suyos == 0 and zona.atacantes.is_empty():
			if zona.tregua > 0:
				zona.tregua = maxi(zona.tregua - TICKS_POR_REVISION, 0)
				_esperar_contraataque()
			else:
				zona.avance += TICKS_POR_REVISION
	elif zona.avance > 0:
		zona.sola += TICKS_POR_REVISION
		if zona.sola >= datos.segundos_de_gracia * Simulacion.TICKS_POR_SEGUNDO:
			_reiniciar(zona)
			_replegar(sim, i)
			_dar_tregua(zona)
			sim.anotar({tipo = Simulacion.Evento.ZONA_REINICIA, zona = i})
	if zona.estado == Zona.Estado.ATACADA:
		_mandar_oleadas(sim, i)
	if zona.avance >= hace_falta(zona):
		_conquistar(sim, i)


## Mientras el jugador se acomoda o pelea con una oleada, el contraataque no avanza.
func _esperar_contraataque() -> void:
	contraataque_en += TICKS_POR_REVISION
	if contraataque:
		contraataque.llega += TICKS_POR_REVISION


## Avisa cuando cae el último de la oleada. Los que se quedan tirando de lejos acaban por cargar. Si se alarga demasiado, los que queden se van.
func _revisar_oleada(sim: Simulacion, i: int) -> void:
	var zona := lista[i]
	if zona.atacantes.is_empty():
		return
	zona.atacantes = _vivos(sim, zona.atacantes)
	zona.peleando += TICKS_POR_REVISION
	if zona.peleando == datos.segundos_para_cargar * Simulacion.TICKS_POR_SEGUNDO:
		var lejos := Array(zona.atacantes).filter(func(id: int) -> bool:
			return sim.unidad(id).posicion.distance_to(zona.lugar) > PuntoSuministro.RADIO - 1.0)
		if lejos:
			sim.ordenar(Orden.mover(RIVAL, lejos, zona.lugar))
	if zona.peleando >= datos.segundos_de_oleada * Simulacion.TICKS_POR_SEGUNDO:
		_replegar(sim, i)
	if zona.atacantes.is_empty():
		zona.peleando = 0
		sim.anotar({tipo = Simulacion.Evento.OLEADA_CAE, zona = i, oleada = zona.oleada})


func _dar_tregua(zona: Zona) -> void:
	if zona.estado == Zona.Estado.ATACADA:
		zona.tregua = datos.segundos_para_acomodarse * Simulacion.TICKS_POR_SEGUNDO


## El jugador ya está listo: que empiece el contador.
func acabar_tregua() -> void:
	if activa and atacada != -1 and lista[atacada].limpia:
		lista[atacada].tregua = 0


## Echaron al jugador: los que llegaron se van y el siguiente intento empieza de cero. Si se
## quedaran en el punto, desde ahí le tirarían a cada recluta que sale del Puesto.
func _replegar(sim: Simulacion, i: int) -> void:
	var zona := lista[i]
	var vivos := _vivos(sim, zona.atacantes)
	zona.atacantes = []
	if vivos.is_empty():
		return
	zona.se_van.append_array(vivos)
	sim.ordenar(Orden.mover(RIVAL, zona.se_van, zona.vino))


## Los que se repliegan dejan el mapa en cuanto nadie los ve.
func _despedir(sim: Simulacion, zona: Zona) -> void:
	if zona.se_van.is_empty():
		return
	zona.se_van = _vivos(sim, zona.se_van)
	for id in zona.se_van:
		var unidad := sim.unidad(id)
		if not sim.es_visible(unidad):
			sim.marcharse(unidad)
	zona.se_van = _vivos(sim, zona.se_van)


func _reiniciar(zona: Zona) -> void:
	zona.avance = 0
	zona.sola = 0
	zona.oleada = 0
	zona.asedio = 0
	zona.peleando = 0
	zona.viene = Vector2.INF


func _mandar_oleadas(sim: Simulacion, i: int) -> void:
	var zona := lista[i]
	var falta := falta_oleada(zona)
	if falta < 0.0 or zona.avance == 0:
		return
	if zona.viene == Vector2.INF and falta <= datos.segundos_de_aviso:
		zona.viene = _elegir_entrada(sim, zona)
		sim.anotar({tipo = Simulacion.Evento.OLEADA_VIENE, zona = i, lugar = zona.viene, oleada = zona.oleada + 1})
	if falta > 0.0:
		return
	var ultima := zona.oleada == datos.oleadas_en.size() - 1
	var soldados := _en_zona(DatosZonas.de(datos.oleadas, zona.oleada) + datos.mas_por_zona * conquistas)
	zona.atacantes = _vivos(sim, zona.atacantes)
	zona.atacantes.append_array(_llegar(sim, zona.viene, soldados,
		DatosZonas.de(datos.vehiculos_de_oleada, conquistas) if ultima else 0, zona.lugar))
	zona.oleada += 1
	zona.vino = zona.viene
	zona.viene = Vector2.INF


func _conquistar(sim: Simulacion, i: int) -> void:
	var zona := lista[i]
	var nueva := zona.estado == Zona.Estado.ATACADA
	zona.estado = Zona.Estado.PROPIA
	_reiniciar(zona)
	zona.en_disputa = false
	zona.defensores = []
	zona.atacantes = []
	_dar_puntos(sim, i, JUGADOR)
	sim.informe.capturas[JUGADOR] += 1
	for unidad in sim.unidades:
		if unidad.bando == JUGADOR and sim.economia.puntos[zona.punto].contiene(unidad.posicion):
			Escalafon.premiar(sim, unidad, Escalafon.POR_CAPTURAR)
	for edificio in sim.edificios:
		if edificio.bando == RIVAL and edificio.vida > 0.0 and zona_en(sim.mapa, edificio.centro()) == i:
			edificio.vida = 0.0
			sim.anotar({tipo = Simulacion.Evento.DERRUMBE, id = edificio.id})
	var premio := 0
	if nueva:
		premio = datos.recompensa + datos.recompensa_por_zona * conquistas
		conquistas += 1
		atacada = -1
		contraataque = {}
		sim.economia.mover(JUGADOR, "zonas", premio)
	sim.anotar({tipo = Simulacion.Evento.ZONA_TOMADA, zona = i, premio = premio})
	if en(Zona.Estado.PROPIA).size() == lista.size():
		sim.desenlace = {ganador = JUGADOR, tick = sim.tick, por_zonas = true}
	elif atacada == -1:
		_retirar(sim)
		if en(Zona.Estado.PERDIDA).is_empty():
			fase = Fase.PREPARACION
			producido = 0


## Tomada la zona, el resto se va: a quien el jugador está viendo se rinde o vuela su
## vehículo. Solo se quedan los que cuidan una zona perdida.
func _retirar(sim: Simulacion) -> void:
	var se_quedan: Dictionary[int, bool] = {}
	for zona in lista:
		if zona.estado == Zona.Estado.PERDIDA:
			for id in zona.defensores:
				se_quedan[id] = true
	for unidad in sim.unidades.duplicate():
		if unidad.bando != RIVAL or unidad.vida <= 0.0 or se_quedan.has(unidad.id):
			continue
		if not sim.es_visible(unidad):
			sim.marcharse(unidad)
		elif unidad.datos.es_vehiculo:
			unidad.vida = 0.0
		else:
			sim.guarnicion.salir(sim, unidad)
			sim.cautivos.rendir(sim, unidad)


func _contraatacar(sim: Simulacion) -> void:
	if conquistas < datos.contraataques_desde:
		return
	if contraataque.is_empty():
		if sim.tick < contraataque_en:
			return
		var blancos := expuestas()
		if blancos.is_empty():
			return
		var cual := blancos[hash([sim.tick, conquistas]) % blancos.size()]
		contraataque = {zona = cual, desde = _entrada_de_contraataque(sim, cual),
			llega = sim.tick + datos.segundos_de_alerta * Simulacion.TICKS_POR_SEGUNDO}
		sim.anotar({tipo = Simulacion.Evento.CONTRAATAQUE, zona = cual, lugar = contraataque.desde})
	elif sim.tick >= contraataque.llega:
		var zona := lista[contraataque.zona]
		# En ese tiempo pudo perderla o llenarse de soldados propios la entrada.
		if zona.estado == Zona.Estado.PROPIA:
			var ids := _llegar(sim, _entrada_de_contraataque(sim, contraataque.zona),
				_cuantos(DatosZonas.de(datos.contraataque, conquistas - 1)),
				DatosZonas.de(datos.vehiculos_de_contraataque, conquistas - 1), _meta(sim, contraataque.zona))
			zona.atacantes = _vivos(sim, zona.atacantes)
			zona.atacantes.append_array(ids)
		contraataque = {}
		contraataque_en = sim.tick + datos.segundos_entre_contraataques * Simulacion.TICKS_POR_SEGUNDO


## Las propias que colindan con una del enemigo: solo a esas puede llegar.
func expuestas() -> PackedInt32Array:
	var salen: PackedInt32Array = []
	for i in en(Zona.Estado.PROPIA):
		if Array(lista[i].vecinas).any(func(v: int) -> bool: return lista[v].es_del_rival()):
			salen.append(i)
	return salen


## Por el lado que da a la zona enemiga más próxima.
func _entrada_de_contraataque(sim: Simulacion, cual: int) -> Vector2:
	var zona := lista[cual]
	var mejor := Vector2.INF
	var menos := INF
	for entrada in zona.entradas:
		var lejos := 0.0 if _testigo(sim, entrada) >= SIN_TESTIGOS else 1000.0
		var cerca := INF
		for v in zona.vecinas:
			if lista[v].es_del_rival():
				cerca = minf(cerca, entrada.distance_to(lista[v].lugar))
		if lejos + cerca < menos:
			menos = lejos + cerca
			mejor = entrada
	return mejor


## Una al azar, sin repetir la última, donde nadie los vea llegar.
func _elegir_entrada(sim: Simulacion, zona: Zona) -> Vector2:
	var sirven: PackedVector2Array = []
	var mejor := zona.entradas[0]
	for entrada in zona.entradas:
		var lejos := _testigo(sim, entrada)
		if lejos >= SIN_TESTIGOS and entrada != zona.vino:
			sirven.append(entrada)
		if lejos > _testigo(sim, mejor):
			mejor = entrada
	return sirven[hash([sim.tick, zona.oleada, zona.lugar]) % sirven.size()] if sirven else mejor


## Metros al soldado del jugador más próximo.
func _testigo(sim: Simulacion, lugar: Vector2) -> float:
	var cerca := INF
	for unidad in sim.unidades:
		if unidad.bando == JUGADOR:
			cerca = minf(cerca, unidad.posicion.distance_to(lugar))
	return cerca


## Un lugar por rumbo, a la distancia pedida caminando y por donde también cabe un vehículo.
func _buscar_entradas(sim: Simulacion, i: int) -> void:
	var zona := lista[i]
	var mapa := sim.mapa
	var rutas := sim.rutas_vehiculo
	var origen := _celda_transitable(rutas, zona.lugar)
	if origen == BuscadorRutas.NINGUNA:
		rutas = sim.rutas
		origen = _celda_transitable(rutas, zona.lugar)
	var numero := rutas.zona(origen)
	var de := rutas.zonas()
	var ancho := mapa.ancho
	var pasos: PackedInt32Array = []
	pasos.resize(de.size())
	var cola: PackedInt32Array = [origen.y * ancho + origen.x]
	pasos[cola[0]] = 1
	var mejores: PackedInt32Array = []
	var errores: PackedInt32Array = []
	mejores.resize(RUMBOS)
	errores.resize(RUMBOS)
	mejores.fill(-1)
	errores.fill(1 << 30)
	var k := 0
	while k < cola.size():
		var celda := cola[k]
		k += 1
		var lejos := pasos[celda]
		# Los pasos van en cruz: en diagonal son cuatro por cada tres metros.
		var error := absi(lejos * 3 / 4 - datos.metros_de_entrada)
		var rumbo := posmod(floori(Vector2(celda % ancho - origen.x, celda / ancho - origen.y).angle() / TAU * RUMBOS), RUMBOS)
		if error < errores[rumbo]:
			errores[rumbo] = error
			mejores[rumbo] = celda
		for otra: int in [celda - 1, celda + 1, celda - ancho, celda + ancho]:
			if otra >= 0 and otra < pasos.size() and pasos[otra] == 0 and absi(otra % ancho - celda % ancho) <= 1 and de[otra] == numero and mapa.zona_de[otra] == i:
				pasos[otra] = lejos + 1
				cola.append(otra)
	var salen: PackedVector2Array = []
	var minimo := datos.metros_de_entrada / 2
	while salen.is_empty():
		for celda in mejores:
			if celda != -1 and pasos[celda] * 3 / 4 >= minimo:
				salen.append(Vector2(celda % ancho, celda / ancho) + Vector2(0.5, 0.5))
		if minimo == 0:
			break
		minimo /= 2
	zona.entradas = salen


static func _celda_transitable(rutas: BuscadorRutas, lugar: Vector2) -> Vector2i:
	var centro := Vector2i(lugar.floor())
	if rutas.zona(centro):
		return centro
	for radio in range(1, 9):
		for celda in BuscadorRutas.contorno(Rect2i(centro, Vector2i.ONE).grow(radio)):
			if rutas.zona(celda):
				return celda
	return BuscadorRutas.NINGUNA


func _poner_defensores(sim: Simulacion, i: int) -> void:
	var zona := lista[i]
	var a_pie: PackedInt32Array = []
	var soldados := _en_zona(DatosZonas.de(datos.defensores, conquistas))
	for k in soldados:
		# Los primeros junto al punto; los demás, en anillo.
		var lugar := zona.lugar + Vector2.from_angle(TAU * k / soldados) * (4.0 if k % 2 == 0 else 12.0)
		var nuevo := _crear(sim, _soldado(k), lugar)
		if nuevo:
			nuevo.mirando = zona.lugar.direction_to(nuevo.posicion)
			a_pie.append(nuevo.id)
	zona.defensores = a_pie.duplicate()
	for k in _tope(sim, DatosZonas.de(datos.vehiculos_de_defensa, conquistas)):
		var vehiculo := _crear(sim, _vehiculo(k), zona.lugar + Vector2.from_angle(TAU * k / 3.0 + 0.6) * 9.0)
		if vehiculo:
			zona.defensores.append(vehiculo.id)
	# La mitad se mete a las casas de junto al punto.
	var casas := sim.casas.filter(func(c: Casa) -> bool:
		return c.vida > 0.0 and c.centro().distance_to(zona.lugar) <= RADIO_CASAS and zona_en(sim.mapa, c.centro()) == i)
	casas.sort_custom(func(a: Casa, b: Casa) -> bool:
		var de_a := a.centro().distance_to(zona.lugar)
		var de_b := b.centro().distance_to(zona.lugar)
		return a.id > b.id if de_a == de_b else de_a < de_b)
	var adentro := a_pie.size() / 2
	for k in mini(casas.size(), ceili(float(adentro) / POR_CASA)):
		sim.ordenar(Orden.entrar(RIVAL, a_pie.slice(k * POR_CASA, mini((k + 1) * POR_CASA, adentro)), casas[k].id))


## Tropas nuevas que llegan por ahí y van a esa meta. Devuelve sus números.
func _llegar(sim: Simulacion, desde: Vector2, soldados: int, vehiculos: int, hacia: Vector2) -> PackedInt32Array:
	var ids: PackedInt32Array = []
	for k in _tope(sim, vehiculos + soldados):
		var nuevo := _crear(sim, _vehiculo(k) if k < vehiculos
			else _soldado(k - vehiculos), desde)
		if nuevo:
			nuevo.mirando = desde.direction_to(hacia)
			ids.append(nuevo.id)
	if ids:
		sim.ordenar(Orden.avanzar(RIVAL, ids, hacia))
	return ids


## Si ahí hay una casa, a un lado de ella.
func _crear(sim: Simulacion, que: DatosUnidad, lugar: Vector2) -> Unidad:
	var celda := _celda_transitable(sim.rutas, lugar)
	return null if celda == BuscadorRutas.NINGUNA else sim.crear_unidad(que, RIVAL, Vector2(celda) + Vector2(0.5, 0.5))


## En la primera zona vienen puros fusileros: contra lo del arranque, una ametralladora decide sola.
func _soldado(cual: int) -> DatosUnidad:
	return rival.tropa_de_zonas[cual % rival.tropa_de_zonas.size() if conquistas else 0]


## Con cada zona tomada traen algo más pesado.
func _vehiculo(cual: int) -> DatosUnidad:
	return rival.vehiculos_de_zonas[clampi(conquistas - 1 - cual, 0, rival.vehiculos_de_zonas.size() - 1)]


func _cuantos(normal: int) -> int:
	return maxi(roundi(normal * fuerza), 1)


## Las primeras zonas traen menos, pero nunca uno solo.
func _en_zona(normal: int) -> int:
	return maxi(roundi(normal * fuerza * DatosZonas.de(datos.medida, conquistas) / 100.0), 2)


func _tope(sim: Simulacion, pedidos: int) -> int:
	return clampi(datos.enemigos_maximos - sim.tropas(RIVAL), 0, pedidos)


## A dónde va quien ataca esa zona: su punto o, en la base, el Puesto.
func _meta(sim: Simulacion, cual: int) -> Vector2:
	if cual != base:
		return lista[cual].lugar
	var puesto := sim.nucleo(JUGADOR)
	return puesto.fachada(sim.mapa.inicio_jugador) if puesto else lista[cual].lugar


## Quien venía por una zona y se quedó sin nada que hacer sigue hacia ella.
func _empujar(sim: Simulacion) -> void:
	for i in lista.size():
		var zona := lista[i]
		if zona.atacantes.is_empty():
			continue
		zona.atacantes = _vivos(sim, zona.atacantes)
		var meta := _meta(sim, i)
		var siguen: PackedInt32Array = []
		for id in zona.atacantes:
			var unidad := sim.unidad(id)
			if unidad.tarea == null and unidad.objetivo == 0 and unidad.dentro == 0 and unidad.dron == 0 \
					and (i == base or unidad.posicion.distance_to(meta) > PuntoSuministro.RADIO - 1.0):
				siguen.append(id)
		if siguen:
			sim.ordenar(Orden.atacar(RIVAL, siguen, sim.nucleo(JUGADOR).id) if i == base and sim.nucleo(JUGADOR)
				else Orden.avanzar(RIVAL, siguen, meta))


func _vivos(sim: Simulacion, ids: PackedInt32Array) -> PackedInt32Array:
	var salen: PackedInt32Array = []
	for id in ids:
		var unidad := sim.unidad(id)
		if unidad and unidad.vida > 0.0:
			salen.append(id)
	return salen


## Todas las banderas de una zona son de quien la tiene.
func _dar_puntos(sim: Simulacion, cual: int, a: int) -> void:
	for punto in sim.economia.puntos:
		if zona_en(sim.mapa, punto.lugar) == cual:
			punto.bando = a
			punto.dominio = 1.0 if a == JUGADOR else -1.0
			punto.disputado = false


## La bandera del punto sube con el contador, y baja si te la están quitando.
func _pintar_punto(sim: Simulacion, zona: Zona) -> void:
	var punto := sim.economia.puntos[zona.punto]
	punto.disputado = zona.en_disputa
	if zona.estado == Zona.Estado.PROPIA:
		punto.dominio = 1.0 - minf(float(zona.asedio) / (datos.segundos_para_perder * Simulacion.TICKS_POR_SEGUNDO), 0.95)
	else:
		punto.dominio = float(zona.avance) / hace_falta(zona) if zona.avance else -1.0


func estado() -> Array:
	return [activa, fase, atacada, conquistas, producido, contraataque, contraataque_en,
		lista.map(func(z: Zona) -> Array: return z.resumen())] if activa else []


func guardar() -> Dictionary:
	return EstadoPartida.campos(self) if activa else {}


## Antes de poner edificios: la reparte sobre el terreno original. Null si pide algo que no hay.
static func restaurar(guardadas: Dictionary, mapa: MapaSim) -> Zonas:
	var zonas := new()
	if guardadas.is_empty():
		return zonas
	var resto := guardadas.duplicate()
	zonas.rival = EstadoPartida.recurso(resto.rival) as DatosFaccion
	if zonas.rival == null:
		return null
	for guardada: Dictionary in resto.lista:
		var zona := Zona.new()
		EstadoPartida.poner_campos(zona, guardada)
		zonas.lista.append(zona)
	resto.erase("rival")
	resto.erase("lista")
	if not EstadoPartida.poner_campos(zonas, resto):
		return null
	zonas.repartir(mapa)
	zonas._cerrar_paso(mapa)
	return zonas
