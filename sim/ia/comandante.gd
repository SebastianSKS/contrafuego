class_name Comandante
extends RefCounted
## Dirige al bando de la computadora. No hace trampa: usa las mismas órdenes que
## el jugador y solo sabe de los enemigos que sus soldados están viendo. Los dos
## bandos conocen el mapa y dónde está el Puesto de Mando rival.
##
## Con lo que cobra construye y recluta, y manda parejas a tomar puntos. Cuando
## junta tropas suficientes deja una guardia y lanza un asalto: reúne al grupo
## junto a un paso del río, cruza combatiendo y va por el Puesto. Si lo destrozan,
## se retira y prueba por otro lado. Tras MAXIMO_RETIRADAS lo arriesga todo,
## guardia incluida, y pasada PARTIDA_LARGA va por las banderas y manda refuerzos a los asaltos
## que se traban: así ninguna partida queda en espera para siempre.

enum Fase { ESPERA, REUNION, ASALTO }

## Soldados de más que quiere para cada asalto, hasta el tope de su dificultad.
const TROPAS_MAS_POR_ASALTO := 3
## Si no logra juntarlos, ataca con lo que tenga tras esperar esto.
const PACIENCIA := 120 * Simulacion.TICKS_POR_SEGUNDO
## Pasado este rato ya no va derecho al Puesto: primero le quita al rival sus banderas, desde la
## más cercana, y luego el taller que ya le conoce. Dos bandos parejos que cobran igual se
## reponen igual entre un asalto y otro, y no acaban nunca.
const PARTIDA_LARGA := 22 * 60 * Simulacion.TICKS_POR_SEGUNDO
## Desde entonces, a un asalto que lleva este rato sin acabar se le suman los que sobran en casa,
## si son bastantes, y otra vez al cabo de un tiempo.
const ASALTO_TRABADO := 40 * Simulacion.TICKS_POR_SEGUNDO
const ENTRE_REFUERZOS := 45 * Simulacion.TICKS_POR_SEGUNDO
const REFUERZO_MINIMO := 4
## Con toda esta tropa y más del doble de banderas ya no le quita las que quedan: va por el Puesto.
const TROPAS_PARA_REMATAR := 30
## Por debajo de esto recluta antes que ahorrar para un edificio.
const TROPAS_MINIMAS := 4
## Con tantos soldados ya se permite un taller.
const TROPAS_PARA_TALLER := 10
## Y con tantos, un hospital.
const TROPAS_PARA_HOSPITAL := 12
## Con menos de esta parte de su vida, quien esté libre va al hospital.
const HERIDO := 0.6
## Con esta cantidad de puntos le alcanza para reclutar en dos cuarteles.
const PUNTOS_PARA_OTRO_CUARTEL := 3
const CAPTORES_MINIMOS := 4
## Cohetes por cada blindado que ha visto y por cada búnker o fortín con gente que le conoce al
## rival, y de cuántos de estos últimos hace caso.
const COHETES_POR_BLANCO := 2
const FUERTES_QUE_CUENTAN := 2
## Con tantos soldados empieza a meter gente a las casas: esta parte de su tropa.
const TROPAS_PARA_GUARNECER := 12
const POR_CASA := 2
## Una casa sirve para cuidar un lugar si está a menos de esto de él.
## Metros de lo que cuida a los que busca una trinchera que techar.
const TECHO_CERCA := 25.0
const CERCA_DE_LO_SUYO := 16.0
## Desde más lejos no manda a nadie a una casa.
const VIAJE_A_CASA := 60.0
## Con menos de esta parte de su vida, saca a los suyos antes de que caiga.
const CASA_POR_CAER := 0.3
## Con esta tropa pide el primer médico. Los demás llegan dentro de los pelotones mixtos:
## pedir uno por cada tantos soldados llenaba el ejército con el mismo pelotón.
const TROPAS_POR_MEDICO := 8
## Hasta dónde manda a un médico libre por un herido, si no ve enemigos cerca.
const RADIO_RESCATE := 45.0
const RESCATE_SEGURO := 38.0
## Metros que recorre un soldado libre para ir por alguien que se rindió.
const RADIO_CAUTIVOS := 30.0
## Si le faltan especialistas, la parte de las veces que pide uno. Alta, porque de pelotón en
## pelotón llena su ejército en siete u ocho pedidos.
const PARTE_DE_ESPECIALISTAS := 0.8
const TROPAS_POR_TIRADOR := 8
## Vienen de dos en dos.
const TIRADORES_MAXIMOS := 4
const TROPAS_POR_OPERADOR := 8
const OPERADORES_MAXIMOS := 2
const TROPAS_POR_INGENIERO := 7
const INGENIEROS_MAXIMOS := 2
## Con menos fuego encima que esto suben a la azotea; con más, bajan.
const CALMA_PARA_SUBIR := 0.2
const FUEGO_PARA_BAJAR := 0.6
## No fortifica un lugar si ve enemigos a menos de esto, ni si le queda menos dinero.
const OBRA_SEGURA := 35.0
const AHORRO_AL_FORTIFICAR := 30
## Celdas que puede correr una defensa que no cabe donde la quería.
const CORRIMIENTO := 3
## En un asalto, el dron se adelanta estos metros al operador.
const ADELANTO_DEL_DRON := 40.0
## Con un taller, quiere un vehículo por cada tantos soldados.
const TROPAS_POR_VEHICULO := 8
## Tanque y obús: solo con un blindado en pie o con tantos puntos.
const COSTO_CARO := 400
const PUNTOS_PARA_LO_CARO := 3
const VEHICULOS_MAXIMOS := 4
const TROPAS_POR_MORTERO := 9
const MORTEROS_MAXIMOS := 3
## De cada uno: tanques por un lado y obuses por otro. Llegan cuando ya hay quien
## los cuide y quien les señale blancos.
const TROPAS_POR_CARO := 9
const CAROS_MAXIMOS := 2
## Contra una batería que se delató manda a estos, y no insiste antes de este tiempo.
const CAZADORES_DE_BATERIA := 4
const ESPERA_TRAS_CAZAR := 60 * Simulacion.TICKS_POR_SEGUNDO
## No van tan lejos si en casa quedan menos que esto.
const TROPAS_PARA_CAZAR := 10
## Transportes: solo cuando ya hay tropa de sobra que llevar. Con menos gente no vale la
## pena cargarlo, y no recoge a quien esté más lejos que esto.
const TROPAS_PARA_TRANSPORTE := 8
const TRANSPORTES_MAXIMOS := 1
## Los que cazan blindados: uno por cada blindado que haya visto, hasta estos.
const PORTAMISILES_MAXIMOS := 2
## Blindados propios que ya justifican un taller móvil.
const BLINDADOS_PARA_TALLER_MOVIL := 2
## Ligeros para los que van por banderas. En un mapa de más de estos metros, uno más.
const LIGEROS_MAXIMOS := 1
const MAPA_GRANDE := 300
## A más metros que estos, quienes van por una bandera se suben si tienen un ligero así de cerca.
const LEJOS_PARA_IR_A_PIE := 70.0
const CERCA_DEL_LIGERO := 35.0
## Y se bajan antes de llegar: montados son un blanco.
const BAJAN_ANTES := 18.0
## El taller móvil va más atrás del asalto que los demás, y busca a los dañados a esta distancia.
const DETRAS_DE_TODOS := 24.0
const BUSCA_DANADOS := 60.0
const DANADO := 0.7
const PASAJE_MINIMO := 3
const CERCA_DEL_TRANSPORTE := 35.0
const ESPERA_A_SUBIR := 20 * Simulacion.TICKS_POR_SEGUNDO
## Con un enemigo a la vista a menos de esto, bajan todos: dentro se perderían.
const PELIGRO_A_BORDO := 40.0
## Con cuántos soldados empieza a mejorar edificios, y lo que quiere tener de sobra.
const TROPAS_PARA_MEJORAR := 14
const SOBRA_PARA_MEJORAR := 150
## Las bases avanzadas: con cuántos soldados quiere cada una y a cuánto de otra, con cuántos puntos, a cuánto de su Puesto como
## mínimo y hasta dónde del punto le busca lugar.
const TROPAS_PARA_AVANZADAS := [11, 20, 28]
const ENTRE_AVANZADAS := 40.0
const PUNTOS_PARA_AVANZADA := 2
const LEJOS_DE_CASA := 35.0
const ALREDEDOR_DEL_PUNTO := 13
## Casas reforzadas que quiere en su mitad, y desde cuándo ya no refuerza nada: sin este
## tope, las partidas entre dos que se atrincheran no se acaban.
const CASAS_REFORZADAS := 2
## Con cuántas tropas empieza a pedir apoyo aéreo.
const TROPAS_PARA_AIRE := 10
## Cuando le toca pedir apoyo del aire, deja de reclutar hasta juntar lo que cuesta. Si en
## ese tiempo no hubo a qué tirarle, lo gasta en otra cosa y espera a la siguiente. El
## primero no llega antes de que pueda salir su primer asalto. Más tarde tampoco conviene:
## es lo que tiene un ejército chico contra uno numeroso.
const ENTRE_APOYOS := 4 * 60 * Simulacion.TICKS_POR_SEGUNDO
const AHORRA_PARA_EL_AIRE := 150 * Simulacion.TICKS_POR_SEGUNDO
## Lo que debe costar lo que quemaría un avión.
const VALE_UNA_FRANJA := 220.0
const CENTROS_A_PROBAR := 10
const ADELANTO_DEL_HELICOPTERO := 12.0
## Más cerca que esto de su Puesto llegan a pie. A cuántos metros de una bandera busca quién la cuide.
const LEJOS_PARA_SALTAR := 60.0
const SE_VE_CUIDADA := 22.0
const DETRAS_DEL_ASALTO := 14.0
const TROPAS_POR_ANTIAEREO := 20
const ANTIAEREOS_MAXIMOS := 2
const DEJA_DE_FORTIFICAR := 19 * 60 * Simulacion.TICKS_POR_SEGUNDO
## Metros por delante de su base avanzada donde quiere el fortín, y desde cuán lejos manda a
## alguien a ocupar uno vacío.
const DELANTE_DE_LA_AVANZADA := 11.0
const LEJOS_DEL_FORTIN := 35.0
## Lo mismo para los que siguen en la cadena, con cuántos soldados quiere el segundo y el
## tercero, y a cuánto del Puesto rival deja de avanzarla.
const DELANTE_DE_OTRO_FORTIN := 14.0
const TROPAS_PARA_ENCADENAR := [18, 26]
## Tropas con las que levanta un búnker, desde cuándo y a cuántos metros por delante de su Puesto.
const TROPAS_PARA_BUNKER := 18
const HORA_DEL_BUNKER := 12 * 60 * Simulacion.TICKS_POR_SEGUNDO
const DELANTE_DEL_PUESTO := 13.0
const CADENA_LEJOS_DEL_RIVAL := 45.0
## Un camión por cada punto que domine, hasta este número.
const CAMIONES_MAXIMOS := 2
## Con menos de esta parte de su vida, una camioneta vuelve al taller; con la otra, sale.
const CAMIONETA_DANADA := 0.45
const CAMIONETA_LISTA := 0.9
## No manda un camión a un punto con un enemigo a la vista a menos de esto.
const PELIGRO_PARA_CAMION := 35.0
## Si le destruyen un camión, no manda otro por la misma ruta antes de esto.
const DUELO_POR_CAMION := 75 * Simulacion.TICKS_POR_SEGUNDO
const CERCA_DEL_ACECHO := 12.0
## No paga por adelantado más de esto en cada edificio.
const COLA := 2
const PAREJA := 2
## Si perdió a la pareja que mandó a un punto, no insiste antes de esto.
const EVITAR_PUNTO := 45 * Simulacion.TICKS_POR_SEGUNDO
const DISTANCIA_OBRA := 24
## Si un asalto dura más que esto y en casa hay más gente que en él, empieza otro con todos.
const ASALTO_LARGO := 240 * Simulacion.TICKS_POR_SEGUNDO
## Si alguien se retrasa, no se le espera más que esto.
const ESPERA_MAXIMA := 40 * Simulacion.TICKS_POR_SEGUNDO
const MAXIMO_RETIRADAS := 2
## Con esta parte de su gente o menos, un pelotón al que le tiran está deshecho. Con menos de
## esta parte de su vida, un blindado se va al taller.
const PELOTON_DESHECHO := 0.4
const BLINDADO_DANADO := 0.35
## Metros desde el Puesto propio donde un enemigo cuenta como invasor.
const RADIO_DEFENSA := 45.0
const SIN_LUGAR := Vector2i(-1, -1)
const RADIO_REUNION := 10.0
## Ticks desde el último tiro en que todavía cuenta que a alguien le están tirando.
const BAJO_FUEGO := 3 * Simulacion.TICKS_POR_SEGUNDO
## Cohetes que deben tener la misma casa enfrente para que valga la pena tirarla.
const DERRIBADORES := 2
## Hasta dónde se ocupa de una casa desde la que les tiran, y cuántos hacen falta
## por cada rival de adentro para tomarla a la fuerza.
const CERCA_DE_LA_CASA := 45.0
const ASALTANTES := 3
## Qué tan lejos del paso se reúnen y a dónde salen tras cruzarlo.
const DISTANCIA_AL_PASO := 14.0
## Un invasor debe moverse esto para que la defensa cambie de rumbo.
const CAMBIO_DE_RUMBO := 8.0
## Metros por delante del que está clavado por el fuego donde cae el humo, y desde
## qué distancia le tienen que tirar para que valga la pena.
const HUMO_POR_DELANTE := 6.5
const TIRO_LEJANO := 14.0

## Cuántos cubiertos juntos vale la pena barrer, cuántos deben estar cerca para aprovecharlo y
## a qué distancia. Dos ametralladoras no barren lugares más próximos que esto.
const JUNTOS_PARA_SUPRIMIR := 2
const APROVECHAN := 3
const CERCA_PARA_APROVECHAR := 48.0
const ENTRE_BARRIDOS := 3.0

var bando: int
var dificultad: DatosDificultad
var fase := Fase.ESPERA
var retiradas := 0
var asaltos := 0

var _azar := RandomNumberGenerator.new()
## Tick desde el que puede mandar lanzar otra granada.
var _otra_granada := 0
var _proximo_asalto: int
var _fase_desde := 0
var _grupo: PackedInt32Array = []
var _tamano_inicial := 0
## Tick desde el que puede mandarle más gente al asalto.
var _otro_refuerzo := 0
## Los del asalto que van a bordo o a punto de subir. Al bajar vuelven al grupo.
var _embarcados: PackedInt32Array = []
var _paso := -1
## A dónde va el asalto.
var _blanco := Vector2.INF
var _defendiendo := false
var _invasor := Vector2.INF
## Por punto de suministro: quiénes van a tomarlo y hasta cuándo no volver a intentarlo.
var _equipos: Dictionary[int, PackedInt32Array] = {}
## Por ligero, el punto al que lleva gente. Ya en camino, el mismo pero en negativo: -1 - punto.
var _viajes: Dictionary[int, int] = {}
## Desde cuándo espera cada uno a que suban los suyos.
var _citados: Dictionary[int, int] = {}
var _evitar_hasta: Dictionary[int, int] = {}
## Soldado que decidió reclutar cuando le alcance, o -1. Sin esto siempre
## acabaría comprando el más barato.
var _deseo := -1
## Vehículo que decidió pedir cuando le alcance, o -1.
var _deseo_vehiculo := -1
## Camiones que tenía en la última decisión y desde cuándo puede pedir otro.
var _camiones := 0
var _camion_desde := 0
## Blindados enemigos que ha llegado a ver a la vez. Recluta contra ellos.
var _vehiculos_vistos := 0
## Si ya vio a un tirador enemigo: pide un operador antes que nada.
var _vio_tirador := false
## Desde cuándo le toca otro apoyo del aire.
var _proximo_apoyo := 0
## Ya vio volar un avión o un helicóptero del rival.
var _vio_aire := false
## Cuántas defensas ya encargó en cada punto de suministro. -1 es el Puesto.
var _fortificado: Dictionary[int, int] = {}
## Desde cuándo puede volver a mandar soldados contra morteros y obuses.
var _cazar_desde := 0
## Las camionetas van aparte: no le quitan su lugar a un blindado. Ver DatosFaccion.
var _tropas_por_camioneta: int
var _camionetas_maximas: int
## Centro de cada puente.
var _pasos: PackedVector2Array = []


## Sin facción decide como un ejército regular.
func _init(que_bando: int, mapa: MapaSim, semilla: int, faccion := DatosFaccion.new(),
		que_dificultad := DatosDificultad.new()) -> void:
	bando = que_bando
	dificultad = que_dificultad
	_proximo_asalto = dificultad.segundos_primer_asalto * Simulacion.TICKS_POR_SEGUNDO
	_proximo_apoyo = _proximo_asalto + dificultad.segundos_de_aviso * Simulacion.TICKS_POR_SEGUNDO
	_tropas_por_camioneta = faccion.tropas_por_camioneta
	_camionetas_maximas = faccion.camionetas_maximas
	_azar.seed = semilla
	for puente in Puente.de_mapa(mapa):
		_pasos.append(puente.centro())


## Se llama antes de cada tick de la simulación.
func avanzar(sim: Simulacion) -> void:
	if sim.tick % (dificultad.segundos_entre_decisiones * Simulacion.TICKS_POR_SEGUNDO) != 0 or not sim.desenlace.is_empty():
		return
	var casa := sim.nucleo(bando)
	var meta := sim.nucleo(1 - bando)
	if casa == null or meta == null:
		return
	var tropas: Array[Unidad] = []
	for unidad in sim.unidades:
		# Los vehículos sin arma no combaten: cada uno tiene su trabajo y nadie cuenta con ellos.
		if unidad.bando == bando and (unidad.datos.arma.alcance > 0.0 or not unidad.datos.es_vehiculo):
			tropas.append(unidad)
	var vivos: PackedInt32Array = []
	for id in _grupo:
		if sim.unidad(id):
			vivos.append(id)
	_grupo = vivos
	_contar_camiones(sim)
	_repartir_camiones(sim)
	_administrar(sim, casa, meta, tropas)
	_volar_drones(sim, meta, tropas)
	if dificultad.pide_aire:
		_pedir_aire(sim, casa, tropas)
	_transportar(sim, casa, tropas)
	_mover_ligeros(sim, casa)
	_mover_talleres(sim, casa)
	if dificultad.segundos_entre_granadas > 0 and sim.tick >= _otra_granada and not _lanzar_granada(sim, tropas):
		_tapar_con_humo(sim, tropas)
	if dificultad.salva and retiradas < MAXIMO_RETIRADAS:
		_salvar(sim, tropas)
	if tropas.is_empty() or _defender(sim, casa, tropas):
		return
	_capturar(sim, casa, meta, tropas)
	_ocupar_fortines(sim, tropas)
	_atender_heridos(sim, tropas)
	_mandar_medicos(sim, tropas)
	_arrastrar_heridos(sim, tropas)
	_ir_por_rendidos(sim, tropas)
	_emboscar(sim, casa, tropas)
	_cubrir_del_aire(sim, casa, tropas)
	_cazar_bateria(sim, tropas)
	_reparar_puentes(sim, casa, meta, tropas)
	_fortificar(sim, casa, meta, tropas)
	_guarnecer(sim, casa, meta, tropas)
	_usar_azoteas(sim, tropas)
	_atrincherar(sim, casa, tropas)
	match fase:
		Fase.ESPERA:
			var suficientes := mini(
				dificultad.tropas_primer_asalto + TROPAS_MAS_POR_ASALTO * asaltos, dificultad.tropas_para_asaltar)
			if sim.tick >= _proximo_asalto and (tropas.size() >= suficientes
					or sim.tick >= _proximo_asalto + PACIENCIA):
				_reunir(sim, casa, tropas)
		Fase.REUNION:
			_esperar_al_grupo(sim, casa, meta)
		Fase.ASALTO:
			_asaltar(sim, casa, meta, tropas)


## Lo que el rival alcanza a saber de sus planes. "faltan" son los segundos para que pueda
## atacar, o para que salga si ya se está juntando; "lugar", de dónde sale o a dónde va, o INF.
func parte(sim: Simulacion) -> Dictionary:
	var casa := sim.nucleo(bando)
	var faltan := _proximo_asalto - sim.tick
	var lugar := Vector2.INF
	if fase == Fase.REUNION:
		faltan = _fase_desde + dificultad.segundos_de_aviso * Simulacion.TICKS_POR_SEGUNDO - sim.tick
		lugar = _punto_de_reunion(casa) if casa else Vector2.INF
	elif fase == Fase.ASALTO:
		lugar = _blanco
	return {fase = fase, faltan = maxi(ceili(float(faltan) / Simulacion.TICKS_POR_SEGUNDO), 0), lugar = lugar,
		van = _grupo.size() + _embarcados.size(), lleva = (sim.tick - _fase_desde) / Simulacion.TICKS_POR_SEGUNDO, asaltos = asaltos}


## Para continuar una partida guardada.
func estado() -> Dictionary:
	return EstadoPartida.campos(self)


func restaurar(guardado: Dictionary) -> void:
	var resto := guardado.duplicate()
	_azar.seed = resto._azar[0]
	_azar.state = resto._azar[1]
	resto.erase("_azar")
	var suya := EstadoPartida.recurso(resto.get("dificultad")) as DatosDificultad
	if suya:
		dificultad = suya
	resto.erase("dificultad")
	EstadoPartida.poner_campos(self, resto)


## Gasta los suministros: primero los edificios que le faltan y luego soldados.
func _administrar(sim: Simulacion, casa: Edificio, meta: Edificio, tropas: Array[Unidad]) -> void:
	var dinero := sim.economia.suministros[bando]
	var falta := _edificio_que_falta(sim, tropas.size())
	var toca_aire := not _defendiendo and _ahorra_para_el_aire(sim, tropas.size())
	var ahorra := falta != -1 and tropas.size() >= TROPAS_MINIMAS and not _defendiendo and not toca_aire
	if ahorra:
		var datos: DatosEdificio = sim.construibles[bando][falta]
		if dinero >= sim.costo(datos, bando):
			var esquina := _lugar_para(sim, datos, casa, meta)
			if esquina == SIN_LUGAR:
				ahorra = false
			else:
				sim.ordenar(Orden.construir(bando, falta, esquina))
				dinero -= sim.costo(datos, bando)
	if not _defendiendo and not ahorra and not toca_aire:
		dinero -= _comprar_mejora(sim, dinero, tropas.size())
	if sim.tropas(bando) >= dificultad.tropas_maximas:
		return
	var captores := 0
	var vehiculos := 0
	var blindados := 0
	var contra_vehiculos := 0
	var faltan_medicos := int(tropas.size() >= TROPAS_POR_MEDICO)
	for edificio in sim.edificios:
		if edificio.bando == bando and edificio.vida > 0.0:
			for datos in edificio.por_salir():
				faltan_medicos -= int(datos.sana)
	for unidad in tropas:
		faltan_medicos -= int(unidad.datos.sana)
		captores += int(unidad.datos.captura)
		vehiculos += int(unidad.datos.es_vehiculo)
		blindados += int(unidad.datos.blindado and not Transporte.es_transporte(unidad.datos))
		contra_vehiculos += int(unidad.datos.arma.contra_vehiculos > 1.0)
	var a_la_vista := 0
	for unidad in sim.unidades:
		_vio_tirador = _vio_tirador or (unidad.bando != bando and unidad.datos.sigilo > 0.0 and sim.es_visible(unidad))
		a_la_vista += int(unidad.bando != bando and unidad.datos.blindado and sim.es_visible(unidad))
	_vehiculos_vistos = maxi(_vehiculos_vistos, a_la_vista)
	var fuertes := sim.edificios.filter(func(e: Edificio) -> bool: return e.bando != bando and e.datos.dotacion > 0 and e.descubierto and e.dispara()).size()
	var cohetes := (_vehiculos_vistos + mini(fuertes, FUERTES_QUE_CUENTAN)) * COHETES_POR_BLANCO
	_vio_aire = _vio_aire or sim.aviacion.naves.any(func(n: Aeronave) -> bool: return n.bando != bando and n.visto_hasta >= sim.tick)
	# Mientras ahorra para algo grande no toca esa parte.
	var guardado: int = sim.costo(sim.construibles[bando][falta], bando) if ahorra else 0
	if toca_aire:
		guardado = Aviacion.CATALOGO[Aviacion.HELICOPTERO].costo
	elif not ahorra and not _defendiendo:
		guardado = _pedir_vehiculo(sim, dinero, tropas.size() - vehiculos, blindados)
		if guardado < 0:
			dinero += guardado
			guardado = 0
	for edificio in sim.edificios:
		if edificio.bando != bando or edificio.vida <= 0.0 or edificio.datos.recluta.is_empty() \
				or edificio.datos.recluta[0].es_vehiculo \
				or edificio.cola.size() >= COLA:
			continue
		# Con el rival encima, lo que salga más pronto. Pero no más: de puros fusileros no se arma un ejército.
		var urge := captores + edificio.cola.size() < (CAPTORES_MINIMOS * 2 if _defendiendo else CAPTORES_MINIMOS)
		var cual := _a_quien_reclutar(sim, edificio, tropas.size(), captores + edificio.cola.size(),
			contra_vehiculos + edificio.cola.size() < cohetes, faltan_medicos > 0, urge)
		if cual == -1:
			continue
		var pide := _en_escuadra(sim, edificio, cual, urge)
		if pide == -1:
			continue
		var costo := edificio.datos.costo_de(pide)
		if dinero >= costo + guardado \
				and sim.impedimento_recluta(edificio, pide) == Simulacion.Impedimento.NINGUNO:
			sim.ordenar(Orden.reclutar(bando, edificio.id, pide))
			dinero -= costo
			# Que el siguiente cuartel no pida otra vez lo mismo.
			for quien in edificio.datos.miembros_de(pide):
				captores += int(quien.captura)
				contra_vehiculos += int(quien.arma.contra_vehiculos > 1.0)
				faltan_medicos -= int(quien.sana)
			if not edificio.datos.recluta[cual].sana and edificio.datos.recluta.size() > 1 and not edificio.datos.avanzada:
				_deseo = -1


## Una a la vez y solo con dinero de sobra, para el edificio que lleva más tiempo de pie. Devuelve lo que gastó.
func _comprar_mejora(sim: Simulacion, dinero: int, cuantas_tropas: int) -> int:
	if cuantas_tropas < TROPAS_PARA_MEJORAR or sim.edificios.any(func(e: Edificio) -> bool:
			return e.bando == bando and e.vida > 0.0 and e.mejora != -1):
		return 0
	for edificio in sim.edificios:
		if edificio.bando != bando or edificio.vida <= 0.0 or not edificio.terminado() \
				or sim.tick - edificio.atacado_en < Economia.TICKS_SIN_FUEGO:
			continue
		for i in edificio.datos.mejoras.size():
			var suya := edificio.datos.mejoras[i]
			if dinero >= suya.costo + SOBRA_PARA_MEJORAR and sim.impedimento_mejora(edificio, i) == Simulacion.Impedimento.NINGUNO:
				sim.ordenar(Orden.mejorar(bando, edificio.id, i))
				return suya.costo
	return 0


## Manda sus camiones a los puntos que más pagan y donde no ve enemigos. Si acaba de perder
## uno, los deja elegir solos: van al más cercano.
func _repartir_camiones(sim: Simulacion) -> void:
	if sim.tick < _camion_desde:
		return
	var suyos := sim.unidades.filter(func(u: Unidad) -> bool:
		return u.bando == bando and Acarreo.es_camion(u.datos) and u.acarrea and u.base == 0)
	if suyos.is_empty():
		return
	var pagan: Array[int] = []
	for i in sim.economia.puntos.size():
		var lugar := sim.economia.puntos[i].lugar
		if sim.economia.puntos[i].bando == bando and Acarreo.llega(sim, suyos[0], lugar) and not sim.unidades.any(
				func(u: Unidad) -> bool:
					return u.bando != bando and u.posicion.distance_to(lugar) < PELIGRO_PARA_CAMION and sim.es_visible(u)):
			pagan.append(i)
	pagan.sort_custom(func(a: int, b: int) -> bool:
		var de_a := Acarreo.carga_de(sim, suyos[0].datos, bando, a)
		var de_b := Acarreo.carga_de(sim, suyos[0].datos, bando, b)
		return a < b if de_a == de_b else de_a > de_b)
	var seguros := pagan.duplicate()
	pagan.resize(mini(pagan.size(), suyos.size()))
	for camion: Unidad in suyos:
		pagan.erase(camion.punto)
	for camion: Unidad in suyos:
		if pagan.is_empty():
			return
		# Al que ya carga o viene de regreso se le deja terminar. Al que va hacia un enemigo, se le desvía.
		var peligra := camion.punto != -1 and not seguros.has(camion.punto)
		if camion.carga == 0 and camion.faena == 0 \
				and (peligra or (camion.tarea == null and not _buen_punto(sim, camion, pagan[0]))):
			sim.ordenar(Orden.mover(bando, [camion.id], sim.economia.puntos[pagan.pop_front()].lugar))


## Si donde va ya paga lo mismo o más.
func _buen_punto(sim: Simulacion, camion: Unidad, otro: int) -> bool:
	return camion.punto != -1 and Acarreo.carga_de(sim, camion.datos, bando, camion.punto) \
		>= Acarreo.carga_de(sim, camion.datos, bando, otro)


func _contar_camiones(sim: Simulacion) -> void:
	var quedan := 0
	for unidad in sim.unidades:
		quedan += int(unidad.bando == bando and Acarreo.es_camion(unidad.datos) and unidad.base == 0)
	if quedan < _camiones:
		_camion_desde = sim.tick + DUELO_POR_CAMION
	_camiones = quedan


## Pide un vehículo si le toca tener otro. Devuelve lo que hay que ahorrar para
## él o, en negativo, lo que acaba de gastar.
func _pedir_vehiculo(sim: Simulacion, dinero: int, soldados: int, vehiculos: int) -> int:
	for edificio in sim.edificios:
		if edificio.bando != bando or edificio.vida <= 0.0 or not edificio.terminado() \
				or edificio.datos.recluta.is_empty() or not edificio.datos.recluta[0].es_vehiculo:
			continue
		if not edificio.cola.is_empty() \
				or not _elegir_vehiculo(sim, edificio.datos.recluta, soldados, vehiculos):
			return 0
		var costo := edificio.datos.recluta[_deseo_vehiculo].costo
		match sim.impedimento_recluta(edificio, _deseo_vehiculo):
			Simulacion.Impedimento.NINGUNO:
				if dinero < costo:
					return costo
				sim.ordenar(Orden.reclutar(bando, edificio.id, _deseo_vehiculo))
				_deseo_vehiculo = -1
				return -costo
			Simulacion.Impedimento.SIN_SUMINISTROS:
				return costo
	return 0


## Decide cuál pedir. Primero un camión si le sobra un punto sin atender, porque se
## paga solo; luego, al azar entre los de combate. Los más caros solo entran cuando
## ya tiene un blindado o domina varios puntos: ahorrar desde cero para un tanque
## lo dejaría sin nada. Devuelve si quiere alguno.
func _elegir_vehiculo(sim: Simulacion, opciones: Array[DatosUnidad], soldados: int, blindados: int) -> bool:
	var de_combate: PackedInt32Array = []
	var le_alcanza := blindados > 0 or sim.economia.puntos_de(bando) >= PUNTOS_PARA_LO_CARO
	var baterias := 0
	for datos in opciones:
		baterias += _cuantos_tiene(sim, datos) if datos.arma.indirecta else 0
	for i in opciones.size():
		var tiene := _cuantos_tiene(sim, opciones[i])
		if Acarreo.es_camion(opciones[i]):
			if sim.tick >= _camion_desde and tiene < mini(sim.economia.puntos_de(bando), CAMIONES_MAXIMOS):
				_deseo_vehiculo = i
				return true
		elif opciones[i].arma.alcance_aereo > 0.0:
			# En cuanto ve volar algo quiere una; con más tropa, otra.
			if _vio_aire and tiene < mini(1 + soldados / TROPAS_POR_ANTIAEREO, ANTIAEREOS_MAXIMOS):
				_deseo_vehiculo = i
				return true
		elif opciones[i].repara_a > 0.0:
			if blindados >= BLINDADOS_PARA_TALLER_MOVIL and tiene == 0:
				de_combate.append(i)
		elif opciones[i].arma.alcance <= 0.0:
			# Un ligero: solo si queda por quién ir.
			if sim.economia.puntos_de(bando) < dificultad.puntos_que_busca \
					and tiene < LIGEROS_MAXIMOS + int(sim.mapa.ancho > MAPA_GRANDE):
				de_combate.append(i)
		elif opciones[i].arma.contra_vehiculos > 2.0 and not opciones[i].blindado:
			if tiene < mini(_vehiculos_vistos, PORTAMISILES_MAXIMOS):
				_deseo_vehiculo = i
				return true
		elif opciones[i].arma.indirecta:
			# Obús o cohetes: se cuentan juntos.
			if le_alcanza and baterias < mini(soldados / TROPAS_POR_CARO, CAROS_MAXIMOS):
				de_combate.append(i)
		elif Transporte.es_transporte(opciones[i]):
			if soldados >= TROPAS_PARA_TRANSPORTE and tiene < TRANSPORTES_MAXIMOS:
				de_combate.append(i)
		elif opciones[i].costo >= COSTO_CARO and not le_alcanza:
			continue
		elif opciones[i].costo >= COSTO_CARO:
			if tiene < mini(soldados / TROPAS_POR_CARO, CAROS_MAXIMOS):
				de_combate.append(i)
		elif blindados < mini(soldados / TROPAS_POR_VEHICULO, VEHICULOS_MAXIMOS) if opciones[i].blindado \
				else tiene < mini(soldados / _tropas_por_camioneta, _camionetas_maximas):
			de_combate.append(i)
	if de_combate.is_empty():
		return false
	if not de_combate.has(_deseo_vehiculo):
		_deseo_vehiculo = de_combate[_azar.randi() % de_combate.size()]
	return true


## Lugar en el catálogo del edificio que quiere tener y aún no tiene, o -1.
func _edificio_que_falta(sim: Simulacion, cuantas_tropas: int) -> int:
	for i in sim.construibles[bando].size():
		var datos: DatosEdificio = sim.construibles[bando][i]
		var quiere := 0
		if datos.repara:
			quiere = int(cuantas_tropas >= TROPAS_PARA_TALLER)
		elif datos.cura:
			quiere = int(cuantas_tropas >= TROPAS_PARA_HOSPITAL)
		elif datos.junto_al_nucleo:
			# Uno para cuidar su Puesto, ya entrada la partida.
			quiere = int(cuantas_tropas >= TROPAS_PARA_BUNKER and sim.tick >= HORA_DEL_BUNKER)
		elif datos.dotacion > 0:
			quiere = int(cuantas_tropas >= TROPAS_PARA_AVANZADAS[0] and _avanzada(sim) != null and sim.tick <= DEJA_DE_FORTIFICAR)
			if quiere:
				quiere += TROPAS_PARA_ENCADENAR.filter(func(n: int) -> bool: return cuantas_tropas >= n).size()
				# De uno en uno: el siguiente se cuelga del anterior ya terminado.
				if sim.edificios.any(func(e: Edificio) -> bool: return e.bando == bando and e.vida > 0.0 \
						and Fortines.es_fortin(e) and e.gente < 0.0):
					quiere = 0
		elif datos.avanzada:
			if sim.economia.puntos_de(bando) >= PUNTOS_PARA_AVANZADA and _punto_para_avanzada(sim) != Vector2.INF:
				quiere = TROPAS_PARA_AVANZADAS.filter(func(n: int) -> bool: return cuantas_tropas >= n).size()
		elif not datos.recluta.is_empty():
			quiere = 2 if sim.economia.puntos_de(bando) >= PUNTOS_PARA_OTRO_CUARTEL else 1
		for edificio in sim.edificios:
			quiere -= int(edificio.bando == bando and edificio.datos == datos and edificio.vida > 0.0)
		if quiere > 0:
			return i
	return -1


## El punto propio más cercano al rival, si está lejos de casa y nadie lo amenaza. INF si no hay.
func _punto_para_avanzada(sim: Simulacion) -> Vector2:
	var casa := sim.nucleo(bando).centro()
	var meta := sim.nucleo(1 - bando).centro()
	var elegido := Vector2.INF
	for punto in sim.economia.puntos:
		var lugar := punto.lugar
		if punto.bando == bando and lugar.distance_to(casa) >= LEJOS_DE_CASA \
				and not sim.edificios.any(func(e: Edificio) -> bool: return e.bando == bando and e.datos.avanzada \
					and e.vida > 0.0 and e.centro().distance_to(lugar) < ENTRE_AVANZADAS) \
				and lugar.distance_squared_to(meta) < elegido.distance_squared_to(meta) \
				and not sim.unidades.any(func(u: Unidad) -> bool: return u.bando != bando \
					and sim.es_visible(u) and u.posicion.distance_to(lugar) < OBRA_SEGURA):
			elegido = lugar
	return elegido


## Su base avanzada terminada más próxima al rival, o null.
func _avanzada(sim: Simulacion) -> Edificio:
	var elegida: Edificio = null
	var meta := sim.nucleo(1 - bando).centro()
	for edificio in sim.edificios:
		if edificio.bando == bando and edificio.datos.avanzada and edificio.vida > 0.0 and edificio.terminado() \
				and (elegida == null or edificio.centro().distance_squared_to(meta) < elegida.centro().distance_squared_to(meta)):
			elegida = edificio
	return elegida


## Manda al más cercano a ocupar un fortín que quedó vacío, propio o del rival.
func _ocupar_fortines(sim: Simulacion, tropas: Array[Unidad]) -> void:
	for fortin in sim.edificios:
		if not Fortines.esta_vacio(fortin) or not (fortin.bando == bando or fortin.descubierto):
			continue
		var elegido: Unidad = null
		var cerca := LEJOS_DEL_FORTIN
		for unidad in tropas:
			var junto := fortin.fachada(unidad.posicion).distance_to(unidad.posicion)
			var va := unidad.tarea != null and fortin.fachada(unidad.tarea.destino).distance_to(unidad.tarea.destino) <= Fortines.CERCA
			if unidad.datos.es_vehiculo or unidad.dentro:
				continue
			if va or junto <= Fortines.CERCA:
				elegido = null
				break
			if junto < cerca:
				cerca = junto
				elegido = unidad
		if elegido:
			var pared := fortin.fachada(elegido.posicion)
			sim.ordenar(Orden.mover(bando, [elegido.id], pared + fortin.centro().direction_to(pared)))


## Por delante de lo más adelantado de su cadena, del lado del rival. INF si ahí es peligroso.
func _punto_para_fortin(sim: Simulacion) -> Vector2:
	var meta := sim.nucleo(1 - bando).centro()
	var punta: Edificio = null
	for edificio in sim.edificios:
		if edificio.bando == bando and Fortines.es_apoyo(edificio) \
				and (punta == null or edificio.centro().distance_squared_to(meta) < punta.centro().distance_squared_to(meta)):
			punta = edificio
	if punta == null:
		return Vector2.INF
	var hacia := punta.centro().direction_to(meta)
	if punta.datos.avanzada:
		return punta.centro() + hacia * DELANTE_DE_LA_AVANZADA
	var lugar := punta.centro() + hacia * DELANTE_DE_OTRO_FORTIN
	if lugar.distance_to(meta) < CADENA_LEJOS_DEL_RIVAL or sim.unidades.any(func(u: Unidad) -> bool:
			return u.bando != bando and sim.es_visible(u) and u.posicion.distance_to(lugar) < OBRA_SEGURA):
		return Vector2.INF
	return lugar


## El sitio permitido más cercano a ese punto; a igual distancia, el que da a su Puesto.
func _lugar_para_avanzada(sim: Simulacion, datos: DatosEdificio, casa: Edificio) -> Vector2i:
	var punto := _punto_para_avanzada(sim)
	if datos.junto_al_nucleo:
		punto = casa.centro() + casa.centro().direction_to(sim.nucleo(1 - bando).centro()) * DELANTE_DEL_PUESTO
	elif datos.dotacion > 0:
		punto = _punto_para_fortin(sim)
	if punto == Vector2.INF:
		return SIN_LUGAR
	var sitios: Array[Vector2i] = []
	var vale: Dictionary[Vector2i, float] = {}
	var medio := Vector2(datos.tamano) / 2.0
	var desde := Vector2i((punto - medio).floor())
	for y in range(-ALREDEDOR_DEL_PUNTO, ALREDEDOR_DEL_PUNTO + 2):
		for x in range(-ALREDEDOR_DEL_PUNTO, ALREDEDOR_DEL_PUNTO + 2):
			var esquina := desde + Vector2i(x, y)
			var centro := Vector2(esquina) + medio
			if centro.distance_to(punto) <= ALREDEDOR_DEL_PUNTO:
				sitios.append(esquina)
				vale[esquina] = centro.distance_to(punto) + centro.distance_to(casa.centro()) * 0.01
	sitios.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return vale[a] < vale[b])
	for esquina in sitios:
		if sim.impedimento(datos, bando, esquina) == Simulacion.Impedimento.NINGUNO:
			return esquina
	return SIN_LUGAR


## Primera celda del sitio permitido más cercano a su Puesto. A igual distancia, el
## que da al rival. Se busca con el rival siempre "adelante" para que las dos bases
## construyan en espejo: si no, una queda con el Cuartel al frente y la otra, atrás.
func _lugar_para(sim: Simulacion, datos: DatosEdificio, casa: Edificio, meta: Edificio) -> Vector2i:
	if datos.avanzada or datos.dotacion > 0:
		return _lugar_para_avanzada(sim, datos, casa)
	var mejor := SIN_LUGAR
	var cerca := INF
	var adelante := Vector2(1.0 if meta.centro().x > casa.centro().x else -1.0,
		1.0 if meta.centro().y > casa.centro().y else -1.0)
	# Medio metro si uno mide un número par de metros y el otro impar.
	var ajuste := Vector2((datos.tamano + casa.zona.size) % 2) / 2.0
	for y in range(DISTANCIA_OBRA, -DISTANCIA_OBRA - 1, -2):
		for x in range(DISTANCIA_OBRA, -DISTANCIA_OBRA - 1, -2):
			var corrido := (Vector2(x, y) + ajuste) * adelante
			var esquina := Vector2i((casa.centro() + corrido - Vector2(datos.tamano) / 2.0).round())
			var lejos := corrido.length_squared()
			if lejos < cerca \
					and sim.impedimento(datos, bando, esquina) == Simulacion.Impedimento.NINGUNO:
				cerca = lejos
				mejor = esquina
	return mejor


## El pelotón donde viene ese soldado: el que manda él o, si no hay, otro que lo traiga. -1 si no cabe.
func _en_escuadra(sim: Simulacion, edificio: Edificio, cual: int, faltan: bool) -> int:
	var datos := edificio.datos
	var busca := datos.recluta[cual]
	var elegido := -1
	for i in datos.escuadras.size():
		var suyos := datos.escuadras[i].miembros
		var pide := datos.recluta.size() + i
		if not busca in suyos or sim.tropas(bando) + suyos.size() > dificultad.tropas_maximas:
			continue
		if suyos[0] != busca:
			if elegido == -1:
				elegido = pide
			continue
		elegido = pide
		# De puros fusileros no se arma un ejército: si no le faltan, mejor la mixta.
		# Pedir siempre la barata alargaba las partidas sin fin.
		if not busca.captura or faltan or not suyos.all(func(d: DatosUnidad) -> bool: return d.captura):
			break
	return elegido


## Lugar en la lista de ese edificio, o -1 si prefiere no reclutar ahí.
func _a_quien_reclutar(sim: Simulacion, edificio: Edificio, cuantos: int, captores: int,
		faltan_cohetes: bool, falta_medico: bool, urge: bool) -> int:
	var opciones := edificio.datos.recluta
	if edificio.datos.avanzada:
		# Cerca del frente solo repone a quienes capturan y a los médicos.
		if _defendiendo:
			return -1
		if falta_medico:
			return opciones.find_custom(func(d: DatosUnidad) -> bool: return d.sana)
		return 0 if captores < CAPTORES_MINIMOS * 2 else -1
	if faltan_cohetes:
		for i in opciones.size():
			if opciones[i].arma.contra_vehiculos > 1.0:
				return i
	if urge:
		for i in opciones.size():
			if opciones[i].captura:
				return i
	if opciones.size() == 1:
		# Donde hay variedad se arma un ejército mejor.
		var hay_variedad := sim.edificios.any(func(e: Edificio) -> bool: return e.bando == bando \
			and e.vida > 0.0 and e.terminado() and e.datos.recluta.size() > 1 and not e.datos.avanzada)
		return -1 if hay_variedad else 0
	if falta_medico:
		for i in opciones.size():
			if opciones[i].sana:
				return i
	# El primer ingeniero, cuanto antes: lo que construye sirve toda la partida.
	for i in opciones.size():
		if Ingenieria.es_ingeniero(opciones[i]) and cuantos >= TROPAS_POR_INGENIERO \
				and _cuantos_tiene(sim, opciones[i]) == 0:
			return i
	if _vio_tirador:
		# Con uno basta para empezar a buscarlo. Los demás, como siempre.
		for i in opciones.size():
			if opciones[i].dron and _cuantos_tiene(sim, opciones[i]) == 0:
				return i
	if _deseo < 0 or _deseo >= opciones.size() or not _quiere_otro(sim, opciones[_deseo], cuantos):
		var combatientes: PackedInt32Array = []
		var especialistas: PackedInt32Array = []
		for i in opciones.size():
			if _quiere_otro(sim, opciones[i], cuantos):
				if opciones[i].sigilo > 0.0 or opciones[i].dron or opciones[i].arma.indirecta or Ingenieria.es_ingeniero(opciones[i]):
					especialistas.append(i)
				else:
					combatientes.append(i)
		if not especialistas.is_empty() and _azar.randf() < PARTE_DE_ESPECIALISTAS:
			combatientes = especialistas
		_deseo = combatientes[_azar.randi() % combatientes.size()]
	return _deseo


## De combatientes comunes siempre; de especialistas, según el tamaño de la tropa.
func _quiere_otro(sim: Simulacion, datos: DatosUnidad, cuantos: int) -> bool:
	if datos.sana:
		return false
	if Ingenieria.es_ingeniero(datos):
		return _cuantos_tiene(sim, datos) < mini(cuantos / TROPAS_POR_INGENIERO, INGENIEROS_MAXIMOS)
	if datos.arma.indirecta:
		return _cuantos_tiene(sim, datos) < mini(cuantos / TROPAS_POR_MORTERO, MORTEROS_MAXIMOS)
	if datos.sigilo == 0.0 and datos.dron == null:
		return true
	return _cuantos_tiene(sim, datos) < (mini(cuantos / TROPAS_POR_OPERADOR, OPERADORES_MAXIMOS) if datos.dron
		else mini(cuantos / TROPAS_POR_TIRADOR, TIRADORES_MAXIMOS))


## En pie o en camino.
func _cuantos_tiene(sim: Simulacion, datos: DatosUnidad) -> int:
	var tiene := 0
	for unidad in sim.unidades:
		tiene += int(unidad.bando == bando and unidad.datos == datos and unidad.base == 0)
	for edificio in sim.edificios:
		if edificio.bando == bando and edificio.vida > 0.0:
			for sale in edificio.por_salir():
				tiene += int(sale == datos)
	return tiene


## Cada dron va contra lo más valioso que tenga a su alcance. Si no hay nada y el
## grupo está asaltando, se adelanta a mirar.
func _volar_drones(sim: Simulacion, meta: Edificio, tropas: Array[Unidad]) -> void:
	# Solo la interferencia que ya conoce: contra la demás se estrella como cualquiera.
	var cortan := Vuelo.emisores(sim, bando, true)
	for operador in tropas:
		if not Vuelo.disponible(sim, operador):
			continue
		var volando := sim.dron(operador.dron)
		if volando and volando.objetivo:
			continue
		var blanco := 0
		var mejor := 0.0
		for unidad in sim.unidades:
			if unidad.bando == bando or not sim.es_visible(unidad) \
					or unidad.posicion.distance_to(operador.posicion) > operador.datos.dron.alcance \
					or tropas.any(func(u: Unidad) -> bool:
						return u.dron != 0 and sim.dron(u.dron) and sim.dron(u.dron).objetivo == unidad.id):
				continue
			var vale := unidad.datos.costo * (1.0 - 0.004 * unidad.posicion.distance_to(operador.posicion))
			if vale > mejor and Vuelo.llega(cortan, volando.posicion if volando else operador.posicion, unidad.posicion):
				mejor = vale
				blanco = unidad.id
		if blanco:
			sim.ordenar(Orden.dron(bando, [operador.id], Vector2.ZERO, blanco))
			# Uno por decisión: así dos no van contra el mismo.
			return
		if volando == null and fase == Fase.ASALTO and _grupo.has(operador.id):
			var delante := operador.posicion.move_toward(meta.centro(), ADELANTO_DEL_DRON)
			if Vuelo.llega(cortan, operador.posicion, delante):
				sim.ordenar(Orden.dron(bando, [operador.id], delante))


## Un avión para quemar a muchos juntos que esté viendo, y un helicóptero para apoyar el
## asalto o la defensa. Solo con dinero de sobra: primero son sus tropas.
func _pedir_aire(sim: Simulacion, casa: Edificio, tropas: Array[Unidad]) -> void:
	var dinero := sim.economia.suministros[bando]
	var heli := sim.aviacion.de(bando, Aviacion.HELICOPTERO)
	var lugar := _invasor if _defendiendo else Vector2.INF
	if fase == Fase.ASALTO and not _grupo.is_empty() and lugar == Vector2.INF:
		# Con el que va más adelante: así ve lo que sigue.
		var cerca := INF
		for id in _grupo:
			var lejos := sim.unidad(id).posicion.distance_to(_blanco)
			if lejos < cerca:
				cerca = lejos
				lugar = sim.unidad(id).posicion.move_toward(_blanco, ADELANTO_DEL_HELICOPTERO)
	if heli:
		if lugar != Vector2.INF and heli.destino.distance_to(lugar) > ADELANTO_DEL_HELICOPTERO:
			sim.ordenar(Orden.aereo(bando, Aviacion.HELICOPTERO, lugar))
		return
	if tropas.size() < TROPAS_PARA_AIRE:
		return
	var datos := Aviacion.CATALOGO[Aviacion.AVION]
	if dinero >= datos.costo \
			and sim.aviacion.impedimento(sim, bando, Aviacion.AVION, casa.centro()) == Simulacion.Impedimento.NINGUNO:
		var orden := _mejor_franja(sim, datos)
		if orden:
			sim.ordenar(orden)
			_proximo_apoyo = sim.tick + ENTRE_APOYOS
			return
	datos = Aviacion.CATALOGO[Aviacion.HELICOPTERO]
	if lugar != Vector2.INF and dinero >= datos.costo \
			and sim.aviacion.impedimento(sim, bando, Aviacion.HELICOPTERO, lugar) == Simulacion.Impedimento.NINGUNO:
		sim.ordenar(Orden.aereo(bando, Aviacion.HELICOPTERO, lugar))
		_proximo_apoyo = sim.tick + ENTRE_APOYOS
		return
	datos = Aviacion.CATALOGO[Aviacion.PARACAIDISTAS]
	if asaltos > 0 and not _defendiendo and dinero >= datos.costo and tropas.size() + sim.aviacion.gente(bando).size() <= dificultad.tropas_maximas:
		lugar = _bandera_descuidada(sim, casa)
		if lugar != Vector2.INF and sim.aviacion.impedimento(sim, bando, Aviacion.PARACAIDISTAS, lugar) == Simulacion.Impedimento.NINGUNO:
			sim.ordenar(Orden.aereo(bando, Aviacion.PARACAIDISTAS, lugar))
			_proximo_apoyo = sim.tick + ENTRE_APOYOS


## La bandera ajena más lejana de su Puesto en la que no ve a nadie cuidando, o INF.
func _bandera_descuidada(sim: Simulacion, casa: Edificio) -> Vector2:
	var mejor := Vector2.INF
	var lejos := LEJOS_PARA_SALTAR
	for punto in sim.economia.puntos:
		var hasta := punto.lugar.distance_to(casa.centro())
		if punto.bando != bando and hasta > lejos and not sim.unidades.any(func(u: Unidad) -> bool:
				return u.bando != bando and sim.es_visible(u) and u.posicion.distance_to(punto.lugar) < SE_VE_CUIDADA):
			lejos = hasta
			mejor = punto.lugar
	return mejor


## Si le toca guardar para un avión o un helicóptero.
func _ahorra_para_el_aire(sim: Simulacion, cuantas_tropas: int) -> bool:
	if not dificultad.pide_aire or sim.tick < _proximo_apoyo or cuantas_tropas < TROPAS_PARA_AIRE \
			or not sim.edificios.any(func(e: Edificio) -> bool: return e.bando == bando and e.datos.repara and e.vida > 0.0 and e.terminado()):
		return false
	if sim.tick >= _proximo_apoyo + AHORRA_PARA_EL_AIRE:
		_proximo_apoyo = sim.tick + ENTRE_APOYOS
		return false
	return true


## La franja que quema más de lo que está viendo, o null si no vale la pena.
func _mejor_franja(sim: Simulacion, datos: DatosAereo) -> Orden:
	var vistos: Array[Unidad] = []
	for unidad in sim.unidades:
		if unidad.bando != bando and sim.es_visible(unidad) and not unidad.camina():
			vistos.append(unidad)
	var medio := Aviacion.largo(datos) / 2.0
	var mejor: Orden = null
	var vale := VALE_UNA_FRANJA
	# Unos cuantos bastan: los demás caen cerca de ellos.
	var salto := maxi(vistos.size() / CENTROS_A_PROBAR, 1)
	for i in range(0, vistos.size(), salto):
		for cuarto in 4:
			var rumbo := cuarto * PI / 4.0
			var eje := Vector2.from_angle(rumbo)
			var suma := 0.0
			for otra in vistos:
				var hasta := otra.posicion - vistos[i].posicion
				if absf(hasta.dot(eje)) <= medio and absf(hasta.dot(eje.orthogonal())) <= datos.radio:
					suma += otra.datos.costo * (0.5 if otra.datos.blindado or otra.dentro else 1.0)
			if suma > vale:
				vale = suma
				mejor = Orden.aereo(bando, Aviacion.AVION, vistos[i].posicion, rumbo)
	return mejor


## Lo antiaéreo va detrás del asalto o, si no hay, se queda junto al Puesto.
func _cubrir_del_aire(sim: Simulacion, casa: Edificio, tropas: Array[Unidad]) -> void:
	var primera := true
	for camioneta in tropas:
		if camioneta.datos.arma.alcance_aereo <= 0.0:
			continue
		var lugar := casa.fachada(sim.mapa.inicio_enemigo if bando == 1 else sim.mapa.inicio_jugador)
		if primera and fase == Fase.ASALTO and not _grupo.is_empty():
			lugar = sim.unidad(_grupo[_grupo.size() / 2]).posicion.move_toward(casa.centro(), DETRAS_DEL_ASALTO)
		primera = false
		if camioneta.destino_final().distance_to(lugar) > DETRAS_DEL_ASALTO:
			_ordenar_mover(sim, [camioneta.id], lugar)


## A quien se cubre o está en una casa, y solo si alguien ya lo alcanza. Devuelve si la lanzó.
func _lanzar_granada(sim: Simulacion, tropas: Array[Unidad]) -> bool:
	var tienen := tropas.filter(func(u: Unidad) -> bool: return Granadas.lista(sim, u, Granadas.FRAGMENTACION))
	if tienen.is_empty():
		return false
	var mejor := 1
	var donde := Vector2.INF
	for rival in sim.unidades:
		if not _le_sirve_granada(sim, rival) or _ya_lanzo_ahi(sim, rival.posicion):
			continue
		var vale := 1 + int(rival.dentro != 0 or sim.mapa.mejor_cobertura(Vector2i(rival.posicion.floor())) != MapaSim.Cobertura.NINGUNA)
		for otro in sim.unidades:
			if otro != rival and _le_sirve_granada(sim, otro) and (otro.dentro == rival.dentro if rival.dentro
					else otro.dentro == 0 and otro.posicion.distance_to(rival.posicion) < 2.5):
				vale += 1
		if vale <= mejor:
			continue
		var punto := sim.casa(rival.dentro).centro() if rival.dentro else rival.posicion
		if tienen.any(func(u: Unidad) -> bool: return Granadas.alcanza(sim, u, Granadas.FRAGMENTACION, punto)):
			mejor = vale
			donde = punto
	if donde != Vector2.INF:
		_mandar_lanzar(sim, tienen, Granadas.FRAGMENTACION, donde)
	return donde != Vector2.INF


func _le_sirve_granada(sim: Simulacion, rival: Unidad) -> bool:
	return rival.bando != bando and not rival.datos.es_vehiculo and not rival.camina() and sim.es_visible(rival)


## Entre quien está clavado por el fuego, o con un herido, y quien le tira de lejos.
func _tapar_con_humo(sim: Simulacion, tropas: Array[Unidad]) -> void:
	var tienen := tropas.filter(func(u: Unidad) -> bool: return Granadas.lista(sim, u, Granadas.HUMO))
	if tienen.is_empty():
		return
	for unidad in tropas:
		if unidad.datos.es_vehiculo or unidad.dentro or not (unidad.esta_suprimida() or unidad.atiende or unidad.sujeta):
			continue
		for rival in sim.unidades:
			if rival.bando == bando or rival.objetivo != unidad.id or not sim.es_visible(rival) \
					or rival.posicion.distance_to(unidad.posicion) < TIRO_LEJANO \
					or sim.mapa.hay_humo(unidad.posicion, rival.posicion):
				continue
			var punto := unidad.posicion.move_toward(rival.posicion, HUMO_POR_DELANTE)
			if not _ya_lanzo_ahi(sim, punto) and tienen.any(func(u: Unidad) -> bool:
					return Granadas.alcanza(sim, u, Granadas.HUMO, punto)):
				_mandar_lanzar(sim, tienen, Granadas.HUMO, punto)
				return


func _mandar_lanzar(sim: Simulacion, tienen: Array[Unidad], cual: int, punto: Vector2) -> void:
	var ids: PackedInt32Array = []
	for unidad in tienen:
		ids.append(unidad.id)
	sim.ordenar(Orden.lanzar(bando, ids, cual, punto))
	_otra_granada = sim.tick + dificultad.segundos_entre_granadas * Simulacion.TICKS_POR_SEGUNDO


## Si ya va una suya por el aire hacia ese lugar.
func _ya_lanzo_ahi(sim: Simulacion, punto: Vector2) -> bool:
	return sim.combate.en_vuelo_a_mano().any(func(g: Dictionary) -> bool:
		return g.bando == bando and g.hasta.distance_to(punto) < g.explosion.radio + 1.0)


## Manda parejas a los puntos que no domina, del más cercano a casa al más lejano.
## De quién es cada punto se ve siempre en el mapa: no es información secreta.
func _capturar(sim: Simulacion, casa: Edificio, meta: Edificio, tropas: Array[Unidad]) -> void:
	var puntos := sim.economia.puntos
	for i: int in _equipos.keys():
		var vivos: PackedInt32Array = []
		for id in _equipos[i]:
			if sim.unidad(id) or sim.a_bordo.any(func(u: Unidad) -> bool: return u.id == id):
				vivos.append(id)
		_equipos[i] = vivos
		if puntos[i].bando == bando:
			_equipos.erase(i)
		elif vivos.is_empty():
			_equipos.erase(i)
			_evitar_hasta[i] = sim.tick + EVITAR_PUNTO
		else:
			var perdidos: PackedInt32Array = []
			for id in vivos:
				var unidad := sim.unidad(id)
				if unidad and unidad.tarea == null and not puntos[i].contiene(unidad.posicion):
					perdidos.append(id)
			if not perdidos.is_empty():
				sim.ordenar(Orden.avanzar(bando, perdidos, puntos[i].lugar))
	var orden: Array = range(puntos.size())
	orden.sort_custom(func(a: int, b: int) -> bool:
		if sim.conquista.activa and sim.conquista.valor(a) != sim.conquista.valor(b):
			return sim.conquista.valor(a) > sim.conquista.valor(b)
		return puntos[a].lugar.distance_squared_to(casa.centro()) \
			< puntos[b].lugar.distance_squared_to(casa.centro()))
	for i: int in orden:
		var lugar := puntos[i].lugar
		if _equipos.size() >= dificultad.equipos_de_captura + int(sim.conquista.activa) \
				or sim.economia.puntos_de(bando) + _equipos.size() >= dificultad.puntos_que_busca:
			return
		# Recién tomada, se le da al rival tiempo de acomodarse.
		if puntos[i].bando == 1 - bando and sim.tick < puntos[i].tomado_en + dificultad.segundos_de_respiro * Simulacion.TICKS_POR_SEGUNDO:
			continue
		if puntos[i].bando == bando or _equipos.has(i) or sim.tick < _evitar_hasta.get(i, 0) \
				or (tropas.size() < dificultad.tropas_para_puntos_lejanos
				and lugar.distance_to(casa.centro()) > lugar.distance_to(meta.centro())):
			continue
		var libres: Array[Unidad] = []
		for unidad in tropas:
			if unidad.datos.captura and unidad.dentro == 0 and not _grupo.has(unidad.id) and not _en_equipo(unidad.id):
				libres.append(unidad)
		if libres.size() < PAREJA:
			return
		libres.sort_custom(func(a: Unidad, b: Unidad) -> bool:
			var lejos_a := a.posicion.distance_squared_to(lugar)
			var lejos_b := b.posicion.distance_squared_to(lugar)
			return a.id < b.id if lejos_a == lejos_b else lejos_a < lejos_b)
		if _ir_montados(sim, i, libres):
			continue
		_equipos[i] = PackedInt32Array([libres[0].id, libres[1].id])
		sim.ordenar(Orden.avanzar(bando, _equipos[i], lugar))


## Si el punto queda lejos y hay un ligero desocupado junto a ellos, van en él todos los que quepan.
func _ir_montados(sim: Simulacion, cual: int, libres: Array[Unidad]) -> bool:
	if libres[0].posicion.distance_to(sim.economia.puntos[cual].lugar) < LEJOS_PARA_IR_A_PIE:
		return false
	for ligero in sim.unidades:
		if ligero.bando != bando or not _es_ligero(ligero.datos) or ligero.tarea or ligero.base or _viajes.has(ligero.id) \
				or not Transporte.pasajeros(sim, ligero).is_empty():
			continue
		var van: PackedInt32Array = []
		for unidad in libres:
			if van.size() < ligero.datos.plazas and unidad.posicion.distance_to(ligero.posicion) <= CERCA_DEL_LIGERO:
				van.append(unidad.id)
		if van.size() < PAREJA:
			continue
		_equipos[cual] = van
		_viajes[ligero.id] = cual
		_citados[ligero.id] = sim.tick
		sim.ordenar(Orden.subir(bando, van, ligero.id))
		return true
	return false


## Cada ligero espera a los suyos, los deja poco antes del punto y vuelve por otros.
func _mover_ligeros(sim: Simulacion, casa: Edificio) -> void:
	for id: int in _viajes.keys():
		var ligero := sim.unidad(id)
		if ligero == null:
			_viajes.erase(id)
			_citados.erase(id)
			continue
		var en_camino := _viajes[id] < 0
		var lugar := sim.economia.puntos[-1 - _viajes[id] if en_camino else _viajes[id]].lugar
		var suben := Transporte.por_subir(sim, ligero)
		if not suben.is_empty():
			if sim.tick - _citados.get(id, 0) >= ESPERA_A_SUBIR:
				# Ya no se les espera: van a pie.
				_ordenar_mover(sim, PackedInt32Array(suben.map(func(u: Unidad) -> int: return u.id)), lugar)
			continue
		if Transporte.pasajeros(sim, ligero).is_empty():
			# Ya bajaron, o saltaron porque les tiraron.
			_viajes.erase(id)
			_citados.erase(id)
			_ordenar_mover(sim, [id], casa.fachada(ligero.posicion))
		elif not en_camino:
			_viajes[id] = -1 - _viajes[id]
			sim.ordenar(Orden.mover(bando, [id], lugar.move_toward(ligero.posicion, BAJAN_ANTES)))
		elif ligero.tarea == null:
			sim.ordenar(Orden.bajar(bando, [id]))


## Los talleres móviles se paran junto al vehículo dañado más próximo que ya esté a salvo. Si no
## hay, van detrás del asalto o esperan en casa.
func _mover_talleres(sim: Simulacion, casa: Edificio) -> void:
	for taller in sim.unidades:
		if taller.bando != bando or taller.datos.repara_a <= 0.0 or taller.base:
			continue
		var lugar := casa.fachada(sim.mapa.inicio_enemigo if bando == 1 else sim.mapa.inicio_jugador)
		if fase == Fase.ASALTO and not _grupo.is_empty():
			lugar = sim.unidad(_grupo[_grupo.size() / 2]).posicion.move_toward(casa.centro(), DETRAS_DE_TODOS)
		var cerca := BUSCA_DANADOS
		for unidad in sim.unidades:
			if unidad.bando == bando and unidad != taller and unidad.datos.es_vehiculo and unidad.vida < unidad.datos.vida * DANADO \
					and sim.tick - unidad.bajo_fuego_en >= Economia.TICKS_SIN_FUEGO and not unidad.camina() \
					and unidad.posicion.distance_to(taller.posicion) < cerca:
				cerca = unidad.posicion.distance_to(taller.posicion)
				lugar = unidad.posicion
		if taller.posicion.distance_to(lugar) > taller.datos.repara_a * 0.8 and taller.destino_final().distance_to(lugar) > taller.datos.repara_a * 0.8:
			_ordenar_mover(sim, [taller.id], lugar.move_toward(taller.posicion, taller.datos.repara_a * 0.4))


static func _es_ligero(datos: DatosUnidad) -> bool:
	return datos.plazas > 0 and datos.arma.alcance <= 0.0 and not Transporte.es_transporte(datos)


## Los heridos y los pelotones incompletos que no tienen nada que hacer van al hospital más cercano.
func _atender_heridos(sim: Simulacion, tropas: Array[Unidad]) -> void:
	if not sim.edificios.any(func(e: Edificio) -> bool:
			return e.datos.cura and e.bando == bando and e.vida > 0.0 and e.terminado()):
		return
	var incompletos: Dictionary[int, bool] = {}
	if sim.tropas(bando) < dificultad.tropas_maximas:
		for numero in sim.pelotones.lista:
			var faltan := sim.pelotones.faltan(sim, numero)
			if faltan and sim.economia.suministros[bando] >= Pelotones.precio(faltan[0]):
				incompletos[numero] = true
	for unidad in tropas:
		if unidad.datos.es_vehiculo or unidad.tarea != null \
				or (unidad.vida >= unidad.datos.vida * HERIDO and not incompletos.has(unidad.escuadra)) or _grupo.has(unidad.id) \
				or _en_equipo(unidad.id) or Economia.atendido(sim, unidad):
			continue
		var puerta := Vector2.INF
		for edificio in sim.edificios:
			if edificio.datos.cura and edificio.bando == bando and edificio.vida > 0.0 and edificio.terminado():
				var lugar := edificio.fachada(unidad.posicion)
				if lugar.distance_squared_to(unidad.posicion) < puerta.distance_squared_to(unidad.posicion):
					puerta = lugar
		if puerta != Vector2.INF:
			_ordenar_mover(sim, [unidad.id], puerta)


## Los médicos libres van por los heridos que quedaron lejos, si ya no hay peligro.
func _mandar_medicos(sim: Simulacion, tropas: Array[Unidad]) -> void:
	for caido in sim.heridos:
		if caido.bando != bando or tropas.any(func(u: Unidad) -> bool: return u.atiende == caido.id) \
				or sim.unidades.any(func(u: Unidad) -> bool: return u.bando != bando and sim.es_visible(u) \
					and u.posicion.distance_to(caido.posicion) < RESCATE_SEGURO):
			continue
		var mejor: Unidad = null
		var cerca := RADIO_RESCATE
		for unidad in tropas:
			var lejos := unidad.posicion.distance_to(caido.posicion)
			if unidad.datos.sana and unidad.tarea == null and unidad.atiende == 0 \
					and not _grupo.has(unidad.id) and lejos < cerca:
				mejor = unidad
				cerca = lejos
		if mejor:
			sim.ordenar(Orden.atender(bando, [mejor.id], caido.id))
			return


## A quien ningún médico va a alcanzar lo lleva un soldado libre, si llega a tiempo.
func _arrastrar_heridos(sim: Simulacion, tropas: Array[Unidad]) -> void:
	for caido in sim.heridos:
		if caido.bando != bando or Rescate.lo_arrastran(sim, caido) \
				or tropas.any(func(u: Unidad) -> bool: return u.atiende == caido.id) \
				or Cautivos.hay_peligro(sim, bando, caido.posicion):
			continue
		var meta := Rescate.donde_atienden(sim, bando, caido.posicion)
		if meta == Vector2.INF or meta.distance_to(caido.posicion) <= Sanidad.RADIO:
			continue
		var mejor := _libre_cerca(tropas, caido.posicion, RADIO_RESCATE)
		if mejor == null:
			continue
		# Lo que falta caminar, contando que las calles no van derecho.
		var tarda := 1.3 * (mejor.posicion.distance_to(caido.posicion)
			+ caido.posicion.distance_to(meta) / Unidad.CON_UN_HERIDO) / mejor.datos.velocidad
		if tarda * Simulacion.TICKS_POR_SEGUNDO < caido.muere_en - sim.tick:
			sim.ordenar(Orden.arrastrar(bando, [mejor.id], caido.id))
			return


## Uno va por quien se rindió cerca, sea del rival o de los suyos.
func _ir_por_rendidos(sim: Simulacion, tropas: Array[Unidad]) -> void:
	for rendido in sim.rendidos:
		if rendido.captor == bando or Cautivos.hay_peligro(sim, bando, rendido.posicion) \
				or tropas.any(func(u: Unidad) -> bool: return u.va_por == rendido.id or (u.tarea != null
					and u.tarea.destino.distance_to(rendido.posicion) <= Cautivos.ALCANCE)):
			continue
		var mejor := _libre_cerca(tropas, rendido.posicion, RADIO_CAUTIVOS)
		if mejor:
			sim.ordenar(Orden.mover(bando, [mejor.id], rendido.posicion))
			return


## El soldado sin nada que hacer más cercano a ese lugar, o null.
func _libre_cerca(tropas: Array[Unidad], lugar: Vector2, radio: float) -> Unidad:
	var mejor: Unidad = null
	var cerca := radio
	for unidad in tropas:
		var lejos := unidad.posicion.distance_to(lugar)
		if lejos < cerca and Rescate.desocupado(unidad) and unidad.objetivo == 0 \
				and not _grupo.has(unidad.id) and not _en_equipo(unidad.id):
			mejor = unidad
			cerca = lejos
	return mejor


## Un mortero o un obús que dispara se delata: van por él los soldados libres más
## cercanos. Desde cerca no se puede defender.
func _cazar_bateria(sim: Simulacion, tropas: Array[Unidad]) -> void:
	if sim.tick < _cazar_desde or tropas.size() < TROPAS_PARA_CAZAR:
		return
	var libres: Array[Unidad] = []
	for unidad in tropas:
		if unidad.tarea == null and unidad.dentro == 0 and unidad.datos.arma.dispara_en_marcha and not unidad.datos.es_vehiculo \
				and not unidad.datos.sana and unidad.datos.dron == null and not Ingenieria.es_ingeniero(unidad.datos) \
				and not _grupo.has(unidad.id) and not _en_equipo(unidad.id):
			libres.append(unidad)
	if libres.size() < CAZADORES_DE_BATERIA:
		return
	for bateria in sim.unidades:
		if bateria.bando == bando or not bateria.datos.arma.indirecta or not sim.es_visible(bateria):
			continue
		libres.sort_custom(func(a: Unidad, b: Unidad) -> bool:
			var lejos_a := a.posicion.distance_squared_to(bateria.posicion)
			var lejos_b := b.posicion.distance_squared_to(bateria.posicion)
			return a.id < b.id if lejos_a == lejos_b else lejos_a < lejos_b)
		var van: PackedInt32Array = []
		for unidad in libres.slice(0, CAZADORES_DE_BATERIA):
			van.append(unidad.id)
		sim.ordenar(Orden.avanzar(bando, van, bateria.posicion))
		_cazar_desde = sim.tick + ESPERA_TRAS_CAZAR
		return


## Las camionetas no van al asalto: cazan camiones y obuses. Si no ven ninguno, esperan en
## el punto rival más cercano, que es a donde llegan.
func _emboscar(sim: Simulacion, casa: Edificio, tropas: Array[Unidad]) -> void:
	for camioneta in tropas:
		if not _es_cazadora(camioneta) or _grupo.has(camioneta.id):
			continue
		var parte := camioneta.vida / camioneta.datos.vida
		if parte < CAMIONETA_LISTA and Economia.atendido(sim, camioneta):
			continue
		if parte < CAMIONETA_DANADA:
			var taller := _taller(sim)
			if taller:
				if camioneta.tarea == null or camioneta.tarea.tipo != Orden.Tipo.MOVER:
					_ordenar_mover(sim, [camioneta.id], taller.fachada(camioneta.posicion))
				continue
		var presa: Unidad = null
		for unidad in sim.unidades:
			if unidad.bando != bando and (Acarreo.es_camion(unidad.datos) or _es_obus(unidad)) and sim.es_visible(unidad) \
					and (presa == null or unidad.posicion.distance_squared_to(camioneta.posicion)
					< presa.posicion.distance_squared_to(camioneta.posicion)):
				presa = unidad
		if presa:
			if camioneta.tarea == null or camioneta.tarea.objetivo != presa.id:
				sim.ordenar(Orden.atacar(bando, [camioneta.id], presa.id))
			continue
		if camioneta.tarea:
			continue
		var acecho := Vector2.INF
		for punto in sim.economia.puntos:
			if punto.bando == 1 - bando and (acecho == Vector2.INF
					or punto.lugar.distance_squared_to(casa.centro()) < acecho.distance_squared_to(casa.centro())):
				acecho = punto.lugar
		if acecho != Vector2.INF and camioneta.posicion.distance_to(acecho) > CERCA_DEL_ACECHO:
			sim.ordenar(Orden.avanzar(bando, [camioneta.id], acecho))


## Si sus vehículos ya no tienen por dónde llegar al Puesto rival, un ingeniero levanta
## el puente caído más próximo que no esté bajo fuego.
func _reparar_puentes(sim: Simulacion, casa: Edificio, meta: Edificio, tropas: Array[Unidad]) -> void:
	if _zona_de_vehiculos(sim, casa) == _zona_de_vehiculos(sim, meta):
		return
	var libre: Unidad = null
	for unidad in tropas:
		if Ingenieria.es_ingeniero(unidad.datos) and not _grupo.has(unidad.id):
			if unidad.tarea and unidad.tarea.tipo == Orden.Tipo.REPARAR:
				return
			if libre == null and unidad.tarea == null and unidad.labora == 0:
				libre = unidad
	if libre == null:
		return
	var elegido: Puente = null
	for puente in sim.puentes:
		if puente.caido and (elegido == null or puente.centro().distance_squared_to(casa.centro())
				< elegido.centro().distance_squared_to(casa.centro())) \
				and not sim.unidades.any(func(u: Unidad) -> bool: return u.bando != bando \
					and sim.es_visible(u) and u.posicion.distance_to(puente.centro()) < OBRA_SEGURA):
			elegido = puente
	if elegido:
		sim.ordenar(Orden.reparar(bando, [libre.id], elegido.id))


static func _zona_de_vehiculos(sim: Simulacion, edificio: Edificio) -> int:
	for celda in BuscadorRutas.contorno(edificio.zona.grow(2)):
		if sim.rutas_vehiculo.zona(celda) != 0:
			return sim.rutas_vehiculo.zona(celda)
	return 0


## Si ese vehículo no tiene por dónde llegar: insistir solo lo haría dar vueltas.
func _aislado(sim: Simulacion, unidad: Unidad, meta: Edificio) -> bool:
	return unidad.datos.es_vehiculo \
		and sim.rutas_vehiculo.zona(Vector2i(unidad.posicion.floor())) not in [0, _zona_de_vehiculos(sim, meta)]


## Sus ingenieros preparan lo que ya domina, de lo más cercano al rival a su
## Puesto: una defensa de cada tipo sobre el camino por el que llegaría.
func _fortificar(sim: Simulacion, casa: Edificio, meta: Edificio, tropas: Array[Unidad]) -> void:
	var puntos := sim.economia.puntos
	for i: int in _fortificado.keys():
		if i >= 0 and puntos[i].bando != bando:
			_fortificado.erase(i)
	for ingeniero in tropas:
		if not Ingenieria.es_ingeniero(ingeniero.datos) or ingeniero.tarea or ingeniero.labora \
				or _grupo.has(ingeniero.id):
			continue
		var llena := _casa_por_fortificar(sim, ingeniero)
		if llena:
			sim.ordenar(Orden.fortificar_casa(bando, [ingeniero.id], llena.id))
			return
		var catalogo := ingeniero.datos.defensas
		var elegido := -2
		var lugar := Vector2.INF
		for i in range(-1, puntos.size()):
			if (i >= 0 and puntos[i].bando != bando) or _fortificado.get(i, 0) >= catalogo.size():
				continue
			var suyo := puntos[i].lugar if i >= 0 else casa.fachada(meta.centro())
			if (elegido == -2 or suyo.distance_squared_to(meta.centro()) < lugar.distance_squared_to(meta.centro())) \
					and not sim.unidades.any(func(u: Unidad) -> bool: return u.bando != bando \
						and sim.es_visible(u) and u.posicion.distance_to(suyo) < OBRA_SEGURA):
				elegido = i
				lugar = suyo
		if elegido == -2:
			return
		var cual: int = _fortificado.get(elegido, 0)
		if sim.economia.suministros[bando] < catalogo[cual].costo + AHORRO_AL_FORTIFICAR and catalogo[cual].costo > 0:
			return
		_fortificado[elegido] = cual + 1
		var orden := _orden_de_defensa(sim, ingeniero, cual, lugar, meta)
		if orden:
			sim.ordenar(orden)
		# Una por decisión: así dos no eligen el mismo sitio.
		return


## La casa entera más próxima con gente suya adentro y sin enemigos cerca, o null.
func _casa_por_fortificar(sim: Simulacion, ingeniero: Unidad) -> Casa:
	if sim.economia.suministros[bando] < Casa.COSTO_OBRA + AHORRO_AL_FORTIFICAR or sim.tick > DEJA_DE_FORTIFICAR:
		return null
	var suyo := sim.nucleo(bando).centro()
	var del_rival := sim.nucleo(1 - bando).centro()
	if sim.casas.filter(func(c: Casa) -> bool: return c.obra > 0.0 and c.vida > 0.0 \
			and c.centro().distance_to(suyo) < c.centro().distance_to(del_rival)).size() >= CASAS_REFORZADAS:
		return null
	var mejor: Casa = null
	var cerca := VIAJE_A_CASA
	for unidad in sim.unidades:
		var casa := sim.casa(unidad.dentro) if unidad.bando == bando and unidad.dentro else null
		if casa == null or casa.fortificada() or casa.estado() != Casa.Estado.ENTERA:
			continue
		var lejos := casa.centro().distance_to(ingeniero.posicion)
		if lejos < cerca and not sim.unidades.any(func(u: Unidad) -> bool: return u.bando != bando \
				and sim.es_visible(u) and u.posicion.distance_to(casa.centro()) < OBRA_SEGURA):
			mejor = casa
			cerca = lejos
	return mejor


## Los que cuidan una casa vigilan desde arriba y bajan cuando el fuego los clava.
func _usar_azoteas(sim: Simulacion, tropas: Array[Unidad]) -> void:
	var suben: PackedInt32Array = []
	var bajan: PackedInt32Array = []
	for unidad in tropas:
		if unidad.dentro == 0 or unidad.tarea:
			continue
		if unidad.en_azotea and (unidad.supresion > FUEGO_PARA_BAJAR or sim.tick > DEJA_DE_FORTIFICAR):
			bajan.append(unidad.id)
		elif not unidad.en_azotea and sim.tick <= DEJA_DE_FORTIFICAR and unidad.supresion < CALMA_PARA_SUBIR and sim.casa(unidad.dentro).con_azotea():
			suben.append(unidad.id)
	if not suben.is_empty():
		sim.ordenar(Orden.azotea(bando, suben, true))
	if not bajan.is_empty():
		sim.ordenar(Orden.azotea(bando, bajan, false))


## Los que cuidan una bandera o el Puesto a campo abierto cavan su pozo, de dos en dos.
func _atrincherar(sim: Simulacion, casa: Edificio, tropas: Array[Unidad]) -> void:
	var cavan: PackedInt32Array = []
	for unidad in tropas:
		if unidad.datos.es_vehiculo or unidad.tarea or unidad.camina() or unidad.dentro or unidad.objetivo or unidad.labora \
				or unidad.atiende or unidad.va_por or unidad.arrastra or unidad.dron \
				or _grupo.has(unidad.id) or _embarcados.has(unidad.id) or _en_equipo(unidad.id) \
				or sim.mapa.mejor_cobertura(Vector2i(unidad.posicion.floor())) != MapaSim.Cobertura.NINGUNA:
			continue
		var punto := sim.economia.punto_en(unidad.posicion)
		if (punto and punto.bando == bando) or casa.fachada(unidad.posicion).distance_to(unidad.posicion) <= CERCA_DE_LO_SUYO:
			cavan.append(unidad.id)
			if cavan.size() == 2:
				break
	if not cavan.is_empty():
		sim.ordenar(Orden.atrincherarse(bando, cavan))


## El tramo más próximo de trinchera suya donde cabe un techo, o null.
func _orden_de_techo(sim: Simulacion, ingeniero: Unidad, cual: int, lugar: Vector2) -> Orden:
	var datos := ingeniero.datos.defensas[cual]
	var mejor: Orden = null
	var cerca := TECHO_CERCA
	for zanja in sim.defensas:
		var lejos := zanja.centro().distance_to(lugar)
		var vertical := zanja.zona.size.y > zanja.zona.size.x
		if lejos < cerca and zanja.bando == bando and zanja.datos.zanja and zanja.terminada() \
				and sim.ingenieria.impedimento(sim, datos, bando, Ingenieria.zona_de(datos, vertical, zanja.centro())) == Simulacion.Impedimento.NINGUNO:
			cerca = lejos
			mejor = Orden.fortificar(bando, [ingeniero.id], cual, vertical, zanja.centro())
	return mejor


## Atravesada en el camino entre ese lugar y el Puesto rival, o null si no cabe.
func _orden_de_defensa(sim: Simulacion, ingeniero: Unidad, cual: int, lugar: Vector2, meta: Edificio) -> Orden:
	if ingeniero.datos.defensas[cual].sobre_zanja:
		return _orden_de_techo(sim, ingeniero, cual, lugar)
	var zona := sim.rutas.zona(Vector2i(ingeniero.posicion.floor()))
	var desde := sim.rutas.celda_cercana(lugar, zona, {})
	var hasta := sim.rutas.celda_cercana(meta.fachada(lugar), zona, {})
	if desde == BuscadorRutas.NINGUNA or hasta == BuscadorRutas.NINGUNA:
		return null
	var camino := sim.rutas.ruta(Vector2(desde) + Vector2(0.5, 0.5), Vector2(hasta) + Vector2(0.5, 0.5))
	var datos := ingeniero.datos.defensas[cual]
	var i := 0
	while i < camino.size() - 1 and camino[i].distance_to(lugar) < datos.adelanto:
		i += 1
	if camino.is_empty():
		return null
	var rumbo := lugar.direction_to(camino[mini(i + 4, camino.size() - 1)])
	var vertical := absf(rumbo.x) > absf(rumbo.y)
	var cerca := INF
	var centro := Vector2.INF
	for y in range(-CORRIMIENTO, CORRIMIENTO + 1):
		for x in range(-CORRIMIENTO, CORRIMIENTO + 1):
			var corrido := Vector2(x, y)
			if corrido.length() < cerca and sim.ingenieria.impedimento(sim, datos, bando,
					Ingenieria.zona_de(datos, vertical, camino[i] + corrido)) == Simulacion.Impedimento.NINGUNO:
				cerca = corrido.length()
				centro = camino[i] + corrido
	return Orden.fortificar(bando, [ingeniero.id], cual, vertical, centro) if centro != Vector2.INF else null


## Mete soldados libres en las casas junto a lo que ya domina: primero lo más
## cercano al rival y al final su Puesto. Y los saca de la que está por caer.
func _guarnecer(sim: Simulacion, casa: Edificio, meta: Edificio, tropas: Array[Unidad]) -> void:
	var dentro := 0
	for unidad in tropas:
		var suya := sim.casa(unidad.dentro)
		if suya and suya.vida < suya.vida_maxima() * CASA_POR_CAER:
			_ordenar_mover(sim, [unidad.id], suya.fachada(casa.centro()).move_toward(casa.centro(), 3.0))
		elif suya or (unidad.tarea and unidad.tarea.tipo == Orden.Tipo.ENTRAR):
			dentro += 1
	if tropas.size() < TROPAS_PARA_GUARNECER or dentro >= floori(tropas.size() * dificultad.por_ciento_en_casas / 100.0):
		return
	var lugares: PackedVector2Array = []
	for punto in sim.economia.puntos:
		if punto.bando == bando:
			lugares.append(punto.lugar)
	var ordenados := Array(lugares)
	ordenados.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		return a.distance_squared_to(meta.centro()) < b.distance_squared_to(meta.centro()))
	ordenados.append(casa.centro())
	for lugar: Vector2 in ordenados:
		var elegida := _casa_que_cuida(sim, lugar)
		if elegida == null:
			continue
		var mejor: Unidad = null
		var cerca := VIAJE_A_CASA
		for unidad in tropas:
			var lejos := unidad.posicion.distance_to(elegida.centro())
			if lejos < cerca and unidad.tarea == null and unidad.dentro == 0 and Guarnicion.puede_entrar(unidad.datos) \
					and not unidad.datos.sana and unidad.datos.dron == null and not Ingenieria.es_ingeniero(unidad.datos) \
					and not _grupo.has(unidad.id) and not _en_equipo(unidad.id):
				mejor = unidad
				cerca = lejos
		if mejor:
			# Uno por decisión: así dos no van por el mismo lugar.
			sim.ordenar(Orden.entrar(bando, [mejor.id], elegida.id))
			return


## La casa entera más próxima a ese lugar donde aún quiere gente, o null. Si el
## lugar ya tiene una con suficientes, no hace falta otra.
func _casa_que_cuida(sim: Simulacion, lugar: Vector2) -> Casa:
	var mejor: Casa = null
	var cerca := CERCA_DE_LO_SUYO
	for candidata in sim.casas:
		var lejos := candidata.fachada(lugar).distance_to(lugar)
		if candidata.vida <= 0.0 or lejos > CERCA_DE_LO_SUYO:
			continue
		var suyos := Guarnicion.destinados(sim, candidata, bando).size()
		if suyos >= POR_CASA:
			return null
		if candidata.estado() != Casa.Estado.ENTERA \
				or Guarnicion.ocupantes(sim, candidata).any(func(u: Unidad) -> bool: return u.bando != bando and sim.es_visible(u)):
			continue
		# Donde ya hay uno, el segundo va con él.
		if suyos > 0:
			lejos = -1.0
		if lejos < cerca:
			cerca = lejos
			mejor = candidata
	return mejor


static func _fuera_de_casas(tropas: Array[Unidad]) -> Array[Unidad]:
	return tropas.filter(func(u: Unidad) -> bool: return u.dentro == 0)


static func _es_cazadora(unidad: Unidad) -> bool:
	return unidad.datos.es_vehiculo and not unidad.datos.blindado and unidad.datos.arma.dispara_en_marcha \
		and unidad.datos.arma.alcance_aereo == 0.0


static func _es_obus(unidad: Unidad) -> bool:
	return unidad.datos.es_vehiculo and unidad.datos.arma.indirecta


func _taller(sim: Simulacion) -> Edificio:
	for edificio in sim.edificios:
		if edificio.bando == bando and edificio.datos.repara and edificio.vida > 0.0 and edificio.terminado():
			return edificio
	return null


func _en_equipo(id: int) -> bool:
	return _embarcados.has(id) or _equipos.values().any(func(equipo: PackedInt32Array) -> bool: return equipo.has(id))


## Si hay invasores, los que están en casa van contra el más cercano al Puesto.
## Un grupo que ya cruza el río sigue: volver solo lo dejaría a medio camino.
func _defender(sim: Simulacion, casa: Edificio, tropas: Array[Unidad]) -> bool:
	var invasor: Unidad = null
	for unidad in sim.unidades:
		if unidad.bando == bando or not sim.es_visible(unidad):
			continue
		var lejos := unidad.posicion.distance_to(casa.centro())
		if lejos <= RADIO_DEFENSA \
				and (invasor == null or lejos < invasor.posicion.distance_to(casa.centro())):
			invasor = unidad
	if invasor == null:
		if _defendiendo:
			_defendiendo = false
			_invasor = Vector2.INF
			_ordenar_mover(sim, _sin_grupo(_fuera_de_casas(tropas)), casa.centro())
		return false
	if not _defendiendo or _invasor.distance_to(invasor.posicion) > CAMBIO_DE_RUMBO:
		_defendiendo = true
		_invasor = invasor.posicion
		if fase == Fase.REUNION:
			_descansar(sim)
		# Los que iban por puntos también vuelven a defender.
		_equipos.clear()
		# Los que están en casas siguen ahí: tiran mejor desde sus ventanas.
		var defensores := _sin_grupo(_fuera_de_casas(tropas.filter(func(u: Unidad) -> bool: return not Repliegue.va(u))))
		if not defensores.is_empty():
			sim.ordenar(Orden.avanzar(bando, defensores, invasor.posicion))
	# El asalto sigue su curso aunque en casa se combata.
	return fase != Fase.ASALTO


func _reunir(sim: Simulacion, casa: Edificio, tropas: Array[Unidad]) -> void:
	var a_todo := retiradas >= MAXIMO_RETIRADAS
	# Se quedan de guardia los que ya están más cerca de casa.
	var por_cercania := _del_mas_cercano(tropas.filter(func(u: Unidad) -> bool: return a_todo or not _tiene_su_tarea(u)), casa.centro())
	if a_todo:
		_equipos.clear()
	# Los que cuidan desde las casas cuentan como guardia.
	var en_casas := tropas.size() - _fuera_de_casas(tropas).size()
	var guardia := 0 if a_todo else maxi(ceili((por_cercania.size() + en_casas) * dificultad.por_ciento_de_guardia / 100.0) - en_casas, 0)
	_grupo = []
	for unidad: Unidad in por_cercania.slice(guardia):
		_grupo.append(unidad.id)
	if _grupo.is_empty():
		# Queda uno solo: también va.
		_equipos.clear()
		_grupo = _sin_grupo(tropas)
	_tamano_inicial = _grupo.size()
	_elegir_paso(sim)
	asaltos += 1
	_cambiar_fase(sim, Fase.REUNION)
	var cargan := _embarcar(sim)
	_ordenar_mover(sim, PackedInt32Array(Array(_grupo).filter(func(id: int) -> bool: return not cargan.has(id))),
		_punto_de_reunion(casa))


## Cuida una casa, toma puntos, caza camiones, tira al cielo o construye: no va a los asaltos.
func _tiene_su_tarea(unidad: Unidad) -> bool:
	return unidad.dentro != 0 or _en_equipo(unidad.id) or _es_cazadora(unidad) or unidad.datos.arma.alcance_aereo > 0.0 \
		or Ingenieria.es_ingeniero(unidad.datos)


static func _del_mas_cercano(unidades: Array[Unidad], lugar: Vector2) -> Array[Unidad]:
	unidades.sort_custom(func(a: Unidad, b: Unidad) -> bool:
		var lejos_a := a.posicion.distance_squared_to(lugar)
		var lejos_b := b.posicion.distance_squared_to(lugar)
		return a.id < b.id if lejos_a == lejos_b else lejos_a < lejos_b)
	return unidades


## En una partida larga, los que salieron del cuartel después van a donde se trabó el asalto. Se
## queda la guardia de siempre.
func _reforzar(sim: Simulacion, casa: Edificio, tropas: Array[Unidad]) -> void:
	if sim.tick < maxi(PARTIDA_LARGA, _otro_refuerzo) or sim.tick - _fase_desde < ASALTO_TRABADO:
		return
	var sobran := _del_mas_cercano(tropas.filter(func(u: Unidad) -> bool:
		return not (_tiene_su_tarea(u) or _grupo.has(u.id) or _embarcados.has(u.id) or Repliegue.va(u))), casa.centro())
	var van: PackedInt32Array = []
	for unidad: Unidad in sobran.slice(ceili((sobran.size() + _grupo.size()) * dificultad.por_ciento_de_guardia / 100.0)):
		van.append(unidad.id)
	if van.size() < REFUERZO_MINIMO:
		return
	_otro_refuerzo = sim.tick + ENTRE_REFUERZOS
	_grupo.append_array(van)
	sim.ordenar(Orden.avanzar(bando, van, _blanco))


## Antes de perderlos: un pelotón deshecho vuelve a completarse y un blindado muy dañado, al taller.
func _salvar(sim: Simulacion, tropas: Array[Unidad]) -> void:
	var vuelven: PackedInt32Array = []
	var hay_hospital := sim.edificios.any(func(e: Edificio) -> bool:
		return e.bando == bando and e.datos.cura and e.vida > 0.0 and e.terminado())
	var taller := _taller(sim)
	var quedan: Dictionary[int, Array] = {}
	for unidad in tropas:
		if Repliegue.va(unidad) or unidad.dentro or sim.tick - unidad.bajo_fuego_en > BAJO_FUEGO:
			continue
		if unidad.datos.blindado:
			if (taller or Repliegue.taller_movil(sim, unidad)) and unidad.vida < unidad.datos.vida * BLINDADO_DANADO and not Economia.atendido(sim, unidad):
				vuelven.append(unidad.id)
		elif unidad.escuadra and not unidad.datos.es_vehiculo:
			quedan.get_or_add(unidad.escuadra, []).append(unidad.id)
	if hay_hospital:
		for numero in quedan:
			var completo: int = sim.pelotones.lista.get(numero, []).size()
			if completo > 2 and quedan[numero].size() <= completo * PELOTON_DESHECHO \
					and completo - sim.pelotones.faltan(sim, numero).size() <= completo * PELOTON_DESHECHO:
				vuelven.append_array(PackedInt32Array(quedan[numero]))
	if vuelven.is_empty():
		return
	sim.ordenar(Orden.replegar(bando, vuelven))
	_grupo = PackedInt32Array(Array(_grupo).filter(func(id: int) -> bool: return not vuelven.has(id)))


## Los de a pie más cercanos a cada transporte del grupo suben a él. Devuelve los
## transportes que se quedan a esperarlos.
func _embarcar(sim: Simulacion) -> PackedInt32Array:
	var cargan: PackedInt32Array = []
	for id in _grupo:
		var vehiculo := sim.unidad(id)
		if not Transporte.es_transporte(vehiculo.datos) or not Transporte.pasajeros(sim, vehiculo).is_empty():
			continue
		var cerca: Array[Unidad] = []
		for otro in _grupo:
			var unidad := sim.unidad(otro)
			if Transporte.puede_subir(unidad.datos) and not _embarcados.has(otro) and unidad.dron == 0 \
					and unidad.posicion.distance_to(vehiculo.posicion) <= CERCA_DEL_TRANSPORTE:
				cerca.append(unidad)
		if cerca.size() < PASAJE_MINIMO:
			continue
		cerca.sort_custom(func(a: Unidad, b: Unidad) -> bool:
			var lejos_a := a.posicion.distance_squared_to(vehiculo.posicion)
			var lejos_b := b.posicion.distance_squared_to(vehiculo.posicion)
			return a.id < b.id if lejos_a == lejos_b else lejos_a < lejos_b)
		var van: PackedInt32Array = []
		for unidad in cerca.slice(0, vehiculo.datos.plazas):
			van.append(unidad.id)
		sim.ordenar(Orden.alto(bando, [id]))
		sim.ordenar(Orden.subir(bando, van, id))
		_embarcados.append_array(van)
		cargan.append(id)
	_grupo = PackedInt32Array(Array(_grupo).filter(func(id: int) -> bool: return not _embarcados.has(id)))
	return cargan


## Lleva a los que subieron hasta la reunión y los baja en cuanto hay peligro. En el
## asalto bajan al otro lado del paso: ver _esperar_al_grupo.
func _transportar(sim: Simulacion, casa: Edificio, tropas: Array[Unidad]) -> void:
	var siguen: PackedInt32Array = []
	for pasajero in sim.a_bordo:
		if _embarcados.has(pasajero.id):
			siguen.append(pasajero.id)
	for id in _embarcados:
		var unidad := sim.unidad(id)
		if unidad and unidad.tarea and unidad.tarea.tipo == Orden.Tipo.SUBIR:
			siguen.append(id)
		elif unidad and fase != Fase.ESPERA and not _grupo.has(id):
			_grupo.append(id)
	_embarcados = siguen
	for vehiculo in tropas:
		if not Transporte.es_transporte(vehiculo.datos) or (vehiculo.tarea and vehiculo.tarea.tipo == Orden.Tipo.BAJAR):
			continue
		var cargado := not Transporte.pasajeros(sim, vehiculo).is_empty()
		var suben := Transporte.por_subir(sim, vehiculo)
		if not cargado and suben.is_empty():
			continue
		var peligro := sim.unidades.any(func(u: Unidad) -> bool: return u.bando != bando and sim.es_visible(u) \
			and u.posicion.distance_to(vehiculo.posicion) < PELIGRO_A_BORDO)
		var suelto := not _grupo.has(vehiculo.id)
		if not suben.is_empty() and (peligro or suelto or sim.tick - _fase_desde >= ESPERA_A_SUBIR):
			# Ya no se les espera: siguen a pie.
			var a_pie: PackedInt32Array = []
			for unidad in suben:
				a_pie.append(unidad.id)
			_ordenar_mover(sim, a_pie, _punto_de_reunion(casa))
		elif not suben.is_empty():
			continue
		# En pleno asalto, parado o tirando ya no tiene por qué cargarlos.
		var llego := fase == Fase.ASALTO and (vehiculo.tarea == null or vehiculo.objetivo != 0 or not vehiculo.se_mueve())
		if cargado and (peligro or suelto or llego):
			sim.ordenar(Orden.bajar(bando, [vehiculo.id]))
		elif vehiculo.tarea == null and fase == Fase.ASALTO:
			sim.ordenar(Orden.bajar(bando, [vehiculo.id]))
		elif vehiculo.tarea == null and vehiculo.posicion.distance_to(_punto_de_reunion(casa)) > RADIO_REUNION:
			_ordenar_mover(sim, [vehiculo.id], _punto_de_reunion(casa))


func _esperar_al_grupo(sim: Simulacion, casa: Edificio, meta: Edificio) -> void:
	if _grupo.is_empty():
		_descansar(sim)
		return
	var punto := _punto_de_reunion(casa)
	var listos := 0
	for id in _grupo:
		listos += int(sim.unidad(id).posicion.distance_to(punto) <= RADIO_REUNION)
	var aviso := dificultad.segundos_de_aviso * Simulacion.TICKS_POR_SEGUNDO
	if sim.tick - _fase_desde < (maxi(aviso, ESPERA_MAXIMA) if listos < _grupo.size() or _suben(sim) else aviso):
		return
	_cambiar_fase(sim, Fase.ASALTO)
	_blanco = _a_donde(sim, casa, meta)
	if _blanco != meta.centro():
		# Una bandera puede estar de este lado del río: que cada quien tome su camino.
		sim.ordenar(Orden.avanzar(bando, _grupo, _blanco))
		return
	if not _pasos.is_empty():
		var paso := _pasos[_paso]
		sim.ordenar(Orden.avanzar(bando, _grupo, paso))
		sim.ordenar(Orden.avanzar(bando, _grupo,
			paso + paso.direction_to(_blanco) * DISTANCIA_AL_PASO, true))
	# Avanzar y no atacar: así primero se ocupan de quien les dispara.
	sim.ordenar(Orden.avanzar(bando, _grupo, _blanco, not _pasos.is_empty()))
	for id in _grupo:
		var vehiculo := sim.unidad(id)
		if _pasos.is_empty() or not Transporte.es_transporte(vehiculo.datos) or Transporte.pasajeros(sim, vehiculo).is_empty():
			continue
		# Los deja al otro lado del paso y sigue con ellos.
		var orilla := _pasos[_paso]
		sim.ordenar(Orden.mover(bando, [id], orilla))
		sim.ordenar(Orden.mover(bando, [id], orilla + orilla.direction_to(_blanco) * DISTANCIA_AL_PASO, true))
		sim.ordenar(Orden.bajar(bando, [id], true))
		sim.ordenar(Orden.avanzar(bando, [id], _blanco, true))


## Si alguno de los que van a ir a bordo todavía no sube.
func _suben(sim: Simulacion) -> bool:
	return Array(_embarcados).any(func(id: int) -> bool: return sim.unidad(id) != null)


## Lo que ataca el grupo: el Puesto rival o, en conquista, la bandera ajena que más
## convenga entre lo que suma y lo lejos que está.
func _a_donde(sim: Simulacion, casa: Edificio, meta: Edificio) -> Vector2:
	if not sim.conquista.activa:
		if sim.tick < PARTIDA_LARGA or _remata(sim):
			return meta.centro()
		var bandera := Vector2.INF
		for punto in sim.economia.puntos:
			if punto.bando == 1 - bando and punto.lugar.distance_to(casa.centro()) < bandera.distance_to(casa.centro()):
				bandera = punto.lugar
		if bandera != Vector2.INF:
			return bandera
		for edificio in sim.edificios:
			if edificio.bando != bando and edificio.datos.repara and edificio.descubierto and edificio.vida > 0.0:
				return edificio.centro()
		return meta.centro()
	var mejor := meta.centro()
	var vale := 0.0
	for i in sim.economia.puntos.size():
		var punto := sim.economia.puntos[i]
		if punto.bando == bando:
			continue
		var suma := (sim.conquista.valor(i) + int(punto.bando != PuntoSuministro.NADIE)) / (40.0 + punto.lugar.distance_to(casa.centro()))
		if suma > vale:
			vale = suma
			mejor = punto.lugar
	return mejor


## Si ya domina de sobra. Solo cuenta lo que cualquiera ve en el mapa: su gente y las banderas.
func _remata(sim: Simulacion) -> bool:
	return sim.tropas(bando) >= TROPAS_PARA_REMATAR \
		and sim.economia.puntos_de(bando) > 2 * sim.economia.puntos_de(1 - bando)


func _asaltar(sim: Simulacion, casa: Edificio, meta: Edificio, tropas: Array[Unidad]) -> void:
	if _grupo.is_empty():
		retiradas += 1
		_descansar(sim)
		return
	if sim.tick - _fase_desde >= ASALTO_LARGO and tropas.size() > _grupo.size() * 2:
		# Unos pocos pueden quedarse peleando ante su base sin poder tomarla.
		_reunir(sim, casa, tropas)
		return
	var enemigos := 0
	for unidad in sim.unidades:
		enemigos += int(unidad.bando != bando and sim.es_visible(unidad))
	var quedan := _grupo.size() + _embarcados.size()
	if retiradas < MAXIMO_RETIRADAS and quedan * 2 <= _tamano_inicial \
			and enemigos >= quedan:
		retiradas += 1
		sim.ordenar(Orden.replegar(bando, _grupo))
		_descansar(sim)
		return
	_blanco = _a_donde(sim, casa, meta)
	_reforzar(sim, casa, tropas)
	# Quien se quedó sin órdenes vuelve a la carga.
	var libres: PackedInt32Array = []
	for id in _grupo:
		if sim.unidad(id).tarea == null and not _aislado(sim, sim.unidad(id), meta):
			libres.append(id)
	if not libres.is_empty():
		sim.ordenar(Orden.avanzar(bando, libres, _blanco))
	_abrir_tiro(sim, meta)
	_sacar_de_casas(sim, meta)
	if dificultad.suprime:
		_suprimir(sim)


## A quien les tira desde una casa, los que llevan cohetes o cañón se la tiran
## encima. Sin ellos, varios se meten a la fuerza. Una casa a la vez.
func _sacar_de_casas(sim: Simulacion, meta: Edificio) -> void:
	for id in _grupo:
		var tarea := sim.unidad(id).tarea
		if tarea and sim.casa(tarea.objetivo):
			return
	for rival in sim.unidades:
		if rival.bando == bando or rival.dentro == 0 or not sim.es_visible(rival):
			continue
		var casa := sim.casa(rival.dentro)
		var derriban: PackedInt32Array = []
		var asaltan: Array[Unidad] = []
		for id in _grupo:
			var unidad := sim.unidad(id)
			if unidad.posicion.distance_to(casa.centro()) > CERCA_DE_LA_CASA:
				continue
			if unidad.datos.arma.contra_casas >= 1.0 and not unidad.datos.arma.indirecta:
				derriban.append(id)
			elif unidad.datos.arma.dispara_en_marcha and Guarnicion.puede_entrar(unidad.datos) \
					and not unidad.datos.sana and unidad.datos.dron == null:
				asaltan.append(unidad)
		var orden: Orden = null
		if not derriban.is_empty():
			orden = Orden.atacar(bando, derriban, casa.id)
		elif asaltan.size() >= ASALTANTES * Guarnicion.ocupantes(sim, casa).filter(
				func(u: Unidad) -> bool: return sim.es_visible(u)).size():
			asaltan.sort_custom(func(a: Unidad, b: Unidad) -> bool:
				var lejos_a := a.posicion.distance_squared_to(casa.centro())
				var lejos_b := b.posicion.distance_squared_to(casa.centro())
				return a.id < b.id if lejos_a == lejos_b else lejos_a < lejos_b)
			var van: PackedInt32Array = []
			for unidad in asaltan.slice(0, casa.cupo()):
				van.append(unidad.id)
			orden = Orden.entrar(bando, van, casa.id)
		if orden:
			sim.ordenar(orden)
			sim.ordenar(Orden.avanzar(bando, orden.unidades, _blanco, true))
			return


## Las ametralladoras del asalto barren a quienes se cubren juntos, mientras los demás se les
## acercan. Cada una un lugar distinto, y solo si hay quien lo aproveche.
func _suprimir(sim: Simulacion) -> void:
	var lugares: PackedVector2Array = []
	for unidad in sim.unidades:
		if unidad.bando == bando and unidad.tarea and unidad.tarea.tipo == Orden.Tipo.SUPRIMIR:
			lugares.append(unidad.tarea.destino)
	var cubiertos := sim.unidades.filter(func(u: Unidad) -> bool:
		return u.bando != bando and not u.datos.es_vehiculo and not u.camina() and sim.es_visible(u) \
			and (u.dentro != 0 or sim.mapa.mejor_cobertura(Vector2i(u.posicion.floor())) != MapaSim.Cobertura.NINGUNA))
	for id in _grupo:
		var unidad := sim.unidad(id)
		var arma := unidad.datos.arma
		if arma.barrido <= 0.0 or unidad.dentro or unidad.esta_suprimida() \
				or (unidad.tarea and unidad.tarea.tipo != Orden.Tipo.AVANZAR):
			continue
		var mejor := JUNTOS_PARA_SUPRIMIR - 1
		var donde := Vector2.INF
		for rival: Unidad in cubiertos:
			var punto := Combate.lo_que_barre(sim, unidad.posicion, rival.posicion)
			var otros := Array(lugares).any(func(l: Vector2) -> bool: return l.distance_to(punto) < ENTRE_BARRIDOS)
			if otros or not Combate.puede_barrer(sim, unidad, punto):
				continue
			var junta := cubiertos.filter(func(u: Unidad) -> bool: return u.posicion.distance_to(punto) <= arma.barrido).size()
			if junta > mejor:
				mejor = junta
				donde = punto
		if donde == Vector2.INF or Array(_grupo).filter(func(otro: int) -> bool:
				var suyo := sim.unidad(otro)
				return suyo.datos.arma.barrido <= 0.0 and suyo.datos.arma.dispara_en_marcha \
					and suyo.posicion.distance_to(donde) < CERCA_PARA_APROVECHAR).size() < APROVECHAN:
			continue
		lugares.append(donde)
		sim.ordenar(Orden.suprimir(bando, [id], donde))
		sim.ordenar(Orden.avanzar(bando, [id], _blanco, true))


## Si una casa tapa el Puesto a quienes ya lo tienen a su alcance, la tiran y
## siguen con el asalto. Solo una a la vez y solo los que llevan cohetes.
func _abrir_tiro(sim: Simulacion, meta: Edificio) -> void:
	var estorban: Dictionary[int, PackedInt32Array] = {}
	for id in _grupo:
		var unidad := sim.unidad(id)
		if unidad.tarea and sim.casa(unidad.tarea.objetivo):
			return
		var fachada := meta.fachada(unidad.posicion)
		if unidad.datos.arma.contra_casas < 1.0 or unidad.datos.arma.indirecta or unidad.objetivo != 0 \
				or unidad.posicion.distance_to(fachada) > unidad.datos.arma.alcance \
				or sim.mapa.vista_libre(unidad.posicion, fachada):
			continue
		var tapa := sim.casa_en(Vector2(sim.mapa.primer_obstaculo(unidad.posicion, fachada)) + Vector2(0.5, 0.5))
		if tapa:
			var suyos: PackedInt32Array = estorban.get(tapa.id, PackedInt32Array())
			suyos.append(id)
			estorban[tapa.id] = suyos
	for casa: int in estorban:
		if estorban[casa].size() >= DERRIBADORES:
			sim.ordenar(Orden.atacar(bando, estorban[casa], casa))
			sim.ordenar(Orden.avanzar(bando, estorban[casa], _blanco, true))
			return


func _descansar(sim: Simulacion) -> void:
	_grupo = []
	_proximo_asalto = sim.tick + dificultad.segundos_de_descanso * Simulacion.TICKS_POR_SEGUNDO
	_cambiar_fase(sim, Fase.ESPERA)


func _cambiar_fase(sim: Simulacion, nueva: Fase) -> void:
	fase = nueva
	_fase_desde = sim.tick


func _ordenar_mover(sim: Simulacion, ids: PackedInt32Array, punto: Vector2) -> void:
	if not ids.is_empty():
		sim.ordenar(Orden.mover(bando, ids, punto))


func _sin_grupo(tropas: Array[Unidad]) -> PackedInt32Array:
	var ids: PackedInt32Array = []
	for unidad in tropas:
		if not _grupo.has(unidad.id):
			ids.append(unidad.id)
	return ids


## Uno al azar, pero nunca el mismo dos veces seguidas. Con vehículos en el grupo,
## uno que esté en pie, si queda alguno.
func _elegir_paso(sim: Simulacion) -> void:
	var sirven: PackedInt32Array = []
	for i in _pasos.size():
		if i != _paso and not sim.puentes[i].caido:
			sirven.append(i)
	if not sirven.is_empty() and sim.puentes.any(func(p: Puente) -> bool: return p.caido) \
			and Array(_grupo).any(func(id: int) -> bool: return sim.unidad(id).datos.es_vehiculo):
		_paso = sirven[_azar.randi() % sirven.size()]
		return
	if _pasos.size() < 2:
		_paso = _pasos.size() - 1
		return
	var nuevo := _azar.randi() % (_pasos.size() - (0 if _paso == -1 else 1))
	_paso = nuevo + 1 if _paso != -1 and nuevo >= _paso else nuevo


func _punto_de_reunion(casa: Edificio) -> Vector2:
	if _pasos.is_empty():
		return casa.centro()
	var paso := _pasos[_paso]
	return paso + paso.direction_to(casa.centro()) * DISTANCIA_AL_PASO
