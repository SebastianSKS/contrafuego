extends Caso
## Cómo se mueven: pelotones que llegan juntos, vehículos con peso y formarse en línea.

const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const AMETRALLADOR := preload("res://datos/unidades/ametrallador.tres")
const MEDICO := preload("res://datos/unidades/medico.tres")
const MORTERISTA := preload("res://datos/unidades/morterista.tres")
const BLINDADO := preload("res://datos/unidades/blindado.tres")
const TANQUE := preload("res://datos/unidades/tanque.tres")
const CAMIONETA := preload("res://datos/unidades/camioneta.tres")
const PELOTON: Array[DatosUnidad] = [FUSILERO, FUSILERO, FUSILERO, AMETRALLADOR, MEDICO]


## Todo despejado, salvo un muro bajo en la fila que se diga, de x = 10 a x = 50.
func _campo(ancho: int, alto: int, muro := -1) -> Simulacion:
	var datos := DatosMapa.new()
	for y in alto:
		datos.filas.append(".".repeat(ancho) if y != muro else ".".repeat(10) + "+".repeat(40) + ".".repeat(ancho - 50))
	return Simulacion.new(MapaSim.desde_datos(datos), 1)


func _poner(sim: Simulacion, cuales: Array[DatosUnidad], donde: Vector2, juntos := true) -> PackedInt32Array:
	var ids: PackedInt32Array = []
	for datos in cuales:
		ids.append(sim.crear_unidad(datos, 0, donde).id)
	if juntos:
		sim.agrupar(ids)
	return ids


## Segundos que tarda en llegar cada uno.
func _llegadas(sim: Simulacion, ids: PackedInt32Array, limite := 60.0) -> Dictionary[int, float]:
	var llegan: Dictionary[int, float] = {}
	var inicio := sim.tick
	while llegan.size() < ids.size() and sim.tick - inicio < limite * Simulacion.TICKS_POR_SEGUNDO:
		sim.avanzar()
		for id in ids:
			if not llegan.has(id) and sim.unidad(id).tarea == null:
				llegan[id] = (sim.tick - inicio) / float(Simulacion.TICKS_POR_SEGUNDO)
	return llegan


func prueba_un_peloton_llega_junto() -> void:
	var sim := _campo(130, 30)
	var ids := _poner(sim, PELOTON, Vector2(10, 15))
	sim.ordenar(Orden.mover(0, ids, Vector2(115, 15)))
	var llegan := _llegadas(sim, ids)
	verificar_igual(llegan.size(), 5, "llegan todos")
	var primero: float = llegan.values().min()
	var ultimo: float = llegan.values().max()
	print("         100 m en pelotón: el primero a los %.1f s y el último a los %.1f" % [primero, ultimo])
	verificar(ultimo - primero <= 1.5, "del primero al último, %.1f s" % (ultimo - primero))
	verificar(ultimo < 105.0 / AMETRALLADOR.velocidad, "y nadie llega después de lo que tardaría el más lento solo")


func prueba_quien_viene_de_lejos_no_hace_esperar() -> void:
	var sim := _campo(200, 30)
	var ids := _poner(sim, [FUSILERO, FUSILERO, AMETRALLADOR], Vector2(80, 15), false)
	var lejos := _poner(sim, [AMETRALLADOR], Vector2(10, 15), false)
	ids.append_array(lejos)
	sim.agrupar(ids)
	sim.ordenar(Orden.mover(0, ids, Vector2(180, 15)))
	for i in 20 * 5:
		sim.avanzar()
	verificar_igual(sim.unidad(lejos[0]).compas, 0.0, "el que está a 70 m va a su paso")
	verificar(sim.unidad(ids[0]).velocidad() > AMETRALLADOR.velocidad, "y los de adelante no lo esperan")


func prueba_si_les_tiran_cada_quien_corre() -> void:
	var sim := _campo(130, 30)
	var ids := _poner(sim, PELOTON, Vector2(10, 15))
	sim.ordenar(Orden.mover(0, ids, Vector2(115, 15)))
	for i in 40:
		sim.avanzar()
	verificar(Array(ids).all(func(id: int) -> bool: return sim.unidad(id).compas > 0.0), "en calma van acompasados")
	sim.unidad(ids[2]).bajo_fuego_en = sim.tick
	for i in Compas.CADA + 1:
		sim.avanzar()
	verificar(Array(ids).all(func(id: int) -> bool: return sim.unidad(id).compas == 0.0), "bajo fuego, cada quien a lo que da")


func prueba_al_avanzar_los_vehiculos_no_se_adelantan() -> void:
	var lejos: Array[float] = []
	for avanza: bool in [true, false]:
		var sim := _campo(150, 30)
		var ids := _poner(sim, PELOTON, Vector2(10, 15))
		var carro := sim.crear_unidad(CAMIONETA, 0, Vector2(8, 15))
		ids.append(carro.id)
		sim.ordenar(Orden.avanzar(0, ids, Vector2(135, 15)) if avanza else Orden.mover(0, ids, Vector2(135, 15)))
		var peor := 0.0
		sim.avanzar()
		while carro.tarea and sim.tick < 1200:
			sim.avanzar()
			peor = maxf(peor, carro.posicion.x - sim.unidad(ids[0]).posicion.x)
		lejos.append(peor)
	verificar(lejos[0] < 8.0, "al avanzar va con ellos: se adelanta %.1f m" % lejos[0])
	verificar(lejos[1] > 30.0, "con una orden de ir, corre lo suyo: se adelanta %.1f m" % lejos[1])


func prueba_bajo_fuego_un_vehiculo_da_reversa() -> void:
	for datos: DatosUnidad in [BLINDADO, TANQUE]:
		var sim := _campo(60, 60)
		var malo: DatosUnidad = FUSILERO.duplicate()
		malo.vida = 100000.0
		sim.crear_unidad(malo, 1, Vector2(30.5, 10.5))
		var carro := sim.crear_unidad(datos, 0, Vector2(30.5, 30.5))
		for i in 40:
			sim.avanzar()
		verificar(carro.objetivo != 0, "pelea con quien tiene enfrente")
		sim.ordenar(Orden.mover(0, [carro.id], Vector2(30.5, 48.5)))
		var de_espaldas := 0
		sim.avanzar()
		while carro.tarea and sim.tick < 1000:
			sim.avanzar()
			de_espaldas += int(carro.mirando.dot(Vector2(0, -1)) < 0.5)
		verificar(carro.posicion.distance_to(Vector2(30.5, 48.5)) < 0.1, "%s llega" % datos.nombre)
		verificar_igual(de_espaldas, 0, "%s retrocede sin darle la espalda" % datos.nombre)


func prueba_sin_peligro_y_lejos_da_la_vuelta() -> void:
	var sim := _campo(60, 60)
	var carro := sim.crear_unidad(BLINDADO, 0, Vector2(30.5, 10.5))
	sim.ordenar(Orden.mover(0, [carro.id], Vector2(30.5, 50.5)))
	for i in 20 * 4:
		sim.avanzar()
	verificar(not carro.en_reversa and carro.mirando.y > 0.9, "para 40 m se voltea: de frente es el doble de rápido")
	var corto := sim.crear_unidad(CAMIONETA, 0, Vector2(10.5, 20.5))
	sim.ordenar(Orden.mover(0, [corto.id], Vector2(10.5, 26.5)))
	sim.avanzar()
	sim.avanzar()
	verificar(corto.en_reversa, "para 6 m hacia atrás mete reversa")


## Ni arranca ni se detiene de golpe, y va hacia donde apunta el casco.
func prueba_un_vehiculo_tiene_peso() -> void:
	for datos: DatosUnidad in [BLINDADO, TANQUE, CAMIONETA]:
		var sim := _campo(80, 80)
		var carro := sim.crear_unidad(datos, 0, Vector2(20.5, 60.5))
		sim.ordenar(Orden.mover(0, [carro.id], Vector2(20.5, 30.5)))
		sim.ordenar(Orden.mover(0, [carro.id], Vector2(60.5, 30.5), true))
		var salto := 0.0
		var de_lado := 0.0
		var antes := 0.0
		sim.avanzar()
		while carro.tarea and sim.tick < 1000:
			var desde := carro.posicion
			sim.avanzar()
			var paso := carro.posicion - desde
			var rapidez := paso.length() * Simulacion.TICKS_POR_SEGUNDO
			salto = maxf(salto, absf(rapidez - antes))
			antes = rapidez
			if rapidez > 0.5:
				de_lado = maxf(de_lado, absf(carro.mirando.angle_to(paso)))
		verificar(carro.posicion.distance_to(Vector2(60.5, 30.5)) < 0.1, "%s llega" % datos.nombre)
		verificar(salto < 1.2, "%s no cambia más de %.1f m/s por tick" % [datos.nombre, salto])
		verificar(de_lado < 0.1, "%s no patina de lado" % datos.nombre)


func prueba_con_un_alto_un_vehiculo_rueda_un_poco() -> void:
	var sim := _campo(80, 20)
	var carro := sim.crear_unidad(CAMIONETA, 0, Vector2(10.5, 10.5))
	sim.ordenar(Orden.mover(0, [carro.id], Vector2(70.5, 10.5)))
	for i in 60:
		sim.avanzar()
	var donde := carro.posicion
	sim.ordenar(Orden.alto(0, [carro.id]))
	for i in 40:
		sim.avanzar()
	var rodo := carro.posicion.distance_to(donde)
	verificar(rodo > 0.8 and rodo < 5.0, "rueda %.1f m antes de quedar quieta" % rodo)
	verificar_igual(carro.rapidez, 0.0, "y se detiene")


func prueba_se_forman_a_lo_largo_de_la_linea() -> void:
	var sim := _campo(70, 60)
	var uno := _poner(sim, PELOTON, Vector2(20, 50))
	var dos := _poner(sim, PELOTON, Vector2(45, 50))
	var mortero := _poner(sim, [MORTERISTA], Vector2(30, 52), false)
	var carro := sim.crear_unidad(BLINDADO, 0, Vector2(32, 55))
	var todos := uno + dos + mortero + PackedInt32Array([carro.id])
	sim.ordenar(Orden.formar(0, todos, Vector2(20, 30), Vector2(48, 30)))
	verificar_igual(_llegadas(sim, todos).size(), todos.size(), "llegan todos")
	var al_frente: Array[Vector2] = []
	for id in todos:
		var unidad := sim.unidad(id)
		var lugar := unidad.posicion
		if unidad.datos in [FUSILERO, AMETRALLADOR]:
			verificar(absf(lugar.y - 30.0) < 0.6, "%s, en la línea" % unidad.datos.nombre)
			al_frente.append(lugar)
		elif unidad.datos.es_vehiculo:
			verificar(lugar.y > 34.0, "el vehículo, atrás de todos: %.1f" % lugar.y)
		else:
			verificar(lugar.y > 32.0 and lugar.y < 34.5, "%s, unos pasos atrás" % unidad.datos.nombre)
		verificar(unidad.frente.distance_to(Vector2(0, -1)) < 0.01, "todos cuidan el mismo lado")
	al_frente.sort()
	verificar(absf(al_frente[0].x - 20.0) < 0.6 and absf(al_frente[-1].x - 48.0) < 0.6, "ocupan todo el trazo")
	for i in range(1, al_frente.size()):
		verificar(absf(al_frente[i].x - al_frente[i - 1].x - 4.0) < 0.8, "repartidos por igual")
	for a in uno.slice(0, 4):
		for b in dos.slice(0, 4):
			verificar(sim.unidad(a).posicion.x < sim.unidad(b).posicion.x, "cada pelotón en su tramo, sin revolverse")


func prueba_trazada_al_reves_mira_al_otro_lado() -> void:
	verificar(Linea.hacia(Vector2(10, 5), Vector2(30, 5)).is_equal_approx(Vector2(0, -1)), "de izquierda a derecha, hacia arriba")
	verificar(Linea.hacia(Vector2(30, 5), Vector2(10, 5)).is_equal_approx(Vector2(0, 1)), "de derecha a izquierda, hacia abajo")


func prueba_si_la_linea_es_corta_hacen_filas() -> void:
	var sim := _campo(70, 60)
	var ids: PackedInt32Array = []
	for i in 12:
		ids.append(sim.crear_unidad(FUSILERO, 0, Vector2(30, 50)).id)
	var lugares := sim.en_linea(ids, Vector2(28, 30), Vector2(32, 30))
	var filas: Dictionary[int, int] = {}
	for lugar: Vector2 in lugares.values():
		filas[roundi((lugar.y - 30.0) / Linea.ENTRE_FILAS)] = filas.get(roundi((lugar.y - 30.0) / Linea.ENTRE_FILAS), 0) + 1
	verificar_igual(filas, {0: 4, 1: 4, 2: 4} as Dictionary[int, int], "tres filas de cuatro")
	for a: int in lugares:
		for b: int in lugares:
			verificar(a >= b or lugares[a].distance_to(lugares[b]) >= Formacion.SEPARACION, "nadie encima de nadie")


func prueba_junto_a_un_muro_la_linea_se_pega_a_el() -> void:
	var sim := _campo(60, 60, 28)
	var ids := _poner(sim, [FUSILERO, FUSILERO, FUSILERO, AMETRALLADOR], Vector2(30, 45))
	for id: int in ids:
		verificar(sim.mapa.proteccion(sim.unidad(id).posicion, sim.unidad(id).posicion + Vector2(0, -30)) == 0.0, "salen de campo abierto")
	sim.ordenar(Orden.formar(0, ids, Vector2(20, 30.4), Vector2(40, 30.4)))
	_llegadas(sim, ids)
	for id in ids:
		var lugar := sim.unidad(id).posicion
		verificar(lugar.y > 29.0 and lugar.y < 30.0, "pegado al muro, de este lado: %s" % lugar)
		verificar(sim.mapa.proteccion(lugar, lugar + Vector2(0, -30)) > 0.0, "cubierto de donde cuida")


func prueba_la_vista_previa_es_lo_que_hacen() -> void:
	var sim := _campo(60, 60, 28)
	var ids := _poner(sim, PELOTON, Vector2(30, 45))
	var orden := Orden.formar(0, ids, Vector2(17.3, 33.1), Vector2(38.8, 26.9))
	var trazo := orden.trazo()
	verificar(trazo[0].distance_to(Vector2(17.3, 33.1)) < 0.1 and trazo[1].distance_to(Vector2(38.8, 26.9)) < 0.1, "la orden conserva el trazo")
	var copia := Orden.desde_diccionario(orden.a_diccionario())
	verificar_igual(copia.trazo(), trazo, "también al guardarla")
	var previa := sim.en_linea(ids, trazo[0], trazo[1])
	sim.ordenar(orden)
	sim.avanzar()
	for id in ids:
		verificar_igual(sim.unidad(id).tarea.destino, previa[id], "va a donde se le enseñó al jugador")


func prueba_formarse_peleando_es_avanzar() -> void:
	var sim := _campo(60, 60)
	var ids := _poner(sim, PELOTON, Vector2(30, 45))
	sim.unidad(ids[0]).sin_fuego = true
	sim.ordenar(Orden.formar(0, ids, Vector2(20, 20), Vector2(40, 20), true))
	sim.ordenar(Orden.formar(0, ids, Vector2(20, 12), Vector2(40, 12), false, true))
	sim.avanzar()
	var unidad := sim.unidad(ids[0])
	verificar(unidad.tarea.tipo == Orden.Tipo.AVANZAR and unidad.tarea.grupo != 0, "van peleando y juntos")
	verificar(not unidad.sin_fuego, "y ya pueden disparar")
	verificar_igual(unidad.pendientes.size(), 1, "se puede encadenar otra línea")


## Formar a cincuenta y enseñarlo mientras se arrastra no puede costar un cuadro.
func prueba_formar_a_muchos_es_rapido() -> void:
	var sim := Simulacion.new(MapaSim.desde_datos(load("res://datos/mapas/villa_salitre.tres")), 1)
	var ids: PackedInt32Array = []
	var desde := Vector2(sim.mapa.inicio_jugador)
	for i in 50:
		ids.append(sim.crear_unidad(FUSILERO, 0, desde).id)
	var ms := INF
	for i in 20:
		# Cuenta la más rápida: las demás miden qué más hacía la computadora.
		var inicio := Time.get_ticks_usec()
		sim.en_linea(ids, desde + Vector2(10, 5 + i), desde + Vector2(50, 5 + i))
		ms = minf(ms, (Time.get_ticks_usec() - inicio) / 1000.0)
	print("         enseñar una línea de 50 soldados: %.2f ms" % ms)
	verificar(ms < 6.0, "tarda %.2f ms" % ms)
