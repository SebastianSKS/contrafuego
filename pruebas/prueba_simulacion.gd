extends Caso

const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const BASE := Vector2(22, 106)


func _varn() -> Simulacion:
	return Simulacion.new(MapaSim.desde_datos(load("res://datos/mapas/paso_de_varn.tres")))


func _avanzar(sim: Simulacion, segundos: float) -> void:
	for i in roundi(segundos * Simulacion.TICKS_POR_SEGUNDO):
		sim.avanzar()


func prueba_llega_al_punto_exacto_y_a_su_velocidad() -> void:
	var sim := _varn()
	var unidad := sim.crear_unidad(FUSILERO, 0, BASE)
	var destino := unidad.posicion + Vector2(6.2, 1.3)
	var distancia := unidad.posicion.distance_to(destino)
	sim.ordenar(Orden.mover(0, [unidad.id], destino))
	sim.avanzar()
	verificar(absf(unidad.posicion.distance_to(destino) - (distancia - 0.2)) < 0.001,
		"en el primer tick ya avanza 4 m/s")
	_avanzar(sim, distancia / FUSILERO.velocidad)
	verificar_igual(unidad.posicion, destino, "posición final")
	verificar(not unidad.se_mueve(), "se detiene al llegar")


func prueba_cruza_todo_el_mapa_sin_pisar_obstaculos() -> void:
	var sim := _varn()
	var unidad := sim.crear_unidad(FUSILERO, 0, BASE)
	var destino := Vector2(sim.mapa.inicio_enemigo) + Vector2(0.5, 0.5)
	sim.ordenar(Orden.mover(0, [unidad.id], destino))
	var pisadas := 0
	for i in 90 * Simulacion.TICKS_POR_SEGUNDO:
		sim.avanzar()
		if not sim.mapa.es_transitable(Vector2i(unidad.posicion)):
			pisadas += 1
		if not unidad.se_mueve():
			break
	verificar_igual(unidad.posicion, destino, "llega a la base enemiga")
	verificar_igual(pisadas, 0, "ticks sobre un obstáculo")


func prueba_alto_detiene_y_borra_pendientes() -> void:
	var sim := _varn()
	var unidad := sim.crear_unidad(FUSILERO, 0, BASE)
	sim.ordenar(Orden.mover(0, [unidad.id], BASE + Vector2(12, 4)))
	sim.ordenar(Orden.mover(0, [unidad.id], BASE + Vector2(0, 4), true))
	_avanzar(sim, 1.0)
	sim.ordenar(Orden.alto(0, [unidad.id]))
	sim.avanzar()
	var lugar := unidad.posicion
	_avanzar(sim, 2.0)
	verificar_igual(unidad.posicion, lugar, "no se mueve más")
	verificar(unidad.pendientes.is_empty(), "no quedan destinos")


func prueba_encadenar_visita_en_orden() -> void:
	var sim := _varn()
	var unidad := sim.crear_unidad(FUSILERO, 0, BASE)
	var puntos: Array[Vector2] = [BASE + Vector2(5, 0), BASE + Vector2(5, 5), BASE + Vector2(0, 5)]
	for punto in puntos:
		sim.ordenar(Orden.mover(0, [unidad.id], punto, true))
	var visitados := 0
	for i in 200:
		sim.avanzar()
		if visitados < 3 and unidad.posicion.distance_to(puntos[visitados]) < 0.25:
			visitados += 1
	verificar_igual(visitados, 3, "destinos visitados en orden")
	verificar_igual(unidad.posicion, puntos[2], "termina en el último")


func prueba_la_orden_nueva_reemplaza_a_la_anterior() -> void:
	var sim := _varn()
	var unidad := sim.crear_unidad(FUSILERO, 0, BASE)
	sim.ordenar(Orden.mover(0, [unidad.id], BASE + Vector2(15, 0)))
	sim.ordenar(Orden.mover(0, [unidad.id], BASE + Vector2(15, 5), true))
	_avanzar(sim, 1.0)
	sim.ordenar(Orden.mover(0, [unidad.id], BASE + Vector2(0, 5)))
	_avanzar(sim, 5.0)
	verificar_igual(unidad.posicion, BASE + Vector2(0, 5), "obedece la última")


func prueba_no_obedece_al_otro_bando() -> void:
	var sim := _varn()
	var unidad := sim.crear_unidad(FUSILERO, 0, BASE)
	var lugar := unidad.posicion
	sim.ordenar(Orden.mover(1, [unidad.id, 999], BASE + Vector2(5, 0)))
	_avanzar(sim, 1.0)
	verificar_igual(unidad.posicion, lugar, "sigue en su sitio")


func prueba_nadie_termina_encimado() -> void:
	var sim := _varn()
	var ids: PackedInt32Array = []
	for i in 12:
		ids.append(sim.crear_unidad(FUSILERO, 0, BASE).id)
	var quieto := sim.crear_unidad(FUSILERO, 0, BASE + Vector2(8, 0))
	sim.ordenar(Orden.mover(0, ids, quieto.posicion))
	_avanzar(sim, 15.0)
	var celdas: Dictionary[Vector2i, bool] = {}
	for unidad in sim.unidades:
		verificar(not unidad.se_mueve(), "la unidad %d llegó" % unidad.id)
		celdas[Vector2i(unidad.posicion)] = true
	verificar_igual(celdas.size(), 13, "cada quien en su celda")


func prueba_misma_partida_mismo_resultado() -> void:
	var huellas: Array[int] = []
	for repeticion in 2:
		var sim := _varn()
		var azar := RandomNumberGenerator.new()
		azar.seed = 9
		for i in 10:
			sim.crear_unidad(FUSILERO, 0, BASE)
		for i in 300:
			if i % 25 == 0:
				var punto := Vector2(azar.randf_range(0, 128), azar.randf_range(0, 128))
				var orden := Orden.mover(0, [1 + i % 10, 3, 7], punto, i % 2 == 0)
				# La segunda vez la orden viaja como texto, igual que en un guardado.
				if repeticion == 1:
					orden = Orden.desde_diccionario(str_to_var(var_to_str(orden.a_diccionario())))
				sim.ordenar(orden)
			sim.avanzar()
		huellas.append(sim.huella())
	verificar_igual(huellas[1], huellas[0], "huella de la partida repetida")
	verificar(huellas[0] != _varn().huella(), "la huella cambia con el estado")
