extends Caso
## El contrato de obediencia: DISENO.md, sección 7. Cada regla tiene su prueba.

const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const AMETRALLADOR := preload("res://datos/unidades/ametrallador.tres")
const ANTIBLINDAJE := preload("res://datos/unidades/antiblindaje.tres")


## Campo de 80 x 80. Muro bajo vertical en x = 40, filas 35 a 44, y otro
## horizontal en y = 34 que sale de su punta hacia la derecha: una "L".
func _campo(semilla := 1) -> Simulacion:
	var filas: PackedStringArray = []
	for y in 80:
		var fila := ".".repeat(80)
		if y == 34:
			fila = ".".repeat(40) + "++++++" + ".".repeat(34)
		elif y > 34 and y < 45:
			fila = ".".repeat(40) + "+" + ".".repeat(39)
		filas.append(fila)
	var datos := DatosMapa.new()
	datos.filas = filas
	return Simulacion.new(MapaSim.desde_datos(datos), semilla)


func _duro(datos: DatosUnidad, alcance := 0.0) -> DatosUnidad:
	var copia: DatosUnidad = datos.duplicate()
	copia.vida = 1000000.0
	if alcance > 0.0:
		copia.arma = copia.arma.duplicate()
		copia.arma.alcance = alcance
	return copia


func _segundos(sim: Simulacion, cuantos: float) -> void:
	for i in roundi(cuantos * Simulacion.TICKS_POR_SEGUNDO):
		sim.avanzar()


func prueba_reacciona_en_100_ms_haga_lo_que_haga() -> void:
	var estados := {
		"quieto": func(_s: Simulacion, _u: Unidad, _e: Unidad) -> void: pass,
		"caminando": func(s: Simulacion, u: Unidad, _e: Unidad) -> void:
			s.ordenar(Orden.mover(0, [u.id], Vector2(20, 70))),
		"avanzando": func(s: Simulacion, u: Unidad, _e: Unidad) -> void:
			s.ordenar(Orden.avanzar(0, [u.id], Vector2(20, 70))),
		"atacando": func(s: Simulacion, u: Unidad, e: Unidad) -> void:
			s.ordenar(Orden.atacar(0, [u.id], e.id)),
		"manteniendo": func(s: Simulacion, u: Unidad, _e: Unidad) -> void:
			s.ordenar(Orden.mantener(0, [u.id])),
	}
	var tardanzas := 0
	var casos := 0
	var cubriendose := 0
	for nombre: String in estados:
		for espera in range(1, 90, 4):
			var sim := _campo()
			var unidad := sim.crear_unidad(_duro(FUSILERO), 0, Vector2(43.5, 39.5))
			var enemigo := sim.crear_unidad(_duro(AMETRALLADOR), 1, Vector2(20.5, 40.5))
			sim.avanzar()
			sim.avanzar()
			estados[nombre].call(sim, unidad, enemigo)
			for i in espera:
				sim.avanzar()
			cubriendose += int(unidad.tarea == null and unidad.se_mueve())
			var antes := unidad.posicion
			sim.ordenar(Orden.mover(0, [unidad.id], Vector2(60.5, 40.5)))
			sim.avanzar()
			sim.avanzar()
			casos += 1
			if unidad.tarea == null or unidad.tarea.tipo != Orden.Tipo.MOVER \
					or unidad.posicion.x <= antes.x:
				tardanzas += 1
	verificar(cubriendose > 0, "también se interrumpe a quien iba a cubrirse (%d)" % cubriendose)
	verificar_igual(tardanzas, 0, "órdenes de %d que tardaron más de 100 ms" % casos)


func prueba_al_llegar_ocupa_una_cobertura_a_menos_de_4_m() -> void:
	var sim := _campo()
	var unidad := sim.crear_unidad(FUSILERO, 0, Vector2(60, 40))
	sim.ordenar(Orden.mover(0, [unidad.id], Vector2(43.5, 40.5)))
	_segundos(sim, 9.0)
	verificar_igual(unidad.posicion, Vector2(41.5, 40.5), "va al muro, a 2 m del punto")
	sim.ordenar(Orden.mover(0, [unidad.id], Vector2(47.5, 41.5)))
	_segundos(sim, 6.0)
	verificar_igual(unidad.posicion, Vector2(47.5, 41.5), "con el muro a más de 4 m, no se mueve")
	sim.ordenar(Orden.mover(0, [unidad.id], Vector2(38.5, 40.5)))
	_segundos(sim, 12.0)
	verificar_igual(unidad.posicion, Vector2(39.5, 40.5), "nunca cruza al otro lado del muro")


func prueba_un_grupo_se_reparte_las_coberturas() -> void:
	var sim := _campo()
	var ids: PackedInt32Array = []
	for i in 8:
		ids.append(sim.crear_unidad(FUSILERO, 0, Vector2(60, 40)).id)
	sim.ordenar(Orden.mover(0, ids, Vector2(42.5, 40.5)))
	_segundos(sim, 14.0)
	var celdas: Dictionary[Vector2i, bool] = {}
	var cubiertos := 0
	for unidad in sim.unidades:
		celdas[Vector2i(unidad.posicion)] = true
		cubiertos += int(sim.mapa.mejor_cobertura(Vector2i(unidad.posicion)) > 0)
	verificar_igual(celdas.size(), 8, "cada quien en su celda")
	verificar(cubiertos >= 7, "a cubierto: %d de 8" % cubiertos)


func prueba_se_cubre_del_lado_correcto_y_reacciona_al_flanco() -> void:
	var sim := _campo()
	var unidad := sim.crear_unidad(_duro(FUSILERO), 0, Vector2(43.5, 37.5))
	var oeste := sim.crear_unidad(_duro(FUSILERO), 1, Vector2(20.5, 37.5))
	_segundos(sim, 4.0)
	verificar_igual(sim.mapa.proteccion(unidad.posicion, oeste.posicion), 0.5, "se cubre del oeste")
	oeste.vida = 0.0
	var norte := sim.crear_unidad(_duro(FUSILERO), 1, Vector2(43.5, 15.5))
	_segundos(sim, 5.0)
	verificar_igual(sim.mapa.proteccion(unidad.posicion, norte.posicion), 0.5,
		"flanqueado, se cambia al muro del norte")
	verificar(unidad.posicion.distance_to(Vector2(43.5, 37.5)) <= 4.0, "sin alejarse de su punto")


func prueba_mantener_posicion_no_se_mueve_ni_para_cubrirse() -> void:
	var sim := _campo()
	var unidad := sim.crear_unidad(_duro(FUSILERO), 0, Vector2(43.5, 39.5))
	sim.ordenar(Orden.mantener(0, [unidad.id]))
	sim.crear_unidad(_duro(FUSILERO), 1, Vector2(20.5, 39.5))
	_segundos(sim, 10.0)
	verificar_igual(unidad.posicion, Vector2(43.5, 39.5), "sigue en su sitio")
	verificar(unidad.supresion > 0.0, "aunque le disparan")
	sim.ordenar(Orden.alto(0, [unidad.id]))
	_segundos(sim, 4.0)
	verificar_igual(unidad.posicion.x, 41.5, "con alto, en cambio, ya puede cubrirse")


func prueba_llega_al_lado_si_otro_ocupa_su_lugar() -> void:
	var sim := _campo()
	var unidad := sim.crear_unidad(FUSILERO, 0, Vector2(70.5, 60.5))
	sim.ordenar(Orden.mover(0, [unidad.id], Vector2(60.5, 60.5)))
	sim.avanzar()
	var otro := sim.crear_unidad(FUSILERO, 0, Vector2(60.5, 50.5))
	otro.posicion = Vector2(60.5, 60.5)
	sim.ordenar(Orden.mantener(0, [otro.id]))
	_segundos(sim, 25.0)
	verificar(unidad.tarea == null, "no empuja para siempre")
	verificar(unidad.posicion.distance_to(Vector2(60.5, 60.5)) < 1.5, "queda junto a su lugar")


func prueba_sin_ordenes_no_persigue_a_nadie() -> void:
	var sim := _campo()
	var unidad := sim.crear_unidad(_duro(FUSILERO), 0, Vector2(60.5, 40.5))
	var presa := sim.crear_unidad(_duro(FUSILERO, 1.0), 1, Vector2(70.5, 40.5))
	_segundos(sim, 2.0)
	verificar_igual(unidad.objetivo, presa.id, "le dispara")
	sim.ordenar(Orden.mover(1, [presa.id], Vector2(70.5, 2.5)))
	_segundos(sim, 15.0)
	verificar_igual(unidad.posicion, Vector2(60.5, 40.5), "pero no deja su puesto")


func prueba_avanzar_se_cubre_combate_y_llega() -> void:
	var sim := _campo()
	var unidad := sim.crear_unidad(_duro(FUSILERO), 0, Vector2(60.5, 38.5))
	var enemigo := sim.crear_unidad(FUSILERO, 1, Vector2(13.5, 38.5))
	sim.ordenar(Orden.avanzar(0, [unidad.id], Vector2(5.5, 50.5)))
	var se_cubrio := false
	for i in 120 * Simulacion.TICKS_POR_SEGUNDO:
		sim.avanzar()
		if unidad.tarea and unidad.tarea.desviada and not unidad.se_mueve():
			se_cubrio = true
		if unidad.tarea == null:
			break
	verificar(se_cubrio, "combate desde una cobertura")
	verificar(sim.unidad(enemigo.id) == null, "elimina al enemigo")
	verificar_igual(unidad.posicion, Vector2(5.5, 50.5), "y cumple la orden completa")


## Órdenes al azar a los dos bandos en plena batalla. Anota cada incumplimiento. Con más vida
## aguantan toda la batalla; en las pares tienen menos, para que haya caídos a quienes ayudar.
func _batalla(datos_mapa: DatosMapa, semilla: int) -> Dictionary:
	var sim := Simulacion.new(MapaSim.desde_datos(datos_mapa), semilla)
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	for i in 60:
		var datos: DatosUnidad = [FUSILERO, FUSILERO, AMETRALLADOR, ANTIBLINDAJE][i / 2 % 4].duplicate()
		datos.vida *= 6.0 if semilla % 2 else 2.0
		sim.crear_unidad(datos, i % 2, Vector2(52.5, 78.5) if i % 2 == 0 else Vector2(80.5, 56.5))
	var r := {desobedece = 0, lejos = 0, movio = 0, sin_llegar = 0, cubiertos = 0, ordenes = 0, ayudaron = 0, iniciativas = 0}
	var fijas: Dictionary[int, Vector2] = {}
	for i in 160 * Simulacion.TICKS_POR_SEGUNDO:
		# Ya sin órdenes nuevas, se espera a que todos los que van de camino lleguen.
		if i > 50 * Simulacion.TICKS_POR_SEGUNDO and not sim.unidades.any(_va_de_camino):
			break
		if i % 20 == 0 and i < 45 * Simulacion.TICKS_POR_SEGUNDO:
			for bando in 2:
				_orden_al_azar(sim, azar, bando)
				r.ordenes += 1
		sim.avanzar()
		for unidad in sim.unidades:
			var tarea := unidad.tarea
			# Ni con orden ni manteniendo la posición hace nada por su cuenta.
			r.desobedece += int(unidad.iniciativa != 0 and (tarea != null or unidad.mantener))
			if tarea and tarea.tipo == Orden.Tipo.MOVER:
				# Con orden de mover, ni se planta ni se desvía.
				r.desobedece += int(unidad.plantada or tarea.desviada or not unidad.se_mueve())
			elif tarea == null:
				# Quien va por un herido o un rendido puede ir más lejos, pero solo mientras ayuda.
				var ayuda := unidad.arrastra != 0 or unidad.va_por != 0
				r.ayudaron += int(ayuda)
				r.iniciativas += int(unidad.iniciativa != 0)
				var permitido := IASoldado.RADIO + 0.01
				if ayuda:
					permitido = Rescate.RADIO + 1.0
				elif unidad.iniciativa:
					permitido = Iniciativa.RADIO
				r.lejos += int(unidad.puesto.distance_to(unidad.ancla) > permitido \
					and not unidad.puesto_flexible)
				if unidad.se_mueve():
					r.cubiertos += 1
			if not unidad.mantener:
				fijas.erase(unidad.id)
			elif not fijas.has(unidad.id):
				# A medio brinco no puede detenerse: se queda donde cae.
				fijas[unidad.id] = unidad.donde_pisa()
			else:
				# Un aliado puede empujarlo un poco al pasar.
				r.movio += int(unidad.donde_pisa().distance_to(fijas[unidad.id]) > 1.5)
	for unidad in sim.unidades:
		r.sin_llegar += int(_va_de_camino(unidad))
	return r


func _va_de_camino(unidad: Unidad) -> bool:
	return unidad.tarea != null and unidad.tarea.tipo == Orden.Tipo.MOVER


func _orden_al_azar(sim: Simulacion, azar: RandomNumberGenerator, bando: int) -> void:
	var ids: PackedInt32Array = []
	var enemigos: PackedInt32Array = []
	for unidad in sim.unidades:
		if unidad.bando != bando:
			enemigos.append(unidad.id)
		elif azar.randf() < 0.3:
			ids.append(unidad.id)
	if ids.is_empty() or enemigos.is_empty():
		return
	var punto := Vector2(azar.randf_range(45, 90), azar.randf_range(45, 85))
	var encadenar := azar.randf() < 0.2
	match azar.randi_range(0, 8):
		0, 1, 2:
			sim.ordenar(Orden.mover(bando, ids, punto, encadenar))
		3, 4:
			sim.ordenar(Orden.avanzar(bando, ids, punto, encadenar))
		5:
			sim.ordenar(Orden.atacar(bando, ids, enemigos[azar.randi() % enemigos.size()], encadenar))
		6:
			sim.ordenar(Orden.alto(bando, ids))
		7:
			sim.ordenar(Orden.mantener(bando, ids))
		8:
			sim.ordenar(Orden.patrullar(bando, ids, punto, 25.0, encadenar))


func prueba_el_contrato_se_cumple_en_batallas_con_ordenes_al_azar() -> void:
	var datos_mapa: DatosMapa = load("res://datos/mapas/paso_de_varn.tres")
	var resultados: Array[Dictionary] = []
	resultados.resize(12)
	var tarea := WorkerThreadPool.add_group_task(func(i: int) -> void:
		resultados[i] = _batalla(datos_mapa, i + 1), resultados.size())
	WorkerThreadPool.wait_for_group_task_completion(tarea)
	var ordenes := 0
	var ayudaron := 0
	var iniciativas := 0
	for i in resultados.size():
		var r := resultados[i]
		ordenes += r.ordenes
		ayudaron += r.ayudaron
		iniciativas += r.iniciativas
		verificar_igual(r.desobedece, 0, "semilla %d: ticks sin obedecer un mover" % (i + 1))
		verificar_igual(r.lejos, 0, "semilla %d: ticks con el puesto más lejos de lo permitido" % (i + 1))
		verificar_igual(r.movio, 0, "semilla %d: ticks fuera de una posición mantenida" % (i + 1))
		verificar_igual(r.sin_llegar, 0, "semilla %d: soldados que no llegaron" % (i + 1))
		verificar(r.cubiertos > 0, "semilla %d: hubo quien se cubrió solo" % (i + 1))
	verificar(ayudaron > 0, "en alguna hubo quien ayudó a un caído")
	verificar(iniciativas > 0, "y quien peleó por iniciativa propia")
	print("         %d órdenes al azar en %d batallas" % [ordenes, resultados.size()])


## Cinco contra cinco: los defensores empiezan a 2 m de un muro, sin cubrirse.
func _defensa(semilla: int, con_iniciativa: bool) -> bool:
	var sim := _campo(semilla)
	var defensores: PackedInt32Array = []
	for i in 5:
		defensores.append(sim.crear_unidad(FUSILERO, 1, Vector2(43.5, 37.5 + i)).id)
		sim.crear_unidad(FUSILERO, 0, Vector2(20.5, 37.5 + i))
	if not con_iniciativa:
		sim.ordenar(Orden.mantener(1, defensores))
	for i in 90 * Simulacion.TICKS_POR_SEGUNDO:
		sim.avanzar()
		if not sim.unidades.any(func(u: Unidad) -> bool: return u.bando == 0):
			return true
		if not sim.unidades.any(func(u: Unidad) -> bool: return u.bando == 1):
			return false
	return false


func prueba_cubrirse_solos_les_salva_la_vida() -> void:
	const PARTIDAS := 100
	var ganan: Array[Vector2i] = []
	ganan.resize(PARTIDAS)
	var tarea := WorkerThreadPool.add_group_task(func(i: int) -> void:
		ganan[i] = Vector2i(int(_defensa(i + 1, false)), int(_defensa(i + 1, true))), PARTIDAS)
	WorkerThreadPool.wait_for_group_task_completion(tarea)
	var suma := Vector2i.ZERO
	for par in ganan:
		suma += par
	print("         5 contra 5 junto a un muro: quietos ganan %d %%, cubriéndose solos %d %%"
		% [suma.x, suma.y])
	verificar(suma.y - suma.x >= 20, "cubrirse sube la victoria de %d a %d %%" % [suma.x, suma.y])
