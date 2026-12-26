extends Caso
## Heridos y médicos: DISENO.md, "Heridos y médico".

const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const ANTIBLINDAJE := preload("res://datos/unidades/antiblindaje.tres")
const MEDICO := preload("res://datos/unidades/medico.tres")
const BLINDADO := preload("res://datos/unidades/blindado.tres")
const PUESTO := preload("res://datos/edificios/puesto_de_mando.tres")
const CUARTEL := preload("res://datos/edificios/cuartel.tres")
const Evento := Simulacion.Evento


func _campo(muro := "") -> Simulacion:
	var datos := DatosMapa.new()
	for y in 50:
		var fila := ".".repeat(80)
		if muro and y > 2 and y < 47:
			fila = fila.substr(0, 40) + muro + fila.substr(41)
		datos.filas.append(fila)
	return Simulacion.new(MapaSim.desde_datos(datos))


func _segundos(sim: Simulacion, cuantos: float) -> Array[Dictionary]:
	var eventos: Array[Dictionary] = []
	for i in roundi(cuantos * Simulacion.TICKS_POR_SEGUNDO):
		sim.avanzar()
		eventos.append_array(sim.eventos)
	return eventos


func _cuantos(eventos: Array[Dictionary], tipo: Evento) -> int:
	return eventos.filter(func(e: Dictionary) -> bool: return e.tipo == tipo).size()


func _derribado(sim: Simulacion, bando: int, lugar: Vector2) -> Unidad:
	var unidad := sim.crear_unidad(FUSILERO, bando, lugar)
	unidad.vida = 0.0
	sim.avanzar()
	return unidad


func prueba_sin_medico_el_herido_muere_a_su_hora() -> void:
	var sim := _campo()
	var caido := _derribado(sim, 0, Vector2(20.5, 20.5))
	verificar(sim.herido(caido.id) == caido and sim.unidad(caido.id) == null, "cae herido y deja de combatir")
	verificar_igual(sim.bajas[0], 0, "todavía no es una baja")
	verificar_igual(sim.tropas(0), 1, "y sigue ocupando su lugar en la tropa")
	verificar_igual(_cuantos(_segundos(sim, 44.0), Evento.BAJA), 0, "aguanta 44 segundos")
	verificar_igual(_cuantos(_segundos(sim, 2.0), Evento.BAJA), 1, "y muere a los 45")
	verificar(sim.heridos.is_empty() and sim.bajas[0] == 1 and sim.tropas(0) == 0, "entonces sí cuenta")


func prueba_el_medico_lo_salva_y_vuelve_a_su_lugar() -> void:
	var sim := _campo()
	var medico := sim.crear_unidad(MEDICO, 0, Vector2(20.5, 20.5))
	var caido := _derribado(sim, 0, Vector2(29.5, 20.5))
	var id := caido.id
	var eventos := _segundos(sim, 12.0)
	verificar_igual(_cuantos(eventos, Evento.SALVADO), 1, "lo levanta")
	verificar(sim.unidad(id) == caido and sim.heridos.is_empty(), "es el mismo soldado")
	verificar(caido.vida >= FUSILERO.vida * Sanidad.VIDA_AL_LEVANTARSE and caido.vida <= FUSILERO.vida * Sanidad.TOPE_DE_CURACION, "con parte de su vida: %.0f" % caido.vida)
	verificar_igual([sim.bajas[0], sim.salvados[0]], [0, 1], "sin bajas y con un salvado")
	_segundos(sim, 5.0)
	verificar(medico.posicion.distance_to(Vector2(20.5, 20.5)) < 1.0, "y regresa: %s" % medico.posicion)
	sim.ordenar(Orden.mover(0, [id], Vector2(35.5, 30.5)))
	_segundos(sim, 6.0)
	verificar(caido.posicion.distance_to(Vector2(35.5, 30.5)) < 5.0, "el salvado vuelve a obedecer: %s" % caido.posicion)


func prueba_no_va_por_quien_esta_lejos_salvo_que_se_lo_ordenen() -> void:
	var sim := _campo()
	var medico := sim.crear_unidad(MEDICO, 0, Vector2(20.5, 20.5))
	var caido := _derribado(sim, 0, Vector2(44.5, 20.5))
	_segundos(sim, 3.0)
	verificar(medico.posicion.distance_to(Vector2(20.5, 20.5)) < 1.0, "está a 24 m: no va solo")
	sim.ordenar(Orden.atender(0, [medico.id], caido.id))
	verificar_igual(_cuantos(_segundos(sim, 14.0), Evento.SALVADO), 1, "con la orden, sí")
	verificar(medico.tarea == null and medico.atiende == 0, "y la orden queda cumplida")


func prueba_un_muro_no_se_atraviesa_para_atender() -> void:
	var sim := _campo("#")
	var medico := sim.crear_unidad(MEDICO, 0, Vector2(38.5, 25.5))
	var caido := _derribado(sim, 0, Vector2(41.5, 25.5))
	_segundos(sim, 6.0)
	verificar(caido.atencion == 0 and medico.posicion.x < 40.0, "el rodeo es muy largo: no va solo")
	sim.ordenar(Orden.atender(0, [medico.id], caido.id))
	_segundos(sim, 25.0)
	verificar(sim.unidad(caido.id) == caido, "con la orden rodea el muro y llega")


func prueba_las_ordenes_mandan_sobre_los_heridos() -> void:
	var sim := _campo()
	var medico := sim.crear_unidad(MEDICO, 0, Vector2(20.5, 20.5))
	var caido := _derribado(sim, 0, Vector2(24.5, 22.5))
	sim.ordenar(Orden.mover(0, [medico.id], Vector2(50.5, 20.5)))
	_segundos(sim, 10.0)
	verificar(medico.posicion.distance_to(Vector2(50.5, 20.5)) < 1.0 and caido.atencion == 0,
		"con mover no se desvía: %s" % medico.posicion)
	sim = _campo()
	medico = sim.crear_unidad(MEDICO, 0, Vector2(20.5, 20.5))
	sim.ordenar(Orden.mantener(0, [medico.id]))
	sim.avanzar()
	caido = _derribado(sim, 0, Vector2(25.5, 20.5))
	var junto := _derribado(sim, 0, Vector2(21.5, 20.5))
	_segundos(sim, 8.0)
	verificar(medico.posicion.distance_to(Vector2(20.5, 20.5)) < 0.6, "manteniendo no se mueve")
	verificar(caido.atencion == 0 and sim.unidad(junto.id) == junto, "y solo atiende al de al lado")
	# Interrumpir a medias.
	sim = _campo()
	medico = sim.crear_unidad(MEDICO, 0, Vector2(20.5, 20.5))
	caido = _derribado(sim, 0, Vector2(21.5, 20.5))
	_segundos(sim, 2.0)
	verificar(caido.atencion > 10, "ya lo atendía")
	sim.ordenar(Orden.mover(0, [medico.id], Vector2(40.5, 20.5)))
	_segundos(sim, 8.0)
	verificar(medico.posicion.x > 39.0 and sim.herido(caido.id) == caido, "una orden nueva lo saca de ahí")


func prueba_al_avanzar_se_desvia_y_luego_sigue() -> void:
	var sim := _campo()
	var medico := sim.crear_unidad(MEDICO, 0, Vector2(15.5, 20.5))
	var caido := _derribado(sim, 0, Vector2(25.5, 26.5))
	sim.ordenar(Orden.avanzar(0, [medico.id], Vector2(55.5, 20.5)))
	_segundos(sim, 25.0)
	verificar(sim.unidad(caido.id) == caido, "lo salva de paso")
	verificar(medico.posicion.distance_to(Vector2(55.5, 20.5)) < 5.0, "y llega a donde iba: %s" % medico.posicion)


func prueba_el_medico_no_se_adelanta_a_quien_pelea() -> void:
	var sim := _campo()
	var ids: PackedInt32Array = []
	for i in 4:
		ids.append(sim.crear_unidad(FUSILERO, 0, Vector2(15.5, 18.5 + i * 2)).id)
	var medico := sim.crear_unidad(MEDICO, 0, Vector2(13.5, 21.5))
	ids.append(medico.id)
	var duro: DatosUnidad = FUSILERO.duplicate()
	duro.vida = 100000.0
	duro.arma = duro.arma.duplicate()
	duro.arma.dano = 0.0
	sim.crear_unidad(duro, 1, Vector2(60.5, 21.5))
	sim.ordenar(Orden.avanzar(0, ids, Vector2(70.5, 21.5)))
	_segundos(sim, 25.0)
	var primero := 0.0
	for id in ids:
		if id != medico.id:
			primero = maxf(primero, sim.unidad(id).posicion.x)
	verificar(medico.posicion.x <= primero + 5.0, "el médico en %.0f y el primero en %.0f" % [medico.posicion.x, primero])


func prueba_los_explosivos_y_los_vehiculos_no_dejan_heridos() -> void:
	var sim := _campo()
	var debil := sim.crear_unidad(FUSILERO, 1, Vector2(40.5, 20.5))
	debil.vida = 1.0
	debil.mantener = true
	sim.crear_unidad(ANTIBLINDAJE, 0, Vector2(20.5, 20.5)).vida = 10000.0
	var eventos := _segundos(sim, 40.0)
	verificar_igual([_cuantos(eventos, Evento.HERIDO), _cuantos(eventos, Evento.BAJA)], [0, 1], "un cohete mata")
	var tanque := sim.crear_unidad(BLINDADO, 0, Vector2(30.5, 35.5))
	tanque.vida = 0.0
	eventos = _segundos(sim, 1.0)
	verificar_igual([_cuantos(eventos, Evento.HERIDO), _cuantos(eventos, Evento.BAJA)], [0, 1], "un vehículo se pierde")


func prueba_nadie_le_tira_a_un_herido() -> void:
	var sim := _campo()
	_derribado(sim, 0, Vector2(20.5, 20.5))
	var rival := sim.crear_unidad(FUSILERO, 1, Vector2(30.5, 20.5))
	verificar_igual(_cuantos(_segundos(sim, 5.0), Evento.DISPARO), 0, "ni un tiro")
	verificar_igual(rival.objetivo, 0, "no es un blanco")
	var ajeno := sim.crear_unidad(MEDICO, 1, Vector2(22.5, 20.5))
	_segundos(sim, 6.0)
	verificar(sim.heridos.size() == 1 and ajeno.atiende == 0, "y el médico rival no lo levanta")
	sim.ordenar(Orden.atender(1, [ajeno.id], sim.heridos[0].id))
	_segundos(sim, 1.0)
	verificar_igual(ajeno.atiende, 0, "ni aunque se lo ordenen")


func prueba_cura_a_medias_a_los_que_siguen_en_pie() -> void:
	var sim := _campo()
	sim.crear_unidad(MEDICO, 0, Vector2(20.5, 20.5))
	var cerca := sim.crear_unidad(FUSILERO, 0, Vector2(23.5, 20.5))
	var lejos := sim.crear_unidad(FUSILERO, 0, Vector2(35.5, 20.5))
	cerca.vida = 30.0
	lejos.vida = 30.0
	_segundos(sim, 30.0)
	verificar_igual(cerca.vida, FUSILERO.vida * Sanidad.TOPE_DE_CURACION, "sube hasta el tope")
	verificar_igual(lejos.vida, 30.0, "al que está lejos, no")


func prueba_no_se_construye_encima_de_un_herido() -> void:
	var sim := _campo()
	sim.crear_edificio(PUESTO, 0, Vector2i(5, 20))
	sim.economia.suministros[0] = 1000
	verificar_igual(sim.impedimento(CUARTEL, 0, Vector2i(15, 20)), Simulacion.Impedimento.NINGUNO, "hay lugar")
	_derribado(sim, 0, Vector2(17.5, 22.5))
	verificar_igual(sim.impedimento(CUARTEL, 0, Vector2i(15, 20)), Simulacion.Impedimento.HAY_SOLDADOS, "con un herido, no")


func prueba_dos_medicos_se_reparten() -> void:
	var sim := _campo()
	for y in 2:
		sim.crear_unidad(MEDICO, 0, Vector2(20.5, 20.5 + y * 2))
		_derribado(sim, 0, Vector2(26.5, 19.5 + y * 4))
	verificar_igual(_cuantos(_segundos(sim, 8.0), Evento.SALVADO), 2, "salvan a los dos a la vez")


func prueba_guardar_con_heridos() -> void:
	var datos_mapa: DatosMapa = load("res://datos/mapas/paso_de_varn.tres")
	var sim := Simulacion.new(MapaSim.desde_datos(datos_mapa), 5)
	sim.crear_unidad(MEDICO, 0, Vector2(24.5, 107.5))
	_derribado(sim, 0, Vector2(28.5, 107.5))
	_derribado(sim, 0, Vector2(26.5, 100.5))
	_segundos(sim, 3.5)
	var datos: Dictionary = bytes_to_var(var_to_bytes(EstadoPartida.guardar(sim)))
	var copia := EstadoPartida.restaurar(datos, MapaSim.desde_datos(datos_mapa))
	verificar_igual(copia.heridos.size(), 2, "los trae")
	verificar_igual(copia.huella(), sim.huella(), "y es la misma partida")
	_segundos(sim, 60.0)
	_segundos(copia, 60.0)
	verificar(EstadoPartida.guardar(copia) == EstadoPartida.guardar(sim), "un minuto después, también")
	verificar_igual(sim.salvados[0], 2, "salvó a los dos")
	datos.heridos[0].datos = "user://malo.tres"
	verificar(EstadoPartida.restaurar(datos, MapaSim.desde_datos(datos_mapa)) == null, "rechaza datos de fuera")
