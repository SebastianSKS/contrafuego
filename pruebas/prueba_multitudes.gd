extends Caso
## Grupos grandes en lugares apretados. Cada semilla es una partida aparte, así
## que se reparten entre los núcleos del procesador.

const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const AMETRALLADOR := preload("res://datos/unidades/ametrallador.tres")
const ANTIBLINDAJE := preload("res://datos/unidades/antiblindaje.tres")
## Dos soldados a menos de esto se ven uno dentro del otro.
const ENCIMADOS := 0.4


## Dos campos separados por un muro con un hueco en medio.
func _mapa_con_hueco(ancho_hueco: int) -> MapaSim:
	var filas: PackedStringArray = []
	for y in 40:
		var abierto := y >= 20 and y < 20 + ancho_hueco
		filas.append(".".repeat(30) + ("...." if abierto else "####") + ".".repeat(30))
	var datos := DatosMapa.new()
	datos.filas = filas
	return MapaSim.desde_datos(datos)


## Corre "partida" una vez por semilla y devuelve los resultados en orden.
func _por_semilla(cuantas: int, partida: Callable) -> Array[Dictionary]:
	var resultados: Array[Dictionary] = []
	resultados.resize(cuantas)
	var tarea := WorkerThreadPool.add_group_task(func(i: int) -> void:
		resultados[i] = partida.call(i + 1), cuantas)
	WorkerThreadPool.wait_for_group_task_completion(tarea)
	return resultados


func _poblar(sim: Simulacion, semilla: int, cuantos: int, zona: Rect2) -> PackedInt32Array:
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	var ids: PackedInt32Array = []
	for i in cuantos:
		var datos: DatosUnidad = [FUSILERO, FUSILERO, AMETRALLADOR, ANTIBLINDAJE][i % 4]
		var lugar := Vector2.ZERO
		while sim.rutas.zona(Vector2i(lugar)) == 0 or lugar == Vector2.ZERO:
			lugar = zona.position + zona.size * Vector2(azar.randf(), azar.randf())
		ids.append(sim.crear_unidad(datos, 0, lugar).id)
	return ids


## Avanza hasta que todos llegan o se acaba el tiempo. Mide cuánto se enciman.
func _jugar(sim: Simulacion, limite: float) -> Dictionary:
	var encimados := 0
	var muestras := 0
	var en_muro := 0
	var tope := int(limite * Simulacion.TICKS_POR_SEGUNDO)
	while sim.tick < tope and sim.unidades.any(func(u: Unidad) -> bool: return u.se_mueve()) \
			or sim.tick < 2:
		sim.avanzar()
		if sim.tick % 5 != 0:
			continue
		for i in sim.unidades.size():
			muestras += 1
			var lugar := sim.unidades[i].posicion
			if not sim.mapa.es_transitable(Vector2i(lugar)):
				en_muro += 1
			for j in i:
				if lugar.distance_squared_to(sim.unidades[j].posicion) < ENCIMADOS * ENCIMADOS:
					encimados += 1
	var fuera := sim.unidades.filter(func(u: Unidad) -> bool: return u.se_mueve()).size()
	return {fuera = fuera, segundos = sim.tick / 20.0, en_muro = en_muro,
		encimados = 100.0 * encimados / maxi(muestras, 1)}


func _evaluar(nombre: String, resultados: Array[Dictionary], encimados_maximo: float) -> void:
	var tiempo := 0.0
	var peor := 0.0
	for i in resultados.size():
		var dato := resultados[i]
		tiempo = maxf(tiempo, dato.segundos)
		peor = maxf(peor, dato.encimados)
		verificar_igual(dato.fuera, 0, "semilla %d: sin llegar tras %.0f s" % [i + 1, dato.segundos])
		verificar_igual(dato.en_muro, 0, "semilla %d: veces dentro de un muro" % (i + 1))
		verificar(dato.encimados <= encimados_maximo,
			"semilla %d: %.2f %% encimados" % [i + 1, dato.encimados])
	print("         %s: la más lenta %.0f s, encimados %.2f %% en la peor" % [nombre, tiempo, peor])


func prueba_100_cruzan_un_paso_estrecho_en_20_semillas() -> void:
	_evaluar("hueco de 2 m", _por_semilla(20, func(semilla: int) -> Dictionary:
		var sim := Simulacion.new(_mapa_con_hueco(2))
		var ids := _poblar(sim, semilla, 100, Rect2(2, 2, 24, 36))
		sim.ordenar(Orden.mover(0, ids, Vector2(50, 12)))
		return _jugar(sim, 120.0)), 1.0)


func prueba_100_cruzan_un_hueco_de_un_metro() -> void:
	_evaluar("hueco de 1 m", _por_semilla(6, func(semilla: int) -> Dictionary:
		var sim := Simulacion.new(_mapa_con_hueco(1))
		var ids := _poblar(sim, semilla, 100, Rect2(2, 2, 24, 36))
		sim.ordenar(Orden.mover(0, ids, Vector2(50, 20)))
		return _jugar(sim, 180.0)), 2.0)


func prueba_dos_grupos_se_cruzan_de_frente() -> void:
	_evaluar("50 contra 50 en 4 m", _por_semilla(10, func(semilla: int) -> Dictionary:
		var sim := Simulacion.new(_mapa_con_hueco(4))
		var izquierda := _poblar(sim, semilla, 50, Rect2(4, 10, 20, 20))
		var derecha := _poblar(sim, semilla + 100, 50, Rect2(40, 10, 20, 20))
		sim.ordenar(Orden.mover(0, izquierda, Vector2(50, 20)))
		sim.ordenar(Orden.mover(0, derecha, Vector2(14, 20)))
		return _jugar(sim, 120.0)), 2.0)


func prueba_los_quietos_dejan_pasar_y_regresan() -> void:
	var resultados := _por_semilla(24, func(semilla: int) -> Dictionary:
		var sim := Simulacion.new(_mapa_con_hueco(2))
		var tapon := _poblar(sim, semilla, 6, Rect2(30, 20, 4, 2))
		var puestos: Array[Vector2] = []
		for id in tapon:
			puestos.append(sim.unidad(id).puesto)
		var ids := _poblar(sim, semilla, 30, Rect2(10, 12, 14, 16))
		sim.ordenar(Orden.mover(0, ids, Vector2(50, 20)))
		var dato := _jugar(sim, 90.0)
		for i in 200:
			sim.avanzar()
		dato.lejos = 0
		for i in tapon.size():
			if sim.unidad(tapon[i]).posicion.distance_to(puestos[i]) > 0.05:
				dato.lejos += 1
		return dato)
	_evaluar("6 quietos tapando 2 m", resultados, 4.0)
	for dato in resultados:
		verificar_igual(dato.lejos, 0, "quietos que no regresaron a su puesto")


func prueba_100_cruzan_el_mapa_real() -> void:
	_evaluar("Paso de Varn completo", _por_semilla(8, func(semilla: int) -> Dictionary:
		var sim := Simulacion.new(MapaSim.desde_datos(load("res://datos/mapas/paso_de_varn.tres")))
		var ids := _poblar(sim, semilla, 100, Rect2(14, 98, 16, 16))
		sim.ordenar(Orden.mover(0, ids, Vector2(105.5, 21.5)))
		return _jugar(sim, 150.0)), 1.0)


func prueba_ordenes_caoticas_terminan_cumplidas() -> void:
	_evaluar("órdenes caóticas", _por_semilla(8, func(semilla: int) -> Dictionary:
		var sim := Simulacion.new(MapaSim.desde_datos(load("res://datos/mapas/paso_de_varn.tres")))
		var ids := _poblar(sim, semilla, 100, Rect2(30, 60, 60, 50))
		var azar := RandomNumberGenerator.new()
		azar.seed = semilla
		for i in 30:
			var desde := azar.randi_range(0, 70)
			var parte := ids.slice(desde, desde + azar.randi_range(1, 30))
			if azar.randf() < 0.15:
				sim.ordenar(Orden.alto(0, parte))
			else:
				var punto := Vector2(azar.randf_range(0, 128), azar.randf_range(0, 128))
				sim.ordenar(Orden.mover(0, parte, punto, azar.randf() < 0.3))
			for t in 20:
				sim.avanzar()
		return _jugar(sim, 330.0)), 1.0)


func prueba_alto_en_plena_multitud_deja_a_todos_quietos() -> void:
	var resultados := _por_semilla(8, func(semilla: int) -> Dictionary:
		var sim := Simulacion.new(_mapa_con_hueco(2))
		var ids := _poblar(sim, semilla, 60, Rect2(10, 12, 14, 16))
		sim.ordenar(Orden.mover(0, ids, Vector2(50, 20)))
		for i in 120:
			sim.avanzar()
		sim.ordenar(Orden.alto(0, ids))
		for i in 60:
			sim.avanzar()
		var tiembla := 0
		for i in 40:
			sim.avanzar()
			for unidad in sim.unidades:
				if unidad.posicion.distance_to(unidad.posicion_anterior) > 0.005:
					tiembla += 1
		return {tiembla = tiembla})
	for i in resultados.size():
		verificar_igual(resultados[i].tiembla, 0, "semilla %d: movimientos tras detenerse" % (i + 1))


func prueba_el_grupo_entero_reacciona_en_100_ms() -> void:
	var sim := Simulacion.new(MapaSim.desde_datos(load("res://datos/mapas/paso_de_varn.tres")))
	var ids := _poblar(sim, 1, 100, Rect2(14, 98, 16, 16))
	var inicios := sim.unidades.map(func(u: Unidad) -> Vector2: return u.posicion)
	sim.ordenar(Orden.mover(0, ids, Vector2(105.5, 21.5)))
	sim.avanzar()
	sim.avanzar()
	var quietos := 0
	for i in 100:
		if sim.unidades[i].posicion.distance_to(inicios[i]) < 0.02:
			quietos += 1
	# Quien está en medio del montón espera a que se abra espacio delante.
	verificar(quietos <= 15, "siguen quietos tras 2 ticks: %d" % quietos)
	verificar(sim.unidades.all(func(u: Unidad) -> bool: return u.se_mueve()), "todos tienen ruta")
