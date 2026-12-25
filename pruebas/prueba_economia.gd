extends Caso
## Suministros, puntos de captura y construcción.

const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const AMETRALLADOR := preload("res://datos/unidades/ametrallador.tres")
const PUESTO := preload("res://datos/edificios/puesto_de_mando.tres")
const CUARTEL := preload("res://datos/edificios/cuartel.tres")
const TALLER := preload("res://datos/edificios/taller.tres")
const HOSPITAL := preload("res://datos/edificios/hospital_litoral.tres")
const Impedimento := Simulacion.Impedimento
const PUNTO := Vector2(40.5, 30.5)


## Campo de 80 x 60 con un Puesto por bando y un punto en el centro.
func _campo(semilla := 1) -> Simulacion:
	var datos := DatosMapa.new()
	for y in 60:
		datos.filas.append(".".repeat(80))
	var sim := Simulacion.new(MapaSim.desde_datos(datos), semilla)
	sim.crear_edificio(PUESTO, 0, Vector2i(5, 28))
	sim.crear_edificio(PUESTO, 1, Vector2i(70, 28))
	sim.construibles = [[CUARTEL, TALLER], [CUARTEL, TALLER]]
	var punto := PuntoSuministro.new()
	punto.lugar = PUNTO
	sim.economia.puntos.append(punto)
	# Lejos de todo, para que nadie pierda por quedarse sin soldados.
	sim.crear_unidad(FUSILERO, 0, Vector2(2.5, 2.5))
	sim.crear_unidad(FUSILERO, 1, Vector2(77.5, 57.5))
	return sim


func _segundos(sim: Simulacion, cuantos: float) -> void:
	for i in roundi(cuantos * Simulacion.TICKS_POR_SEGUNDO):
		sim.avanzar()


func prueba_se_cobra_por_tiempo_y_por_punto() -> void:
	var sim := _campo()
	_segundos(sim, 60.0)
	verificar_igual(sim.economia.suministros[0], Economia.INICIALES + sim.economia.pago_por_minuto(0),
		"un minuto sin puntos paga lo que anuncia el panel")
	verificar_igual(sim.economia.suministros[1], sim.economia.suministros[0], "igual para los dos")
	var punto := sim.economia.puntos[0]
	punto.bando = 1
	punto.dominio = -1.0
	var antes := sim.economia.suministros.duplicate()
	_segundos(sim, 60.0)
	var gana_1: int = sim.economia.suministros[1] - antes[1]
	verificar_igual(gana_1, sim.economia.pago_por_minuto(1), "con un punto también")
	verificar(gana_1 > sim.economia.suministros[0] - antes[0], "y cobra más quien lo tiene")


func prueba_capturar_un_punto_y_quitarselo_al_rival() -> void:
	var sim := _campo()
	var punto := sim.economia.puntos[0]
	var unidad := sim.crear_unidad(FUSILERO, 0, PUNTO)
	_segundos(sim, PuntoSuministro.DURACION - 1.0)
	verificar_igual(punto.bando, PuntoSuministro.NADIE, "aún no es suyo")
	var capturas := 0
	for i in 40:
		sim.avanzar()
		for evento in sim.eventos:
			capturas += int(evento.tipo == Simulacion.Evento.CAPTURA)
	verificar_igual(punto.bando, 0, "un fusilero lo toma en el tiempo previsto")
	verificar_igual(capturas, 1, "y se avisa una vez")
	sim.ordenar(Orden.mover(0, [unidad.id], Vector2(20.5, 10.5)))
	_segundos(sim, 15.0)
	verificar_igual(punto.bando, 0, "sigue siendo suyo al irse")
	sim.crear_unidad(FUSILERO, 1, PUNTO)
	_segundos(sim, PuntoSuministro.DURACION + 1.0)
	verificar_igual(punto.bando, PuntoSuministro.NADIE, "el rival primero se lo quita")
	_segundos(sim, PuntoSuministro.DURACION)
	verificar_igual(punto.bando, 1, "y luego lo toma")


func prueba_mas_manos_capturan_mas_rapido() -> void:
	var ticks: Array[int] = []
	for cuantos: int in [1, 3, 8]:
		var sim := _campo()
		for i in cuantos:
			sim.crear_unidad(FUSILERO, 0, PUNTO)
		while sim.economia.puntos[0].bando != 0 and sim.tick < 1000:
			sim.avanzar()
		ticks.append(sim.tick)
	verificar(ticks[1] < ticks[0] * 0.6, "tres tardan la mitad: %s" % [ticks])
	verificar_igual(ticks[2], ticks[1], "ocho no van más rápido que tres")


func prueba_solo_los_fusileros_capturan_pero_cualquiera_estorba() -> void:
	var sim := _campo()
	var punto := sim.economia.puntos[0]
	var pesado := sim.crear_unidad(AMETRALLADOR, 0, PUNTO)
	_segundos(sim, 20.0)
	verificar_igual(punto.dominio, 0.0, "un ametrallador no captura")
	pesado.vida = 1000000.0
	var rival := sim.crear_unidad(FUSILERO, 1, PUNTO + Vector2(2, 0))
	rival.vida = 1000000.0
	_segundos(sim, 20.0)
	verificar(punto.disputado, "con los dos bandos dentro está en disputa")
	verificar_igual(punto.dominio, 0.0, "y nadie avanza")


func prueba_cubrirse_no_saca_a_nadie_del_punto() -> void:
	# Un muro a 2 m del borde, por fuera: tentador, pero dejaría de capturar.
	var datos := DatosMapa.new()
	for y in 60:
		datos.filas.append(".".repeat(48) + ("+" if y > 20 and y < 40 else ".") + ".".repeat(31))
	var sim := Simulacion.new(MapaSim.desde_datos(datos))
	var punto := PuntoSuministro.new()
	punto.lugar = PUNTO
	var unidad := sim.crear_unidad(FUSILERO, 0, Vector2(30.5, 30.5))
	sim.ordenar(Orden.mover(0, [unidad.id], PUNTO + Vector2(4, 0)))
	_segundos(sim, 8.0)
	verificar(unidad.posicion.x > 47.0, "sin punto, va al muro")
	sim.economia.puntos.append(punto)
	sim.ordenar(Orden.mover(0, [unidad.id], PUNTO + Vector2(4, 0)))
	_segundos(sim, 8.0)
	verificar(punto.contiene(unidad.posicion), "con punto, se queda dentro")


func prueba_construir_cuesta_tarda_y_termina() -> void:
	var sim := _campo()
	var esquina := Vector2i(14, 28)
	verificar_igual(sim.impedimento(CUARTEL, 0, esquina), Impedimento.NINGUNO, "se puede")
	sim.ordenar(Orden.construir(0, 0, esquina))
	sim.avanzar()
	verificar_igual(sim.economia.suministros[0], Economia.INICIALES - CUARTEL.costo, "se paga al empezar")
	verificar_igual(sim.edificios.size(), 3, "aparece la obra")
	var obra := sim.edificios[2]
	verificar(not obra.terminado() and obra.vida < CUARTEL.vida * 0.12, "sin terminar y frágil")
	_segundos(sim, CUARTEL.duracion / 2.0)
	verificar(absf(obra.avance - 0.5) < 0.02, "a la mitad del tiempo, a la mitad")
	obra.vida -= 100.0
	_segundos(sim, CUARTEL.duracion / 2.0 + 0.5)
	verificar(obra.terminado(), "termina a tiempo")
	verificar(absf(obra.vida - (CUARTEL.vida - 100.0)) < 1.0, "con el daño que recibió: %.1f" % obra.vida)


func prueba_donde_no_se_puede_construir() -> void:
	var sim := _campo()
	verificar_igual(sim.impedimento(CUARTEL, 0, Vector2i(50, 28)), Impedimento.LEJOS, "lejos de lo propio")
	verificar_igual(sim.impedimento(CUARTEL, 0, Vector2i(8, 30)), Impedimento.OCUPADO, "encima de otro")
	verificar_igual(sim.impedimento(CUARTEL, 0, Vector2i(10, 28)), Impedimento.OCUPADO, "pegado a otro")
	verificar_igual(sim.impedimento(CUARTEL, 0, Vector2i(0, 20)), Impedimento.OCUPADO, "en el borde del mapa")
	sim.crear_unidad(FUSILERO, 0, Vector2(16.5, 30.5))
	verificar_igual(sim.impedimento(CUARTEL, 0, Vector2i(14, 28)), Impedimento.HAY_SOLDADOS, "sobre soldados")
	verificar_igual(sim.impedimento(TALLER, 0, Vector2i(12, 38)), Impedimento.SIN_SUMINISTROS, "sin dinero")
	sim.economia.puntos[0].lugar = Vector2(20.5, 20.5)
	verificar_igual(sim.impedimento(CUARTEL, 0, Vector2i(12, 18)), Impedimento.EN_PUNTO, "sobre un punto")
	# La simulación lo vuelve a comprobar: dos órdenes no gastan lo que no hay.
	sim.ordenar(Orden.construir(0, 0, Vector2i(12, 38)))
	sim.ordenar(Orden.construir(0, 0, Vector2i(12, 46)))
	sim.ordenar(Orden.construir(0, 7, Vector2i(12, 46)))
	sim.avanzar()
	verificar_igual(sim.edificios.size(), 3, "solo se construye lo que se puede pagar")
	verificar(sim.economia.suministros[0] >= 0, "nunca queda en deuda")


func prueba_quien_pasaba_por_la_obra_la_rodea() -> void:
	var sim := _campo()
	var cruza := sim.crear_unidad(FUSILERO, 0, Vector2(12.5, 45.5))
	var espera := sim.crear_unidad(FUSILERO, 0, Vector2(12.5, 50.5))
	sim.ordenar(Orden.mover(0, [cruza.id], Vector2(30.5, 45.5)))
	# Su destino quedará debajo del edificio.
	sim.ordenar(Orden.mover(0, [espera.id], Vector2(18.5, 45.5)))
	sim.avanzar()
	sim.ordenar(Orden.construir(0, 0, Vector2i(16, 43)))
	_segundos(sim, 12.0)
	verificar_igual(sim.edificios.size(), 3, "se construyó")
	verificar_igual(cruza.posicion, Vector2(30.5, 45.5), "llega dando la vuelta")
	verificar(espera.tarea == null, "el otro también termina su orden")
	verificar(Rect2(sim.edificios[2].zona).grow(5.5).has_point(espera.posicion), "junto al edificio")
	verificar(sim.mapa.es_transitable(Vector2i(espera.posicion)), "y no dentro")


func prueba_un_edificio_destruido_deja_libre_el_paso() -> void:
	var sim := _campo()
	var antes := _despejadas(sim)
	sim.ordenar(Orden.construir(0, 0, Vector2i(14, 28)))
	sim.avanzar()
	verificar(_despejadas(sim) != antes, "la obra cierra el paso")
	verificar_igual(sim.rutas.zona(Vector2i(16, 30)), 0, "por dentro no se camina")
	var obra := sim.edificios[2]
	var rival := sim.crear_unidad(FUSILERO, 1, Vector2(30.5, 30.5))
	_segundos(sim, 1.0)
	verificar(obra.descubierto, "el rival que lo ve ya lo conoce")
	verificar_igual(rival.objetivo, obra.id, "y le dispara")
	# Terminada: a una obra le sigue creciendo la vida.
	obra.avance = 1.0
	obra.vida = 1.0
	_segundos(sim, 6.0)
	verificar(obra.vida <= 0.0, "cae")
	verificar_igual(_despejadas(sim), antes, "y el mapa queda como estaba")
	verificar(sim.desenlace.is_empty(), "perder un cuartel no es perder la partida")


func _despejadas(sim: Simulacion) -> Array:
	return [sim.rutas._despejadas.duplicate(), sim.rutas._zonas.duplicate()]


## La revisión rápida del mapa debe dar lo mismo que rehacerlo todo.
func prueba_las_rutas_quedan_igual_que_al_rehacerlas() -> void:
	var sim := _campo()
	sim.economia.suministros[0] = 10000
	for esquina: Vector2i in [Vector2i(14, 20), Vector2i(14, 38), Vector2i(25, 22)]:
		sim.ordenar(Orden.construir(0, 0, esquina))
		_segundos(sim, CUARTEL.duracion + 1.0)
	verificar_igual(sim.edificios.size(), 5, "se construyen los tres, cada uno cerca del anterior")
	var rapidas := _despejadas(sim)
	sim.rutas.revisar_mapa()
	verificar_igual(_despejadas(sim), rapidas, "mismo resultado")


func prueba_el_taller_repara_si_no_hay_combate() -> void:
	var sim := _campo()
	var puesto := sim.nucleo(0)
	puesto.vida = 1000.0
	_segundos(sim, 10.0)
	verificar_igual(puesto.vida, 1000.0, "sin taller nada se repara")
	var taller := sim.crear_edificio(TALLER, 0, Vector2i(14, 28))
	_segundos(sim, 10.0)
	verificar(absf(puesto.vida - 1000.0 - Economia.REPARACION * 10.0) < 1.0, "con taller sí")
	verificar_igual(sim.nucleo(1).vida, PUESTO.vida, "al rival no le toca")
	puesto.vida = 1000.0
	puesto.atacado_en = sim.tick
	_segundos(sim, 5.0)
	verificar_igual(puesto.vida, 1000.0, "bajo fuego no")
	taller.avance = 0.5
	_segundos(sim, 3.0)
	verificar_igual(puesto.vida, 1000.0, "ni con el taller a medias")


func prueba_el_mapa_reparte_los_puntos_con_justicia() -> void:
	var datos: DatosMapa = load("res://datos/mapas/paso_de_varn.tres")
	var mapa := MapaSim.desde_datos(datos)
	verificar(datos.puntos_suministro.size() >= 4, "hay al menos cuatro")
	for lugar in datos.puntos_suministro:
		verificar(datos.puntos_suministro.has(Vector2(mapa.ancho, mapa.alto) - lugar),
			"%s tiene su opuesto" % lugar)
		var libres := 0
		for y in range(-5, 6):
			for x in range(-5, 6):
				libres += int(mapa.es_transitable(Vector2i(lugar) + Vector2i(x, y)))
		verificar(libres >= 115, "%s está despejado: %d de 121" % [lugar, libres])


func prueba_el_hospital_cura_a_los_suyos_fuera_de_combate() -> void:
	var sim := _campo()
	var cerca := sim.crear_unidad(FUSILERO, 0, Vector2(21.5, 30.5))
	var lejos := sim.crear_unidad(FUSILERO, 0, Vector2(45.5, 30.5))
	for unidad: Unidad in [cerca, lejos]:
		unidad.vida = 30.0
	_segundos(sim, 8.0)
	verificar_igual(cerca.vida, 30.0, "sin hospital nadie se cura")
	var hospital := sim.crear_edificio(HOSPITAL, 0, Vector2i(14, 28))
	hospital.avance = 0.5
	_segundos(sim, 3.0)
	verificar_igual(cerca.vida, 30.0, "a medio construir tampoco")
	hospital.avance = 1.0
	_segundos(sim, 5.0)
	verificar(absf(cerca.vida - 30.0 - Economia.CURACION * 5.0) < 7.0, "junto a él sí: %.0f" % cerca.vida)
	verificar_igual(lejos.vida, 30.0, "lejos no")
	cerca.bajo_fuego_en = sim.tick
	var antes := cerca.vida
	_segundos(sim, 4.0)
	verificar_igual(cerca.vida, antes, "bajo fuego no")
	_segundos(sim, 30.0)
	verificar_igual(cerca.vida, FUSILERO.vida, "hasta quedar sano y no más")


func prueba_construir_no_frena_el_juego_y_se_repite_igual() -> void:
	var huellas: Array[int] = []
	var peor := 0.0
	for vuelta in 2:
		var mapa := MapaSim.desde_datos(load("res://datos/mapas/paso_de_varn.tres"))
		var sim := Simulacion.new(mapa, 7)
		sim.crear_edificio(PUESTO, 0, mapa.puesto_jugador)
		sim.crear_edificio(PUESTO, 1, mapa.puesto_enemigo)
		sim.construibles = [[CUARTEL, TALLER], [CUARTEL, TALLER]]
		sim.crear_unidad(FUSILERO, 1, Vector2(100.5, 30.5))
		var ids: PackedInt32Array = []
		for i in 100:
			ids.append(sim.crear_unidad(FUSILERO, 0, Vector2(35, 95)).id)
		sim.ordenar(Orden.mover(0, ids, Vector2(12, 95)))
		_segundos(sim, 0.3)
		sim.ordenar(Orden.construir(0, 0, Vector2i(20, 93)))
		var antes := Time.get_ticks_usec()
		sim.avanzar()
		peor = maxf(peor, (Time.get_ticks_usec() - antes) / 1000.0)
		verificar_igual(sim.edificios.size(), 3, "se construye con 100 en camino")
		_segundos(sim, 20.0)
		huellas.append(sim.huella())
	verificar_igual(huellas[0], huellas[1], "misma partida, misma huella")
	print("         construir con 100 soldados en camino: el tick tarda %.1f ms" % peor)
	verificar(peor < 100.0, "no congela: %.1f ms" % peor)
