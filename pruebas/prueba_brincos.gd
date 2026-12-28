extends "res://pruebas/caso.gd"
## Los soldados brincan los muros bajos cuando rodearlos es más largo.

const FUSILERO: DatosUnidad = preload("res://datos/unidades/fusilero.tres")
const BLINDADO: DatosUnidad = preload("res://datos/unidades/blindado.tres")
const TANQUE: DatosUnidad = preload("res://datos/unidades/tanque.tres")
const ANCHO := 60
const ALTO := 40


## Un campo con un muro bajo de arriba abajo en x = 30, con un hueco al fondo.
func _con_barda(hueco := 36) -> Simulacion:
	return Simulacion.new(MapaSim.desde_datos(_mapa_con_barda(hueco)), 1)


func _mapa_con_barda(hueco: int) -> DatosMapa:
	var datos := DatosMapa.new()
	for y in ALTO:
		datos.filas.append(".".repeat(30) + ("." if y >= hueco else "+") + ".".repeat(ANCHO - 31))
	datos.inicio_jugador = Vector2i(2, 2)
	datos.inicio_enemigo = Vector2i(ANCHO - 3, 2)
	return datos


## Cumplió la orden. Después puede haberse ido a cubrir ahí cerca.
func _llego(soldado: Unidad, punto: Vector2) -> bool:
	return soldado.ancla == punto and soldado.tarea == null and soldado.posicion.distance_to(punto) <= IASoldado.RADIO + 0.1


func _tipo(sim: Simulacion, unidad: Unidad) -> MapaSim.Celda:
	return sim.mapa.tipo(Vector2i(unidad.posicion.floor()))


func prueba_brinca_la_barda_en_vez_de_rodearla() -> void:
	var sim := _con_barda()
	var soldado := sim.crear_unidad(FUSILERO, 0, Vector2(24.5, 10.5))
	sim.ordenar(Orden.mover(0, [soldado.id], Vector2(36.5, 10.5)))
	var brinco := 0
	while sim.tick < 200 and (sim.tick < 2 or soldado.se_mueve() or soldado.brinca):
		sim.avanzar()
		brinco += int(soldado.brinca > 0)
		verificar(_tipo(sim, soldado) != MapaSim.Celda.MURO_BAJO, "nunca cuenta como parado encima del muro")
	verificar(_llego(soldado, Vector2(36.5, 10.5)), "llega a donde le dijeron")
	verificar(sim.tick < 90, "12 metros con un brinco toman %.1f s" % (sim.tick / 20.0))
	verificar(brinco > 12 and brinco < 20, "el brinco dura menos de un segundo: %d ticks" % brinco)


func prueba_si_el_hueco_queda_cerca_no_brinca() -> void:
	var sim := _con_barda(12)
	var soldado := sim.crear_unidad(FUSILERO, 0, Vector2(26.5, 11.5))
	sim.ordenar(Orden.mover(0, [soldado.id], Vector2(35.5, 11.5)))
	for i in 100:
		sim.avanzar()
		verificar_igual(soldado.brinca, 0, "pasa por el hueco, que está a un metro")
	verificar(_llego(soldado, Vector2(35.5, 11.5)), "llega")


func prueba_a_medio_brinco_obedece_otra_orden() -> void:
	for espera in [2, 7, 11, 15]:
		var sim := _con_barda()
		var soldado := sim.crear_unidad(FUSILERO, 0, Vector2(28.5, 10.5))
		sim.ordenar(Orden.mover(0, [soldado.id], Vector2(36.5, 10.5)))
		while soldado.brinca == 0:
			sim.avanzar()
		for i in espera:
			sim.avanzar()
		sim.ordenar(Orden.mover(0, [soldado.id], Vector2(33.5, 25.5)))
		for i in 160:
			sim.avanzar()
		verificar(_llego(soldado, Vector2(33.5, 25.5)),
			"con la orden a los %d ticks del brinco también llega" % espera)
		sim.ordenar(Orden.mover(0, [soldado.id], Vector2(24.5, 25.5)))
		while soldado.brinca == 0:
			sim.avanzar()
		for i in espera:
			sim.avanzar()
		sim.ordenar(Orden.alto(0, [soldado.id]))
		for i in 60:
			sim.avanzar()
		verificar(not soldado.se_mueve() and soldado.brinca == 0 and soldado.posicion.distance_to(Vector2(29.5, 25.5)) < 1.0,
			"con un alto termina de caer y ahí se queda")


func prueba_un_grupo_pasa_a_lo_ancho_y_nadie_se_atora() -> void:
	var sim := _con_barda()
	var ids: PackedInt32Array = []
	for i in 12:
		ids.append(sim.crear_unidad(FUSILERO, 0, Vector2(22.5 + i / 4, 8.5 + i % 4)).id)
	sim.ordenar(Orden.mover(0, ids, Vector2(40.5, 10.5)))
	var a_la_vez := 0
	var caidas: Dictionary[int, bool] = {}
	var tarda := 0
	while sim.tick < 400:
		sim.avanzar()
		var van := sim.unidades.filter(func(u: Unidad) -> bool: return u.brinca > 0)
		a_la_vez = maxi(a_la_vez, van.size())
		for u: Unidad in van:
			caidas[floori(u.brinco_hasta.y)] = true
		if tarda == 0 and sim.tick > 2 and not sim.unidades.any(func(u: Unidad) -> bool: return u.se_mueve() or u.brinca):
			tarda = sim.tick
	verificar(tarda > 0 and tarda < 200, "los 12 cruzan y llegan en %.1f s" % (tarda / 20.0))
	verificar(a_la_vez >= 3 and caidas.size() >= 3, "brincan %d a la vez por %d lugares" % [a_la_vez, caidas.size()])


func prueba_los_vehiculos_la_rodean() -> void:
	var sim := _con_barda()
	var blindado := sim.crear_unidad(BLINDADO, 0, Vector2(24.5, 10.5))
	sim.ordenar(Orden.mover(0, [blindado.id], Vector2(36.5, 10.5)))
	var mas_abajo := 0.0
	for i in 600:
		sim.avanzar()
		mas_abajo = maxf(mas_abajo, blindado.posicion.y)
		verificar_igual(blindado.brinca, 0, "un blindado no brinca")
	verificar(mas_abajo > 36.0 and blindado.posicion.distance_to(Vector2(36.5, 10.5)) < 0.2, "pasa por el hueco del fondo")


func prueba_a_un_patio_cercado_se_entra_brincando() -> void:
	var datos := DatosMapa.new()
	for y in ALTO:
		var fila := ".".repeat(ANCHO)
		if y in [10, 20]:
			fila = ".".repeat(20) + "+".repeat(11) + ".".repeat(ANCHO - 31)
		elif y > 10 and y < 20:
			fila = ".".repeat(20) + "+" + ".".repeat(9) + "+" + ".".repeat(ANCHO - 31)
		datos.filas.append(fila)
	datos.inicio_jugador = Vector2i(2, 2)
	datos.inicio_enemigo = Vector2i(ANCHO - 3, 2)
	var sim := Simulacion.new(MapaSim.desde_datos(datos), 1)
	var soldado := sim.crear_unidad(FUSILERO, 0, Vector2(10.5, 15.5))
	sim.ordenar(Orden.mover(0, [soldado.id], Vector2(25.5, 15.5)))
	for i in 160:
		sim.avanzar()
	verificar(_llego(soldado, Vector2(25.5, 15.5)), "entra al patio sin puerta")
	sim.ordenar(Orden.mover(0, [soldado.id], Vector2(25.5, 30.5)))
	for i in 160:
		sim.avanzar()
	verificar(_llego(soldado, Vector2(25.5, 30.5)), "y sale por otro lado")
	var tanque := sim.crear_unidad(BLINDADO, 0, Vector2(10.5, 25.5))
	sim.ordenar(Orden.mover(0, [tanque.id], Vector2(25.5, 15.5)))
	for i in 300:
		sim.avanzar()
	verificar(not Rect2(20, 10, 11, 11).has_point(tanque.posicion), "un vehículo se queda afuera")


func prueba_no_dispara_mientras_brinca() -> void:
	var sim := _con_barda()
	var soldado := sim.crear_unidad(FUSILERO, 0, Vector2(26.5, 10.5))
	sim.crear_unidad(FUSILERO, 1, Vector2(50.5, 10.5)).sin_fuego = true
	sim.ordenar(Orden.mover(0, [soldado.id], Vector2(36.5, 10.5)))
	var brinco := 0
	var tiro := 0
	for i in 160:
		sim.avanzar()
		if soldado.brinca:
			brinco += 1
			verificar(soldado.disparo_en < sim.tick - 1, "con las manos en el muro no tira")
		tiro = maxi(tiro, soldado.disparo_en)
	verificar(brinco > 10, "brinca")
	verificar(tiro > 0, "y del otro lado sí tira")


func prueba_si_el_muro_cae_o_se_tapa_la_ruta_se_entera() -> void:
	var sim := _con_barda()
	var antes := sim.rutas.ruta(Vector2(24.5, 10.5), Vector2(36.5, 10.5))
	verificar(sim.rutas.se_brinca(Vector2i(30, 10)), "se puede brincar")
	sim.destrozos.golpear(sim, Vector2(30.5, 10.5), 1000.0, 0.4, Vector2(24.5, 10.5))
	sim.avanzar()
	verificar(sim.mapa.tipo(Vector2i(30, 10)) != MapaSim.Celda.MURO_BAJO, "el muro cayó ahí")
	verificar(not sim.rutas.se_brinca(Vector2i(30, 10)), "ya no hay qué brincar")
	var despues := sim.rutas.ruta(Vector2(24.5, 10.5), Vector2(36.5, 10.5))
	verificar(antes.size() < despues.size(), "camina derecho por donde estaba el muro")
	# Con algo construido pegado al muro no queda lugar donde caer.
	sim.mapa.edificar(Rect2i(31, 19, 4, 4))
	sim.rutas.cerrar_bloque(Rect2i(31, 19, 4, 4))
	verificar(not sim.rutas.se_brinca(Vector2i(30, 20)), "no se brinca hacia una pared")
	verificar(sim.rutas.se_brinca(Vector2i(30, 25)), "más abajo sí")


## En los mapas de verdad, cada tramo de una ruta se camina o se brinca.
func prueba_toda_ruta_se_puede_andar() -> void:
	for nombre: String in ["villa_salitre", "paso_de_varn", "valle_de_varn", "puerto_coral"]:
		var mapa := MapaSim.desde_datos(load("res://datos/mapas/%s.tres" % nombre))
		var rutas := BuscadorRutas.new(mapa)
		var azar := RandomNumberGenerator.new()
		azar.seed = 7
		var malos := 0
		var brincos := 0
		var bardas := mapa.muros_bajos()
		for i in 200:
			var desde := _libre(rutas, mapa, azar)
			if i % 2:
				# De los que salen de una cobertura hacia adelante.
				var barda := bardas[azar.randi() % bardas.size()]
				desde = Vector2(barda % mapa.ancho, barda / mapa.ancho) + Vector2(0.5, 1.5)
			var hasta := desde + (Vector2(0.0, -12.0) if i % 2 else (_libre(rutas, mapa, azar) - desde))
			if not mapa.contiene(Vector2i(hasta.floor())) or rutas.zona(Vector2i(desde.floor())) == 0 \
					or rutas.zona(Vector2i(desde.floor())) != rutas.zona(Vector2i(hasta.floor())):
				continue
			for derecha: bool in [false, true]:
				var puntos := rutas.ruta(desde, hasta)
				if derecha:
					puntos = rutas.enderezar(desde, puntos)
				var anterior := desde
				for punto in puntos:
					if rutas.brinco(anterior, punto) != Vector2i.ZERO:
						brincos += 1
					elif not rutas.paso_libre(anterior, punto):
						malos += 1
					anterior = punto
		verificar_igual(malos, 0, "%s: tramos que no se pueden andar" % nombre)
		verificar(brincos > 0, "%s: hay bardas que brincar" % nombre)


func _libre(rutas: BuscadorRutas, mapa: MapaSim, azar: RandomNumberGenerator) -> Vector2:
	while true:
		var punto := Vector2(azar.randi_range(1, mapa.ancho - 2), azar.randi_range(1, mapa.alto - 2)) + Vector2(0.5, 0.5)
		if rutas.zona(Vector2i(punto.floor())):
			return punto
	return Vector2.ZERO


func prueba_guardar_a_medio_brinco_sigue_igual() -> void:
	var sim := _con_barda()
	var soldado := sim.crear_unidad(FUSILERO, 0, Vector2(28.5, 10.5))
	sim.ordenar(Orden.mover(0, [soldado.id], Vector2(36.5, 10.5)))
	while soldado.brinca == 0:
		sim.avanzar()
	for i in 4:
		sim.avanzar()
	var guardada: Dictionary = bytes_to_var(var_to_bytes(EstadoPartida.guardar(sim)))
	var otra := EstadoPartida.restaurar(guardada, MapaSim.desde_datos(_mapa_con_barda(36)))
	verificar_igual(otra.huella(), sim.huella(), "se guarda a medio brinco")
	for i in 60:
		sim.avanzar()
		otra.avanzar()
		verificar_igual(otra.huella(), sim.huella(), "la copia sigue igual")


func prueba_un_tanque_la_rompe() -> void:
	var sim := _con_barda()
	var tanque := sim.crear_unidad(TANQUE, 0, Vector2(20.5, 10.5))
	sim.ordenar(Orden.mover(0, [tanque.id], Vector2(40.5, 10.5)))
	for i in 300:
		sim.avanzar()
	verificar(tanque.posicion.distance_to(Vector2(40.5, 10.5)) < 0.2, "el tanque pasa por encima, como antes")
	verificar(not sim.rutas.se_brinca(Vector2i(30, 10)), "y donde pasó ya no hay barda")
