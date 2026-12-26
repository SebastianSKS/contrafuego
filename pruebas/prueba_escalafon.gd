extends Caso
## Nombre, rango y ascensos: DISENO.md, "Nombre, rango y ascensos".

const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const MEDICO := preload("res://datos/unidades/medico.tres")
const BLINDADO := preload("res://datos/unidades/blindado.tres")
const PUESTO := preload("res://datos/edificios/puesto_de_mando.tres")


func _campo(semilla := 1) -> Simulacion:
	var datos := DatosMapa.new()
	for y in 50:
		datos.filas.append(".".repeat(80))
	return Simulacion.new(MapaSim.desde_datos(datos), semilla)


func _segundos(sim: Simulacion, cuantos: float) -> Array[Dictionary]:
	var eventos: Array[Dictionary] = []
	for i in roundi(cuantos * Simulacion.TICKS_POR_SEGUNDO):
		sim.avanzar()
		eventos.append_array(sim.eventos)
	return eventos


func prueba_cada_soldado_tiene_un_nombre_propio() -> void:
	var sim := _campo()
	var vistos: Dictionary[String, bool] = {}
	for i in 200:
		var unidad := sim.crear_unidad(FUSILERO, i % 2, Vector2(40, 25))
		verificar(unidad.nombre.split(" ").size() >= 2, "con apellido: '%s'" % unidad.nombre)
		vistos[unidad.nombre] = true
	verificar_igual(vistos.size(), 200, "nadie se repite")
	verificar_igual(sim.crear_unidad(BLINDADO, 0, Vector2(10, 10)).nombre, "", "un vehículo no lleva")
	verificar_igual(_campo(7).crear_unidad(FUSILERO, 0, Vector2(9, 9)).nombre,
		_campo(7).crear_unidad(FUSILERO, 0, Vector2(9, 9)).nombre, "misma partida, mismo nombre")
	var distintos: Dictionary[String, bool] = {}
	for semilla in range(1, 9):
		distintos[_campo(semilla).crear_unidad(FUSILERO, 0, Vector2(9, 9)).nombre] = true
	verificar(distintos.size() > 5, "otra partida, otros nombres: %d de 8" % distintos.size())


func prueba_se_asciende_por_lo_que_se_aporta() -> void:
	var sim := _campo()
	var uno := sim.crear_unidad(FUSILERO, 0, Vector2(10, 10))
	var otro := sim.crear_unidad(FUSILERO, 0, Vector2(12, 10))
	var blanco := sim.crear_unidad(FUSILERO, 1, Vector2(70, 40))
	Escalafon.premiar_dano(sim, uno, blanco, 70.0)
	blanco.vida -= 70.0
	Escalafon.premiar_dano(sim, otro, blanco, 500.0)
	verificar(is_equal_approx(uno.experiencia, 7.0) and is_equal_approx(otro.experiencia, 3.0),
		"se reparte y lo que sobra no cuenta: %s y %s" % [uno.experiencia, otro.experiencia])
	verificar_igual([uno.derribados, otro.derribados], [0, 1], "lo derribó el segundo")
	var tanque := sim.crear_unidad(BLINDADO, 1, Vector2(60, 10))
	Escalafon.premiar_dano(sim, uno, tanque, tanque.vida / 2.0)
	verificar_igual(uno.rango, 1, "medio blindado más y es cabo")
	verificar(sim.eventos.any(func(e: Dictionary) -> bool:
		return e.tipo == Simulacion.Evento.ASCENSO and e.quien == "Cabo " + uno.nombre), "y se anuncia")
	Escalafon.premiar(sim, uno, 1000.0)
	verificar_igual(uno.rango, 3, "puede subir varios de golpe, hasta el último")
	Escalafon.premiar(sim, tanque, 1000.0)
	verificar_igual(tanque.rango, 0, "un vehículo no asciende")


func prueba_el_combate_da_experiencia() -> void:
	var sim := _campo()
	var uno := sim.crear_unidad(FUSILERO, 0, Vector2(30, 20))
	uno.vida = 100000.0
	sim.crear_unidad(FUSILERO, 1, Vector2(42, 20))
	_segundos(sim, 40.0)
	verificar_igual(uno.derribados, 1, "derribó a uno")
	verificar(is_equal_approx(uno.experiencia, Escalafon.POR_SOLDADO), "y vale 10: %s" % uno.experiencia)
	var asedio := _campo()
	asedio.crear_edificio(PUESTO, 1, Vector2i(40, 20))
	var tirador := asedio.crear_unidad(FUSILERO, 0, Vector2(35, 22))
	_segundos(asedio, 10.0)
	verificar(tirador.experiencia > 0.0 and tirador.derribados == 0, "atacar un edificio también da")


func prueba_capturar_y_salvar_dan_experiencia() -> void:
	var sim := _campo()
	var punto := PuntoSuministro.new()
	punto.lugar = Vector2(20, 20)
	sim.economia.puntos.append(punto)
	var fusilero := sim.crear_unidad(FUSILERO, 0, Vector2(20, 20))
	var ajeno := sim.crear_unidad(FUSILERO, 0, Vector2(50, 20))
	_segundos(sim, 14.0)
	verificar_igual([punto.bando, fusilero.experiencia, ajeno.experiencia],
		[0, Escalafon.POR_CAPTURAR, 0.0], "quien capturó, sí; quien estaba lejos, no")
	var medico := sim.crear_unidad(MEDICO, 0, Vector2(52, 20))
	ajeno.experiencia = 33.0
	ajeno.rango = 1
	ajeno.vida = 0.0
	_segundos(sim, 8.0)
	verificar_igual(medico.experiencia, Escalafon.POR_SALVAR, "el médico gana una sola vez")
	verificar(sim.unidad(ajeno.id) == ajeno and ajeno.rango == 1 and ajeno.experiencia == 33.0,
		"y el salvado conserva lo suyo")


func prueba_un_veterano_es_mejor() -> void:
	var sim := _campo()
	var novato := sim.crear_unidad(FUSILERO, 0, Vector2(20, 20))
	var veterano := sim.crear_unidad(FUSILERO, 0, Vector2(20, 25))
	veterano.rango = 3
	verificar(is_equal_approx(sim.combate.probabilidad(veterano, 15.0) / sim.combate.probabilidad(novato, 15.0), 1.09),
		"apunta 9 % mejor")
	novato.supresion = 1.0
	veterano.supresion = 1.0
	_segundos(sim, 1.5)
	verificar(veterano.supresion < novato.supresion, "se repone antes")
	# Y en la práctica gana más duelos.
	var resultados: Array[int] = []
	resultados.resize(80)
	var tarea := WorkerThreadPool.add_group_task(func(i: int) -> void:
		resultados[i] = _duelo(i), resultados.size())
	WorkerThreadPool.wait_for_group_task_completion(tarea)
	var gana := resultados.count(1)
	verificar(gana >= 46 and gana <= 72, "gana la mayoría, no todos: %d de 80" % gana)


func _duelo(semilla: int) -> int:
	var sim := _campo(semilla + 1)
	var lado := semilla % 2
	var veterano := sim.crear_unidad(FUSILERO, lado, Vector2(30, 20) if semilla % 4 < 2 else Vector2(46, 20))
	sim.crear_unidad(FUSILERO, 1 - lado, Vector2(46, 20) if semilla % 4 < 2 else Vector2(30, 20))
	veterano.rango = 3
	for i in 90 * Simulacion.TICKS_POR_SEGUNDO:
		sim.avanzar()
		if sim.unidades.size() == 1:
			return int(sim.unidades[0] == veterano)
	return 0


func prueba_un_medico_con_rango_atiende_mas_rapido() -> void:
	var tiempos: PackedInt32Array = []
	for rango: int in [0, 3]:
		var sim := _campo()
		sim.crear_unidad(MEDICO, 0, Vector2(20, 20)).rango = rango
		sim.crear_unidad(FUSILERO, 0, Vector2(21, 20)).vida = 0.0
		while sim.salvados[0] == 0 and sim.tick < 400:
			sim.avanzar()
		tiempos.append(sim.tick)
	verificar(tiempos[1] < tiempos[0] - 15 and tiempos[0] < 100, "tardan %s ticks" % tiempos)


func prueba_se_guarda_y_las_partidas_viejas_reciben_nombres() -> void:
	var datos_mapa: DatosMapa = load("res://datos/mapas/paso_de_varn.tres")
	var sim := Simulacion.new(MapaSim.desde_datos(datos_mapa), 5)
	var ids: PackedInt32Array = []
	for i in 6:
		ids.append(sim.crear_unidad(FUSILERO, i % 2, Vector2(24 + i * 3, 107)).id)
	Escalafon.premiar(sim, sim.unidad(ids[0]), 45.0)
	_segundos(sim, 6.0)
	var datos: Dictionary = bytes_to_var(var_to_bytes(EstadoPartida.guardar(sim)))
	var copia := EstadoPartida.restaurar(datos, MapaSim.desde_datos(datos_mapa))
	verificar_igual(copia.huella(), sim.huella(), "la misma partida")
	_segundos(sim, 20.0)
	_segundos(copia, 20.0)
	verificar(EstadoPartida.guardar(copia) == EstadoPartida.guardar(sim), "y sigue igual")
	for guardada: Dictionary in datos.unidades + datos.heridos:
		for campo: String in ["nombre", "experiencia", "rango", "derribados", "ascendio_en"]:
			guardada.erase(campo)
	for impacto: Dictionary in datos.en_vuelo:
		impacto.erase("autor")
	var vieja := EstadoPartida.restaurar(datos, MapaSim.desde_datos(datos_mapa))
	verificar(vieja.unidades.all(func(u: Unidad) -> bool: return u.nombre != "" and u.rango == 0),
		"una partida anterior les pone nombre")
	_segundos(vieja, 5.0)
