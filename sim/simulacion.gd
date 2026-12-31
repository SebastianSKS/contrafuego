class_name Simulacion
extends RefCounted
## La partida. Avanza a pasos fijos y solo cambia mediante órdenes:
## con el mismo mapa, semilla y órdenes, el resultado es siempre igual.

## Lo que pasó en un tick, para que la vista y el sonido lo muestren.
enum Evento { DISPARO, IMPACTO, BAJA, DERRUMBE, CAPTURA, OBRA, OBRA_TERMINADA, DERRUMBE_CASA,
	HERIDO, SALVADO, ASCENSO, DRON_CAE, DRON_ESTALLA,
	ENTREGA,
	DEFENSA_LISTA, DEFENSA_CAE, DEFENSA_IMPEDIDA, MINA,
	## Se rompió un muro o cayó un árbol; cayó un puente; un ingeniero lo levantó.
	ROTURA, DERRUMBE_PUENTE, PUENTE_LISTO,
	## Un soldado subió a un vehículo.
	SUBE,
	## Se rindió, lo tomaron prisionero, lo entregaron en la base o quedó libre.
	RENDIDO, PRESO, ENTREGADO, LIBRE,
	## Una patrulla terminó con una casa o con toda su zona.
	CASA_LIMPIA, ZONA_LIMPIA,
	## Alguien lanzó una granada; una de humo empezó a soltarlo.
	LANZA, HUMO,
	## Un fortín se quedó sin gente; alguien se quedó con él.
	FORTIN_VACIO, FORTIN_TOMADO,
	## Alguien pidió un avión o un helicóptero; lo derribaron; cayó una bomba de fuego.
	AIRE_VIENE, AIRE_CAE, BOMBA,
	## Modo por zonas: se desbloqueó, cayó el último defensor, el contador volvió a empezar,
	## se avisa por dónde viene una oleada, se tomó, se perdió, y a cuál va un contraataque.
	ZONA_ABIERTA, ZONA_SIN_DEFENSORES, ZONA_REINICIA, OLEADA_VIENE, ZONA_TOMADA, ZONA_PERDIDA, CONTRAATAQUE,
	## Alguien dejó el mapa sin que nadie lo viera.
	SE_FUE,
	## Un hospital completó un pelotón.
	REFUERZO,
	## Cayó el último de una oleada.
	OLEADA_CAE,
	## La interferencia enemiga hizo volver a un dron.
	DRON_SIN_SENAL,
	## Unos fortines con gente quedaron aislados de su base avanzada.
	CADENA_CORTADA,
	## Un edificio terminó una mejora.
	MEJORA_LISTA,
	## Un vehículo dañado se tapó con humo.
	CORTINA,
	## Un ingeniero desarmó los restos de un vehículo.
	CHATARRA,
	## Alguien pidió algo por radio o un comandante contestó: ver Mando.Clase.
	RADIO,
	## Un soldado le gritó algo a los que tiene cerca: ver Voces.
	VOZ }
## Por qué no se puede construir en un lugar o reclutar en un edificio.
enum Impedimento { NINGUNO, SIN_SUMINISTROS, OCUPADO, LEJOS, HAY_SOLDADOS, EN_PUNTO,
	SIN_TERMINAR, COLA_LLENA, MUCHAS_TROPAS, CIERRA_PASO, SIN_SALIDA,
	MUCHAS_DEFENSAS, SIN_CAMINO, SIN_PUNTO, YA_HAY,
	SIN_AVANZADA, MUCHOS_FORTINES,
	SIN_TALLER, EN_ESPERA,
	ZONA_CERRADA,
	SIN_ZANJA, JUNTO_AL_RIVAL,
	SOLO_EN_PELOTON,
	MUCHAS_AVANZADAS, BAJO_FUEGO, OCUPADO_CON_OTRA, UNA_SOLA,
	SIN_APOYO }
## Tareas que no terminan al dejar de caminar: cada una tiene quien la dé por cumplida.
const CON_ENCARGADO: Array[Orden.Tipo] = [Orden.Tipo.ATACAR, Orden.Tipo.ATENDER, Orden.Tipo.FORTIFICAR,
	Orden.Tipo.RETIRAR, Orden.Tipo.BOMBARDEAR, Orden.Tipo.ENTRAR, Orden.Tipo.REPARAR,
	Orden.Tipo.SUBIR, Orden.Tipo.BAJAR, Orden.Tipo.ARRASTRAR, Orden.Tipo.LANZAR, Orden.Tipo.FORTIFICAR_CASA,
	Orden.Tipo.ATRINCHERARSE, Orden.Tipo.SUPRIMIR]
## Órdenes que no interrumpen lo que se estaba haciendo.
const AL_PASO: Array[Orden.Tipo] = [Orden.Tipo.DRON, Orden.Tipo.LANZAR, Orden.Tipo.ALTO_EL_FUEGO, Orden.Tipo.ORIENTAR,
	Orden.Tipo.AZOTEA, Orden.Tipo.HACER_ESCUADRA, Orden.Tipo.RESERVA]
## Las que mandan pelear: levantan el alto el fuego.
const DE_COMBATE: Array[Orden.Tipo] = [Orden.Tipo.AVANZAR, Orden.Tipo.ATACAR, Orden.Tipo.PATRULLAR, Orden.Tipo.BOMBARDEAR,
	Orden.Tipo.SUPRIMIR]
## Las que se cumplen tirando desde donde ya se alcanza.
const DE_FUEGO: Array[Orden.Tipo] = [Orden.Tipo.ATACAR, Orden.Tipo.BOMBARDEAR, Orden.Tipo.SUPRIMIR]

## Ganador cuando los dos bandos caen en el mismo tick.
const EMPATE := -1
## Metros desde un edificio propio terminado hasta donde se puede construir.
const RADIO_OBRA := 20.0
## Bases avanzadas a la vez, y cuánto encarece cada una a la siguiente.
const AVANZADAS := 3
const ENCARECE := 0.2
## Parte de su costo que devuelve un edificio al desmontarlo.
const RESCATE := 0.5
## Y desde un punto propio hasta la base avanzada.
const RADIO_AVANZADA := 22.0
## Soldados por bando, contando los que están en cola. Mantiene el juego fluido.
const TROPAS_MAXIMAS := 50

const TICKS_POR_SEGUNDO := 20
const DURACION_TICK := 1.0 / TICKS_POR_SEGUNDO

var mapa: MapaSim
var rutas: BuscadorRutas
## Las de los vehículos, que no caben por donde pasa un soldado.
var rutas_vehiculo: BuscadorRutas
## Las de quien rompe muros y árboles a su paso.
var rutas_tanque: BuscadorRutas
var movimiento: Movimiento
var combate: Combate
var granadas := Granadas.new()
var ia_soldado := IASoldado.new()
var iniciativa := Iniciativa.new()
var voces := Voces.new()
var mando := Mando.new()
var sanidad := Sanidad.new()
var pelotones := Pelotones.new()
var vuelo := Vuelo.new()
var aviacion := Aviacion.new()
var ingenieria := Ingenieria.new()
var guarnicion := Guarnicion.new()
var fortines := Fortines.new()
var transporte := Transporte.new()
var registro := Patrullas.new()
var informe := Informe.new()
var rescate := Rescate.new()
var cautivos := Cautivos.new()
var destrozos := Destrozos.new()
var economia := Economia.new()
var acarreo := Acarreo.new()
## Por bando, los edificios que puede levantar.
var construibles: Array[Array] = [[], []]
var tick := 0
var unidades: Array[Unidad] = []
## Los que cayeron y aún se pueden salvar. No están en "unidades": nadie les tira.
var heridos: Array[Unidad] = []
## Los que se rindieron y los prisioneros que aún caminan. Tampoco están en "unidades".
var rendidos: Array[Unidad] = []
## Los que van dentro de un vehículo. Tampoco están en "unidades".
var a_bordo: Array[Unidad] = []
## Los que están en el aire. No son unidades: nada de lo que pasa en el suelo les afecta.
var drones: Array[Dron] = []
## Las que levantaron los ingenieros, también las que están en obra.
var defensas: Array[Defensa] = []
## Las zonas que hay soldados registrando.
var patrullas: Array[Patrulla] = []
## Incluye los destruidos, que ya no estorban, para que los ids no cambien.
var edificios: Array[Edificio] = []
## Las del pueblo, también las caídas. No son de ningún bando.
var casas: Array[Casa] = []
## Los del mapa, también los caídos.
var puentes: Array[Puente] = []
## Nubes de humo: {lugar, radio, desde, hasta}. Los dos últimos, en ticks.
var humos: Array[Dictionary] = []
## Vacío mientras se juega. Al terminar: {ganador, tick}.
var desenlace := {}
## Soldados que ha perdido cada bando.
var bajas: PackedInt32Array = [0, 0]
## Heridos que cada bando ha levantado.
var salvados: PackedInt32Array = [0, 0]
## Prisioneros que cada bando llevó a su base.
var presos: PackedInt32Array = [0, 0]
var conquista := Conquista.new()
var zonas := Zonas.new()
## Solo los del último tick.
var eventos: Array[Dictionary] = []

var _por_id: Dictionary[int, Unidad] = {}
var _siguiente_id := 1
var _ordenes: Array[Orden] = []


func _init(mapa_de_partida: MapaSim, semilla := 1) -> void:
	mapa = mapa_de_partida
	rutas = BuscadorRutas.new(mapa)
	rutas_vehiculo = BuscadorRutas.new(mapa, rutas)
	rutas_tanque = BuscadorRutas.new(mapa, rutas, true)
	movimiento = Movimiento.new(rutas, rutas_vehiculo, rutas_tanque)
	combate = Combate.new(semilla)
	casas = Casa.de_mapa(mapa)
	puentes = Puente.de_mapa(mapa)


## Coloca una unidad en el lugar libre más cercano. Devuelve null si no hay ninguno.
func crear_unidad(datos: DatosUnidad, bando: int, cerca_de: Vector2) -> Unidad:
	var suyas := rutas_vehiculo if datos.es_vehiculo else rutas
	var zona := suyas.zona(Vector2i(cerca_de.floor()))
	if zona == 0 and datos.es_vehiculo:
		# Ahí cabría un soldado pero no un vehículo: sirve lo más próximo donde quepa.
		for radio in range(1, 9):
			for vecina in BuscadorRutas.contorno(Rect2i(Vector2i(cerca_de.floor()), Vector2i.ONE).grow(radio)):
				if zona == 0:
					zona = suyas.zona(vecina)
	if zona == 0:
		return null
	var ocupadas := _celdas_reservadas([])
	var celda := suyas.celda_cercana(cerca_de, zona,
		Formacion.ensanchar(ocupadas) if datos.es_vehiculo else ocupadas)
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
	Escalafon.bautizar(self, nueva)
	_siguiente_id += 1
	unidades.append(nueva)
	_por_id[nueva.id] = nueva
	informe.llego(nueva)
	return nueva


func nuevo_id() -> int:
	_siguiente_id += 1
	return _siguiente_id - 1


func rutas_de(datos: DatosUnidad) -> BuscadorRutas:
	if datos.aplasta:
		return rutas_tanque
	return rutas_vehiculo if datos.es_vehiculo else rutas


## Pone un edificio ya terminado, para preparar la partida. Devuelve null si ahí no cabe.
func crear_edificio(datos: DatosEdificio, bando: int, esquina: Vector2i, giro := 0) -> Edificio:
	var zona := Rect2i(esquina, datos.huella(giro))
	if not mapa.esta_despejado(zona) or _hay_soldados(zona):
		return null
	return _levantar(datos, bando, zona, giro)


## Lo que impide a ese bando construir ahí ahora, o NINGUNO.
func impedimento(datos: DatosEdificio, bando: int, esquina: Vector2i, giro := 0) -> Impedimento:
	var zona := Rect2i(esquina, datos.huella(giro))
	var centro := Vector2(zona.position) + Vector2(zona.size) / 2.0
	if mapa.esta_cerrada(Vector2i(centro.floor())):
		return Impedimento.ZONA_CERRADA
	if datos.avanzada:
		if avanzadas(bando) >= AVANZADAS:
			return Impedimento.MUCHAS_AVANZADAS
		if not economia.puntos.any(func(p: PuntoSuministro) -> bool:
				return p.bando == bando and p.lugar.distance_to(centro) <= RADIO_AVANZADA):
			return Impedimento.SIN_PUNTO
	elif datos.dotacion > 0:
		if Fortines.cuantos(self, bando, datos) >= datos.maximo:
			return Impedimento.MUCHOS_FORTINES
		if Fortines.apoyo_de(self, bando, centro, datos) == null:
			return Impedimento.SIN_AVANZADA if not datos.junto_al_nucleo else Impedimento.SIN_APOYO
	elif not edificios.any(func(e: Edificio) -> bool: return e.bando == bando and e.vida > 0.0 and e.datos.deja_construir() \
			and e.terminado() and e.fachada(centro).distance_to(centro) <= RADIO_OBRA) \
			and not (datos.junto_a_punto and economia.puntos.any(func(p: PuntoSuministro) -> bool:
				return p.bando == bando and p.lugar.distance_to(centro) <= RADIO_AVANZADA)):
		return Impedimento.LEJOS
	# Con un paso libre alrededor, ningún edificio puede encerrar a nadie.
	if _ocupada(zona.grow(1), bando):
		return Impedimento.OCUPADO
	for punto in economia.puntos:
		var cerca := punto.lugar.clamp(Vector2(zona.position), Vector2(zona.end))
		if punto.contiene(cerca):
			return Impedimento.EN_PUNTO
	if _hay_soldados(zona):
		return Impedimento.HAY_SOLDADOS
	# Lo mismo para los vehículos: que siempre quede por dónde rodearlo.
	var rincones: Variant = rutas_vehiculo.rincones_tras(zona)
	if rincones == null or unidades.any(func(u: Unidad) -> bool:
			return u.datos.es_vehiculo and Vector2i(u.posicion.floor()) in rincones):
		return Impedimento.CIERRA_PASO
	for soldado in datos.recluta:
		if soldado.es_vehiculo and _salida(soldado, zona, centro) == Vector2.INF:
			return Impedimento.SIN_SALIDA
	if economia.suministros[bando] < costo(datos, bando):
		return Impedimento.SIN_SUMINISTROS
	return Impedimento.NINGUNO


## Si en esas celdas hay algo que ese bando conoce y que no deja levantar una obra. Una
## trinchera propia no estorba: la obra tapa lo que quede debajo.
func _ocupada(zona: Rect2i, bando: int) -> bool:
	return not mapa.esta_despejado(zona) or defensas.any(func(d: Defensa) -> bool:
		return d.la_conoce(bando) and d.zona.intersects(zona) and not d.es_resto() and not (d.bando == bando and d.datos.zanja))


## De lo que ocuparía un edificio y el metro libre de alrededor, las celdas que lo impiden.
func estorbos(zona: Rect2i, bando: int) -> Array[Vector2i]:
	var suyos: Array[Vector2i] = []
	var todo := zona.grow(1)
	for y in range(todo.position.y, todo.end.y):
		for x in range(todo.position.x, todo.end.x):
			var celda := Vector2i(x, y)
			var una := Rect2i(celda, Vector2i.ONE)
			if _ocupada(una, bando) or (zona.has_point(celda) and (_hay_soldados(una)
					or economia.puntos.any(func(p: PuntoSuministro) -> bool:
						return p.contiene(p.lugar.clamp(Vector2(celda), Vector2(celda + Vector2i.ONE)))))):
				suyos.append(celda)
	return suyos


func avanzadas(bando: int) -> int:
	return edificios.reduce(func(suma: int, e: Edificio) -> int:
		return suma + int(e.bando == bando and e.vida > 0.0 and e.datos.avanzada), 0)


## Lo que le cuesta ahora a ese bando. Cada base avanzada que ya tenga encarece la siguiente.
func costo(datos: DatosEdificio, bando: int) -> int:
	return roundi(datos.costo * (1.0 + ENCARECE * avanzadas(bando)) / 5.0) * 5 if datos.avanzada else datos.costo


## Lo que impide comprarle esa mejora ahora, o NINGUNO.
func impedimento_mejora(en: Edificio, cual: int) -> Impedimento:
	if not en.terminado():
		return Impedimento.SIN_TERMINAR
	if en.mejoras.has(cual):
		return Impedimento.YA_HAY
	if en.datos.mejoras[cual].exclusiva and Array(en.mejoras).any(func(m: int) -> bool: return en.datos.mejoras[m].exclusiva):
		return Impedimento.UNA_SOLA
	if en.mejora != -1:
		return Impedimento.OCUPADO_CON_OTRA
	if economia.suministros[en.bando] < en.datos.mejoras[cual].costo:
		return Impedimento.SIN_SUMINISTROS
	return Impedimento.NINGUNO


## Lo que impide desmontarlo ahora, o NINGUNO.
func impedimento_desmontar(cual: Edificio) -> Impedimento:
	if cual.datos.es_nucleo:
		return Impedimento.YA_HAY
	return Impedimento.BAJO_FUEGO if tick - cual.atacado_en < Economia.TICKS_SIN_FUEGO else Impedimento.NINGUNO


## Lo que se recupera al desmontarlo: la mitad de lo que costó, menos lo que tenga dañado.
func rescate_de(cual: Edificio) -> int:
	return roundi(cual.datos.costo * RESCATE * cual.vida / (cual.datos.vida * lerpf(Economia.VIDA_DE_OBRA, 1.0, cual.avance)))


## Lo que impide reclutar ahí ese soldado ahora, o NINGUNO.
func impedimento_recluta(en: Edificio, cual: int) -> Impedimento:
	if not en.terminado():
		return Impedimento.SIN_TERMINAR
	if not en.datos.se_pide(cual):
		return Impedimento.SOLO_EN_PELOTON
	if en.cola.size() >= Edificio.COLA_MAXIMA:
		return Impedimento.COLA_LLENA
	var miembros := en.datos.miembros_de(cual)
	if tropas(en.bando) + miembros.size() > TROPAS_MAXIMAS:
		return Impedimento.MUCHAS_TROPAS
	if miembros.any(func(m: DatosUnidad) -> bool: return _salida(m, en.zona, en.centro()) == Vector2.INF):
		return Impedimento.SIN_SALIDA
	if economia.suministros[en.bando] < en.datos.costo_de(cual):
		return Impedimento.SIN_SUMINISTROS
	return Impedimento.NINGUNO


## Soldados de ese bando, contando heridos, a bordo y los que se están reclutando.
func tropas(bando: int) -> int:
	var suma := 0
	for actual in unidades:
		# Los camiones de la retaguardia no son de su tropa.
		suma += int(actual.bando == bando and actual.base == 0)
	for actual in heridos + a_bordo:
		suma += int(actual.bando == bando)
	for actual in edificios:
		if actual.bando == bando and actual.vida > 0.0:
			suma += actual.por_salir().size() + int(actual.repone != 0)
	return suma + aviacion.por_caer(bando)


## Saca de ese edificio a los nuevos, por el lado que da a su punto de reunión. Una escuadra
## sale completa y formada. Devuelve si hubo lugar.
func desplegar(cuales: Array[DatosUnidad], de: Edificio) -> bool:
	var con_reunion := de.reunion != Vector2.INF
	var hacia := de.reunion if con_reunion else Vector2(mapa.ancho, mapa.alto) / 2.0
	if cuales.any(func(d: DatosUnidad) -> bool: return _salida(d, de.zona, hacia) == Vector2.INF):
		return false
	var ids: PackedInt32Array = []
	var rango := int(de.suma(&"rango"))
	for datos in cuales:
		var nuevo := crear_unidad(datos, de.bando, _salida(datos, de.zona, hacia))
		if nuevo == null:
			# Ni un lugar libre en todo el mapa a donde llegar: solo falta si ya salió alguien.
			if ids.is_empty():
				return false
			continue
		nuevo.mirando = de.centro().direction_to(nuevo.posicion)
		nuevo.refuerzo = de.producto(&"dano_a_los_que_salen")
		if rango and not datos.es_vehiculo:
			nuevo.rango = rango
			nuevo.experiencia = Escalafon.UMBRALES[rango]
		# El camión no espera en la reunión: sale a trabajar.
		if not Acarreo.es_camion(datos):
			ids.append(nuevo.id)
	if cuales.size() > 1:
		agrupar(ids)
	if con_reunion and ids:
		_aplicar(Orden.mover(de.bando, ids, de.reunion))
	# Hasta que el jugador les mande algo, los comandantes pueden contar con ellos.
	for id in ids:
		unidad(id).de_reserva = mando.escucha[de.bando]
	return true


## Desde ahora son una escuadra. Su número es el de quien la encabeza o, si ya tenían
## otra, uno nuevo que no se repita.
func agrupar(ids: PackedInt32Array, numero := 0) -> void:
	if ids.is_empty():
		return
	for id in ids:
		unidad(id).escuadra = numero if numero else ids[0]
	pelotones.formar(self, ids, numero if numero else ids[0])


## De qué parte del mapa es lo que rodea a ese edificio, para un vehículo. 0 si no cabe ninguno.
func zona_de_salida(de: Edificio) -> int:
	for celda in BuscadorRutas.contorno(de.zona.grow(2)):
		if rutas_vehiculo.zona(celda) != 0:
			return rutas_vehiculo.zona(celda)
	return 0


## El lugar junto a esa zona, más cercano a "hacia", donde cabe la unidad. INF si no hay.
func _salida(datos: DatosUnidad, zona: Rect2i, hacia: Vector2) -> Vector2:
	var suyas := rutas_vehiculo if datos.es_vehiculo else rutas
	var salida := Vector2.INF
	for celda in BuscadorRutas.contorno(zona.grow(2 if datos.es_vehiculo else 1)):
		var puerta := Vector2(celda) + Vector2(0.5, 0.5)
		if suyas.zona(celda) != 0 and (salida == Vector2.INF
				or puerta.distance_squared_to(hacia) < salida.distance_squared_to(hacia)):
			salida = puerta
	return salida


func _hay_soldados(zona: Rect2i) -> bool:
	return (unidades + heridos + rendidos).any(func(u: Unidad) -> bool:
		return Rect2(zona).grow(1.5 if u.datos.es_vehiculo else 0.5).has_point(u.posicion))


func _levantar(datos: DatosEdificio, bando: int, zona: Rect2i, giro := 0) -> Edificio:
	# Si quedaban minas que nadie vio, la obra acaba con ellas.
	ingenieria.quitar_en(self, zona)
	var rodeable := mapa.esta_despejado(zona.grow(1))
	mapa.edificar(zona)
	if rodeable:
		rutas.cerrar_bloque(zona)
		rutas_vehiculo.bloquear_vehiculos(zona)
		rutas_tanque.bloquear_vehiculos(zona)
	else:
		releer_rutas()
	ia_soldado.olvidar_sitios()
	iniciativa.olvidar_sitios()
	apartar_destinos()
	var nuevo := Edificio.new()
	nuevo.id = -edificios.size() - 1
	nuevo.bando = bando
	nuevo.datos = datos
	nuevo.vida = datos.vida
	nuevo.zona = zona
	nuevo.giro = giro
	nuevo.descubierto = datos.es_nucleo
	edificios.append(nuevo)
	return nuevo


## Cambió por dónde se pasa en buena parte del mapa.
func releer_rutas() -> void:
	rutas.revisar_mapa()
	# En 512 metros cada una tarda un sexto de segundo. No comparten nada: van a la vez.
	var otra := Thread.new()
	otra.start(rutas_tanque.revisar_mapa)
	rutas_vehiculo.revisar_mapa()
	otra.wait_to_finish()
	ia_soldado.olvidar_sitios()
	iniciativa.olvidar_sitios()


## Quien iba a un lugar que ahora no se pisa va al más cercano, y quien
## pasaba por ahí busca otro camino.
func apartar_destinos() -> void:
	for actual in unidades:
		if actual.dentro:
			continue
		var suyas := rutas_de(actual.datos)
		var zona := suyas.zona(Vector2i(actual.posicion.floor()))
		for tarea: Tarea in [actual.tarea] + actual.pendientes:
			if tarea and tarea.tipo not in CON_ENCARGADO:
				tarea.destino = _fuera_de_muros(tarea.destino, zona, suyas)
		actual.ancla = _fuera_de_muros(actual.ancla, zona, suyas)
		if not actual.se_mueve():
			actual.puesto = _fuera_de_muros(actual.puesto, zona, suyas)
			continue
		var anterior := actual.posicion
		for punto in actual.ruta:
			if not suyas.paso_libre(anterior, punto):
				movimiento.ir_a(actual, _fuera_de_muros(actual.ruta[-1], zona, suyas))
				break
			anterior = punto


func _fuera_de_muros(punto: Vector2, zona: int, suyas: BuscadorRutas) -> Vector2:
	if suyas.cabe(punto):
		return punto
	return Vector2(suyas.celda_cercana(punto, zona, {})) + Vector2(0.5, 0.5)


## Deja libres las celdas de los edificios que cayeron en este tick.
func _retirar_ruinas() -> void:
	for evento in eventos:
		if evento.tipo == Evento.DERRUMBE:
			var zona := edificios[-evento.id - 1].zona
			mapa.despejar(zona)
			rutas.abrir_bloque(zona)
			rutas_vehiculo.abrir_bloque(zona.grow(1))
			rutas_tanque.abrir_bloque(zona.grow(1))
			ia_soldado.olvidar_sitios()
			iniciativa.olvidar_sitios()
		elif evento.tipo == Evento.DERRUMBE_CASA:
			_caer(casa(evento.id))
		elif evento.tipo == Evento.DERRUMBE_PUENTE:
			destrozos.tirar_puente(self, puente(evento.id))


## La casa queda en escombro y hiere, sin matar, a quien estaba pegado a ella.
func _caer(caida: Casa) -> void:
	mapa.derrumbar(caida.zona)
	# Para los vehículos sigue siendo un obstáculo: sus rutas no cambian.
	rutas.abrir_bloque(caida.zona)
	ia_soldado.olvidar_sitios()
	iniciativa.olvidar_sitios()
	guarnicion.aplastar(self, caida)
	for actual in unidades:
		if caida.fachada(actual.posicion).distance_to(actual.posicion) \
				<= Casa.RADIO_CASCOTES + actual.datos.radio:
			actual.vida = maxf(actual.vida - Casa.DANO_CASCOTES, minf(actual.vida, 1.0))


## Devuelve null si no existe o ya fue destruido.
func edificio(id: int) -> Edificio:
	if id >= 0 or -id > edificios.size():
		return null
	var hallado := edificios[-id - 1]
	return hallado if hallado.vida > 0.0 else null


## La casa con ese id, en pie o caída. Null si no hay.
func casa(id: int) -> Casa:
	var lugar := Casa.PRIMER_ID - id
	return casas[lugar] if lugar >= 0 and lugar < casas.size() else null


## La casa en pie que ocupa ese punto, o null.
func casa_en(punto: Vector2) -> Casa:
	for actual in casas:
		if actual.vida > 0.0 and actual.alcanzada_en(punto):
			return actual
	return null


## El puente con ese id, en pie o caído. Null si no hay.
func puente(id: int) -> Puente:
	var lugar := Puente.PRIMER_ID - id
	return puentes[lugar] if lugar >= 0 and lugar < puentes.size() else null


## El puente que ocupa ese punto, en pie o caído, o null.
func puente_en(punto: Vector2) -> Puente:
	for actual in puentes:
		if actual.alcanzada_en(punto):
			return actual
	return null


## El edificio, la casa o el puente en pie con ese id, o null.
func construccion(id: int) -> Construccion:
	var paso := puente(id)
	if paso:
		return null if paso.caido else paso
	var pedida := casa(id)
	if pedida:
		return pedida if pedida.vida > 0.0 else null
	return edificio(id)


## Lo que ese bando puede mandar reparar o terminar con ese id: un puente o un edificio suyo.
func por_reparar(id: int, de_bando: int) -> Construccion:
	var paso := puente(id)
	if paso:
		return paso if paso.vida < paso.vida_maxima() else null
	var suyo := edificio(id)
	return suyo if suyo and suyo.bando == de_bando and suyo.le_falta() else null


## El edificio que ese bando no puede perder, o null si no lo tiene en pie.
func nucleo(de_bando: int) -> Edificio:
	for actual in edificios:
		if actual.bando == de_bando and actual.datos.es_nucleo and actual.vida > 0.0:
			return actual
	return null


## A dónde se apunta para darle a una unidad, edificio o casa. INF si ya no existe.
func punto_de_mira(id: int, desde: Vector2) -> Vector2:
	if id > 0:
		var viva := unidad(id)
		if viva:
			return viva.posicion
		var volando := volador(id)
		return volando.posicion if volando else Vector2.INF
	var en_pie := construccion(id)
	return en_pie.fachada(desde) if en_pie else Vector2.INF


## A dónde apunta esa unidad ahora mismo. INF si a nada.
func mira_de(actual: Unidad) -> Vector2:
	if Combate.bombardea(actual):
		return actual.tarea.destino
	if actual.objetivo == 0 and Combate.barre(actual):
		return actual.tarea.destino
	if actual.objetivo == 0 and tick < actual.insiste_hasta:
		return actual.insiste_en
	return punto_de_mira(actual.objetivo, actual.posicion) if actual.objetivo else Vector2.INF


## El dron o la aeronave con ese id, o null.
func volador(id: int) -> Volador:
	var suyo: Volador = dron(id)
	return suyo if suyo else aviacion.nave(id)


## El dron en vuelo con ese id, o null.
func dron(id: int) -> Dron:
	for actual in drones:
		if actual.id == id:
			return actual
	return null


## El herido con ese id, o null.
func herido(id: int) -> Unidad:
	for actual in heridos:
		if actual.id == id:
			return actual
	return null


## El rendido o prisionero con ese id, o null.
func rendido(id: int) -> Unidad:
	for actual in rendidos:
		if actual.id == id:
			return actual
	return null


## La patrulla con ese id, o null.
func patrulla(id: int) -> Patrulla:
	for actual in patrullas:
		if actual.id == id:
			return actual
	return null


## La defensa con ese id, o null.
func defensa(id: int) -> Defensa:
	for actual in defensas:
		if actual.id == id:
			return actual
	return null


## Devuelve null si no existe, está herido o ya murió.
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
	var solo: Array[Unidad] = [_por_id[id]]
	return _repartir(solo, punto, ocupadas)[id]


## A dónde iría cada uno si se les ordena formarse entre esos dos puntos. No cambia nada.
func en_linea(ids: PackedInt32Array, desde: Vector2, hasta: Vector2) -> Dictionary[int, Vector2]:
	var quienes: Array[Unidad] = []
	for id in ids:
		if _por_id.has(id):
			quienes.append(_por_id[id])
	return Linea.repartir(self, quienes, desde, hasta, _celdas_reservadas(quienes))


## El lugar de cada quien si se les manda ahí. Junto a una trinchera, los soldados se meten en ella.
func _repartir(quienes: Array[Unidad], punto: Vector2, ocupadas: Dictionary[Vector2i, bool]) -> Dictionary[int, Vector2]:
	var zanja := ingenieria.lugares_en_zanja(self, quienes[0].bando, punto,
		Ingenieria.JUNTO_A_ZANJA if quienes.size() > 1 else 0.75) if quienes else ([] as Array[Vector2i])
	return Formacion.repartir(quienes, punto, rutas, rutas_vehiculo, ocupadas, rutas_tanque, zanja)


func avanzar() -> void:
	eventos.clear()
	for orden in _ordenes:
		_aplicar(orden)
	_ordenes.clear()
	movimiento.avanzar(unidades.filter(func(u: Unidad) -> bool: return u.dentro == 0), tick)
	for actual in unidades:
		if actual.tarea and actual.tarea.tipo not in CON_ENCARGADO \
				and not actual.se_mueve() and not actual.tarea.desviada:
			terminar_tarea(actual)
	guarnicion.avanzar(self)
	transporte.avanzar(self)
	vuelo.avanzar(self)
	aviacion.avanzar(self)
	ingenieria.avanzar(self)
	fortines.avanzar(self)
	granadas.avanzar(self)
	combate.avanzar(self)
	destrozos.avanzar(self)
	rescate.avanzar(self)
	sanidad.avanzar(self)
	cautivos.avanzar(self)
	zonas.avanzar(self)
	_retirar_ruinas()
	economia.avanzar(self)
	conquista.avanzar(self)
	acarreo.avanzar(self)
	registro.avanzar(self)
	ia_soldado.avanzar(self)
	iniciativa.avanzar(self)
	voces.avanzar(self)
	mando.avanzar(self)
	_revisar_final()
	informe.avanzar(self)
	tick += 1


func anotar(evento: Dictionary) -> void:
	eventos.append(evento)


## Da por cumplida la tarea actual y empieza la que sigue, si hay.
func terminar_tarea(actual: Unidad) -> void:
	# Lo que cuida desde ahora: donde le dijeron ir o, tras un ataque, donde está.
	actual.ancla = actual.tarea.destino
	var frente := actual.tarea.frente
	if actual.tarea.tipo in DE_FUEGO:
		actual.ancla = actual.donde_pisa()
		movimiento.detener(actual)
	actual.recien_llegada = true
	actual.tarea = null
	actual.plantada = false
	while actual.tarea == null and not actual.pendientes.is_empty():
		if actual.pendientes[0].tipo in DE_COMBATE:
			actual.sin_fuego = false
		_empezar(actual, actual.pendientes.pop_front())
	if actual.tarea == null:
		orientar(actual, frente)


## Desde ahora cuida ese lado: se cubre de él y, si es un vehículo, le da el frente.
func orientar(actual: Unidad, hacia: Vector2) -> void:
	actual.frente = hacia
	if hacia == Vector2.ZERO:
		return
	if actual.dentro:
		guarnicion.mirar_a(self, actual, hacia)
	elif not actual.mantener:
		actual.recien_llegada = true


## Vuelve a la ruta ordenada tras cubrirse para combatir.
func retomar_ruta(actual: Unidad) -> void:
	actual.tarea.desviada = false
	movimiento.ir_a(actual, actual.tarea.destino)


## Camina hacia un punto que quizá esté ocupado, por ejemplo por un enemigo.
func acercar(actual: Unidad, punto: Vector2) -> void:
	guarnicion.salir(self, actual)
	var suyas := rutas_de(actual.datos)
	var celda := suyas.celda_cercana(punto, suyas.zona(Vector2i(actual.posicion.floor())), {})
	if celda != BuscadorRutas.NINGUNA:
		movimiento.ir_a(actual, Vector2(celda) + Vector2(0.5, 0.5))
		actual.tarea.desviada = false


func retirar_bajas() -> void:
	if unidades.all(func(u: Unidad) -> bool: return u.vida > 0.0):
		return
	for actual in unidades:
		if actual.vida <= 0.0:
			_por_id.erase(actual.id)
			informe.derribadas[actual.bando] += 1
			if actual.datos.es_vehiculo or actual.sin_remedio:
				dar_por_muerta(actual)
			else:
				sanidad.derribar(self, actual)
	unidades = unidades.filter(func(u: Unidad) -> bool: return u.vida > 0.0)


func dar_por_muerta(actual: Unidad) -> void:
	# Lo que llevaba un camión se pierde; una parte se la queda quien lo emboscó.
	var botin := roundi(actual.carga * Acarreo.BOTIN)
	economia.mover(1 - actual.bando, "botin", botin)
	informe.perdio(self, actual)
	var restos := Restos.dejar(self, actual) if actual.datos.es_vehiculo else null
	anotar({tipo = Evento.BAJA, id = actual.id, lugar = actual.posicion, bando = actual.bando,
		restos = restos.id if restos else 0,
		quien = Escalafon.tratamiento(actual), rango = actual.rango, vehiculo = actual.datos.es_vehiculo,
		camion = Acarreo.es_camion(actual.datos), carga = actual.carga, botin = botin,
		pasajeros = transporte.perder(self, actual) if Transporte.lleva_tropa(actual.datos) else 0})
	bajas[actual.bando] += 1


## Deja el mapa sin que nadie lo vea.
func marcharse(actual: Unidad) -> void:
	_por_id.erase(actual.id)
	unidades.erase(actual)
	informe.perdio(self, actual)
	anotar({tipo = Evento.SE_FUE, id = actual.id, bando = actual.bando})


## Quien subió a un vehículo deja de estar en el campo.
func embarcar(actual: Unidad) -> void:
	_por_id.erase(actual.id)
	a_bordo.append(actual)


## Bajó del vehículo: se aparta un poco para dejar lugar a los demás.
func poner_en_tierra(actual: Unidad) -> void:
	a_bordo.erase(actual)
	unidades.append(actual)
	_por_id[actual.id] = actual
	var solo: Array[Unidad] = [actual]
	var lejos := Formacion.repartir(solo, actual.posicion + actual.mirando * Transporte.DESPEJE,
		rutas, rutas_vehiculo, _celdas_reservadas(solo), rutas_tanque)
	_empezar(actual, Tarea.new(Orden.Tipo.MOVER, lejos[actual.id]))


## Vuelve a la partida un herido que ya se levantó.
func reincorporar(actual: Unidad) -> void:
	unidades.append(actual)
	_por_id[actual.id] = actual
	salvados[actual.bando] += 1
	anotar({tipo = Evento.SALVADO, id = actual.id, lugar = actual.posicion, bando = actual.bando,
		quien = Escalafon.tratamiento(actual)})


## Número que resume el estado. Dos partidas iguales dan la misma huella.
func huella() -> int:
	var estado: Array = [tick, humos, conquista.tanteo, zonas.estado(), combate.estado(), aviacion.estado(), economia.estado(), bajas, salvados, presos, desenlace, informe.estado(), pelotones.estado(), mando.estado()]
	for actual in edificios:
		estado.append_array([actual.id, actual.bando, actual.vida, actual.zona, actual.atacado_en,
			actual.giro, actual.repite, actual.avance, actual.descubierto, actual.cola, actual.avance_recluta, actual.reunion, actual.repone, actual.repone_cual, actual.repone_pagado,
			actual.mejoras, actual.mejora, actual.avance_mejora, actual.mortero_listo_en, actual.entrada, actual.camiones, actual.camion_en,
			actual.gente, actual.objetivo, actual.listo_en, actual.disparos_restantes, actual.toma, actual.lo_toma, actual.eslabon])
	for actual in casas:
		estado.append_array([actual.vida, actual.atacado_en, actual.obra])
	estado.append_array(destrozos.estado())
	for actual in puentes:
		estado.append_array([actual.vida, actual.caido])
	for actual in drones:
		estado.append_array([actual.id, actual.posicion, actual.destino, actual.objetivo, actual.vida,
			actual.bateria, actual.regresa, actual.cortado, actual.visto_hasta])
	for actual in defensas:
		estado.append_array([actual.id, actual.bando, actual.zona, actual.vida, actual.trabajo, actual.retiro,
			actual.descubierta, actual.autor, actual.cargas, actual.huecos, actual.lugar, actual.rumbo, actual.desde])
	for actual in a_bordo:
		estado.append_array([actual.id, actual.transporte, actual.vida, actual.experiencia, actual.dron_listo_en])
	for actual in patrullas:
		estado.append_array(actual.estado())
	for actual in rendidos:
		estado.append_array([actual.id, actual.posicion, actual.ruta, actual.rendida_en, actual.captor, actual.vida])
	for actual in heridos:
		estado.append_array([actual.id, actual.posicion, actual.muere_en, actual.atencion,
			actual.nombre, actual.experiencia])
	for actual in unidades:
		estado.append_array([actual.id, actual.bando, actual.vida, actual.posicion, actual.mirando,
			actual.ruta, actual.puesto, actual.atasco, actual.plantada, actual.rapidez, actual.en_reversa, actual.compas, actual.objetivo,
			actual.brinca, actual.brinco_hasta,
			actual.disparos_restantes, actual.listo_en, actual.visto_hasta,
			actual.supresion, actual.bajo_fuego_en, actual.barrida_hasta, actual.flanqueada_hasta,
			actual.ancla, actual.mantener, actual.recien_llegada, actual.atiende,
			actual.nombre, actual.experiencia, actual.rango, actual.derribados,
			actual.disparo_en, actual.insiste_en, actual.insiste_hasta, actual.dron, actual.dron_listo_en,
			actual.dentro, actual.en_azotea, actual.refuerzo, actual.base, actual.acarrea, actual.punto, actual.carga, actual.faena, actual.labora, actual.repara_hasta, actual.desguaza,
			actual.arrastra, actual.sujeta, actual.abrigo, actual.va_por,
			actual.iniciativa, actual.contra, actual.calma_en, actual.piensa_en,
			actual.patrulla, actual.equipo, actual.sin_fuego, actual.frente, actual.lanza_en, actual.escuadra,
			actual.alerta, actual.alerta_hasta, actual.pedido, actual.pedido_hasta, actual.pide_en, actual.de_reserva, actual.encargo, actual.vuelve_a,
			actual.tarea.resumen() if actual.tarea else [],
			actual.pendientes.map(func(t: Tarea) -> Array: return t.resumen())])
	return hash(estado)


## Se pierde al caer el Puesto de Mando. Quedarse sin soldados no basta: mientras
## siga en pie, el Puesto cobra y puede reclutar. Por zonas, el del rival no decide nada.
func _revisar_final() -> void:
	if not desenlace.is_empty():
		return
	var pierden: PackedInt32Array = []
	for actual in edificios:
		if actual.datos.es_nucleo and actual.vida <= 0.0 and not (zonas.activa and actual.bando == Zonas.RIVAL):
			pierden.append(actual.bando)
	if not pierden.is_empty():
		desenlace = {ganador = EMPATE if pierden.size() > 1 else 1 - pierden[0], tick = tick}


func _aplicar(orden: Orden) -> void:
	var obedecen: Array[Unidad] = []
	for id in orden.unidades:
		var candidata := unidad(id)
		# Nadie da órdenes a unidades del otro bando.
		if candidata and candidata.bando == orden.bando:
			if orden.mando and not candidata.de_reserva and candidata.encargo == 0:
				# Un comandante no toca a quien dirige el jugador.
				continue
			if not orden.mando and orden.tipo not in AL_PASO:
				# Desde ahora la dirige él.
				candidata.de_reserva = false
				candidata.encargo = 0
			obedecen.append(candidata)
			if orden.tipo not in AL_PASO:
				candidata.patrulla = 0
			if orden.tipo in DE_COMBATE and not (orden.encadenar and candidata.tarea):
				candidata.sin_fuego = false
	match orden.tipo:
		Orden.Tipo.CONSTRUIR:
			_construir(orden)
		Orden.Tipo.RECLUTAR, Orden.Tipo.CANCELAR_RECLUTA, Orden.Tipo.REUNIR, Orden.Tipo.REPETIR:
			var suyo := edificio(orden.objetivo)
			if suyo and suyo.bando == orden.bando:
				_atender_cola(suyo, orden)
		Orden.Tipo.MEJORAR:
			var por_mejorar := edificio(orden.objetivo)
			if por_mejorar and por_mejorar.bando == orden.bando:
				_mejorar(por_mejorar, int(orden.destino.x))
		Orden.Tipo.DESMONTAR:
			var sobra := edificio(orden.objetivo)
			if sobra and sobra.bando == orden.bando and impedimento_desmontar(sobra) == Impedimento.NINGUNO:
				_desmontar(sobra)
		Orden.Tipo.ALTO, Orden.Tipo.MANTENER:
			for actual in obedecen:
				if actual.mantener and orden.tipo == Orden.Tipo.MANTENER:
					# Ya la mantiene. Si lo empujaron, vuelve a ella en vez de quedarse ahí.
					continue
				actual.pendientes.clear()
				actual.tarea = null
				actual.plantada = false
				actual.recien_llegada = false
				actual.atiende = 0
				actual.labora = 0
				_dejar_a_quien_ayuda(actual)
				actual.mantener = orden.tipo == Orden.Tipo.MANTENER
				actual.frente = Vector2.ZERO
				if Acarreo.es_camion(actual.datos):
					Acarreo.detener(actual)
				actual.ancla = actual.donde_pisa()
				movimiento.detener(actual)
		Orden.Tipo.MOVER, Orden.Tipo.AVANZAR:
			# Cada unidad recibe un lugar propio: dos nunca terminan encimadas.
			var destinos := _repartir(obedecen, orden.destino, _celdas_reservadas(obedecen))
			var grupo := nuevo_id() if orden.tipo == Orden.Tipo.AVANZAR and obedecen.size() > 1 else 0
			for actual in obedecen:
				if Acarreo.es_camion(actual.datos):
					Acarreo.ordenar(self, actual, orden.destino)
				var ir := Tarea.new(orden.tipo, destinos[actual.id])
				ir.grupo = grupo
				asignar(actual, ir, orden.encadenar)
		Orden.Tipo.REPLEGAR:
			Repliegue.mandar(self, obedecen, _celdas_reservadas(obedecen))
		Orden.Tipo.DESIGNAR:
			var sede := edificio(orden.objetivo)
			if sede and sede.bando == orden.bando:
				mando.designar(self, sede, int(orden.destino.x))
		Orden.Tipo.RELEVAR:
			mando.relevar(orden.bando, orden.objetivo)
		Orden.Tipo.PERMISO:
			mando.permitir(orden.bando, orden.objetivo, int(orden.destino.x))
		Orden.Tipo.CONTESTAR:
			mando.contestar(self, orden.objetivo, orden.bando, orden.destino.x > 0.0)
		Orden.Tipo.RESERVA:
			for actual in obedecen:
				actual.de_reserva = orden.objetivo == 1
				actual.encargo = 0
		Orden.Tipo.ALERTA:
			mando.alerta[orden.bando] = orden.destino
		Orden.Tipo.FORMAR:
			var extremos := orden.trazo()
			var lugares := Linea.repartir(self, obedecen, extremos[0], extremos[1], _celdas_reservadas(obedecen))
			var peleando := orden.objetivo % 2 == 1
			var juntos := nuevo_id() if peleando and obedecen.size() > 1 else 0
			for actual in obedecen:
				if Acarreo.es_camion(actual.datos):
					Acarreo.ordenar(self, actual, lugares[actual.id])
				var formarse := Tarea.new(Orden.Tipo.AVANZAR if peleando else Orden.Tipo.MOVER, lugares[actual.id])
				formarse.frente = Linea.hacia(extremos[0], extremos[1])
				formarse.grupo = juntos
				asignar(actual, formarse, orden.encadenar)
				if peleando and actual.tarea == formarse:
					actual.sin_fuego = false
		Orden.Tipo.ENTRAR:
			var pedida := casa(orden.objetivo)
			if pedida and pedida.vida > 0.0:
				var fuera := guarnicion.mandar(self, obedecen, pedida, orden.encadenar)
				if not fuera.is_empty():
					var junto := Formacion.repartir(fuera, pedida.fachada(fuera[0].posicion),
						rutas, rutas_vehiculo, _celdas_reservadas(fuera), rutas_tanque)
					for actual in fuera:
						asignar(actual, Tarea.new(Orden.Tipo.MOVER, junto[actual.id]), orden.encadenar)
		Orden.Tipo.DESBLOQUEAR:
			if orden.bando == Zonas.JUGADOR:
				zonas.desbloquear(self, orden.objetivo)
		Orden.Tipo.EMPEZAR_OLEADAS:
			if orden.bando == Zonas.JUGADOR:
				zonas.acabar_tregua()
		Orden.Tipo.DRON:
			vuelo.mandar(self, obedecen, orden.destino, orden.objetivo)
		Orden.Tipo.AEREO:
			aviacion.pedir(self, orden.bando, orden.objetivo / 1000, orden.destino, Vector2.from_angle(deg_to_rad(orden.objetivo % 1000)))
		Orden.Tipo.LANZAR:
			if orden.objetivo in [Granadas.FRAGMENTACION, Granadas.HUMO]:
				granadas.mandar(self, obedecen, orden.objetivo, orden.destino, orden.encadenar)
		Orden.Tipo.ALTO_EL_FUEGO:
			for actual in obedecen:
				actual.sin_fuego = orden.objetivo == 1
				if actual.sin_fuego:
					actual.objetivo = 0
					actual.disparos_restantes = 0
					actual.pendientes = actual.pendientes.filter(func(t: Tarea) -> bool: return t.tipo not in DE_COMBATE)
					actual.insiste_hasta = 0
					if actual.tarea and actual.tarea.tipo in DE_FUEGO:
						terminar_tarea(actual)
		Orden.Tipo.ORIENTAR:
			for actual in obedecen:
				if not actual.pendientes.is_empty():
					actual.pendientes[-1].frente = orden.destino
				elif actual.tarea:
					actual.tarea.frente = orden.destino
				else:
					orientar(actual, orden.destino)
		Orden.Tipo.BOMBARDEAR:
			for actual in obedecen:
				if actual.datos.arma.indirecta:
					asignar(actual, Tarea.new(orden.tipo, orden.destino), orden.encadenar)
		Orden.Tipo.SUPRIMIR:
			for actual in obedecen:
				if actual.datos.arma.barrido > 0.0:
					asignar(actual, Tarea.new(orden.tipo, orden.destino), orden.encadenar)
		Orden.Tipo.FORTIFICAR:
			for actual in obedecen:
				if orden.objetivo >= 0 and orden.objetivo / 2 < actual.datos.defensas.size():
					asignar(actual, Tarea.new(orden.tipo, orden.destino, orden.objetivo), orden.encadenar)
		Orden.Tipo.RETIRAR:
			var pedida := defensa(orden.objetivo)
			if pedida and pedida.la_conoce(orden.bando):
				for actual in obedecen:
					if Ingenieria.es_ingeniero(actual.datos):
						asignar(actual, Tarea.new(orden.tipo, pedida.centro(), pedida.id), orden.encadenar)
		Orden.Tipo.REPARAR:
			var roto := por_reparar(orden.objetivo, orden.bando)
			if roto:
				for actual in obedecen:
					if Ingenieria.es_ingeniero(actual.datos):
						asignar(actual, Tarea.new(orden.tipo, roto.fachada(actual.posicion), roto.id), orden.encadenar)
		Orden.Tipo.FORTIFICAR_CASA:
			var por_llenar := casa(orden.objetivo)
			if por_llenar and por_llenar.vida > 0.0 and not por_llenar.fortificada():
				for actual in obedecen:
					if Ingenieria.es_ingeniero(actual.datos):
						asignar(actual, Tarea.new(orden.tipo, guarnicion.puerta(self, por_llenar, actual), por_llenar.id), orden.encadenar)
		Orden.Tipo.ATRINCHERARSE:
			var tomados: Dictionary[Vector2i, bool] = {}
			for actual in obedecen:
				if actual.datos.es_vehiculo:
					continue
				var desde := actual.destino_final() if orden.encadenar else actual.posicion
				if actual.dentro and not (orden.encadenar and actual.tarea):
					desde = casa(actual.dentro).fachada(actual.posicion) + casa(actual.dentro).hacia_afuera(actual.posicion)
				var lugar := ingenieria.lugar_de_pozo(self, actual.bando, desde, tomados)
				if lugar != Vector2.INF:
					tomados[Vector2i(lugar.floor())] = true
					asignar(actual, Tarea.new(orden.tipo, lugar), orden.encadenar)
		Orden.Tipo.HACER_ESCUADRA:
			var juntos: PackedInt32Array = []
			for actual in obedecen:
				pelotones.separar(actual)
				juntos.append(actual.id)
			if juntos.size() > 1:
				agrupar(juntos, nuevo_id())
		Orden.Tipo.AZOTEA:
			for actual in obedecen:
				guarnicion.subir(self, actual, orden.objetivo == 1)
		Orden.Tipo.SUBIR:
			var vehiculo := unidad(orden.objetivo)
			if vehiculo and vehiculo.bando == orden.bando and Transporte.lleva_tropa(vehiculo.datos):
				var fuera := transporte.mandar(self, obedecen, vehiculo, orden.encadenar)
				if not fuera.is_empty():
					var junto := Formacion.repartir(fuera, vehiculo.posicion,
						rutas, rutas_vehiculo, _celdas_reservadas(fuera), rutas_tanque)
					for actual in fuera:
						asignar(actual, Tarea.new(Orden.Tipo.MOVER, junto[actual.id]), orden.encadenar)
		Orden.Tipo.BAJAR:
			for actual in obedecen:
				if Transporte.lleva_tropa(actual.datos):
					asignar(actual, Tarea.new(orden.tipo, actual.destino_final()), orden.encadenar)
		Orden.Tipo.PATRULLAR:
			var pueden := obedecen.filter(func(u: Unidad) -> bool: return Patrullas.puede(u.datos))
			if not pueden.is_empty():
				var nueva := Patrulla.new()
				nueva.id = nuevo_id()
				nueva.bando = orden.bando
				nueva.centro = orden.destino
				nueva.radio = clampf(orden.objetivo, Patrullas.RADIO_MINIMO, Patrullas.RADIO_MAXIMO)
				patrullas.append(nueva)
				for actual in pueden:
					asignar(actual, Tarea.new(orden.tipo, orden.destino, nueva.id), orden.encadenar)
		Orden.Tipo.ARRASTRAR:
			# Con uno basta: el más cercano.
			var tirado := herido(orden.objetivo)
			var mejor: Unidad = null
			for actual in obedecen:
				if tirado and tirado.bando == orden.bando and Rescate.puede_arrastrar(actual.datos) and (mejor == null
						or actual.posicion.distance_to(tirado.posicion) < mejor.posicion.distance_to(tirado.posicion)):
					mejor = actual
			if mejor:
				asignar(mejor, Tarea.new(orden.tipo, tirado.posicion, tirado.id), orden.encadenar)
		Orden.Tipo.ATENDER:
			var caido := herido(orden.objetivo)
			if caido and caido.bando == orden.bando:
				for actual in obedecen:
					if actual.datos.sana:
						asignar(actual, Tarea.new(orden.tipo, caido.posicion, caido.id), orden.encadenar)
		Orden.Tipo.ATACAR:
			# Quien no va armado sigue con lo suyo.
			obedecen = obedecen.filter(func(u: Unidad) -> bool: return u.datos.arma.alcance > 0.0)
			var construido := edificio(orden.objetivo)
			if construido:
				# No se mueve: basta con haberlo visto una vez para ir por él.
				if construido.bando != orden.bando and construido.descubierto:
					for actual in obedecen:
						asignar(actual, Tarea.new(orden.tipo,
							construido.fachada(actual.posicion), construido.id), orden.encadenar)
				return
			var casa_pedida := construccion(orden.objetivo)
			if casa_pedida:
				# A quien no puede dañarla no se le manda: seguiría con lo suyo para siempre.
				for actual in obedecen:
					if actual.datos.arma.contra_casas > 0.0:
						asignar(actual, Tarea.new(orden.tipo,
							casa_pedida.fachada(actual.posicion), casa_pedida.id), orden.encadenar)
				return
			var blanco := unidad(orden.objetivo)
			# Solo se ataca a enemigos que el bando está viendo.
			if blanco == null or blanco.bando == orden.bando or not es_visible(blanco):
				return
			for actual in obedecen:
				asignar(actual, Tarea.new(orden.tipo, blanco.posicion, blanco.id), orden.encadenar)


func _construir(orden: Orden) -> void:
	var catalogo := construibles[orden.bando]
	var cual := orden.objetivo % Orden.POR_GIRO
	var giro := orden.objetivo / Orden.POR_GIRO
	if cual < 0 or cual >= catalogo.size() or giro > 3:
		return
	var datos: DatosEdificio = catalogo[cual]
	# Pudo cambiar algo desde que se dio la orden.
	if impedimento(datos, orden.bando, Vector2i(orden.destino), giro) != Impedimento.NINGUNO:
		return
	economia.mover(orden.bando, "edificios", -costo(datos, orden.bando))
	var obra := _levantar(datos, orden.bando, Rect2i(Vector2i(orden.destino), datos.huella(giro)), giro)
	obra.avance = 0.0
	obra.vida = datos.vida * Economia.VIDA_DE_OBRA
	anotar({tipo = Evento.OBRA, id = obra.id})


func _mejorar(en: Edificio, cual: int) -> void:
	if cual < 0 or cual >= en.datos.mejoras.size():
		return
	if en.mejora == cual:
		economia.mover(en.bando, "edificios", en.datos.mejoras[cual].costo)
		en.mejora = -1
		en.avance_mejora = 0.0
	elif impedimento_mejora(en, cual) == Impedimento.NINGUNO:
		economia.mover(en.bando, "edificios", -en.datos.mejoras[cual].costo)
		en.mejora = cual


## Se lleva lo que se pueda. Lo que tenía pagado y sin salir se devuelve entero.
func _desmontar(sobra: Edificio) -> void:
	economia.mover(sobra.bando, "edificios", rescate_de(sobra))
	for cual in sobra.cola:
		economia.mover(sobra.bando, "tropas", sobra.datos.costo_de(cual))
	sobra.cola.clear()
	if sobra.repone:
		pelotones.devolver(self, sobra)
	if sobra.mejora != -1:
		_mejorar(sobra, sobra.mejora)
	sobra.vida = 0.0
	anotar({tipo = Evento.DERRUMBE, id = sobra.id, desmontado = true})


## Lo paga y lo forma en la cola, si se puede.
func encolar(en: Edificio, cual: int) -> void:
	if impedimento_recluta(en, cual) == Impedimento.NINGUNO:
		economia.mover(en.bando, "tropas", -en.datos.costo_de(cual))
		en.cola.append(cual)


func _atender_cola(en: Edificio, orden: Orden) -> void:
	match orden.tipo:
		Orden.Tipo.RECLUTAR:
			var cual := int(orden.destino.x)
			if cual >= 0 and cual < en.datos.opciones():
				encolar(en, cual)
		Orden.Tipo.REPETIR:
			var otra := int(orden.destino.x)
			if otra == -1 or (otra >= 0 and otra < en.datos.opciones() and en.datos.se_pide(otra)):
				en.repite = otra
		Orden.Tipo.CANCELAR_RECLUTA:
			if not en.cola.is_empty():
				var ultimo := en.cola.size() - 1
				economia.mover(en.bando, "tropas", en.datos.costo_de(en.cola[ultimo]))
				en.cola.remove_at(ultimo)
				if ultimo == 0:
					en.avance_recluta = 0.0
					# Si no, en un momento volvería a pedir lo mismo.
					en.repite = -1
		Orden.Tipo.REUNIR:
			if en.datos.opciones() > 0:
				en.reunion = orden.destino


## Le da la tarea ya o, encadenada, después de lo que tenga pendiente.
func asignar(actual: Unidad, tarea: Tarea, encadenar: bool) -> void:
	if encadenar and actual.tarea:
		actual.pendientes.append(tarea)
	else:
		actual.pendientes.clear()
		_empezar(actual, tarea)


func _empezar(actual: Unidad, tarea: Tarea) -> void:
	actual.plantada = false
	actual.mantener = false
	actual.recien_llegada = false
	actual.atiende = 0
	actual.labora = 0
	actual.insiste_hasta = 0
	_dejar_a_quien_ayuda(actual)
	actual.frente = Vector2.ZERO
	actual.tarea = tarea
	if tarea.tipo == Orden.Tipo.SUPRIMIR:
		tarea.destino = Combate.lo_que_barre(self, actual.posicion, tarea.destino)
		# Si ya lo alcanza no se mueve, ni sale de la casa donde esté.
		if Combate.puede_barrer(self, actual, tarea.destino):
			movimiento.detener(actual)
		else:
			acercar(actual, tarea.destino)
		return
	if tarea.tipo == Orden.Tipo.LANZAR:
		# Si no llega se acerca; Granadas lo detiene en cuanto pueda lanzarla.
		if granadas.alcanza(self, actual, tarea.objetivo, tarea.destino):
			movimiento.detener(actual)
		else:
			acercar(actual, tarea.destino)
		return
	if tarea.tipo == Orden.Tipo.PATRULLAR:
		# No es algo que se termine: se une a la patrulla y de ahí recibe sus tareas.
		actual.patrulla = tarea.objetivo
		actual.equipo = 0
		actual.tarea = null
		actual.ancla = actual.donde_pisa()
		movimiento.detener(actual)
		return
	if actual.dentro:
		# Desde dentro tira a lo que le ordenen, y solo sale si no lo alcanza.
		if tarea.objetivo == actual.dentro and tarea.tipo == Orden.Tipo.ENTRAR:
			return
		if tarea.tipo == Orden.Tipo.ATACAR and tarea.objetivo != actual.dentro:
			return
		guarnicion.salir(self, actual)
	if tarea.tipo in [Orden.Tipo.FORTIFICAR, Orden.Tipo.RETIRAR]:
		# Sale de inmediato; Ingenieria lo detiene al llegar.
		movimiento.ir_a(actual, Vector2(tarea.destino.floor()) + Vector2(0.5, 0.5))
		return
	if tarea.tipo == Orden.Tipo.BAJAR:
		movimiento.detener(actual)
		return
	if tarea.tipo in [Orden.Tipo.REPARAR, Orden.Tipo.SUBIR, Orden.Tipo.FORTIFICAR_CASA]:
		acercar(actual, tarea.destino)
		return
	if tarea.tipo == Orden.Tipo.ARRASTRAR:
		# Rescate da la tarea por terminada si ya no hay a quién llevar.
		actual.arrastra = tarea.objetivo
		movimiento.ir_a(actual, tarea.destino)
		return
	if tarea.tipo == Orden.Tipo.ATENDER:
		# Si ya murió o lo levantó otro, Sanidad da la tarea por terminada.
		actual.atiende = tarea.objetivo
		movimiento.ir_a(actual, tarea.destino)
		return
	if tarea.tipo == Orden.Tipo.BOMBARDEAR \
			or (tarea.tipo == Orden.Tipo.ATACAR and actual.datos.arma.indirecta):
		# Si ya alcanza no da ni un paso: moverse la obligaría a prepararse otra vez.
		if actual.posicion.distance_to(tarea.destino) <= actual.datos.arma.alcance:
			movimiento.detener(actual)
		else:
			acercar(actual, tarea.destino)
		return
	if tarea.tipo == Orden.Tipo.ATACAR:
		# Sale de inmediato; Combate lo detiene cuando lo tenga a tiro.
		acercar(actual, tarea.destino)
		return
	movimiento.ir_a(actual, tarea.destino, mira_de(actual))
	if not actual.se_mueve():
		actual.tarea = null
		actual.ancla = actual.donde_pisa()
		orientar(actual, tarea.frente)


## Una orden nueva: suelta al herido que arrastraba, olvida al rendido por el que iba y
## deja lo que hacía por iniciativa propia.
func _dejar_a_quien_ayuda(actual: Unidad) -> void:
	actual.arrastra = 0
	actual.sujeta = false
	actual.va_por = 0
	actual.iniciativa = 0


func _celdas_reservadas(excepto: Array[Unidad]) -> Dictionary[Vector2i, bool]:
	var fuera: Dictionary[int, bool] = {}
	for actual in excepto:
		fuera[actual.id] = true
	var reservadas: Dictionary[Vector2i, bool] = {}
	for actual in unidades:
		if not fuera.has(actual.id) and actual.dentro == 0:
			Formacion.reservar(actual.destino_final(), reservadas, actual.datos.radio)
	for actual in defensas:
		# Nadie se queda parado sobre los costales ni en el alambre.
		if actual.datos.freno < 1.0:
			for celda in actual.celdas():
				reservadas[celda] = true
	return reservadas
