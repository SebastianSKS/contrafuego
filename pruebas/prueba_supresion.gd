extends Caso
## Fuego de supresión: barrer un lugar para que nadie ahí pueda asomarse.

const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const AMETRALLADOR := preload("res://datos/unidades/ametrallador.tres")
const BLINDADO := preload("res://datos/unidades/blindado.tres")
const TANQUE := preload("res://datos/unidades/tanque.tres")
const CASA := Rect2i(40, 16, 6, 8)
const AQUI := Vector2(20.5, 20.5)
const ALLA := Vector2(48.5, 20.5)


## 90 x 40 de suelo libre. "fila" cambia lo que haya en una columna: {x: letra}.
func _campo(semilla := 1, columnas: Dictionary[int, String] = {}, desde := 0, hasta := 40) -> Simulacion:
	var datos := DatosMapa.new()
	for y in 40:
		var fila := ".".repeat(90)
		for x in columnas:
			if y >= desde and y < hasta:
				fila[x] = columnas[x]
		datos.filas.append(fila)
	return Simulacion.new(MapaSim.desde_datos(datos), semilla)


func _segundos(sim: Simulacion, cuantos: float) -> void:
	for i in roundi(cuantos * Simulacion.TICKS_POR_SEGUNDO):
		sim.avanzar()


func _maniqui(normal: DatosUnidad) -> DatosUnidad:
	var datos: DatosUnidad = normal.duplicate()
	datos.vida = 1000000.0
	datos.arma = preload("res://datos/armas/sin_arma.tres")
	return datos


func _disparos_de(sim: Simulacion, id: int, segundos: float) -> Array[Dictionary]:
	var hechos: Array[Dictionary] = []
	for i in roundi(segundos * Simulacion.TICKS_POR_SEGUNDO):
		sim.avanzar()
		for evento in sim.eventos:
			if evento.tipo == Simulacion.Evento.DISPARO and evento.id == id:
				hechos.append(evento)
	return hechos


func _por_semilla(cuantas: int, partida: Callable) -> int:
	var resultados: PackedInt32Array = []
	resultados.resize(cuantas)
	var aparte := func(i: int) -> void: resultados[i] = int(partida.call(i + 1))
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(aparte, cuantas))
	return Array(resultados).reduce(func(a: int, b: int) -> int: return a + b, 0)


func prueba_barre_un_lugar_aunque_no_vea_a_nadie() -> void:
	var sim := _campo()
	var tirador := sim.crear_unidad(AMETRALLADOR, 0, AQUI)
	sim.ordenar(Orden.suprimir(0, [tirador.id], ALLA))
	var tiros := _disparos_de(sim, tirador.id, 35.0)
	verificar_igual(tiros.size(), Combate.RAFAGAS * AMETRALLADOR.arma.disparos_por_rafaga, "tiros de una orden")
	for tiro in tiros:
		verificar(tiro.hasta.distance_to(ALLA) <= AMETRALLADOR.arma.barrido + 0.01, "cae en el área")
	verificar(tirador.tarea == null and tirador.posicion.distance_to(AQUI) < 0.1, "acaba sola y sin moverse")


func prueba_solo_las_ametralladoras_la_cumplen() -> void:
	var sim := _campo()
	var fusilero := sim.crear_unidad(FUSILERO, 0, AQUI)
	var tanque := sim.crear_unidad(TANQUE, 0, AQUI + Vector2(0, 6))
	var blindado := sim.crear_unidad(BLINDADO, 0, AQUI - Vector2(0, 6))
	sim.ordenar(Orden.suprimir(0, [fusilero.id, tanque.id, blindado.id], ALLA))
	sim.avanzar()
	verificar(fusilero.tarea == null and tanque.tarea == null, "ni el fusilero ni el tanque")
	verificar(blindado.tarea != null and Combate.barre(blindado), "el blindado sí")


func prueba_clava_a_todos_los_que_estan_ahi() -> void:
	var clavados: Array[int] = [0, 0]
	var quitado: Array[float] = [0.0, 0.0]
	for caso in 2:
		var sim := _campo(3)
		var tirador := sim.crear_unidad(AMETRALLADOR, 0, AQUI)
		var ahi: Array[Unidad] = []
		for i in 6:
			ahi.append(sim.crear_unidad(_maniqui(FUSILERO), 1, ALLA + Vector2.from_angle(i * TAU / 6.0) * 2.8))
		if caso == 1:
			sim.ordenar(Orden.suprimir(0, [tirador.id], ALLA))
		_segundos(sim, 6.0)
		for otra in ahi:
			clavados[caso] += int(otra.esta_suprimida())
			quitado[caso] += otra.datos.vida - otra.vida
	verificar_igual(clavados[1], 6, "suprimiendo clava a los seis; por su cuenta, a %d" % clavados[0])
	verificar(clavados[0] <= 3, "tirándole a uno solo clava a los de junto: %d" % clavados[0])
	verificar(quitado[1] < quitado[0], "pero mata menos: %.0f contra %.0f" % [quitado[1], quitado[0]])


## Para eso sirve: asaltar a seis cubiertos con cinco fusileros y dos ametralladoras. Es la
## misma gente en los dos casos; en uno, las ametralladoras los clavan mientras cruzan.
func prueba_asaltar_con_fuego_de_supresion_cuesta_menos() -> void:
	var cruce := func(semilla: int, suprime: bool) -> int:
		var sim := _campo(semilla, {60: "+"}, 10, 30)
		var cubren: PackedInt32Array = []
		var van: PackedInt32Array = []
		for i in 2:
			cubren.append(sim.crear_unidad(AMETRALLADOR, 0, Vector2(28.5, 18.0 + i * 5)).id)
		for i in 5:
			van.append(sim.crear_unidad(FUSILERO, 0, Vector2(24.5, 16.5 + i * 2)).id)
		for i in 6:
			sim.crear_unidad(FUSILERO, 1, Vector2(61.5, 15.5 + i * 2))
		if suprime:
			for i in 2:
				sim.ordenar(Orden.suprimir(0, [cubren[i]], Vector2(61.0, 18.0 + i * 5)))
			_segundos(sim, 4.0)
		else:
			sim.ordenar(Orden.avanzar(0, cubren, Vector2(58.5, 20.5)))
		sim.ordenar(Orden.avanzar(0, van, Vector2(58.5, 20.5)))
		_segundos(sim, 105.0)
		var quedan := [0, 0]
		for unidad in sim.unidades:
			quedan[unidad.bando] += 1
		return int(quedan[0] > 0 and quedan[1] == 0)
	var sin_ella := _por_semilla(40, func(s: int) -> int: return cruce.call(s, false))
	var con_ella := _por_semilla(40, func(s: int) -> int: return cruce.call(s, true))
	verificar(con_ella >= sin_ella + 8, "de 40 asaltos gana %d con supresión y %d sin ella" % [con_ella, sin_ella])


func prueba_si_no_lo_alcanza_o_algo_lo_tapa_se_acerca() -> void:
	var sim := _campo(1, {40: "#"}, 0, 30)
	var lejos := sim.crear_unidad(AMETRALLADOR, 0, Vector2(5.5, 35.5))
	var tapado := sim.crear_unidad(AMETRALLADOR, 0, Vector2(35.5, 24.5))
	sim.ordenar(Orden.suprimir(0, [lejos.id], Vector2(60.5, 35.5)))
	sim.ordenar(Orden.suprimir(0, [tapado.id], Vector2(46.5, 24.5)))
	var de_lejos := _disparos_de(sim, lejos.id, 14.0)
	verificar(de_lejos.size() > 10, "el que estaba lejos llegó y tira")
	verificar(lejos.posicion.x > 20.0 and lejos.posicion.distance_to(Vector2(60.5, 35.5)) <= lejos.alcance(), "a su alcance")
	verificar(sim.mapa.vista_libre(tapado.posicion, Vector2(46.5, 24.5)), "el del muro lo rodeó hasta verlo")
	verificar(tapado.disparo_en > 0, "y tira")


func prueba_desde_una_casa_tira_por_la_ventana_de_ese_lado() -> void:
	var datos := DatosMapa.new()
	for y in 40:
		datos.filas.append(".".repeat(40) + "BBBBBB" + ".".repeat(44) if y >= CASA.position.y and y < CASA.end.y else ".".repeat(90))
	var sim := Simulacion.new(MapaSim.desde_datos(datos), 1)
	var tirador := sim.crear_unidad(AMETRALLADOR, 0, Vector2(36.5, 20.5))
	sim.ordenar(Orden.entrar(0, [tirador.id], sim.casas[0].id))
	_segundos(sim, 5.0)
	verificar_igual(tirador.dentro, sim.casas[0].id, "está dentro")
	sim.ordenar(Orden.suprimir(0, [tirador.id], Vector2(66.5, 20.5)))
	var tiros := _disparos_de(sim, tirador.id, 5.0)
	verificar(tiros.size() > 10 and tirador.dentro != 0, "tira sin salir")
	verificar(tirador.posicion.x > 45.0, "desde la ventana de ese lado")
	# Y a quienes están en una casa los clava tirándole a la casa.
	var otro := sim.crear_unidad(AMETRALLADOR, 1, Vector2(66.5, 20.5))
	sim.ordenar(Orden.alto(0, [tirador.id]))
	sim.ordenar(Orden.suprimir(1, [otro.id], sim.casas[0].centro()))
	sim.avanzar()
	verificar(sim.casas[0].fachada(otro.posicion).distance_to(otro.tarea.destino) < 0.01, "apunta a la pared de su lado")
	_segundos(sim, 5.0)
	verificar(tirador.supresion > 0.6, "el de adentro no puede asomarse: %.2f" % tirador.supresion)


func prueba_primero_se_defiende_de_quien_tiene_encima() -> void:
	var sim := _campo()
	var tirador := sim.crear_unidad(AMETRALLADOR, 0, AQUI)
	sim.ordenar(Orden.suprimir(0, [tirador.id], ALLA))
	_segundos(sim, 2.0)
	var encima := sim.crear_unidad(_maniqui(FUSILERO), 1, AQUI + Vector2(0, 8))
	var tiros := _disparos_de(sim, tirador.id, 4.0)
	verificar(tiros.any(func(t: Dictionary) -> bool: return t.blanco == encima.id), "le tira al que se le acercó")
	verificar(tirador.tarea != null, "sin olvidar la orden")
	encima.posicion = Vector2(85.5, 5.5)
	encima.posicion_anterior = encima.posicion
	_segundos(sim, 2.0)
	tiros = _disparos_de(sim, tirador.id, 3.0)
	verificar(not tiros.is_empty() and tiros.all(func(t: Dictionary) -> bool: return t.hasta.distance_to(ALLA) <= 4.01), "y vuelve a barrer")


func prueba_cualquier_orden_la_corta() -> void:
	var ordenes: Array[Callable] = [
		func(id: int) -> Orden: return Orden.mover(0, [id], Vector2(20.5, 30.5)),
		func(id: int) -> Orden: return Orden.alto(0, [id]),
		func(id: int) -> Orden: return Orden.alto_el_fuego(0, [id], true)]
	for orden in ordenes:
		var sim := _campo()
		var tirador := sim.crear_unidad(AMETRALLADOR, 0, AQUI)
		sim.ordenar(Orden.suprimir(0, [tirador.id], ALLA))
		_segundos(sim, 3.0)
		sim.ordenar(orden.call(tirador.id))
		verificar_igual(_disparos_de(sim, tirador.id, 3.0).size(), 0, "ya no tira")
	# Encadenada, la cumple al llegar.
	var sim := _campo()
	var tirador := sim.crear_unidad(AMETRALLADOR, 0, AQUI)
	sim.ordenar(Orden.mover(0, [tirador.id], Vector2(26.5, 20.5)))
	sim.ordenar(Orden.suprimir(0, [tirador.id], ALLA, true))
	_segundos(sim, 6.0)
	verificar(tirador.posicion.x > 26.0 and Combate.barre(tirador), "llega y luego barre")


func prueba_sigue_tirando_a_donde_se_le_escondieron() -> void:
	var sim := _campo(1, {50: "#"}, 0, 20)
	var tirador := sim.crear_unidad(AMETRALLADOR, 0, AQUI)
	var fusilero := sim.crear_unidad(FUSILERO, 0, AQUI + Vector2(0, 2))
	var blanco := sim.crear_unidad(_maniqui(FUSILERO), 1, Vector2(51.5, 21.5))
	_segundos(sim, 1.0)
	verificar(tirador.objetivo == blanco.id, "lo tiene en la mira")
	sim.ordenar(Orden.mover(1, [blanco.id], Vector2(53.5, 5.5)))
	while sim.es_visible(blanco) and sim.tick < 400:
		sim.avanzar()
	var tiros := _disparos_de(sim, tirador.id, 2.5)
	verificar(not tiros.is_empty(), "la ametralladora insiste")
	for tiro in tiros:
		verificar(tiro.blanco == 0 and tiro.hasta.distance_to(tirador.insiste_en) <= 2.01, "a donde lo vio")
	verificar_igual(_disparos_de(sim, fusilero.id, 1.0).size(), 0, "el fusilero no")
	_segundos(sim, 2.0)
	verificar_igual(_disparos_de(sim, tirador.id, 2.0).size(), 0, "y luego deja de tirar")


func prueba_guardar_a_media_rafaga_sigue_igual() -> void:
	var sim := _campo(4)
	var tirador := sim.crear_unidad(AMETRALLADOR, 0, AQUI)
	for i in 3:
		sim.crear_unidad(FUSILERO, 1, ALLA + Vector2(i * 1.5, 1.0))
	sim.ordenar(Orden.suprimir(0, [tirador.id], ALLA))
	_segundos(sim, 5.0)
	verificar(tirador.tarea != null and tirador.tarea.objetivo > 0, "va a medias")
	var copia := EstadoPartida.restaurar(bytes_to_var(var_to_bytes(EstadoPartida.guardar(sim))), _campo(4).mapa)
	verificar_igual(copia.huella(), sim.huella(), "se carga igual")
	_segundos(sim, 6.0)
	_segundos(copia, 6.0)
	verificar_igual(copia.huella(), sim.huella(), "y sigue igual")


func prueba_el_comandante_barre_a_los_cubiertos_mientras_los_demas_se_acercan() -> void:
	var sim := _campo(4, {48: "+"}, 16, 25)
	for i in 3:
		sim.crear_unidad(_maniqui(FUSILERO), 0, Vector2(47.5, 19.5 + i)).visto_hasta = 100000
	var rival := Comandante.new(1, sim.mapa, 2)
	rival._blanco = Vector2(10.5, 20.5)
	var tirador := sim.crear_unidad(AMETRALLADOR, 1, Vector2(72.5, 20.5))
	rival._grupo = [tirador.id]
	rival._suprimir(sim)
	verificar(sim._ordenes.is_empty(), "solo, no: nadie lo aprovecharía")
	for i in 4:
		rival._grupo.append(sim.crear_unidad(FUSILERO, 1, Vector2(74.5, 17.5 + i * 2)).id)
	rival._suprimir(sim)
	verificar_igual(sim._ordenes.map(func(o: Orden) -> int: return o.tipo), [Orden.Tipo.SUPRIMIR, Orden.Tipo.AVANZAR], "barre y luego sigue con los suyos")
	verificar_igual(Array(sim._ordenes[0].unidades), [tirador.id], "la ametralladora")
	verificar(sim._ordenes[0].destino.distance_to(Vector2(47.5, 20.5)) < 3.0, "a donde se cubren")
	sim.avanzar()
	rival._suprimir(sim)
	verificar(sim._ordenes.is_empty(), "no repite la orden mientras barre")
	verificar(DatosDificultad.new().suprime and not load("res://datos/dificultades/facil.tres").suprime, "en Fácil no lo hace")
