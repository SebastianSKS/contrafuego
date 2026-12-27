extends Caso
## Humo, granadas de mano, alto el fuego y hacia dónde queda viendo cada quien.

const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const AMETRALLADOR := preload("res://datos/unidades/ametrallador.tres")
const INGENIERO := preload("res://datos/unidades/ingeniero.tres")
const BLINDADO := preload("res://datos/unidades/blindado.tres")
const OPERADOR := preload("res://datos/unidades/operador_dron.tres")
const CASA := Rect2i(37, 16, 6, 8)
const TPS := Simulacion.TICKS_POR_SEGUNDO


## 80 x 40 vacío, con una casa en medio o con una columna de "pared" en x = 40.
func _campo(con_casa := false, pared := ".", semilla := 1) -> Simulacion:
	var datos := DatosMapa.new()
	for y in 40:
		if con_casa and y >= CASA.position.y and y < CASA.end.y:
			datos.filas.append(".".repeat(37) + "BBBBBB" + ".".repeat(37))
		else:
			datos.filas.append(".".repeat(40) + (pared if y > 5 and y < 35 else ".") + ".".repeat(39))
	return Simulacion.new(MapaSim.desde_datos(datos), semilla)


func _duro(datos: DatosUnidad) -> DatosUnidad:
	var copia: DatosUnidad = datos.duplicate()
	copia.vida = 1000000.0
	return copia


func _segundos(sim: Simulacion, cuantos: float) -> void:
	for i in roundi(cuantos * TPS):
		sim.avanzar()


## Cuántos eventos de ese tipo hubo, de esa unidad o, con 0, de cualquiera.
func _cuenta(sim: Simulacion, segundos: float, tipo: Simulacion.Evento, id := 0) -> int:
	var cuenta := 0
	for i in roundi(segundos * TPS):
		sim.avanzar()
		for evento in sim.eventos:
			cuenta += int(evento.tipo == tipo and (id == 0 or evento.id == id))
	return cuenta


func _callar(sim: Simulacion, unidades: Array[Unidad]) -> void:
	for unidad in unidades:
		sim.ordenar(Orden.alto_el_fuego(unidad.bando, [unidad.id], true))


func prueba_el_humo_tapa_la_vista_y_los_tiros_en_los_dos_sentidos() -> void:
	var sim := _campo()
	var uno := sim.crear_unidad(_duro(FUSILERO), 0, Vector2(30, 20))
	var otro := sim.crear_unidad(_duro(FUSILERO), 1, Vector2(50, 20))
	sim.ordenar(Orden.mantener(0, [uno.id]))
	sim.ordenar(Orden.mantener(1, [otro.id]))
	_segundos(sim, 2.0)
	verificar(uno.objetivo == otro.id and otro.objetivo == uno.id, "sin humo se tiran")
	sim.granadas.soltar(sim, Vector2(40, 20), 5.0, 10.0)
	verificar(not sim.mapa.vista_libre(uno.posicion, otro.posicion), "el humo tapa")
	verificar(not sim.mapa.vista_libre(otro.posicion, uno.posicion), "también de vuelta")
	verificar(sim.mapa.vista_libre(Vector2(30, 27), Vector2(50, 27)), "al lado de la nube se ve")
	_segundos(sim, 0.5)
	verificar_igual(_cuenta(sim, 8.0, Simulacion.Evento.DISPARO), 0, "disparos con humo en medio")
	verificar(not sim.es_visible(uno) and not sim.es_visible(otro), "se pierden de vista")
	_segundos(sim, 3.0)
	verificar(sim.humos.is_empty() and sim.mapa.humos.is_empty(), "el humo se disipa")
	verificar(uno.objetivo == otro.id, "y vuelven a tirarse")


func prueba_dentro_del_humo_solo_se_ve_de_cerca() -> void:
	var sim := _campo()
	sim.granadas.soltar(sim, Vector2(40, 20), 5.0, 10.0)
	verificar(sim.mapa.vista_libre(Vector2(39, 20), Vector2(41.5, 20)), "a menos de 3 metros se distingue")
	verificar(not sim.mapa.vista_libre(Vector2(38, 20), Vector2(42, 20)), "a cuatro ya no")


func prueba_un_dron_no_ve_a_traves_del_humo() -> void:
	for con_humo: bool in [false, true]:
		var sim := _campo()
		var operador := sim.crear_unidad(OPERADOR, 0, Vector2(8, 20))
		var rival := sim.crear_unidad(FUSILERO, 1, Vector2(60, 20))
		_callar(sim, [rival])
		var dron := Dron.new()
		dron.id = sim.nuevo_id()
		dron.datos = OPERADOR.dron
		dron.operador = operador.id
		dron.vida = 1000.0
		dron.posicion = Vector2(50, 20)
		dron.destino = dron.posicion
		dron.bateria = 1000
		operador.dron = dron.id
		sim.drones.append(dron)
		if con_humo:
			sim.granadas.soltar(sim, rival.posicion, 5.0, 10.0)
		_segundos(sim, 1.0)
		verificar_igual(sim.es_visible(rival), not con_humo, "visto desde el dron, con humo: %s" % con_humo)


func prueba_la_granada_pasa_el_muro_y_hiere_a_quien_se_cubre() -> void:
	var sim := _campo(false, "#")
	var uno := sim.crear_unidad(FUSILERO, 0, Vector2(32, 20))
	var rival := sim.crear_unidad(_duro(FUSILERO), 1, Vector2(41.5, 20))
	var lejano := sim.crear_unidad(_duro(FUSILERO), 1, Vector2(41.5, 26))
	var propio := sim.crear_unidad(FUSILERO, 0, Vector2(38.5, 20))
	sim.ordenar(Orden.lanzar(0, [uno.id], Granadas.FRAGMENTACION, rival.posicion))
	sim.avanzar()
	verificar(sim.eventos.any(func(e: Dictionary) -> bool: return e.tipo == Simulacion.Evento.LANZA), "la lanza de inmediato")
	verificar_igual(uno.posicion, Vector2(31.5, 19.5), "sin moverse: ya alcanza")
	verificar_igual(rival.vida, rival.datos.vida, "todavía va en el aire")
	_segundos(sim, 2.5)
	verificar(rival.datos.vida - rival.vida > 40.0, "lo hiere tras el muro: %.0f" % (rival.datos.vida - rival.vida))
	verificar_igual(lejano.vida, lejano.datos.vida, "no llega a seis metros")
	verificar_igual(propio.vida, 100.0, "no hiere a los propios")


func prueba_cada_orden_lanza_una_y_hay_que_esperar_otra() -> void:
	var sim := _campo()
	var ids: PackedInt32Array = []
	for i in 3:
		ids.append(sim.crear_unidad(FUSILERO, 0, Vector2(30, 18 + i * 2)).id)
	sim.crear_unidad(AMETRALLADOR, 0, Vector2(31, 20))
	ids.append(4)
	var orden := Orden.lanzar(0, ids, Granadas.FRAGMENTACION, Vector2(42, 20))
	for i in 3:
		sim.ordenar(orden)
		verificar_igual(_cuenta(sim, 0.5, Simulacion.Evento.LANZA), 1, "una por orden, la %d" % (i + 1))
	sim.ordenar(orden)
	verificar_igual(_cuenta(sim, 2.0, Simulacion.Evento.LANZA), 0, "ya nadie tiene")
	verificar(sim.unidades.all(func(u: Unidad) -> bool: return u.tarea == null), "y nadie se mueve por eso")
	sim.ordenar(Orden.lanzar(0, ids, Granadas.HUMO, Vector2(42, 20)))
	verificar_igual(_cuenta(sim, 0.5, Simulacion.Evento.LANZA), 1, "la de humo se cuenta aparte")
	_segundos(sim, FUSILERO.granada.recarga)
	sim.ordenar(orden)
	verificar_igual(_cuenta(sim, 0.5, Simulacion.Evento.LANZA), 1, "con el tiempo tiene otra")


func prueba_si_no_llega_se_acerca_la_lanza_y_sigue_con_lo_suyo() -> void:
	var sim := _campo()
	var uno := sim.crear_unidad(FUSILERO, 0, Vector2(10, 20))
	sim.ordenar(Orden.mover(0, [uno.id], Vector2(12, 34)))
	_segundos(sim, 0.5)
	sim.ordenar(Orden.lanzar(0, [uno.id], Granadas.HUMO, Vector2(50, 20)))
	verificar_igual(_cuenta(sim, 12.0, Simulacion.Evento.LANZA), 1, "la lanza")
	_segundos(sim, 1.5)
	verificar_igual(sim.humos.size(), 1, "y suelta humo")
	_segundos(sim, 12.0)
	verificar(uno.tarea == null and uno.posicion.distance_to(Vector2(12, 34)) < 1.0, "termina donde iba: %s" % uno.posicion)
	# Una orden nueva la cancela.
	sim.ordenar(Orden.lanzar(0, [uno.id], Granadas.FRAGMENTACION, Vector2(70, 20)))
	_segundos(sim, 0.5)
	sim.ordenar(Orden.alto(0, [uno.id]))
	verificar_igual(_cuenta(sim, 15.0, Simulacion.Evento.LANZA), 0, "Alto la cancela")


func prueba_una_casa_se_limpia_por_la_ventana() -> void:
	var sim := _campo(true)
	var casa := sim.casas[0]
	var dentro: Array[Unidad] = []
	for i in 2:
		dentro.append(sim.crear_unidad(_duro(FUSILERO), 1, Vector2(45, 18 + i * 3)))
		sim.ordenar(Orden.entrar(1, [dentro[i].id], casa.id))
	_segundos(sim, 6.0)
	verificar(dentro.all(func(u: Unidad) -> bool: return u.dentro == casa.id), "están dentro")
	_callar(sim, dentro)
	var uno := sim.crear_unidad(_duro(FUSILERO), 0, Vector2(28, 20))
	_callar(sim, [uno])
	var vida_casa := casa.vida
	sim.ordenar(Orden.lanzar(0, [uno.id], Granadas.FRAGMENTACION, casa.centro()))
	_segundos(sim, 3.0)
	for unidad in dentro:
		verificar(unidad.datos.vida - unidad.vida > 45.0, "alcanza a los de adentro: %.0f" % (unidad.datos.vida - unidad.vida))
	verificar(casa.vida > vida_casa * 0.8, "la casa apenas se daña")
	verificar(not Granadas.alcanza(sim, uno, Granadas.FRAGMENTACION, Vector2(46, 20)), "por encima de una casa no pasa")


func prueba_alto_el_fuego_hasta_que_se_les_mande_pelear() -> void:
	var sim := _campo()
	var uno := sim.crear_unidad(_duro(FUSILERO), 0, Vector2(30, 20))
	var rival := sim.crear_unidad(_duro(FUSILERO), 1, Vector2(48, 20))
	_callar(sim, [uno])
	verificar_igual(_cuenta(sim, 6.0, Simulacion.Evento.DISPARO, uno.id), 0, "no dispara ni aunque le tiren")
	sim.ordenar(Orden.mover(0, [uno.id], Vector2(30, 24)))
	verificar_igual(_cuenta(sim, 5.0, Simulacion.Evento.DISPARO, uno.id), 0, "mover no lo cambia")
	sim.ordenar(Orden.atacar(0, [uno.id], rival.id))
	verificar(_cuenta(sim, 5.0, Simulacion.Evento.DISPARO, uno.id) > 0, "atacar sí: la orden gana")
	verificar(not uno.sin_fuego, "y queda levantado")
	_callar(sim, [uno])
	verificar_igual(_cuenta(sim, 5.0, Simulacion.Evento.DISPARO, uno.id), 0, "callarlo corta el ataque")
	verificar(uno.tarea == null, "y ya no lo persigue")
	sim.ordenar(Orden.alto_el_fuego(0, [uno.id], false))
	verificar(_cuenta(sim, 5.0, Simulacion.Evento.DISPARO, uno.id) > 0, "fuego libre")


func prueba_una_emboscada_en_casa_no_se_delata() -> void:
	var sim := _campo(true)
	var uno := sim.crear_unidad(FUSILERO, 0, Vector2(35, 20))
	sim.ordenar(Orden.entrar(0, [uno.id], sim.casas[0].id))
	_callar(sim, [uno])
	_segundos(sim, 4.0)
	verificar(uno.dentro != 0 and uno.sin_fuego, "entra callado")
	var rival := sim.crear_unidad(FUSILERO, 1, Vector2(20, 20))
	verificar_igual(_cuenta(sim, 6.0, Simulacion.Evento.DISPARO), 0, "nadie dispara")
	verificar(not sim.es_visible(uno) and sim.es_visible(rival), "él los ve y no lo ven")


func prueba_un_vehiculo_da_el_frente_a_donde_le_dicen() -> void:
	var sim := _campo()
	var tanque := sim.crear_unidad(_duro(BLINDADO), 0, Vector2(30, 20))
	sim.ordenar(Orden.orientar(0, [tanque.id], Vector2(0, 1)))
	_segundos(sim, 4.0)
	verificar(tanque.mirando.dot(Vector2(0, 1)) > 0.99, "gira: %s" % tanque.mirando)
	sim.crear_unidad(_duro(FUSILERO), 1, Vector2(48, 20))
	_segundos(sim, 4.0)
	verificar(tanque.objetivo != 0 and tanque.mirando.dot(Vector2(0, 1)) > 0.99, "tira de lado sin dar la vuelta")
	sim.ordenar(Orden.mover(0, [tanque.id], Vector2(30, 30)))
	sim.ordenar(Orden.orientar(0, [tanque.id], Vector2(-1, 0)))
	_segundos(sim, 12.0)
	verificar(tanque.tarea == null and tanque.mirando.dot(Vector2(-1, 0)) > 0.99, "o al llegar: %s" % tanque.mirando)
	sim.ordenar(Orden.alto(0, [tanque.id]))
	_segundos(sim, 4.0)
	verificar(tanque.mirando.x > 0.8, "Alto lo olvida y vuelve a encarar al que le tira")


func prueba_un_soldado_se_cubre_del_lado_que_cuida() -> void:
	for hacia: Vector2 in [Vector2(1, 0), Vector2(-1, 0)]:
		var sim := _campo(false, "#")
		# Pegado al muro por el oeste.
		var uno := sim.crear_unidad(FUSILERO, 0, Vector2(39.5, 7.5))
		sim.ordenar(Orden.orientar(0, [uno.id], hacia))
		_segundos(sim, 6.0)
		verificar(uno.mirando.dot(hacia) > 0.99, "queda viendo a %s" % hacia)
		var lado := MapaSim.LADOS.find(Vector2i(hacia))
		verificar(sim.mapa.cobertura(Vector2i(uno.posicion.floor()), lado) == MapaSim.Cobertura.ALTA,
			"y tiene el muro de ese lado: %s" % uno.posicion)


func prueba_en_una_casa_pasa_a_la_ventana_de_ese_lado() -> void:
	var sim := _campo(true)
	var uno := sim.crear_unidad(FUSILERO, 0, Vector2(35, 20))
	sim.ordenar(Orden.entrar(0, [uno.id], sim.casas[0].id))
	_segundos(sim, 4.0)
	for hacia: Vector2 in [Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0)]:
		sim.ordenar(Orden.orientar(0, [uno.id], hacia))
		_segundos(sim, 0.5)
		verificar(sim.casas[0].hacia_afuera(uno.posicion).dot(hacia) > 0.9, "ventana hacia %s" % hacia)


func prueba_se_guarda_a_medio_vuelo_y_sigue_igual() -> void:
	var sim := _campo(false, "+", 5)
	var todos: Array[Unidad] = []
	for i in 6:
		todos.append(sim.crear_unidad(FUSILERO if i % 3 else INGENIERO, i % 2, Vector2(32 if i % 2 == 0 else 48, 12 + i * 3)))
	sim.granadas.soltar(sim, Vector2(40, 15), 5.0, 6.0)
	_callar(sim, [todos[2]])
	sim.ordenar(Orden.orientar(0, [todos[4].id], Vector2(0, 1)))
	sim.ordenar(Orden.lanzar(0, [todos[0].id, todos[4].id], Granadas.FRAGMENTACION, Vector2(46, 20)))
	sim.ordenar(Orden.lanzar(1, [todos[1].id, todos[5].id], Granadas.HUMO, Vector2(20, 20)))
	_segundos(sim, 0.4)
	var mapa := _campo(false, "+").mapa
	var copia := EstadoPartida.restaurar(EstadoPartida.guardar(sim), mapa)
	verificar(not copia.combate._en_vuelo.is_empty() and copia.humos.size() == 1, "va una en el aire y hay humo")
	verificar_igual(copia.mapa.humos, sim.mapa.humos, "el mapa restaurado también lo tapa")
	for i in 30:
		_segundos(sim, 1.0)
		_segundos(copia, 1.0)
		if copia.huella() != sim.huella():
			verificar(false, "se separan a los %d s" % (i + 1))
			return
	verificar(true, "treinta segundos idénticos")


func prueba_ordenes_absurdas_no_rompen_nada() -> void:
	var sim := _campo()
	var uno := sim.crear_unidad(FUSILERO, 0, Vector2(30, 20))
	var tanque := sim.crear_unidad(BLINDADO, 0, Vector2(20, 20))
	sim.ordenar(Orden.lanzar(0, [uno.id], 7, Vector2(35, 20)))
	sim.ordenar(Orden.lanzar(0, [tanque.id], Granadas.HUMO, Vector2(35, 20)))
	sim.ordenar(Orden.lanzar(1, [uno.id], Granadas.HUMO, Vector2(35, 20)))
	sim.ordenar(Orden.orientar(0, [uno.id, 99], Vector2.ZERO))
	verificar_igual(_cuenta(sim, 2.0, Simulacion.Evento.LANZA), 0, "nadie lanza nada")
	sim.ordenar(Orden.lanzar(0, [uno.id], Granadas.HUMO, Vector2(-50, 900)))
	_segundos(sim, 20.0)
	verificar(uno.tarea == null, "no se queda intentándolo")


## Con los dos Puestos de Mando, para que el comandante tenga con qué decidir.
func _con_comandante(dificultad: DatosDificultad) -> Array:
	var sim := _campo()
	var facciones: Array[DatosFaccion] = [load("res://datos/facciones/guardia_litoral.tres"), load("res://datos/facciones/mando_interior.tres")]
	sim.crear_edificio(facciones[0].puesto, 0, Vector2i(1, 1))
	sim.crear_edificio(facciones[1].puesto, 1, Vector2i(70, 30))
	for bando in 2:
		sim.construibles[bando] = facciones[bando].edificios
	return [sim, Comandante.new(1, sim.mapa, 3, facciones[1], dificultad)]


func prueba_el_rival_lanza_granadas_solo_si_su_dificultad_lo_hace() -> void:
	for cual: String in ["facil", "normal"]:
		var partida := _con_comandante(load("res://datos/dificultades/%s.tres" % cual))
		var sim: Simulacion = partida[0]
		for i in 2:
			var suyo := sim.crear_unidad(_duro(FUSILERO), 1, Vector2(40, 18 + i * 3))
			sim.ordenar(Orden.mantener(1, [suyo.id]))
			var mio := sim.crear_unidad(_duro(FUSILERO), 0, Vector2(26, 19 + i))
			sim.ordenar(Orden.mantener(0, [mio.id]))
		var cuenta := 0
		for i in 12 * TPS:
			partida[1].avanzar(sim)
			sim.avanzar()
			for evento in sim.eventos:
				cuenta += int(evento.tipo == Simulacion.Evento.LANZA and not evento.humo and evento.bando == 1)
		verificar_igual(cuenta > 0, cual == "normal", "%s: lanzó %d" % [cual, cuenta])


func prueba_el_rival_tapa_con_humo_al_que_esta_clavado() -> void:
	var partida := _con_comandante(load("res://datos/dificultades/normal.tres"))
	var sim: Simulacion = partida[0]
	var suyo := sim.crear_unidad(_duro(FUSILERO), 1, Vector2(50, 20))
	sim.ordenar(Orden.mantener(1, [suyo.id]))
	for i in 5:
		var mio := sim.crear_unidad(_duro(AMETRALLADOR), 0, Vector2(26, 15 + i * 2))
		sim.ordenar(Orden.mantener(0, [mio.id]))
	for i in 12 * TPS:
		partida[1].avanzar(sim)
		sim.avanzar()
		if not sim.humos.is_empty():
			break
	verificar(not sim.humos.is_empty(), "lanza humo")
	verificar(not sim.humos.is_empty() and sim.humos[0].lugar.x < suyo.posicion.x, "por delante de él")
