extends Caso
## Registrar una zona casa por casa: DISENO.md, "Patrullar una zona".

const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const MEDICO := preload("res://datos/unidades/medico.tres")
const BLINDADO := preload("res://datos/unidades/blindado.tres")
const MORTERO := preload("res://datos/unidades/morterista.tres")
const CIUDADES: Array[DatosMapa] = [preload("res://datos/mapas/paso_de_varn.tres"),
	preload("res://datos/mapas/puerto_coral.tres")]
const CASAS: Array[Rect2i] = [Rect2i(34, 18, 6, 6), Rect2i(48, 18, 6, 6), Rect2i(41, 32, 6, 6)]
const CENTRO := Vector2(44, 28)


## 90 x 60 con esas casas alrededor de una plaza.
func _campo(casas := CASAS, semilla := 1) -> Simulacion:
	var datos := DatosMapa.new()
	for y in 60:
		var fila := ""
		for x in 90:
			fila += "B" if casas.any(func(c: Rect2i) -> bool: return c.has_point(Vector2i(x, y))) else "."
		datos.filas.append(fila)
	return Simulacion.new(MapaSim.desde_datos(datos), semilla)


func _grupo(sim: Simulacion, cuantos: int, lugar := Vector2(20.5, 24.5), tipo: DatosUnidad = FUSILERO) -> PackedInt32Array:
	var ids: PackedInt32Array = []
	for i in cuantos:
		ids.append(sim.crear_unidad(tipo, 0, lugar + Vector2(-(i / 4) * 1.5, (i % 4) * 1.5)).id)
	return ids


func _segundos(sim: Simulacion, cuantos: float) -> void:
	for i in roundi(cuantos * Simulacion.TICKS_POR_SEGUNDO):
		sim.avanzar()


## Avanza hasta que registren toda la zona. Devuelve las casas a las que entraron, o null.
func _hasta_limpiar(sim: Simulacion, segundos: float) -> Variant:
	var limpias := {}
	for i in roundi(segundos * Simulacion.TICKS_POR_SEGUNDO):
		sim.avanzar()
		for evento in sim.eventos:
			if evento.tipo == Simulacion.Evento.CASA_LIMPIA:
				limpias[evento.casa] = true
			elif evento.tipo == Simulacion.Evento.ZONA_LIMPIA:
				verificar_igual(evento.casas, limpias.size(), "el aviso cuenta las casas de verdad registradas")
				return limpias
	return null


func prueba_registran_todas_las_casas_unos_entran_y_otros_cubren() -> void:
	var sim := _campo()
	var ids := _grupo(sim, 4)
	sim.ordenar(Orden.patrullar(0, ids, CENTRO, 25.0))
	var cubiertas := {}
	var limpias := {}
	for i in 120 * 20:
		sim.avanzar()
		for casa in sim.casas:
			var dentro := Guarnicion.ocupantes(sim, casa)
			if dentro.is_empty():
				continue
			verificar(dentro.size() <= 2, "nunca entran todos")
			var fuera := sim.unidades.filter(func(u: Unidad) -> bool:
				return u.dentro == 0 and casa.fachada(u.posicion).distance_to(u.posicion) <= 6.0)
			if fuera.size() == 2 and fuera[0].posicion.distance_to(fuera[1].posicion) > 6.0:
				cubiertas[casa.id] = true
		for evento in sim.eventos:
			if evento.tipo == Simulacion.Evento.CASA_LIMPIA:
				limpias[evento.casa] = true
		if limpias.size() == 3:
			break
	verificar_igual(limpias.size(), 3, "casas registradas")
	verificar_igual(cubiertas.size(), 3, "en todas, los otros dos cubrían desde lados distintos")
	_segundos(sim, 60.0)
	verificar(sim.patrullas.size() == 1 and sim.patrullas[0].vueltas >= 1, "y siguen patrullando")


func prueba_varios_equipos_se_reparten_las_casas() -> void:
	var sim := _campo()
	sim.ordenar(Orden.patrullar(0, _grupo(sim, 12), CENTRO, 25.0))
	_segundos(sim, 1.0)
	var paradas := {}
	for equipo: Dictionary in sim.patrullas[0].equipos.values():
		paradas[equipo.parada] = true
	verificar_igual(sim.patrullas[0].equipos.size(), 3, "equipos de doce soldados")
	verificar_igual(paradas.size(), 3, "cada uno con su casa")


func prueba_sacan_a_quien_se_escondio() -> void:
	for semilla: int in [1, 2, 3]:
		var sim := _campo(CASAS, semilla)
		var ids := _grupo(sim, 8)
		var enemigos: PackedInt32Array = [
			sim.crear_unidad(FUSILERO, 1, Vector2(56.5, 20.5)).id, sim.crear_unidad(FUSILERO, 1, Vector2(56.5, 22.5)).id]
		sim.ordenar(Orden.entrar(1, enemigos, sim.casa_en(Vector2(51, 21)).id))
		_segundos(sim, 6.0)
		sim.ordenar(Orden.patrullar(0, ids, CENTRO, 25.0))
		var limpias: Variant = _hasta_limpiar(sim, 240.0)
		verificar(limpias != null and limpias.size() == 3, "semilla %d: zona limpia" % semilla)
		verificar(not sim.unidades.any(func(u: Unidad) -> bool: return u.bando == 1), "semilla %d: sin enemigos" % semilla)


func prueba_cualquier_orden_la_cancela_en_el_mismo_tick() -> void:
	# En cada etapa: de camino, cubriendo, entrando y adentro.
	for espera: float in [0.5, 6.0, 9.0, 11.0, 13.0, 16.0]:
		for cual in 3:
			var sim := _campo()
			var ids := _grupo(sim, 4)
			sim.ordenar(Orden.patrullar(0, ids, CENTRO, 25.0))
			_segundos(sim, espera)
			var lejos := Vector2(80.5, 50.5)
			sim.ordenar([Orden.mover(0, ids, lejos), Orden.alto(0, ids), Orden.mantener(0, ids)][cual])
			sim.avanzar()
			for id in ids:
				var unidad := sim.unidad(id)
				verificar_igual(unidad.patrulla, 0, "a los %s s ya no patrulla" % espera)
				verificar((unidad.tarea != null) == (cual == 0), "y solo tiene la orden nueva")
				if unidad.tarea:
					verificar(unidad.tarea.destino.distance_to(lejos) < 4.0, "que es la del jugador")
			_segundos(sim, 2.0)
			verificar(sim.patrullas.is_empty(), "la patrulla se disuelve")


func prueba_encadenada_empieza_al_llegar() -> void:
	var sim := _campo()
	var ids := _grupo(sim, 4)
	sim.ordenar(Orden.mover(0, ids, Vector2(20.5, 44.5)))
	sim.ordenar(Orden.patrullar(0, ids, CENTRO, 25.0, true))
	_segundos(sim, 1.0)
	verificar_igual(sim.unidad(ids[0]).patrulla, 0, "primero camina")
	for i in 25 * Simulacion.TICKS_POR_SEGUNDO:
		if sim.unidad(ids[0]).patrulla:
			break
		sim.avanzar()
	verificar(sim.unidad(ids[0]).patrulla != 0, "y al llegar patrulla")
	verificar(_hasta_limpiar(sim, 120.0) != null, "la registran")


func prueba_quien_no_puede_no_va_y_sin_casas_recorren() -> void:
	var vacias: Array[Rect2i] = []
	var sim := _campo(vacias)
	var ids := _grupo(sim, 3)
	ids.append(sim.crear_unidad(MORTERO, 0, Vector2(18.5, 40.5)).id)
	sim.ordenar(Orden.patrullar(0, ids, CENTRO, 20.0))
	verificar(_hasta_limpiar(sim, 120.0) != null, "dan la vuelta a la zona")
	verificar_igual(sim.unidad(ids[3]).patrulla, 0, "el mortero se queda")
	verificar(sim.unidad(ids[3]).posicion.distance_to(Vector2(18.5, 40.5)) < 4.0, "en su lugar")
	# Un blindado con su médico no pueden entrar: recorren y no se quedan trabados.
	sim = _campo()
	ids = [sim.crear_unidad(BLINDADO, 0, Vector2(20.5, 28.5)).id, sim.crear_unidad(MEDICO, 0, Vector2(16.5, 28.5)).id]
	sim.ordenar(Orden.patrullar(0, ids, CENTRO, 25.0))
	_segundos(sim, 60.0)
	verificar(sim.patrullas[0].equipos.values().all(func(e: Dictionary) -> bool: return e.parada >= 0), "no intentan entrar")


func prueba_si_la_casa_se_cae_siguen_con_otra() -> void:
	var sim := _campo()
	var ids := _grupo(sim, 4)
	sim.ordenar(Orden.patrullar(0, ids, CENTRO, 25.0))
	_segundos(sim, 3.0)
	var parada: int = sim.patrullas[0].equipos.values()[0].parada
	sim.casa(parada).vida = 0.0
	var limpias: Variant = _hasta_limpiar(sim, 120.0)
	verificar(limpias != null and limpias.size() == 2 and not limpias.has(parada), "registran las dos en pie")


func prueba_no_se_quedan_sitiando_un_edificio() -> void:
	var sim := _campo()
	sim.crear_edificio(preload("res://datos/edificios/puesto_de_mando.tres"), 1, Vector2i(58, 27))
	sim.ordenar(Orden.patrullar(0, _grupo(sim, 4), CENTRO, 25.0))
	var limpias: Variant = _hasta_limpiar(sim, 90.0)
	verificar(limpias != null and limpias.size() == 3, "registran las tres con la base enemiga a la vista")


func prueba_guardar_a_media_patrulla_da_lo_mismo() -> void:
	for espera: float in [4.0, 11.0, 15.0]:
		var sim := _campo()
		sim.ordenar(Orden.patrullar(0, _grupo(sim, 8), CENTRO, 25.0))
		_segundos(sim, espera)
		var copia := EstadoPartida.restaurar(EstadoPartida.guardar(sim), sim.mapa)
		_segundos(sim, 40.0)
		_segundos(copia, 40.0)
		verificar_igual(copia.huella(), sim.huella(), "a los %s s: misma partida" % espera)


func prueba_nadie_se_atora_en_las_ciudades() -> void:
	for datos in CIUDADES:
		var sim := Simulacion.new(MapaSim.desde_datos(datos), 5)
		var mejor := sim.casas[0]
		for casa in sim.casas:
			if Patrullas.casas_de(sim, casa.centro(), 25.0).size() > Patrullas.casas_de(sim, mejor.centro(), 25.0).size():
				mejor = casa
		var ids: PackedInt32Array = []
		for i in 12:
			var unidad := sim.crear_unidad(FUSILERO, 0, sim.guarnicion.puerta(sim, mejor, sim.crear_unidad(FUSILERO, 0, sim.mapa.inicio_jugador)))
			if unidad:
				ids.append(unidad.id)
		sim.ordenar(Orden.patrullar(0, ids, mejor.centro(), 25.0))
		var limpias: Variant = _hasta_limpiar(sim, 150.0)
		verificar_igual(limpias.size() if limpias != null else -1,
			Patrullas.casas_de(sim, mejor.centro(), 25.0).size(), "%s: todas las casas" % datos.nombre)
