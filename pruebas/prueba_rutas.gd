extends Caso


func _buscador(filas: PackedStringArray) -> BuscadorRutas:
	var datos := DatosMapa.new()
	datos.filas = filas
	return BuscadorRutas.new(MapaSim.desde_datos(datos))


func _varn() -> MapaSim:
	return MapaSim.desde_datos(load("res://datos/mapas/paso_de_varn.tres"))


func prueba_en_campo_abierto_va_recto() -> void:
	var rutas := _buscador([".....", ".....", ".....", "....."])
	var destino := Vector2(4.3, 3.4)
	var inicio := Vector2(0.5, 0.5)
	verificar_igual(rutas.enderezar(inicio, rutas.ruta(inicio, destino)),
		PackedVector2Array([destino]), "un solo tramo")


func prueba_rodea_y_no_atraviesa() -> void:
	var rutas := _buscador([".....", ".###.", "...#.", "...#."])
	var inicio := Vector2(2.5, 2.5)
	var ruta := rutas.enderezar(inicio, rutas.ruta(inicio, Vector2(4.5, 3.5)))
	verificar(ruta.size() > 2, "rodea el muro: %s" % ruta)
	for punto in ruta:
		verificar(rutas.paso_libre(inicio, punto), "tramo libre hasta %s" % punto)
		inicio = punto


func prueba_no_corta_esquinas_en_diagonal() -> void:
	var rutas := _buscador([".#", "#."])
	verificar_igual(rutas.ruta(Vector2(0.5, 0.5), Vector2(1.5, 1.5)), PackedVector2Array(), "sin hueco")
	verificar(rutas.zona(Vector2i(0, 0)) != rutas.zona(Vector2i(1, 1)), "son zonas separadas")


func prueba_punto_imposible_lleva_al_mas_cercano() -> void:
	var rutas := _buscador([".....~~.", ".....~~.", ".....~~."])
	var zona := rutas.zona(Vector2i(0, 0))
	verificar_igual(rutas.celda_cercana(Vector2(5.4, 1.5), zona, {}), Vector2i(4, 1), "sobre el agua")
	verificar_igual(rutas.celda_cercana(Vector2(7.5, 0.5), zona, {}), Vector2i(4, 0), "otra orilla sin puente")
	verificar_igual(rutas.celda_cercana(Vector2(-30, 40), zona, {}), Vector2i(0, 2), "fuera del mapa")
	var vecina := rutas.celda_cercana(Vector2(2.5, 1.5), zona, {Vector2i(2, 1): true})
	verificar_igual((vecina - Vector2i(2, 1)).length_squared(), 1, "ocupada: una de al lado")


func prueba_200_rutas_reales_no_tocan_muros() -> void:
	var mapa := _varn()
	var rutas := BuscadorRutas.new(mapa)
	var azar := RandomNumberGenerator.new()
	azar.seed = 5
	var hechas := 0
	var con_choque := 0
	var sin_ruta := 0
	while hechas < 200:
		var a := Vector2(azar.randf() * mapa.ancho, azar.randf() * mapa.alto)
		var b := Vector2(azar.randf() * mapa.ancho, azar.randf() * mapa.alto)
		var celda_a := Vector2i(a)
		var celda_b := Vector2i(b)
		if rutas.zona(celda_a) == 0 or rutas.zona(celda_b) == 0:
			continue
		hechas += 1
		var actual := Vector2(celda_a) + Vector2(0.5, 0.5)
		var destino := b if rutas.cabe(b) else Vector2(celda_b) + Vector2(0.5, 0.5)
		var ruta := rutas.enderezar(actual, rutas.ruta(actual, destino))
		if ruta.is_empty() or ruta[-1] != destino:
			sin_ruta += 1
		for punto in ruta:
			if not rutas.paso_libre(actual, punto) and rutas.brinco(actual, punto) == Vector2i.ZERO:
				con_choque += 1
			actual = punto
	verificar_igual(sin_ruta, 0, "rutas que no llegan")
	verificar_igual(con_choque, 0, "tramos que rozan obstáculos")


func prueba_varias_celdas_son_las_mas_cercanas() -> void:
	var mapa := _varn()
	var rutas := BuscadorRutas.new(mapa)
	var punto := Vector2(40.2, 80.7)
	var zona := rutas.zona(Vector2i(punto))
	var elegidas := rutas.celdas_cercanas(punto, zona, {}, 60)
	verificar_igual(elegidas.size(), 60, "cantidad")
	var mas_lejana := punto.distance_to(Vector2(elegidas[-1]) + Vector2(0.5, 0.5))
	var olvidadas := 0
	for y in mapa.alto:
		for x in mapa.ancho:
			var celda := Vector2i(x, y)
			if rutas.zona(celda) == zona and not celda in elegidas \
					and punto.distance_to(Vector2(celda) + Vector2(0.5, 0.5)) < mas_lejana - 0.001:
				olvidadas += 1
	verificar_igual(olvidadas, 0, "celdas más cercanas que se saltó")


## En un mapa grande, los de un grupo comparten la parte larga del camino.
func prueba_un_grupo_comparte_el_viaje_largo_y_llega() -> void:
	var original: DatosMapa = load("res://datos/mapas/paso_de_varn.tres")
	var datos: DatosMapa = original.duplicate()
	var filas: PackedStringArray = []
	for copia in 2:
		for fila in original.filas:
			filas.append(fila + fila)
	datos.filas = filas
	var mapa := MapaSim.desde_datos(datos)
	var sim := Simulacion.new(mapa)
	var ids: PackedInt32Array = []
	for i in 30:
		var tipo := "camion" if i % 10 == 9 else "fusilero"
		ids.append(sim.crear_unidad(load("res://datos/unidades/%s.tres" % tipo), 0, Vector2(mapa.inicio_jugador)).id)
	var meta := Vector2(mapa.inicio_enemigo) + Vector2(128, 128)
	sim.ordenar(Orden.mover(0, ids, meta))
	sim.avanzar()
	for unidad in sim.unidades:
		verificar(unidad.ruta.size() > 1 and unidad.ruta[-1] == unidad.tarea.destino, "la ruta acaba en su lugar")
		var solo := sim.rutas_de(unidad.datos).ruta(unidad.posicion, unidad.ruta[-1])
		var antes := unidad.posicion
		var largo := 0.0
		for punto in unidad.ruta:
			largo += antes.distance_to(punto)
			antes = punto
		var suyo := unidad.posicion.distance_to(solo[0])
		for i in range(1, solo.size()):
			suyo += solo[i - 1].distance_to(solo[i])
		verificar(largo < suyo * 1.1 + 6.0, "sin rodeo: %.0f m contra %.0f" % [largo, suyo])
	while sim.tick < 180 * Simulacion.TICKS_POR_SEGUNDO \
			and sim.unidades.any(func(unidad: Unidad) -> bool: return unidad.tarea != null):
		sim.avanzar()
		for unidad in sim.unidades:
			if not mapa.es_transitable(Vector2i(unidad.posicion.floor())):
				verificar(false, "nadie pisa un muro")
				return
	for unidad in sim.unidades:
		verificar(unidad.tarea == null and unidad.posicion.distance_to(meta) < 22.0, "llegan todos")
