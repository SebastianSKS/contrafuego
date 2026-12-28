extends Caso
## Edificios, final de la partida y comandante enemigo.

const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const ANTIBLINDAJE := preload("res://datos/unidades/antiblindaje.tres")
const PUESTO := preload("res://datos/edificios/puesto_de_mando.tres")
const CUARTEL := preload("res://datos/edificios/cuartel.tres")
const TALLER := preload("res://datos/edificios/taller.tres")
const MAPA := preload("res://datos/mapas/paso_de_varn.tres")
const FACCION := preload("res://datos/facciones/mando_interior.tres")
const PARTIDAS := 8
## DISENO.md pide de 20 a 35 minutos; con 16 partidas la media se mueve unos 3.
const MEDIA_MAXIMA := 38.0
## Una hora de juego: ninguna partida debe llegar. Las parejas a veces pasan de 40 minutos.
const TICKS_MAXIMOS := 60 * 60 * Simulacion.TICKS_POR_SEGUNDO


## Campo vacío de 80 x 60 con un Puesto por bando, a la izquierda y a la derecha.
func _campo(semilla := 1) -> Simulacion:
	var datos := DatosMapa.new()
	for y in 60:
		datos.filas.append(".".repeat(80))
	var sim := Simulacion.new(MapaSim.desde_datos(datos), semilla)
	sim.crear_edificio(PUESTO, 0, Vector2i(5, 28))
	sim.crear_edificio(PUESTO, 1, Vector2i(70, 28))
	return sim


func _segundos(sim: Simulacion, cuantos: float) -> void:
	for i in roundi(cuantos * Simulacion.TICKS_POR_SEGUNDO):
		sim.avanzar()


func prueba_un_edificio_estorba_tapa_y_cubre() -> void:
	var sim := _campo()
	var puesto := sim.nucleo(0)
	verificar(puesto.id < 0, "su id no se confunde con el de una unidad")
	verificar(not sim.mapa.vista_libre(Vector2(2.5, 30.5), Vector2(20.5, 30.5)), "tapa la vista")
	verificar_igual(sim.mapa.cobertura(Vector2i(4, 30), 0), MapaSim.Cobertura.ALTA, "cubre a quien se pega")
	verificar_igual(sim.rutas.zona(Vector2i(7, 30)), 0, "no se camina por dentro")
	var unidad := sim.crear_unidad(FUSILERO, 0, Vector2(2.5, 30.5))
	sim.crear_unidad(FUSILERO, 1, Vector2(60.5, 5.5))
	sim.ordenar(Orden.mover(0, [unidad.id], Vector2(20.5, 30.5)))
	_segundos(sim, 9.0)
	verificar_igual(unidad.posicion, Vector2(20.5, 30.5), "se rodea para llegar al otro lado")
	verificar(sim.crear_edificio(PUESTO, 0, Vector2i(8, 30)) == null, "no se encima en otro")
	verificar(sim.crear_edificio(PUESTO, 0, Vector2i(18, 28)) == null, "ni sobre un soldado")
	verificar(sim.crear_edificio(PUESTO, 0, Vector2i(77, 5)) == null, "ni fuera del mapa")


func prueba_atacar_un_edificio_hasta_derribarlo() -> void:
	var sim := _campo()
	var ids: PackedInt32Array = []
	for i in 4:
		ids.append(sim.crear_unidad(ANTIBLINDAJE, 0, Vector2(20.5, 26.5 + i * 2)).id)
	sim.crear_unidad(FUSILERO, 1, Vector2(75.5, 3.5))
	sim.ordenar(Orden.atacar(0, ids, sim.nucleo(0).id))
	_segundos(sim, 1.0)
	verificar(sim.unidad(ids[0]).tarea == null, "no se puede atacar el propio")
	sim.ordenar(Orden.atacar(0, ids, sim.nucleo(1).id))
	var derrumbes := 0
	for i in 180 * Simulacion.TICKS_POR_SEGUNDO:
		sim.avanzar()
		for evento in sim.eventos:
			derrumbes += int(evento.tipo == Simulacion.Evento.DERRUMBE)
		if not sim.desenlace.is_empty():
			break
	verificar_igual(derrumbes, 1, "se derrumba una vez")
	verificar_igual(sim.desenlace.get("ganador"), 0, "gana quien lo destruye")
	for id in ids:
		verificar(sim.unidad(id).posicion.x < 45.0, "dispara desde lejos, no pegado")


func prueba_un_soldado_enemigo_importa_mas_que_un_edificio() -> void:
	var sim := _campo()
	var unidad := sim.crear_unidad(FUSILERO, 0, Vector2(50.5, 30.5))
	var lejano := sim.crear_unidad(FUSILERO, 1, Vector2(50.5, 3.5))
	lejano.vida = 1000000.0
	_segundos(sim, 1.0)
	verificar_igual(unidad.objetivo, lejano.id, "apunta al soldado aunque esté más lejos")
	sim.ordenar(Orden.atacar(0, [unidad.id], sim.nucleo(1).id))
	_segundos(sim, 1.0)
	verificar_igual(unidad.objetivo, sim.nucleo(1).id, "salvo que le ordenen el edificio")


func prueba_solo_se_pierde_con_el_puesto() -> void:
	var sim := _campo()
	var unidad := sim.crear_unidad(FUSILERO, 0, Vector2(20.5, 5.5))
	unidad.vida = 0.0
	unidad.sin_remedio = true
	_segundos(sim, 1.0)
	verificar(sim.desenlace.is_empty(), "sin soldados aún se puede reclutar")
	verificar_igual(sim.bajas, PackedInt32Array([1, 0]), "se cuentan las bajas")
	sim.nucleo(0).vida = 0.0
	sim.avanzar()
	verificar_igual(sim.desenlace.get("ganador"), 1, "sin Puesto se pierde")
	var empate := _campo()
	for edificio in empate.edificios:
		edificio.vida = 0.0
	empate.avanzar()
	verificar_igual(empate.desenlace.get("ganador"), Simulacion.EMPATE, "los dos a la vez es empate")


func prueba_el_comandante_solo_reacciona_a_lo_que_ve() -> void:
	var sim := _campo()
	# Sin dinero solo queda defender, además de los pozos que cavan los guardias libres.
	var defensas := func() -> Array[Orden]:
		return sim._ordenes.filter(func(o: Orden) -> bool: return o.tipo != Orden.Tipo.ATRINCHERARSE)
	sim.economia.suministros = [0, 0]
	for i in 4:
		sim.crear_unidad(FUSILERO, 1, Vector2(65.5, 25.5 + i * 2))
	var intruso := sim.crear_unidad(FUSILERO, 0, Vector2(50.5, 5.5))
	var comandante := Comandante.new(1, sim.mapa, 1)
	intruso.visto_hasta = -1
	comandante.avanzar(sim)
	verificar_igual(defensas.call().size(), 0, "no sabe de un intruso que nadie ve")
	intruso.visto_hasta = 1000
	comandante.avanzar(sim)
	verificar_igual(defensas.call().size(), 1, "si lo ven, manda a defender")
	verificar_igual(defensas.call()[0].destino, intruso.posicion, "hacia donde está")
	comandante.avanzar(sim)
	verificar_igual(defensas.call().size(), 1, "sin repetir la orden si no ha cambiado nada")


## Una partida entera en el mapa real, con los mismos soldados que el juego.
func _jugar(semilla: int, inicio: Dictionary, dirige_al_jugador: bool, tope := TICKS_MAXIMOS) -> Dictionary:
	var mapa := MapaSim.desde_datos(MAPA)
	var sim := Simulacion.new(mapa, semilla)
	sim.crear_edificio(PUESTO, 0, mapa.puesto_jugador)
	sim.crear_edificio(PUESTO, 1, mapa.puesto_enemigo)
	for lugar in MAPA.puntos_suministro:
		var punto := PuntoSuministro.new()
		punto.lugar = lugar
		sim.economia.puntos.append(punto)
	sim.construibles = [FACCION.edificios, FACCION.edificios]
	for obra: Array in inicio.get("obras", []):
		sim.crear_edificio(obra[0], 0, obra[1])
	for soldado: Array in inicio.soldados:
		sim.crear_unidad(soldado[0], soldado[1], soldado[2])
	var enemigo := Comandante.new(1, mapa, semilla + 100)
	var aliado := Comandante.new(0, mapa, semilla + 200)
	while sim.desenlace.is_empty() and sim.tick < tope:
		enemigo.avanzar(sim)
		if dirige_al_jugador:
			aliado.avanzar(sim)
		sim.avanzar()
	return {ganador = sim.desenlace.get("ganador", -9), tick = sim.tick, asaltos = enemigo.asaltos,
		huella = sim.huella()}


func _inicio_del_juego() -> Dictionary:
	var juego: Node3D = load("res://principal.tscn").instantiate()
	arbol.root.add_child(juego)
	var soldados: Array[Array] = []
	for unidad: Unidad in juego.simulacion.unidades:
		soldados.append([unidad.datos, unidad.bando, unidad.posicion])
	verificar_igual(juego.simulacion.edificios.size(), 2, "los dos Puestos caben en el mapa")
	juego.free()
	return {soldados = soldados}


func _jugar_muchas(dirige_al_jugador: bool, obras: Array[Array] = [], cuantas := PARTIDAS) -> Array[Dictionary]:
	var inicio := _inicio_del_juego()
	inicio.obras = obras
	var resultados: Array[Dictionary] = []
	resultados.resize(cuantas)
	var tarea := WorkerThreadPool.add_group_task(func(i: int) -> void:
		resultados[i] = _jugar(i + 1, inicio, dirige_al_jugador), cuantas)
	WorkerThreadPool.wait_for_group_task_completion(tarea)
	return resultados


func prueba_si_el_jugador_no_hace_nada_pierde() -> void:
	var largas := 0
	for r in _jugar_muchas(false):
		verificar_igual(r.ganador, 1, "gana la computadora")
		verificar(r.asaltos > 0, "porque atacó")
		largas = maxi(largas, r.tick)
	print("         %d partidas sin jugar: la más larga, %.1f min" % [PARTIDAS, largas / 1200.0])


func prueba_rodearse_de_edificios_no_detiene_al_enemigo() -> void:
	var obras: Array[Array] = [[CUARTEL, Vector2i(19, 101)], [CUARTEL, Vector2i(25, 95)],
		[TALLER, Vector2i(29, 104)]]
	var largas := 0
	for r in _jugar_muchas(false, obras):
		verificar_igual(r.ganador, 1, "la computadora llega y gana igual")
		largas = maxi(largas, r.tick)
	print("         %d partidas tras tres edificios: la más larga, %.1f min" % [PARTIDAS, largas / 1200.0])


func prueba_dos_comandantes_siempre_terminan_y_cualquiera_gana() -> void:
	var gana: PackedInt32Array = [0, 0]
	var largas := 0
	var suma := 0
	# Con ocho, una racha de un solo bando sale por azar una de cada 128 veces.
	for r in _jugar_muchas(true, [], PARTIDAS * 2):
		verificar(r.ganador != -9, "la partida termina")
		if r.ganador >= 0:
			gana[r.ganador] += 1
		largas = maxi(largas, r.tick)
		suma += r.tick
	var media := suma / float(PARTIDAS * 2) / 1200.0
	verificar(media < MEDIA_MAXIMA, "duran %.1f min de media" % media)
	verificar(gana[0] > 0 and gana[1] > 0, "ningún bando gana siempre: %s" % gana)
	print("         %d partidas entre comandantes: jugador %d, enemigo %d; media %.1f min, la más larga %.1f"
		% [PARTIDAS * 2, gana[0], gana[1], media, largas / 1200.0])


func prueba_un_asalto_estancado_recibe_a_los_demas() -> void:
	for minutos: int in [1, 5]:
		var mapa := MapaSim.desde_datos(MAPA)
		var sim := Simulacion.new(mapa, 1)
		sim.crear_edificio(PUESTO, 0, mapa.puesto_jugador)
		sim.crear_edificio(PUESTO, 1, mapa.puesto_enemigo)
		var solo := sim.crear_unidad(FUSILERO, 1, Vector2(80, 56))
		for i in 10:
			sim.crear_unidad(FUSILERO, 1, Vector2(mapa.inicio_enemigo) + Vector2(i % 5, i / 5))
		var comandante := Comandante.new(1, mapa, 2)
		comandante.fase = Comandante.Fase.ASALTO
		comandante._grupo = [solo.id]
		comandante._tamano_inicial = 1
		comandante._fase_desde = -minutos * 60 * Simulacion.TICKS_POR_SEGUNDO
		comandante.avanzar(sim)
		verificar_igual(comandante._grupo.size() > 5, minutos == 5, "a los %d minutos van %d" % [minutos, comandante._grupo.size()])


func prueba_misma_semilla_misma_partida() -> void:
	var inicio := _inicio_del_juego()
	var huellas: Array[int] = [0, 0, 0]
	var tarea := WorkerThreadPool.add_group_task(func(i: int) -> void:
		huellas[i] = _jugar(5 if i < 2 else 6, inicio, true, 3000).huella, 3)
	WorkerThreadPool.wait_for_group_task_completion(tarea)
	verificar_igual(huellas[0], huellas[1], "con comandante también se repite igual")
	verificar(huellas[0] != huellas[2], "y otra semilla da otra partida")
