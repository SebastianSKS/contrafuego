extends Caso
## Lo que queda de los vehículos destruidos: cubre, estorba sin cerrar el paso y se puede quitar.

const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const INGENIERO := preload("res://datos/unidades/ingeniero.tres")
const BLINDADO := preload("res://datos/unidades/blindado.tres")
const TANQUE := preload("res://datos/unidades/tanque.tres")
const CAMION := preload("res://datos/unidades/camion.tres")
const PUESTO := preload("res://datos/edificios/puesto_de_mando.tres")
const AQUI := Vector2(40.5, 20.5)


## 80 x 40 de suelo libre. "pared" cierra el mapa en X = 40, menos un pasillo de ese ancho.
func _campo(pasillo := 0) -> Simulacion:
	var datos := DatosMapa.new()
	for y in 40:
		var fila := ".".repeat(80)
		if pasillo and absi(y - 20) > pasillo / 2:
			for x in range(36, 46):
				fila[x] = "#"
		datos.filas.append(fila)
	var sim := Simulacion.new(MapaSim.desde_datos(datos), 1)
	sim.economia.suministros = [1000, 1000]
	return sim


func _segundos(sim: Simulacion, cuantos: float) -> void:
	for i in roundi(cuantos * Simulacion.TICKS_POR_SEGUNDO):
		sim.avanzar()


## Un vehículo que explota ahí mismo, viendo hacia ese lado. Devuelve lo que dejó.
func _destruir(sim: Simulacion, datos: DatosUnidad, lugar := AQUI, rumbo := Vector2.RIGHT, bando := 1) -> Defensa:
	var vehiculo := sim.crear_unidad(datos, bando, lugar)
	vehiculo.mirando = rumbo
	vehiculo.vida = 0.0
	sim.avanzar()
	for evento in sim.eventos:
		if evento.tipo == Simulacion.Evento.BAJA and evento.id == vehiculo.id:
			return sim.defensa(evento.restos)
	return null


func _celda(lugar: Vector2) -> Vector2i:
	return Vector2i(lugar.floor())


func prueba_un_vehiculo_deja_su_casco_y_un_soldado_no() -> void:
	var sim := _campo()
	var restos := _destruir(sim, BLINDADO)
	verificar(restos != null and restos.es_resto() and restos.terminada(), "deja restos")
	verificar_igual(restos.vehiculo, BLINDADO, "se sabe de qué eran")
	verificar(restos.la_conoce(0) and restos.la_conoce(1), "los dos bandos los ven")
	verificar(restos.ocupa(_celda(AQUI)) and restos.ocupa(_celda(AQUI + Vector2(2, 0))) \
		and not restos.ocupa(_celda(AQUI + Vector2(0, 2))), "a lo largo de hacia donde veía")
	var cruzado := _destruir(sim, CAMION, Vector2(20.5, 20.5), Vector2.ONE.normalized())
	verificar(cruzado.ocupa(Vector2i(21, 21)) and cruzado.ocupa(Vector2i(19, 19)) \
		and not cruzado.ocupa(Vector2i(22, 19)) and not cruzado.ocupa(Vector2i(19, 22)), "en diagonal también")
	var soldado := sim.crear_unidad(FUSILERO, 1, Vector2(60.5, 20.5))
	soldado.vida = 0.0
	soldado.sin_remedio = true
	sim.avanzar()
	verificar_igual(sim.defensas.size(), 2, "un soldado no")


func prueba_cubren_a_quien_se_les_pega() -> void:
	var sim := _campo()
	_destruir(sim, TANQUE, AQUI, Vector2.DOWN)
	var junto := AQUI - Vector2(2, 0)
	verificar(sim.mapa.proteccion(junto, AQUI + Vector2(20, 0)) >= 0.5, "del otro lado del casco")
	verificar_igual(sim.mapa.proteccion(junto, AQUI - Vector2(20, 0)), 0.0, "por la espalda no")
	# Y un soldado bajo fuego los usa sin que se lo digan.
	var soldado := sim.crear_unidad(FUSILERO, 0, AQUI - Vector2(4, 0))
	sim.crear_unidad(FUSILERO, 1, AQUI + Vector2(22, 0))
	_segundos(sim, 6.0)
	verificar(soldado.vida <= 0.0 or sim.mapa.mejor_cobertura(_celda(soldado.posicion)) == MapaSim.Cobertura.BAJA, "se cubre solo")


func prueba_los_rodean_si_hay_por_donde_y_nadie_se_queda_encima() -> void:
	var sim := _campo()
	var restos := _destruir(sim, BLINDADO, AQUI, Vector2.DOWN)
	var soldado := sim.crear_unidad(FUSILERO, 0, Vector2(30.5, 20.5))
	sim.ordenar(Orden.mover(0, [soldado.id], Vector2(50.5, 20.5)))
	for i in 200:
		sim.avanzar()
		verificar(not restos.ocupa(_celda(soldado.posicion)), "no pisa el casco")
	verificar(soldado.posicion.distance_to(Vector2(50.5, 20.5)) < 0.3, "llega")
	sim.ordenar(Orden.mover(0, [soldado.id], AQUI))
	_segundos(sim, 6.0)
	verificar(not restos.ocupa(_celda(soldado.posicion)) and soldado.posicion.distance_to(AQUI) < 3.0, "se queda al lado")


func prueba_no_cierran_un_pasillo() -> void:
	for datos: DatosUnidad in [FUSILERO, BLINDADO, CAMION]:
		var sim := _campo(4)
		_destruir(sim, CAMION, AQUI, Vector2.DOWN)
		var quien := sim.crear_unidad(datos, 0, Vector2(28.5, 20.5))
		sim.ordenar(Orden.mover(0, [quien.id], Vector2(54.5, 20.5)))
		_segundos(sim, 30.0)
		verificar(quien.posicion.distance_to(Vector2(54.5, 20.5)) < 1.5, "%s pasa" % datos.nombre)
		verificar_igual(sim.defensas.size(), 1, "sin quitarlos")


func prueba_el_tanque_los_aparta() -> void:
	var sim := _campo(4)
	_destruir(sim, BLINDADO, AQUI, Vector2.DOWN)
	var tanque := sim.crear_unidad(TANQUE, 1, Vector2(28.5, 20.5))
	sim.ordenar(Orden.mover(1, [tanque.id], Vector2(54.5, 20.5)))
	_segundos(sim, 20.0)
	verificar(sim.defensas.is_empty() and tanque.posicion.x > 50.0, "pasa por encima, también de los de su bando")
	verificar_igual(sim.mapa.freno(_celda(AQUI)), 1.0, "y el terreno queda como estaba")


func prueba_los_explosivos_los_deshacen() -> void:
	var sim := _campo()
	_destruir(sim, CAMION)
	sim.ingenieria.golpear(sim, AQUI, Restos.DATOS.vida * 0.6)
	verificar_igual(sim.defensas.size(), 1, "aguantan un golpe")
	sim.ingenieria.golpear(sim, AQUI, Restos.DATOS.vida * 0.6)
	verificar(sim.defensas.is_empty(), "dos no")


func prueba_un_ingeniero_les_saca_chatarra() -> void:
	var sim := _campo()
	var restos := _destruir(sim, TANQUE)
	var ingeniero := sim.crear_unidad(INGENIERO, 0, AQUI - Vector2(8, 0))
	_segundos(sim, 5.0)
	verificar(ingeniero.labora == 0 and sim.defensas.size() == 1, "por su cuenta no los toca")
	sim.ordenar(Orden.retirar(0, [ingeniero.id], restos.id))
	var avisado := 0
	for i in 20 * 20:
		sim.avanzar()
		for evento in sim.eventos:
			if evento.tipo == Simulacion.Evento.CHATARRA:
				avisado = evento.cantidad
	verificar(sim.defensas.is_empty() and ingeniero.tarea == null, "los desarma")
	var vale := roundi(TANQUE.costo * Restos.CHATARRA)
	verificar(avisado == vale and sim.economia.suministros[0] == 1000 + vale, "y saca %d" % vale)


func prueba_no_se_amontonan_sin_fin() -> void:
	var sim := _campo()
	var primeros := _destruir(sim, CAMION, Vector2(4.5, 4.5))
	for i in Restos.MAXIMO:
		_destruir(sim, CAMION, Vector2(4.5 + (i + 1) % 9 * 8, 4.5 + (i + 1) / 9 * 6))
	verificar_igual(sim.defensas.size(), Restos.MAXIMO, "a la vez en el mapa")
	verificar(sim.defensa(primeros.id) == null, "se fueron los más viejos")
	# Uno que cae sobre otro solo ocupa lo que quede libre.
	var encima := _destruir(sim, CAMION, Vector2(4.5 + 8, 4.5 + 1), Vector2.DOWN)
	verificar(encima == null or encima.celdas().all(func(c: Vector2i) -> bool:
		return sim.ingenieria.en_celda(c) == encima), "sin encimarse")


func prueba_no_impiden_construir_ni_cuentan_como_defensas() -> void:
	var sim := _campo()
	sim.crear_edificio(PUESTO, 0, Vector2i(24, 18))
	_destruir(sim, CAMION, AQUI)
	verificar_igual(Ingenieria.cuantas(sim, 0, INGENIERO.defensas[0]) + Ingenieria.cuantas(sim, 1, INGENIERO.defensas[0]), 0, "no cuentan")
	var taller: DatosEdificio = preload("res://datos/edificios/taller.tres")
	sim.construibles = [[taller], []]
	verificar_igual(sim.impedimento(taller, 0, Vector2i(38, 18)), Simulacion.Impedimento.NINGUNO, "se construye encima")
	sim.ordenar(Orden.construir(0, 0, Vector2i(38, 18)))
	sim.avanzar()
	verificar(sim.defensas.is_empty() and sim.edificios.size() == 2, "y la obra los retira")


func prueba_se_guardan_con_la_partida() -> void:
	var sim := _campo()
	var restos := _destruir(sim, TANQUE, AQUI, Vector2(1, 2).normalized())
	var datos := DatosMapa.new()
	for y in 40:
		datos.filas.append(".".repeat(80))
	var copia := EstadoPartida.restaurar(bytes_to_var(var_to_bytes(EstadoPartida.guardar(sim))), MapaSim.desde_datos(datos))
	var suyos := copia.defensa(restos.id)
	verificar(suyos != null and suyos.es_resto() and suyos.vehiculo == TANQUE, "vuelven")
	verificar(suyos.lugar.is_equal_approx(restos.lugar) and suyos.rumbo.is_equal_approx(restos.rumbo), "como estaban")
	verificar_igual(suyos.celdas(), restos.celdas(), "donde estaban")
	verificar(is_equal_approx(copia.mapa.freno(_celda(AQUI)), Restos.DATOS.freno), "y siguen estorbando")
	for i in 60:
		sim.avanzar()
		copia.avanzar()
	verificar_igual(copia.huella(), sim.huella(), "y todo sigue igual")
