extends Caso
## Subir a un transporte, bajar, perderse con él, y la base avanzada.

const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const MORTERO := preload("res://datos/unidades/morterista.tres")
const OPERADOR := preload("res://datos/unidades/operador_dron.tres")
const BLINDADO := preload("res://datos/unidades/blindado.tres")
const TRANSPORTE := preload("res://datos/unidades/transporte.tres")
const PUESTO := preload("res://datos/edificios/puesto_de_mando.tres")
const CUARTEL := preload("res://datos/edificios/cuartel.tres")
const AVANZADA := preload("res://datos/edificios/base_avanzada.tres")
const LITORAL := preload("res://datos/facciones/guardia_litoral.tres")
const INTERIOR := preload("res://datos/facciones/mando_interior.tres")
const CIUDADES := ["res://datos/mapas/paso_de_varn.tres", "res://datos/mapas/puerto_coral.tres"]


func _campo(ancho := 120, alto := 40) -> Simulacion:
	var datos := DatosMapa.new()
	for y in alto:
		datos.filas.append(".".repeat(ancho))
	return Simulacion.new(MapaSim.desde_datos(datos), 1)


func _segundos(sim: Simulacion, cuantos: float) -> void:
	for i in roundi(cuantos * Simulacion.TICKS_POR_SEGUNDO):
		sim.avanzar()


func _soldados(sim: Simulacion, cuantos: int, cerca: Vector2, datos: DatosUnidad = FUSILERO, bando := 0) -> PackedInt32Array:
	var ids: PackedInt32Array = []
	for i in cuantos:
		ids.append(sim.crear_unidad(datos, bando, cerca + Vector2(i % 4, i / 4)).id)
	return ids


## Un transporte con tantos fusileros ya dentro.
func _cargado(sim: Simulacion, cuantos: int, donde := Vector2(20.5, 20.5), bando := 0) -> Unidad:
	var vehiculo := sim.crear_unidad(TRANSPORTE, bando, donde)
	sim.ordenar(Orden.subir(bando, _soldados(sim, cuantos, donde + Vector2(4, 0), FUSILERO, bando), vehiculo.id))
	_segundos(sim, 8.0)
	verificar_igual(Transporte.pasajeros(sim, vehiculo).size(), cuantos, "todos arriba")
	return vehiculo


func prueba_suben_hasta_llenarlo_y_los_demas_esperan_junto() -> void:
	var sim := _campo()
	var vehiculo := sim.crear_unidad(TRANSPORTE, 0, Vector2(30.5, 20.5))
	var ids := _soldados(sim, 9, Vector2(12, 18))
	ids.append(sim.crear_unidad(MORTERO, 0, Vector2(14, 24)).id)
	var otro := sim.crear_unidad(BLINDADO, 0, Vector2(12.5, 30.5))
	sim.ordenar(Orden.subir(0, ids + PackedInt32Array([otro.id, vehiculo.id]), vehiculo.id))
	_segundos(sim, 20.0)
	verificar_igual(Transporte.pasajeros(sim, vehiculo).size(), TRANSPORTE.plazas, "va lleno")
	verificar(otro.tarea == null and otro.posicion.distance_to(Vector2(12.5, 30.5)) < 1.0, "a un vehículo no le toca")
	verificar_igual(sim.tropas(0), 12, "los de a bordo siguen contando")
	for id in ids:
		var unidad := sim.unidad(id)
		if unidad:
			verificar(unidad.tarea == null and unidad.posicion.distance_to(vehiculo.posicion) < 8.0, "el %d espera junto" % id)


func prueba_van_con_el_y_bajan_donde_se_les_dice() -> void:
	var sim := _campo()
	var vehiculo := _cargado(sim, 8)
	sim.ordenar(Orden.mover(0, [vehiculo.id], Vector2(95.5, 20.5)))
	sim.ordenar(Orden.bajar(0, [vehiculo.id], true))
	_segundos(sim, 6.0)
	verificar_igual(sim.a_bordo.size(), 8, "nadie baja en el camino")
	_segundos(sim, 18.0)
	verificar_igual(sim.a_bordo.size(), 0, "bajaron todos")
	verificar_igual(sim.unidades.size(), 9, "y están en el campo")
	var lugares: Array[Vector2] = []
	for unidad in sim.unidades:
		verificar(unidad.tarea == null, "la unidad %d terminó" % unidad.id)
		verificar(unidad.posicion.distance_to(Vector2(95.5, 20.5)) < 10.0, "la %d está donde bajó" % unidad.id)
		for otro in lugares:
			verificar(otro.distance_to(unidad.posicion) > 0.5, "nadie queda encimado")
		lugares.append(unidad.posicion)
	# Y vuelven a obedecer.
	var suyo := sim.unidades.filter(func(u: Unidad) -> bool: return not u.datos.es_vehiculo)[0] as Unidad
	sim.ordenar(Orden.mover(0, [suyo.id], Vector2(80.5, 10.5)))
	_segundos(sim, 8.0)
	verificar(suyo.posicion.distance_to(Vector2(80.5, 10.5)) < 1.0, "obedece al bajar")


func prueba_se_pierden_con_el() -> void:
	var sim := _campo()
	var vehiculo := _cargado(sim, 5)
	vehiculo.vida = 0.0
	sim.retirar_bajas()
	verificar_igual(sim.a_bordo.size(), 0, "no queda nadie a bordo")
	verificar_igual(sim.heridos.size(), 0, "ni heridos")
	verificar_igual(sim.bajas[0], 6, "el vehículo y los cinco")
	var suya: Array = sim.eventos.filter(func(e: Dictionary) -> bool:
		return e.tipo == Simulacion.Evento.BAJA and e.vehiculo)
	verificar_igual(suya[0].pasajeros, 5, "y se avisa cuántos iban")


func prueba_a_bordo_no_ven_no_disparan_y_nadie_les_tira() -> void:
	var sim := _campo()
	var vehiculo := _cargado(sim, 4)
	var antes := Transporte.pasajeros(sim, vehiculo).map(func(u: Unidad) -> float: return u.vida)
	vehiculo.datos = vehiculo.datos.duplicate()
	vehiculo.datos.arma = load("res://datos/armas/sin_arma.tres")
	var rival := sim.crear_unidad(FUSILERO, 1, Vector2(35.5, 20.5))
	_segundos(sim, 5.0)
	verificar_igual(rival.vida, FUSILERO.vida, "nadie le dispara")
	verificar(vehiculo.vida < TRANSPORTE.vida, "él sí tira al transporte")
	verificar_igual(Transporte.pasajeros(sim, vehiculo).map(func(u: Unidad) -> float: return u.vida), antes, "y los de adentro no se enteran")


func prueba_alcanzan_a_uno_que_se_mueve_y_se_rinden_si_no_hay_paso() -> void:
	var sim := _campo()
	var vehiculo := sim.crear_unidad(TRANSPORTE, 0, Vector2(30.5, 20.5))
	var ids := _soldados(sim, 3, Vector2(12, 19))
	sim.ordenar(Orden.subir(0, ids, vehiculo.id))
	sim.ordenar(Orden.mover(0, [vehiculo.id], Vector2(60.5, 30.5)))
	_segundos(sim, 25.0)
	verificar_igual(sim.a_bordo.size(), 3, "lo siguieron hasta donde se detuvo")
	var datos := DatosMapa.new()
	for y in 40:
		datos.filas.append(".".repeat(38) + "~~~~" + ".".repeat(38))
	var partido := Simulacion.new(MapaSim.desde_datos(datos), 1)
	var lejano := partido.crear_unidad(TRANSPORTE, 0, Vector2(60.5, 20.5))
	var solo := partido.unidad(_soldados(partido, 1, Vector2(20.5, 20.5))[0])
	partido.ordenar(Orden.subir(0, [solo.id], lejano.id))
	_segundos(partido, 20.0)
	verificar(solo.tarea == null and solo.transporte == 0, "con el río en medio, deja de intentarlo")


func prueba_una_orden_nueva_gana() -> void:
	var sim := _campo()
	var vehiculo := sim.crear_unidad(TRANSPORTE, 0, Vector2(50.5, 20.5))
	var ids := _soldados(sim, 4, Vector2(12, 19))
	sim.ordenar(Orden.subir(0, ids, vehiculo.id))
	_segundos(sim, 1.0)
	sim.ordenar(Orden.mover(0, ids, Vector2(12.5, 34.5)))
	_segundos(sim, 8.0)
	verificar_igual(sim.a_bordo.size(), 0, "ya no suben")
	verificar(sim.unidad(ids[0]).posicion.distance_to(Vector2(12.5, 34.5)) < 3.0, "van a donde se les dijo")
	sim.ordenar(Orden.subir(0, ids, vehiculo.id))
	_segundos(sim, 20.0)
	sim.ordenar(Orden.bajar(0, [vehiculo.id]))
	_segundos(sim, 0.5)
	sim.ordenar(Orden.mover(0, [vehiculo.id], Vector2(90.5, 20.5)))
	_segundos(sim, 10.0)
	var dentro := sim.a_bordo.size()
	verificar(dentro > 0 and dentro < 4, "a media bajada, se va con los que quedan (%d)" % dentro)
	verificar(vehiculo.posicion.distance_to(Vector2(90.5, 20.5)) < 2.0, "y llega")


func prueba_no_se_sube_al_del_rival_ni_a_un_blindado() -> void:
	var sim := _campo()
	var ajeno := sim.crear_unidad(TRANSPORTE, 1, Vector2(100.5, 20.5))
	var blindado := sim.crear_unidad(BLINDADO, 0, Vector2(20.5, 20.5))
	var ids := _soldados(sim, 2, Vector2(12, 19))
	for cual in [ajeno, blindado]:
		sim.ordenar(Orden.subir(0, ids, cual.id))
		_segundos(sim, 0.2)
		verificar(sim.unidad(ids[0]).tarea == null, "no hay orden que cumplir")


func prueba_el_operador_que_sube_suelta_su_dron() -> void:
	var sim := _campo()
	var vehiculo := sim.crear_unidad(TRANSPORTE, 0, Vector2(20.5, 20.5))
	var ids := _soldados(sim, 1, Vector2(26.5, 20.5), OPERADOR)
	var operador := sim.unidad(ids[0])
	sim.ordenar(Orden.dron(0, ids, Vector2(60, 20)))
	_segundos(sim, 1.0)
	verificar_igual(sim.drones.size(), 1, "vuela")
	sim.ordenar(Orden.subir(0, ids, vehiculo.id))
	_segundos(sim, 4.0)
	verificar_igual(sim.drones.size(), 0, "el dron cae")
	sim.ordenar(Orden.bajar(0, [vehiculo.id]))
	_segundos(sim, 3.0)
	verificar_igual(operador.dron, 0, "baja sin dron")
	verificar(not Vuelo.disponible(sim, operador), "y debe armar otro")


func prueba_junto_a_una_pared_bajan_por_donde_se_puede() -> void:
	var datos := DatosMapa.new()
	for y in 30:
		# Un callejón de tres metros, cerrado por un lado.
		datos.filas.append(".".repeat(40) if y < 12 or y > 16 else
			"#".repeat(20) + ".".repeat(20) if y in [12, 16] else "#" + ".".repeat(39))
	var sim := Simulacion.new(MapaSim.desde_datos(datos), 1)
	var vehiculo := _cargado(sim, 8, Vector2(28.5, 14.5))
	sim.ordenar(Orden.mover(0, [vehiculo.id], Vector2(4.5, 14.5)))
	sim.ordenar(Orden.bajar(0, [vehiculo.id], true))
	_segundos(sim, 25.0)
	verificar(vehiculo.posicion.x < 8.0, "entró al callejón")
	verificar_igual(sim.a_bordo.size(), 0, "bajan todos")
	for unidad in sim.unidades:
		verificar(sim.rutas.cabe(unidad.posicion), "la %d pisa suelo libre" % unidad.id)
		verificar(unidad.tarea == null, "la %d no sigue buscando sitio" % unidad.id)


func prueba_guardar_con_gente_a_bordo() -> void:
	var sim := _campo()
	var vehiculo := _cargado(sim, 5)
	sim.ordenar(Orden.mover(0, [vehiculo.id], Vector2(60.5, 20.5)))
	sim.ordenar(Orden.bajar(0, [vehiculo.id], true))
	_segundos(sim, 6.5)
	var datos := DatosMapa.new()
	for y in 40:
		datos.filas.append(".".repeat(120))
	var copia := EstadoPartida.restaurar(EstadoPartida.guardar(sim), MapaSim.desde_datos(datos))
	verificar_igual(copia.a_bordo.size(), sim.a_bordo.size(), "los mismos a bordo")
	verificar_igual(copia.huella(), sim.huella(), "la misma huella")
	for i in 200:
		sim.avanzar()
		copia.avanzar()
	verificar_igual(copia.huella(), sim.huella(), "y sigue igual")
	verificar_igual(copia.a_bordo.size(), 0, "bajan")


func _con_punto(de_bando: int) -> Simulacion:
	var sim := _campo(120, 60)
	sim.crear_edificio(PUESTO, 0, Vector2i(5, 28))
	sim.crear_edificio(PUESTO, 1, Vector2i(110, 28))
	var punto := PuntoSuministro.new()
	punto.lugar = Vector2(60, 30)
	punto.bando = de_bando
	punto.dominio = 1.0 if de_bando == 0 else -1.0
	sim.economia.puntos.append(punto)
	sim.construibles = [LITORAL.edificios, INTERIOR.edificios]
	sim.economia.suministros.assign([1000, 1000])
	return sim


func prueba_la_base_avanzada_va_junto_a_un_punto_propio_y_solo_una() -> void:
	var cual := LITORAL.edificios.find(AVANZADA)
	var sim := _con_punto(1)
	verificar_igual(sim.impedimento(AVANZADA, 0, Vector2i(64, 36)), Simulacion.Impedimento.SIN_PUNTO, "el punto es del rival")
	verificar_igual(sim.impedimento(AVANZADA, 0, Vector2i(14, 28)), Simulacion.Impedimento.SIN_PUNTO, "junto a la base no sirve")
	sim = _con_punto(0)
	verificar_igual(sim.impedimento(CUARTEL, 0, Vector2i(64, 40)), Simulacion.Impedimento.LEJOS, "un Cuartel ahí no se puede")
	verificar_igual(sim.impedimento(AVANZADA, 0, Vector2i(64, 38)), Simulacion.Impedimento.NINGUNO, "la base avanzada sí")
	verificar_igual(sim.impedimento(AVANZADA, 0, Vector2i(58, 28)), Simulacion.Impedimento.EN_PUNTO, "pero no encima de él")
	sim.ordenar(Orden.construir(0, cual, Vector2i(64, 38)))
	_segundos(sim, AVANZADA.duracion + 2.0)
	var base := sim.edificios[2]
	verificar(base.datos == AVANZADA and base.terminado(), "se levanta sola")
	verificar_igual(sim.impedimento(AVANZADA, 0, Vector2i(50, 36)), Simulacion.Impedimento.YA_HAY, "y solo una")
	verificar_igual(sim.impedimento(CUARTEL, 0, Vector2i(74, 40)), Simulacion.Impedimento.NINGUNO, "a su lado ya se construye")
	sim.economia.suministros[0] = 1000
	sim.ordenar(Orden.reclutar(0, base.id, base.datos.recluta.size()))
	_segundos(sim, 17.0)
	verificar(sim.unidades.size() == 4 and sim.unidades[0].posicion.distance_to(base.centro()) < 8.0, "y recluta ahí mismo")
	sim.ordenar(Orden.mover(0, sim.unidades.map(func(u: Unidad) -> int: return u.id), Vector2(20.5, 20.5)))
	_segundos(sim, 15.0)
	base.vida = 0.0
	sim.anotar({tipo = Simulacion.Evento.DERRUMBE, id = base.id})
	sim._retirar_ruinas()
	verificar_igual(sim.impedimento(AVANZADA, 0, Vector2i(64, 38)), Simulacion.Impedimento.NINGUNO, "si cae, se puede otra")
	verificar(sim.desenlace.is_empty(), "y no se pierde la partida")


## Entre dos comandantes, en las dos ciudades, alguien los usa y nadie queda olvidado dentro.
func prueba_los_comandantes_los_usan() -> void:
	var usos: Array[Dictionary] = []
	usos.resize(8)
	var grupo := WorkerThreadPool.add_group_task(func(k: int) -> void: usos[k] = _partida(k), usos.size())
	WorkerThreadPool.wait_for_group_task_completion(grupo)
	var suma := {suben = 0, bajan = 0, perdidos = 0, bases = 0, olvidados = 0}
	for uso in usos:
		for dato: String in suma:
			suma[dato] += uso[dato]
	print("         en 8 partidas: suben %d, bajan %d, se pierden %d, bases avanzadas %d" % [
		suma.suben, suma.bajan, suma.perdidos, suma.bases])
	verificar(suma.suben > 0 and suma.bajan > 0, "suben y bajan")
	verificar(suma.bases > 0, "levantan bases avanzadas")
	verificar_igual(suma.olvidados, 0, "nadie pasa más de dos minutos a bordo")


func _partida(k: int) -> Dictionary:
	var datos: DatosMapa = load(CIUDADES[k % 2])
	var mapa := MapaSim.desde_datos(datos)
	var sim := Simulacion.new(mapa, k + 1)
	sim.crear_edificio(LITORAL.puesto, 0, mapa.puesto_jugador)
	sim.crear_edificio(INTERIOR.puesto, 1, mapa.puesto_enemigo)
	sim.construibles = [LITORAL.edificios, INTERIOR.edificios]
	for lugar in datos.puntos_suministro:
		var punto := PuntoSuministro.new()
		punto.lugar = lugar
		sim.economia.puntos.append(punto)
	for i in 8:
		sim.crear_unidad(LITORAL.puesto.recluta[0], 0, Vector2(mapa.inicio_jugador) + Vector2(i, 0))
		sim.crear_unidad(INTERIOR.puesto.recluta[0], 1, Vector2(mapa.inicio_enemigo) - Vector2(i, 0))
	var mandos := [Comandante.new(0, mapa, k + 50, LITORAL), Comandante.new(1, mapa, k + 90, INTERIOR)]
	var uso := {suben = 0, bajan = 0, perdidos = 0, bases = 0, olvidados = 0}
	var desde: Dictionary[int, int] = {}
	while sim.desenlace.is_empty() and sim.tick < 30 * 60 * Simulacion.TICKS_POR_SEGUNDO:
		for mando: Comandante in mandos:
			mando.avanzar(sim)
		sim.avanzar()
		for evento in sim.eventos:
			if evento.tipo == Simulacion.Evento.SUBE:
				uso.suben += 1
				desde[evento.id] = sim.tick
			elif evento.tipo == Simulacion.Evento.BAJA and evento.pasajeros:
				uso.perdidos += evento.pasajeros
		if sim.tick % 100 == 0:
			for pasajero in sim.a_bordo:
				uso.olvidados += int(sim.tick - desde[pasajero.id] > 120 * Simulacion.TICKS_POR_SEGUNDO)
	uso.bajan = uso.suben - uso.perdidos - sim.a_bordo.size()
	uso.bases = sim.edificios.filter(func(e: Edificio) -> bool: return e.datos.avanzada).size()
	return uso


## Viajes con tropa por las calles de las dos ciudades: llegan, bajan todos y nadie se atora.
func prueba_viajes_por_las_ciudades_sin_atascos() -> void:
	var fallas: Array[String] = []
	fallas.resize(24)
	var ciudades: Array = CIUDADES.map(func(c: String) -> DatosMapa: return load(c))
	var grupo := WorkerThreadPool.add_group_task(func(k: int) -> void:
		fallas[k] = _viaje(ciudades[k % 2], k), fallas.size())
	WorkerThreadPool.wait_for_group_task_completion(grupo)
	for k in fallas.size():
		verificar(fallas[k].is_empty(), "viaje %d: %s" % [k, fallas[k]])


func _viaje(datos: DatosMapa, k: int) -> String:
	var mapa := MapaSim.desde_datos(datos)
	var sim := Simulacion.new(mapa, k + 1)
	var azar := RandomNumberGenerator.new()
	azar.seed = k + 7
	var vehiculo := sim.crear_unidad(TRANSPORTE, 0, Vector2(mapa.inicio_jugador))
	var ids := _soldados(sim, 8, Vector2(mapa.inicio_jugador) + Vector2(3, 0))
	sim.ordenar(Orden.subir(0, ids, vehiculo.id))
	_segundos(sim, 15.0)
	if sim.a_bordo.size() != 8:
		return "subieron %d de 8" % sim.a_bordo.size()
	for tramo in 3:
		var meta := sim.destino_posible(vehiculo.id, Vector2(azar.randf_range(8, mapa.ancho - 8), azar.randf_range(8, mapa.alto - 8)))
		sim.ordenar(Orden.mover(0, [vehiculo.id], meta))
		sim.ordenar(Orden.bajar(0, [vehiculo.id], true))
		var limite := sim.tick + 120 * Simulacion.TICKS_POR_SEGUNDO
		sim.avanzar()
		while sim.tick < limite and sim.unidades.any(func(u: Unidad) -> bool: return u.tarea != null):
			sim.avanzar()
		if vehiculo.tarea != null or vehiculo.posicion.distance_to(meta) > 3.0:
			return "el transporte se quedó a %.1f m" % vehiculo.posicion.distance_to(meta)
		if not sim.a_bordo.is_empty():
			return "quedaron %d a bordo" % sim.a_bordo.size()
		for unidad in sim.unidades:
			if unidad.tarea != null:
				return "el soldado %d no termina" % unidad.id
		sim.ordenar(Orden.subir(0, ids, vehiculo.id))
		_segundos(sim, 20.0)
		if sim.a_bordo.size() != 8:
			return "tramo %d: volvieron a subir %d de 8" % [tramo, sim.a_bordo.size()]
	return ""


func prueba_van_encima_del_tanque_y_saltan_si_les_tiran() -> void:
	const TANQUE := preload("res://datos/unidades/tanque.tres")
	var sim := _campo()
	var tanque := sim.crear_unidad(TANQUE, 0, Vector2(20.5, 20.5))
	verificar(Transporte.lleva_tropa(TANQUE) and not Transporte.es_transporte(TANQUE), "lleva gente, pero no es un transporte")
	verificar(Patrullas.puede(TANQUE), "sigue pudiendo patrullar")
	sim.ordenar(Orden.subir(0, _soldados(sim, 5, Vector2(25, 20)), tanque.id))
	_segundos(sim, 8.0)
	verificar_igual(Transporte.pasajeros(sim, tanque).size(), 4, "caben cuatro")
	sim.ordenar(Orden.mover(0, [tanque.id], Vector2(100.5, 20.5)))
	_segundos(sim, 6.0)
	verificar_igual(sim.a_bordo.size(), 4, "viajan con él")
	tanque.bajo_fuego_en = sim.tick
	_segundos(sim, 1.0)
	verificar_igual(sim.a_bordo.size(), 0, "le tiran y saltan todos")
	verificar(tanque.tarea != null and tanque.camina(), "sin que el tanque deje de avanzar")
	_segundos(sim, 25.0)
	verificar(tanque.posicion.distance_to(Vector2(100.5, 20.5)) < 2.0, "y llega")
	var otro := sim.crear_unidad(TANQUE, 0, Vector2(20.5, 30.5))
	sim.ordenar(Orden.subir(0, _soldados(sim, 2, Vector2(24, 30)), otro.id))
	_segundos(sim, 6.0)
	sim.ordenar(Orden.bajar(0, [otro.id]))
	_segundos(sim, 2.0)
	verificar_igual(sim.a_bordo.size(), 0, "o bajan cuando se les dice")
