extends Caso
## Muros, árboles y puentes que se rompen, y que nadie quede atorado cuando cambia el mapa.

const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const ANTIBLINDAJE := preload("res://datos/unidades/antiblindaje.tres")
const INGENIERO := preload("res://datos/unidades/ingeniero.tres")
const BLINDADO := preload("res://datos/unidades/blindado.tres")
const TANQUE := preload("res://datos/unidades/tanque.tres")
const CAMION := preload("res://datos/unidades/camion.tres")
const PUESTO := preload("res://datos/edificios/puesto_de_mando.tres")
const CIUDADES: Array[DatosMapa] = [preload("res://datos/mapas/paso_de_varn.tres"),
	preload("res://datos/mapas/puerto_coral.tres")]
const Celda := MapaSim.Celda
const TIPOS: Array[String] = ["fusilero", "ametrallador", "antiblindaje", "blindado", "tanque", "camioneta"]


## 80 x 40 de campo abierto. "poner" cambia celdas: {Rect2i: símbolo}.
func _campo(poner: Dictionary = {}) -> Simulacion:
	var datos := DatosMapa.new()
	for y in 40:
		var fila := ""
		for x in 80:
			var letra := "."
			for zona: Rect2i in poner:
				if zona.has_point(Vector2i(x, y)):
					letra = poner[zona]
			fila += letra
		datos.filas.append(fila)
	return Simulacion.new(MapaSim.desde_datos(datos), 1)


## Un río de lado a lado con un puente en medio.
func _rio() -> Simulacion:
	return _campo({Rect2i(36, 0, 8, 40): "~", Rect2i(36, 17, 8, 5): "P"})


func _segundos(sim: Simulacion, cuantos: float) -> void:
	for i in roundi(cuantos * Simulacion.TICKS_POR_SEGUNDO):
		sim.avanzar()


func _tirar(sim: Simulacion, puente: Puente) -> void:
	puente.vida = 0.0
	sim.destrozos.tirar_puente(sim, puente)
	sim.retirar_bajas()


func prueba_el_tanque_atraviesa_un_muro_y_deja_el_hueco() -> void:
	for simbolo: String in ["#", "+"]:
		var sim := _campo({Rect2i(40, 0, 1, 40): simbolo})
		var tanque := sim.crear_unidad(TANQUE, 0, Vector2(25, 20))
		sim.ordenar(Orden.mover(0, [tanque.id], Vector2(60, 20)))
		_segundos(sim, 25.0)
		verificar(tanque.posicion.distance_to(Vector2(60, 20)) < 0.1, "%s: llega (%s)" % [simbolo, tanque.posicion])
		verificar(sim.destrozos.rotas.size() in range(2, 6), "%s: rompe solo su ancho (%d)" % [simbolo, sim.destrozos.rotas.size()])
		var soldado := sim.crear_unidad(FUSILERO, 0, Vector2(25, 22))
		sim.ordenar(Orden.mover(0, [soldado.id], Vector2(60, 25)))
		_segundos(sim, 25.0)
		verificar(soldado.posicion.distance_to(Vector2(60, 25)) < 4.5, "%s: por el hueco pasa un soldado" % simbolo)


func prueba_los_demas_vehiculos_no_rompen_muros() -> void:
	var sim := _campo({Rect2i(40, 0, 1, 40): "#"})
	var blindado := sim.crear_unidad(BLINDADO, 0, Vector2(25, 20))
	sim.ordenar(Orden.mover(0, [blindado.id], Vector2(60, 20)))
	_segundos(sim, 25.0)
	verificar(blindado.posicion.x < 40.0 and sim.destrozos.rotas.is_empty(), "se queda de su lado")
	verificar(blindado.tarea == null, "y no se queda intentándolo")


func prueba_el_tanque_rodea_si_no_es_largo() -> void:
	var sim := _campo({Rect2i(40, 17, 1, 6): "#"})
	var tanque := sim.crear_unidad(TANQUE, 0, Vector2(25, 20))
	sim.ordenar(Orden.mover(0, [tanque.id], Vector2(60, 20)))
	_segundos(sim, 20.0)
	verificar(tanque.posicion.distance_to(Vector2(60, 20)) < 0.1, "llega")
	verificar(sim.destrozos.rotas.is_empty(), "sin romper nada")


func prueba_los_contenedores_no_se_rompen() -> void:
	var sim := _campo({Rect2i(40, 0, 2, 40): "#"})
	var tanque := sim.crear_unidad(TANQUE, 0, Vector2(25, 20))
	sim.ordenar(Orden.mover(0, [tanque.id], Vector2(60, 20)))
	_segundos(sim, 15.0)
	sim.destrozos.golpear(sim, Vector2(40.5, 20.5), 5000.0, 3.0, Vector2(30, 20))
	_segundos(sim, 1.0)
	verificar(tanque.posicion.x < 40.0 and sim.destrozos.rotas.is_empty(), "aguantan")


func prueba_el_arbol_cae_y_su_tronco_cubre() -> void:
	var sim := _campo({Rect2i(40, 20, 1, 1): "T"})
	verificar(not sim.mapa.vista_libre(Vector2(35.5, 20.5), Vector2(45.5, 20.5)), "en pie tapa la vista")
	sim.destrozos.golpear(sim, Vector2(40.0, 20.5), 40.0, 0.5, Vector2(30, 20.5))
	_segundos(sim, 0.1)
	verificar_igual(sim.mapa.tipo(Vector2i(40, 20)), Celda.ARBOL, "aguanta un golpe chico")
	sim.destrozos.golpear(sim, Vector2(40.0, 20.5), 60.0, 0.5, Vector2(30, 20.5))
	_segundos(sim, 0.1)
	for x in 3:
		verificar_igual(sim.mapa.tipo(Vector2i(40 + x, 20)), Celda.TRONCO, "tronco en %d" % (40 + x))
	verificar_igual(sim.destrozos.rotas[0].hacia, Vector2i(1, 0), "cae al lado contrario del golpe")
	verificar(sim.mapa.vista_libre(Vector2(35.5, 20.5), Vector2(45.5, 20.5)), "ya no tapa")
	verificar_igual(sim.mapa.cobertura(Vector2i(41, 21), MapaSim.LADOS.find(Vector2i(0, -1))), MapaSim.Cobertura.BAJA, "da cobertura baja")
	var blindado := sim.crear_unidad(BLINDADO, 0, Vector2(41, 10))
	sim.ordenar(Orden.mover(0, [blindado.id], Vector2(41, 32)))
	_segundos(sim, 12.0)
	verificar(blindado.posicion.distance_to(Vector2(41, 32)) < 0.1, "un vehículo le pasa por encima")
	verificar_igual(sim.mapa.tipo(Vector2i(41, 20)), Celda.SUELO, "y lo deshace")


func prueba_el_tronco_no_cae_sobre_lo_que_no_debe() -> void:
	var sim := _campo({Rect2i(40, 20, 1, 1): "T", Rect2i(41, 18, 6, 6): "B"})
	sim.destrozos.golpear(sim, Vector2(40.0, 20.5), 200.0, 0.5, Vector2(30, 20.5))
	_segundos(sim, 0.1)
	verificar(sim.destrozos.rotas[0].hacia != Vector2i(1, 0), "no sobre la casa")
	verificar_igual(sim.destrozos.rotas[0].celdas.size(), 3, "busca dónde cabe entero")


func prueba_un_cohete_abre_un_muro() -> void:
	var sim := _campo({Rect2i(40, 0, 1, 40): "#"})
	for i in 2:
		sim.destrozos.golpear(sim, Vector2(40.0, 20.5), ANTIBLINDAJE.arma.dano * ANTIBLINDAJE.arma.contra_casas, 0.5, Vector2(30, 20.5))
	_segundos(sim, 0.1)
	verificar_igual(sim.mapa.tipo(Vector2i(40, 20)), Celda.SUELO, "dos cohetes en el mismo lugar")


func prueba_el_puente_cae_con_lo_que_tiene_encima() -> void:
	var sim := _rio()
	var puente := sim.puentes[0]
	verificar_igual(puente.celdas.size(), 40, "un solo puente")
	var tanque := sim.crear_unidad(TANQUE, 0, Vector2(40, 19.5))
	var soldado := sim.crear_unidad(FUSILERO, 0, Vector2(38, 18))
	var orilla := sim.crear_unidad(BLINDADO, 0, Vector2(34.5, 19.5))
	var quien := sim.crear_unidad(ANTIBLINDAJE, 1, Vector2(60, 19.5))
	quien.datos = quien.datos.duplicate()
	sim.ordenar(Orden.atacar(1, [quien.id], puente.id))
	for unidad: Unidad in [tanque, soldado, orilla]:
		unidad.datos = unidad.datos.duplicate()
		unidad.datos.arma = unidad.datos.arma.duplicate()
		unidad.datos.arma.alcance = 1.0
	var segundos := 0
	while not puente.caido and segundos < 180:
		_segundos(sim, 1.0)
		segundos += 1
	verificar(puente.caido, "los cohetes lo tiran")
	verificar(segundos > 25, "pero no de un golpe (%d s)" % segundos)
	print("         un solo antiblindaje tira el puente en %d s" % segundos)
	verificar(sim.unidad(tanque.id) == null, "se lleva al tanque")
	verificar(sim.unidad(soldado.id) != null, "el soldado sobrevive")
	verificar(sim.rutas_vehiculo.cabe(orilla.posicion), "el de la orilla queda en firme")
	verificar(quien.tarea == null, "y la orden termina")


func prueba_puente_caido_solo_a_pie_y_despacio() -> void:
	var tiempos: Array[int] = []
	for caido: bool in [false, true]:
		var sim := _rio()
		if caido:
			_tirar(sim, sim.puentes[0])
		var soldado := sim.crear_unidad(FUSILERO, 0, Vector2(30, 19.5))
		var tanque := sim.crear_unidad(TANQUE, 0, Vector2(26, 26))
		var blindado := sim.crear_unidad(BLINDADO, 0, Vector2(26, 13))
		for unidad: Unidad in [soldado, tanque, blindado]:
			sim.ordenar(Orden.mover(0, [unidad.id], Vector2(50, 19.5)))
		while soldado.posicion.x < 45.0 and sim.tick < 1200:
			sim.avanzar()
		tiempos.append(sim.tick)
		_segundos(sim, 30.0)
		verificar_igual(tanque.posicion.x > 44.0, not caido, "el tanque cruza solo si está en pie")
		verificar_igual(blindado.posicion.x > 44.0, not caido, "el blindado, igual")
		verificar(tanque.tarea == null and blindado.tarea == null, "nadie se queda intentándolo")
	verificar(tiempos[1] < 1200 and tiempos[1] > tiempos[0] + 20, "a pie tarda más: %s ticks" % [tiempos])


func prueba_el_ingeniero_lo_levanta() -> void:
	var sim := _rio()
	var puente := sim.puentes[0]
	_tirar(sim, puente)
	var ingeniero := sim.crear_unidad(INGENIERO, 0, Vector2(25, 19.5))
	var fusilero := sim.crear_unidad(FUSILERO, 0, Vector2(24, 15))
	sim.ordenar(Orden.reparar(0, [ingeniero.id, fusilero.id], puente.id))
	sim.avanzar()
	verificar(fusilero.tarea == null, "solo obedecen ingenieros")
	var segundos := 0
	while puente.caido and segundos < 120:
		_segundos(sim, 1.0)
		segundos += 1
	verificar(segundos in range(25, 60), "tarda entre 25 y 60 s (%d)" % segundos)
	verificar_igual(sim.mapa.tipo(puente.celdas[0]), Celda.PUENTE, "vuelve el piso")
	_segundos(sim, 60.0)
	verificar(puente.vida == puente.vida_maxima() and ingeniero.tarea == null, "sigue hasta dejarlo entero y queda libre")
	var tanque := sim.crear_unidad(TANQUE, 0, Vector2(26, 26))
	sim.ordenar(Orden.mover(0, [tanque.id], Vector2(50, 19.5)))
	_segundos(sim, 20.0)
	verificar(tanque.posicion.x > 44.0, "y ya pasa un tanque")


func prueba_el_camion_no_insiste_con_el_puente_caido() -> void:
	var sim := _rio()
	sim.crear_edificio(PUESTO, 0, Vector2i(5, 17))
	var punto := PuntoSuministro.new()
	punto.lugar = Vector2(60, 20)
	punto.bando = 0
	punto.dominio = 1.0
	sim.economia.puntos.append(punto)
	var camion := sim.crear_unidad(CAMION, 0, Vector2(16, 20))
	_segundos(sim, 4.0)
	verificar(camion.se_mueve(), "va por la carga")
	_tirar(sim, sim.puentes[0])
	_segundos(sim, 30.0)
	verificar(not camion.se_mueve() and camion.posicion.x < 36.0, "espera de su lado")
	sim.destrozos.levantar_puente(sim, sim.puentes[0])
	_segundos(sim, 30.0)
	verificar(camion.posicion.x > 44.0 or camion.carga > 0, "y vuelve a ir cuando lo arreglan")


func prueba_la_computadora_repara_el_puente_que_la_aisla() -> void:
	var sim := _rio()
	sim.crear_edificio(PUESTO, 1, Vector2i(5, 17))
	sim.crear_edificio(PUESTO, 0, Vector2i(68, 17))
	sim.construibles = [[], []]
	var ingeniero := sim.crear_unidad(INGENIERO, 1, Vector2(16, 20))
	sim.economia.suministros = [0, 0]
	var comandante := Comandante.new(1, sim.mapa, 1)
	_tirar(sim, sim.puentes[0])
	var segundos := 0
	while sim.puentes[0].caido and segundos < 120:
		for i in 20:
			comandante.avanzar(sim)
			sim.avanzar()
		segundos += 1
	verificar(not sim.puentes[0].caido and sim.unidad(ingeniero.id) != null, "lo levanta (%d s)" % segundos)


func prueba_el_asalto_con_vehiculos_busca_un_puente_en_pie() -> void:
	for semilla in 12:
		var sim := _campo({Rect2i(36, 0, 8, 40): "~", Rect2i(36, 3, 8, 5): "P", Rect2i(36, 17, 8, 5): "P", Rect2i(36, 31, 8, 5): "P"})
		var comandante := Comandante.new(1, sim.mapa, semilla)
		_tirar(sim, sim.puentes[semilla % 3])
		comandante._grupo = [sim.crear_unidad(BLINDADO, 1, Vector2(20, 20)).id]
		for vez in 4:
			comandante._elegir_paso(sim)
			verificar(not sim.puentes[comandante._paso].caido, "semilla %d, vez %d" % [semilla, vez])


func prueba_romper_equivale_a_revisar_todo() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 4
	for datos in CIUDADES:
		var sim := Simulacion.new(MapaSim.desde_datos(datos))
		var rompibles: Array[Vector2i] = []
		for y in sim.mapa.alto:
			for x in sim.mapa.ancho:
				if sim.mapa.rompible(Vector2i(x, y)):
					rompibles.append(Vector2i(x, y))
		for vuelta in 6:
			for i in 12:
				var celda := rompibles[azar.randi() % rompibles.size()]
				sim.destrozos.golpear(sim, Vector2(celda) + Vector2(0.5, 0.5), 300.0, azar.randf_range(0.5, 3.0), Vector2(celda) - Vector2(5, 1))
			sim.avanzar()
			var puente := sim.puentes[vuelta % 3]
			if puente.caido:
				sim.destrozos.levantar_puente(sim, puente)
			else:
				_tirar(sim, puente)
			_verificar_rutas(sim, "%s, vuelta %d" % [datos.nombre, vuelta])


func _verificar_rutas(sim: Simulacion, cuando: String) -> void:
	var enteras := BuscadorRutas.new(sim.mapa)
	enteras.pesar(Rect2i(0, 0, sim.mapa.ancho, sim.mapa.alto))
	verificar(_equivalen(sim.rutas, enteras, sim.mapa), "soldados: %s" % cuando)
	verificar(_equivalen(sim.rutas_vehiculo, BuscadorRutas.new(sim.mapa, enteras), sim.mapa), "vehículos: %s" % cuando)
	verificar(_equivalen(sim.rutas_tanque, BuscadorRutas.new(sim.mapa, enteras, true), sim.mapa), "tanques: %s" % cuando)


func _equivalen(unas: BuscadorRutas, otras: BuscadorRutas, mapa: MapaSim) -> bool:
	var pares: Dictionary[int, int] = {}
	var de_vuelta: Dictionary[int, int] = {}
	for i in unas._zonas.size():
		var a := unas._zonas[i]
		var b := otras._zonas[i]
		var celda := Vector2i(i % mapa.ancho, i / mapa.ancho)
		if pares.get_or_add(a, b) != b or de_vuelta.get_or_add(b, a) != a or (a == 0) != (b == 0) \
				or unas._rejilla.is_point_solid(celda) != otras._rejilla.is_point_solid(celda) \
				or not is_equal_approx(unas._rejilla.get_point_weight_scale(celda), otras._rejilla.get_point_weight_scale(celda)):
			return false
	return unas._despejadas == otras._despejadas


func prueba_la_partida_guardada_recuerda_los_destrozos() -> void:
	var datos := CIUDADES[0]
	var sim := Simulacion.new(MapaSim.desde_datos(datos), 3)
	sim.crear_edificio(PUESTO, 0, sim.mapa.puesto_jugador)
	sim.crear_edificio(PUESTO, 1, sim.mapa.puesto_enemigo)
	for i in 10:
		sim.destrozos.golpear(sim, Vector2(20 + i * 9, 20 + i * 9), 150.0, 6.0, Vector2(10, 40))
	_tirar(sim, sim.puentes[1])
	sim.puentes[0].vida -= 500.0
	var tanque := sim.crear_unidad(TANQUE, 0, Vector2(sim.mapa.inicio_jugador))
	sim.ordenar(Orden.mover(0, [tanque.id], Vector2(sim.mapa.inicio_enemigo)))
	_segundos(sim, 6.0)
	verificar(sim.destrozos.rotas.size() > 5, "hay cosas rotas (%d)" % sim.destrozos.rotas.size())
	var guardado: Dictionary = bytes_to_var(var_to_bytes(EstadoPartida.guardar(sim)))
	var copia := EstadoPartida.restaurar(guardado, MapaSim.desde_datos(datos))
	verificar_igual(copia.huella(), sim.huella(), "misma huella al cargar")
	verificar(copia.mapa._celdas == sim.mapa._celdas and copia.mapa._frenos == sim.mapa._frenos, "mismo terreno")
	_verificar_rutas(copia, "al cargar")
	_segundos(sim, 40.0)
	_segundos(copia, 40.0)
	verificar_igual(copia.huella(), sim.huella(), "y sigue igual")
	guardado.erase("puentes")
	guardado.erase("destrozos")
	var vieja := EstadoPartida.restaurar(guardado, MapaSim.desde_datos(datos))
	verificar(vieja != null and vieja.destrozos.rotas.is_empty() and not vieja.puentes[1].caido, "una partida vieja carga con todo en pie")


## Grupos mixtos cruzan cada ciudad mientras se le caen puentes, muros y árboles.
func prueba_nadie_se_atora_al_cambiar_el_mapa() -> void:
	var tipos: Array[DatosUnidad] = []
	for tipo in TIPOS:
		tipos.append(load("res://datos/unidades/%s.tres" % tipo))
	for datos in CIUDADES:
		var viajes: Array[Dictionary] = []
		viajes.resize(12)
		var tarea := WorkerThreadPool.add_group_task(func(i: int) -> void:
			viajes[i] = _viajar(datos, tipos, i + 1), viajes.size())
		WorkerThreadPool.wait_for_group_task_completion(tarea)
		var largo := 0.0
		var rotas := 0
		for i in viajes.size():
			verificar_igual(viajes[i].caminan, 0, "%s, viaje %d: nadie sigue intentándolo" % [datos.nombre, i + 1])
			verificar_igual(viajes[i].faltan, 0, "%s, viaje %d: llegan todos los que podían" % [datos.nombre, i + 1])
			verificar_igual(viajes[i].encerrados, 0, "%s, viaje %d: nadie queda en un muro o en el agua" % [datos.nombre, i + 1])
			largo = maxf(largo, viajes[i].segundos)
			rotas += viajes[i].rotas
		print("         %s: %d viajes de 24, %d cosas rotas, el más largo de %.0f s" % [datos.nombre, viajes.size(), rotas, largo])


func _viajar(datos: DatosMapa, tipos: Array[DatosUnidad], semilla: int) -> Dictionary:
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	var mapa := MapaSim.desde_datos(datos)
	var sim := Simulacion.new(mapa, semilla)
	var desde := Vector2(mapa.inicio_jugador)
	var meta := Vector2(mapa.inicio_enemigo)
	if semilla % 2 == 0:
		desde = meta
		meta = Vector2(mapa.inicio_jugador)
	var ids: PackedInt32Array = []
	for i in 24:
		ids.append(sim.crear_unidad(tipos[i % tipos.size()], 0, desde).id)
	sim.ordenar(Orden.mover(0, ids, meta))
	while sim.tick < 200 * Simulacion.TICKS_POR_SEGUNDO and (sim.tick < 40
			or sim.unidades.any(func(u: Unidad) -> bool: return u.tarea != null)):
		if sim.tick % 40 == 20 and sim.tick < 1200:
			var cerca := sim.unidades[azar.randi() % sim.unidades.size()].posicion
			sim.destrozos.golpear(sim, cerca + Vector2.from_angle(azar.randf() * TAU) * azar.randf_range(0.0, 8.0), 250.0, 3.0, cerca)
		if sim.tick % 300 == 200 and sim.tick < 1200:
			var puente := sim.puentes[azar.randi() % sim.puentes.size()]
			if puente.caido:
				sim.destrozos.levantar_puente(sim, puente)
			else:
				_tirar(sim, puente)
		sim.avanzar()
	var r := {caminan = 0, faltan = 0, encerrados = 0, rotas = sim.destrozos.rotas.size(), segundos = sim.tick / 20.0}
	for unidad in sim.unidades:
		var suyas := sim.rutas_de(unidad.datos)
		r.caminan += int(unidad.tarea != null)
		r.encerrados += int(not suyas.cabe(unidad.posicion))
		# Un vehículo con los tres puentes caídos no puede cruzar: espera de su lado.
		if suyas.zona(Vector2i(unidad.posicion.floor())) == suyas.zona(Vector2i(meta)):
			r.faltan += int(unidad.posicion.distance_to(meta) > 22.0 and not unidad.datos.es_vehiculo)
	return r
