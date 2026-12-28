extends Caso
## El blindado: por dónde cabe, que no se atore, su blindaje y lo que lo frena.

const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const AMETRALLADOR := preload("res://datos/unidades/ametrallador.tres")
const ANTIBLINDAJE := preload("res://datos/unidades/antiblindaje.tres")
const BLINDADO := preload("res://datos/unidades/blindado.tres")
const PUESTO := preload("res://datos/edificios/puesto_de_mando.tres")
const CUARTEL := preload("res://datos/edificios/cuartel.tres")
const TALLER := preload("res://datos/edificios/taller.tres")
const VARN := preload("res://datos/mapas/paso_de_varn.tres")
const Impedimento := Simulacion.Impedimento


## 80 x 40 con un muro en x = 40. "huecos" dice qué filas quedan abiertas.
func _campo(huecos: Array = range(40), semilla := 1) -> Simulacion:
	var datos := DatosMapa.new()
	for y in 40:
		datos.filas.append(".".repeat(40) + ("." if y in huecos else "#") + ".".repeat(39))
	return Simulacion.new(MapaSim.desde_datos(datos), semilla)


func _segundos(sim: Simulacion, cuantos: float) -> void:
	for i in roundi(cuantos * Simulacion.TICKS_POR_SEGUNDO):
		sim.avanzar()


func _por_semilla(cuantas: int, partida: Callable) -> Array[Dictionary]:
	var resultados: Array[Dictionary] = []
	resultados.resize(cuantas)
	var tarea := WorkerThreadPool.add_group_task(func(i: int) -> void:
		resultados[i] = partida.call(i + 1), cuantas)
	WorkerThreadPool.wait_for_group_task_completion(tarea)
	return resultados


func _poblar(sim: Simulacion, azar: RandomNumberGenerator, datos: DatosUnidad, cuantos: int,
		zona: Rect2) -> PackedInt32Array:
	var ids: PackedInt32Array = []
	while ids.size() < cuantos:
		var nueva := sim.crear_unidad(datos, 0,
			zona.position + zona.size * Vector2(azar.randf(), azar.randf()))
		if nueva:
			ids.append(nueva.id)
	return ids


## Avanza hasta que todos llegan. Mide choques contra muros y cuerpos encimados.
func _jugar(sim: Simulacion, limite: float) -> Dictionary:
	var en_muro := 0
	var encimados := 0
	var muestras := 0
	var fin := sim.tick + int(limite * Simulacion.TICKS_POR_SEGUNDO)
	var inicio := sim.tick
	while sim.tick < fin and (sim.tick < inicio + 2
			or sim.unidades.any(func(u: Unidad) -> bool: return u.se_mueve())):
		sim.avanzar()
		if sim.tick % 5:
			continue
		for unidad in sim.unidades:
			en_muro += int(not sim.rutas_de(unidad.datos).cabe(unidad.posicion))
			if not unidad.datos.es_vehiculo:
				continue
			muestras += 1
			for otra in sim.unidades:
				# Más de medio cuerpo dentro del casco se ve mal.
				if otra != unidad and otra.posicion.distance_to(unidad.posicion) < 1.0:
					encimados += 1
	return {fuera = sim.unidades.filter(func(u: Unidad) -> bool: return u.se_mueve()).size(),
		segundos = (sim.tick - inicio) / 20.0, en_muro = en_muro,
		encimados = 100.0 * encimados / maxi(muestras, 1)}


func _evaluar(nombre: String, resultados: Array[Dictionary], maximo: float) -> void:
	var tiempo := 0.0
	var peor := 0.0
	for i in resultados.size():
		var dato := resultados[i]
		tiempo = maxf(tiempo, dato.segundos)
		peor = maxf(peor, dato.encimados)
		verificar_igual(dato.fuera, 0, "semilla %d: sin llegar tras %.0f s" % [i + 1, dato.segundos])
		verificar_igual(dato.en_muro, 0, "semilla %d: veces tocando un muro" % (i + 1))
	verificar(peor <= maximo, "%.1f %% encimados" % peor)
	print("         %s: la más lenta %.0f s, encimados %.1f %% en la peor" % [nombre, tiempo, peor])


func prueba_solo_pasa_por_donde_cabe() -> void:
	# Un hueco de 2 m enfrente y otro de 3 m lejos.
	var sim := _campo([10, 11, 30, 31, 32])
	var tanque := sim.crear_unidad(BLINDADO, 0, Vector2(30.5, 10.5))
	var soldado := sim.crear_unidad(FUSILERO, 0, Vector2(30.5, 14.5))
	sim.ordenar(Orden.mover(0, [tanque.id, soldado.id], Vector2(50.5, 10.5)))
	var cruce_tanque := 0.0
	var cruce_soldado := 0.0
	for i in 600:
		sim.avanzar()
		if absf(tanque.posicion.x - 40.5) < 0.3:
			cruce_tanque = tanque.posicion.y
		if absf(soldado.posicion.x - 40.5) < 0.3:
			cruce_soldado = soldado.posicion.y
	verificar(absf(cruce_tanque - 31.5) < 0.3, "el blindado rodea por el ancho: %.1f" % cruce_tanque)
	verificar(absf(cruce_soldado - 11.0) < 1.0, "el soldado va por el corto: %.1f" % cruce_soldado)
	verificar(tanque.posicion.distance_to(Vector2(50.5, 10.5)) < 3.0, "y llega")
	# Donde no hay por dónde, va al lugar posible más cercano, sin quedarse colgado.
	var cerrado := _campo([10, 11])
	var otro := cerrado.crear_unidad(BLINDADO, 0, Vector2(20.5, 10.5))
	cerrado.ordenar(Orden.mover(0, [otro.id], Vector2(50.5, 10.5)))
	_segundos(cerrado, 15.0)
	verificar(otro.posicion.x > 38.0 and otro.tarea == null, "llega hasta el muro: %s" % otro.posicion)


func prueba_mezclados_por_un_paso_de_3_m() -> void:
	_evaluar("8 blindados y 40 soldados en 3 m", _por_semilla(12, func(semilla: int) -> Dictionary:
		var sim := _campo([20, 21, 22])
		var azar := RandomNumberGenerator.new()
		azar.seed = semilla
		var ids := _poblar(sim, azar, BLINDADO, 8, Rect2(4, 6, 28, 28))
		ids.append_array(_poblar(sim, azar, FUSILERO, 40, Rect2(4, 6, 28, 28)))
		sim.ordenar(Orden.mover(0, ids, Vector2(58, 14)))
		return _jugar(sim, 120.0)), 6.0)


func prueba_se_cruzan_de_frente() -> void:
	_evaluar("5 blindados y 15 soldados por lado en 4 m", _por_semilla(12, func(semilla: int) -> Dictionary:
		var sim := _campo([19, 20, 21, 22])
		var azar := RandomNumberGenerator.new()
		azar.seed = semilla
		for lado in 2:
			var zona := Rect2(6 + lado * 42, 8, 24, 24)
			var ids := _poblar(sim, azar, BLINDADO, 5, zona)
			ids.append_array(_poblar(sim, azar, FUSILERO, 15, zona))
			sim.ordenar(Orden.mover(0, ids, Vector2(62 - lado * 44, 20)))
		return _jugar(sim, 120.0)), 6.0)


func prueba_ordenes_caoticas_en_el_mapa_real() -> void:
	_evaluar("órdenes caóticas en Paso de Varn", _por_semilla(16, func(semilla: int) -> Dictionary:
		var sim := Simulacion.new(MapaSim.desde_datos(VARN))
		var azar := RandomNumberGenerator.new()
		azar.seed = semilla
		var ids := _poblar(sim, azar, BLINDADO, 10, Rect2(30, 60, 60, 50))
		ids.append_array(_poblar(sim, azar, FUSILERO, 40, Rect2(30, 60, 60, 50)))
		for i in 25:
			var parte: PackedInt32Array = []
			for id in ids:
				if azar.randf() < 0.3:
					parte.append(id)
			var punto := Vector2(azar.randf_range(0, 128), azar.randf_range(0, 128))
			sim.ordenar(Orden.alto(0, parte) if azar.randf() < 0.15
				else Orden.mover(0, parte, punto, azar.randf() < 0.3))
			for t in 20:
				sim.avanzar()
		return _jugar(sim, 240.0)), 3.0)


func prueba_aparta_a_los_quietos_y_luego_nadie_tiembla() -> void:
	var sim := _campo([19, 20, 21])
	var azar := RandomNumberGenerator.new()
	azar.seed = 4
	_poblar(sim, azar, FUSILERO, 8, Rect2(39, 19, 4, 3))
	var tanque := sim.crear_unidad(BLINDADO, 0, Vector2(20.5, 20.5))
	sim.ordenar(Orden.mover(0, [tanque.id], Vector2(60.5, 20.5)))
	_segundos(sim, 14.0)
	verificar(tanque.posicion.distance_to(Vector2(60.5, 20.5)) < 0.1, "pasa sin atorarse")
	# Se detiene en medio de un grupo: los demás le hacen sitio y se quedan quietos.
	sim = _campo()
	_poblar(sim, azar, FUSILERO, 20, Rect2(28, 16, 7, 7))
	tanque = sim.crear_unidad(BLINDADO, 0, Vector2(20.5, 19.5))
	sim.ordenar(Orden.mover(0, [tanque.id], Vector2(50.5, 19.5)))
	_segundos(sim, 2.6)
	sim.ordenar(Orden.alto(0, [tanque.id]))
	_segundos(sim, 6.0)
	var tiemblan := 0
	for i in 40:
		sim.avanzar()
		for unidad in sim.unidades:
			tiemblan += int(unidad.posicion.distance_to(unidad.posicion_anterior) > 0.005)
			if unidad != tanque:
				verificar(unidad.posicion.distance_to(tanque.posicion) > 1.4, "nadie bajo el casco")
	verificar_igual(tiemblan, 0, "nadie tiembla")


func prueba_un_blindado_estacionado_no_tapa_el_paso() -> void:
	# Quieto en medio de un hueco de 3 m, donde no se le puede rodear.
	var sim := _campo([20, 21, 22])
	var tapon := sim.crear_unidad(BLINDADO, 0, Vector2(40.5, 21.5))
	var azar := RandomNumberGenerator.new()
	azar.seed = 9
	var ids := _poblar(sim, azar, FUSILERO, 12, Rect2(20, 14, 12, 12))
	ids.append_array(_poblar(sim, azar, BLINDADO, 3, Rect2(20, 14, 12, 12)))
	sim.ordenar(Orden.mover(0, ids, Vector2(56, 21)))
	var dato := _jugar(sim, 60.0)
	verificar_igual(dato.fuera, 0, "todos pasan en %.0f s" % dato.segundos)
	verificar(tapon.posicion.distance_to(Vector2(40.5, 21.5)) < 1.0, "y él sigue en su sitio")


func prueba_gira_el_casco_y_reacciona_al_instante() -> void:
	var sim := _campo()
	var tanque := sim.crear_unidad(BLINDADO, 0, Vector2(20.5, 20.5))
	tanque.mirando = Vector2.LEFT
	sim.ordenar(Orden.mover(0, [tanque.id], Vector2(35.5, 20.5)))
	sim.avanzar()
	sim.avanzar()
	verificar(tanque.mirando.angle_to(Vector2.LEFT) != 0.0, "gira en 100 ms")
	verificar(tanque.mirando.dot(Vector2.LEFT) > 0.9, "pero no de golpe")
	_segundos(sim, 8.0)
	verificar(tanque.posicion.distance_to(Vector2(35.5, 20.5)) < 0.1, "y llega justo donde se pidió")


func prueba_el_blindaje_y_la_retaguardia() -> void:
	var sim := _campo()
	var tanque := sim.crear_unidad(BLINDADO, 0, Vector2(30.5, 20.5))
	tanque.mirando = Vector2.RIGHT
	var delante := sim.crear_unidad(ANTIBLINDAJE, 1, Vector2(45.5, 20.5))
	var detras := sim.crear_unidad(ANTIBLINDAJE, 1, Vector2(15.5, 20.5))
	var de_lado := sim.crear_unidad(ANTIBLINDAJE, 1, Vector2(30.5, 35.5))
	var fusil := sim.crear_unidad(FUSILERO, 1, Vector2(45.5, 22.5))
	var combate := sim.combate
	verificar_igual(combate.dano_a(delante, tanque), 135.0, "cohete de frente")
	verificar_igual(combate.dano_a(de_lado, tanque), 135.0, "de costado, igual")
	verificar_igual(combate.dano_a(detras, tanque), 270.0, "por detrás, el doble")
	verificar_igual(combate.dano_a(fusil, tanque), 1.0, "las balas casi no le hacen nada")
	verificar_igual(combate.dano_a(tanque, fusil), 14.0 * tanque.datos.arma.contra_gente, "él sí hiere a los soldados")


func prueba_los_cohetes_lo_frenan_y_las_balas_no() -> void:
	var tirador: DatosUnidad = AMETRALLADOR.duplicate()
	var tiempos: Array[float] = []
	for tipo: DatosUnidad in [null, tirador, ANTIBLINDAJE]:
		var sim := _campo()
		var duro: DatosUnidad = BLINDADO.duplicate()
		duro.vida = 1000000.0
		duro.arma = duro.arma.duplicate()
		duro.arma.dano = 0.0
		var tanque := sim.crear_unidad(duro, 0, Vector2(5.5, 20.5))
		if tipo:
			for i in 6:
				sim.crear_unidad(tipo, 1, Vector2(28.5 + i * 3, 12.5))
		sim.ordenar(Orden.mover(0, [tanque.id], Vector2(65.5, 20.5)))
		while tanque.se_mueve() or sim.tick < 2:
			sim.avanzar()
			if sim.tick > 2000:
				break
		tiempos.append(sim.tick / 20.0)
		verificar(tanque.posicion.distance_to(Vector2(65.5, 20.5)) < 0.1, "llega bajo fuego")
	verificar(absf(tiempos[1] - tiempos[0]) < 0.6, "las balas no: %s" % [tiempos])
	verificar(tiempos[2] > tiempos[0] * 1.06, "los cohetes sí: %s" % [tiempos])


## Fracción de duelos que gana el blindado.
func _duelos(rival: DatosUnidad, cuantos: int) -> float:
	var ganados := 0
	for dato in _por_semilla(24, func(semilla: int) -> Dictionary:
			var sim := _campo(range(40), semilla)
			var tanque := sim.crear_unidad(BLINDADO, 0, Vector2(20.5, 20.5))
			var ids: PackedInt32Array = []
			for i in cuantos:
				ids.append(sim.crear_unidad(rival, 1, Vector2(52.5, 14.5 + i * 3)).id)
			sim.ordenar(Orden.avanzar(0, [tanque.id], Vector2(52.5, 20.5)))
			for i in 180 * Simulacion.TICKS_POR_SEGUNDO:
				sim.avanzar()
				if sim.unidad(tanque.id) == null or sim.unidades.size() == 1:
					break
			return {gana = sim.unidad(tanque.id) != null and sim.unidades.size() == 1}):
		ganados += int(dato.gana)
	return ganados / 24.0


func prueba_gana_a_la_infanteria_y_pierde_con_los_cohetes() -> void:
	var fusileros := _duelos(FUSILERO, 6)
	var cohetes := _duelos(ANTIBLINDAJE, 3)
	print("         un blindado (300) gana al %.0f %% de 6 fusileros (300) y al %.0f %% de 3 antiblindaje (330)"
		% [fusileros * 100.0, cohetes * 100.0])
	verificar(fusileros >= 0.8, "gana a los fusileros: %.2f" % fusileros)
	verificar(cohetes <= 0.35, "pierde con los cohetes: %.2f" % cohetes)


func prueba_cada_arma_busca_su_blanco() -> void:
	var sim := _campo()
	var tanque := sim.crear_unidad(BLINDADO, 1, Vector2(40.5, 20.5))
	var soldado := sim.crear_unidad(FUSILERO, 1, Vector2(34.5, 20.5))
	var cohete := sim.crear_unidad(ANTIBLINDAJE, 0, Vector2(15.5, 18.5))
	var fusil := sim.crear_unidad(FUSILERO, 0, Vector2(15.5, 22.5))
	_segundos(sim, 0.5)
	verificar_igual(cohete.objetivo, tanque.id, "el cohete, al vehículo aunque esté más lejos")
	verificar_igual(fusil.objetivo, soldado.id, "el fusil, al soldado")
	sim.ordenar(Orden.atacar(0, [cohete.id], soldado.id))
	_segundos(sim, 0.5)
	verificar_igual(cohete.objetivo, soldado.id, "pero la orden manda")
	var solo := _campo()
	var otro := solo.crear_unidad(FUSILERO, 0, Vector2(15.5, 20.5))
	var unico := solo.crear_unidad(BLINDADO, 1, Vector2(35.5, 20.5))
	_segundos(solo, 0.5)
	verificar_igual(otro.objetivo, unico.id, "sin nadie más, el fusil también le tira")


func prueba_un_edificio_no_encierra_vehiculos() -> void:
	# Pasillo con 2 m libres a cada lado: un cuartel en medio deja pasar soldados, pero no vehículos.
	var datos := DatosMapa.new()
	for y in 40:
		datos.filas.append((".".repeat(80) if y >= 14 and y < 14 + CUARTEL.tamano.y + 4 else "#".repeat(80)))
	datos.inicio_jugador = Vector2i(2, 14)
	datos.inicio_enemigo = Vector2i(77, 14)
	var sim := Simulacion.new(MapaSim.desde_datos(datos))
	sim.crear_edificio(PUESTO, 0, Vector2i(4, 16))
	sim.economia.suministros[0] = 10000
	verificar_igual(sim.impedimento(CUARTEL, 0, Vector2i(26, 16)), Impedimento.CIERRA_PASO, "cerraría el paso")
	sim = _campo()
	sim.crear_edificio(PUESTO, 0, Vector2i(4, 16))
	sim.economia.suministros[0] = 10000
	verificar_igual(sim.impedimento(CUARTEL, 0, Vector2i(26, 16)), Impedimento.NINGUNO, "en campo abierto no")
	# Con edificios puestos al azar, todo el terreno para vehículos sigue conectado.
	var fallas: Array[String] = []
	fallas.resize(6)
	var tarea := WorkerThreadPool.add_group_task(func(k: int) -> void:
		var real := Simulacion.new(MapaSim.desde_datos(VARN))
		real.crear_edificio(PUESTO, 0, real.mapa.puesto_jugador)
		var azar := RandomNumberGenerator.new()
		azar.seed = k
		for i in 1500:
			var tipo: DatosEdificio = [CUARTEL, TALLER][azar.randi() % 2]
			var esquina := Vector2i(azar.randi_range(5, 60), azar.randi_range(70, 122))
			real.economia.suministros[0] = 1000
			if real.impedimento(tipo, 0, esquina) == Impedimento.NINGUNO:
				real._levantar(tipo, 0, Rect2i(esquina, tipo.tamano))
		var nueva := BuscadorRutas.new(real.mapa, BuscadorRutas.new(real.mapa))
		var zonas := {}
		for y in 128:
			for x in 128:
				var celda := Vector2i(x, y)
				zonas[nueva.zona(celda)] = true
				if (nueva.zona(celda) == 0) != (real.rutas_vehiculo.zona(celda) == 0) \
						or nueva._despejadas[y * 128 + x] != real.rutas_vehiculo._despejadas[y * 128 + x]:
					fallas[k] = "no coincide con revisar todo en %s" % celda
		if zonas.size() != 2:
			fallas[k] = "partió el terreno en %d" % (zonas.size() - 1)
		if real.edificios.size() < 6:
			fallas[k] = "solo cupieron %d" % real.edificios.size(), 6)
	WorkerThreadPool.wait_for_group_task_completion(tarea)
	for falla in fallas:
		verificar(falla.is_empty(), falla)


func prueba_el_taller_lo_fabrica_y_lo_repara() -> void:
	var sim := _campo()
	sim.crear_edificio(PUESTO, 0, Vector2i(4, 16))
	var taller := sim.crear_edificio(TALLER, 0, Vector2i(14, 16))
	sim.economia.suministros[0] = 299
	verificar_igual(sim.impedimento_recluta(taller, 0), Impedimento.SIN_SUMINISTROS, "cuesta 300")
	sim.economia.suministros[0] = 300
	sim.ordenar(Orden.reunir(0, taller.id, Vector2(30.5, 10.5)))
	sim.ordenar(Orden.reclutar(0, taller.id, 0))
	_segundos(sim, BLINDADO.duracion + 8.0)
	verificar_igual(sim.unidades.size(), 1, "sale uno")
	var tanque := sim.unidades[0]
	verificar(tanque.datos == BLINDADO and tanque.posicion.distance_to(Vector2(30.5, 10.5)) < 0.2, "y va a su punto")
	tanque.vida = 300.0
	_segundos(sim, 5.0)
	verificar_igual(tanque.vida, 300.0, "lejos no se repara")
	sim.ordenar(Orden.mover(0, [tanque.id], Vector2(24.5, 19.5)))
	_segundos(sim, 12.0)
	verificar(tanque.vida > 350.0, "junto al taller sí: %.0f" % tanque.vida)
	tanque.bajo_fuego_en = sim.tick
	var antes := tanque.vida
	_segundos(sim, 4.0)
	verificar_igual(tanque.vida, antes, "bajo fuego no")


func prueba_atacar_un_edificio_y_mantener_posicion() -> void:
	var sim := _campo()
	var puesto := sim.crear_edificio(PUESTO, 1, Vector2i(66, 16))
	var tanque := sim.crear_unidad(BLINDADO, 0, Vector2(10.5, 20.5))
	sim.ordenar(Orden.atacar(0, [tanque.id], puesto.id))
	_segundos(sim, 25.0)
	verificar(puesto.vida < puesto.datos.vida, "se acerca y dispara")
	sim.ordenar(Orden.mantener(0, [tanque.id]))
	sim.avanzar()
	var lugar := tanque.posicion
	_segundos(sim, 5.0)
	verificar_igual(tanque.posicion, lugar, "mantiene su sitio")


func prueba_el_comandante_usa_blindados_y_responde_a_ellos() -> void:
	var sim := _campo()
	sim.crear_edificio(PUESTO, 0, Vector2i(4, 16))
	sim.crear_edificio(PUESTO, 1, Vector2i(70, 16))
	sim.construibles = [[CUARTEL, TALLER], [CUARTEL, TALLER]]
	sim.crear_edificio(CUARTEL, 1, Vector2i(60, 6))
	sim.crear_edificio(TALLER, 1, Vector2i(60, 28))
	for i in 10:
		sim.crear_unidad(FUSILERO, 1, Vector2(66.5, 15.5))
	sim.economia.suministros[1] = 1000
	var comandante := Comandante.new(1, sim.mapa, 5)
	for i in 60 * Simulacion.TICKS_POR_SEGUNDO:
		comandante.avanzar(sim)
		sim.avanzar()
	verificar(sim.unidades.any(func(u: Unidad) -> bool: return u.datos.blindado), "fabrica un blindado o un tanque")
	# Ve dos blindados: sus siguientes reclutas llevan cohetes.
	comandante._vehiculos_vistos = 3
	var antes := sim.unidades.filter(func(u: Unidad) -> bool: return u.datos == ANTIBLINDAJE).size()
	sim.economia.suministros[1] = 1000
	for i in 70 * Simulacion.TICKS_POR_SEGUNDO:
		comandante.avanzar(sim)
		sim.avanzar()
	var despues := sim.unidades.filter(func(u: Unidad) -> bool: return u.datos == ANTIBLINDAJE).size()
	verificar(despues >= antes + 2, "recluta antiblindaje: de %d a %d" % [antes, despues])


func prueba_guardar_con_blindados_y_cohetes_en_vuelo() -> void:
	var sim := _campo(range(40), 7)
	var tanque := sim.crear_unidad(BLINDADO, 0, Vector2(20.5, 20.5))
	for i in 3:
		sim.crear_unidad(ANTIBLINDAJE, 1, Vector2(48.5, 16.5 + i * 4))
	sim.ordenar(Orden.avanzar(0, [tanque.id], Vector2(60.5, 20.5)))
	while sim.combate._en_vuelo.is_empty() and sim.tick < 400:
		sim.avanzar()
	verificar(not sim.combate._en_vuelo.is_empty(), "hay un cohete en el aire")
	var copia := EstadoPartida.restaurar(bytes_to_var(var_to_bytes(EstadoPartida.guardar(sim))), _campo().mapa)
	verificar_igual(copia.huella(), sim.huella(), "se carga igual")
	_segundos(sim, 30.0)
	_segundos(copia, 30.0)
	verificar_igual(copia.huella(), sim.huella(), "y sigue igual")
