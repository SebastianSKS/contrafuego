extends Caso
## Mapas nevados: hielo que se cruza a pie y no en vehículo, campo lento y huellas.

const Celda := MapaSim.Celda
const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const BLINDADO := preload("res://datos/unidades/blindado.tres")
const VARN := "res://datos/mapas/paso_de_varn.tres"
const INVIERNO := "res://datos/mapas/varn_invierno.tres"


## Un río de arriba abajo en x 20 a 25, con un puente en la orilla de abajo.
func _datos(nieve: bool, puente := true) -> DatosMapa:
	var datos := DatosMapa.new()
	datos.nieve = nieve
	for y in 40:
		var medio := "PPPPPP" if puente and y >= 32 and y < 38 else "~~~~~~"
		datos.filas.append(".".repeat(20) + medio + ".".repeat(24))
	return datos


func _tardar(sim: Simulacion, unidad: Unidad, meta: Vector2) -> float:
	sim.ordenar(Orden.mover(unidad.bando, [unidad.id], meta))
	sim.avanzar()
	var inicio := sim.tick
	while unidad.tarea and sim.tick < inicio + 2400:
		sim.avanzar()
	return (sim.tick - inicio) / float(Simulacion.TICKS_POR_SEGUNDO)


func prueba_solo_con_nieve_el_agua_es_hielo() -> void:
	var seco := MapaSim.desde_datos(_datos(false))
	var nevado := MapaSim.desde_datos(_datos(true))
	verificar_igual(seco.tipo(Vector2i(22, 5)), Celda.AGUA, "sin nieve sigue siendo agua")
	verificar(not seco.es_transitable(Vector2i(22, 5)), "y no se pasa")
	verificar_igual(nevado.tipo(Vector2i(22, 5)), Celda.HIELO, "con nieve es hielo")
	verificar(nevado.es_transitable(Vector2i(22, 5)), "y se pisa")
	verificar(nevado.estorba_a_vehiculos(Vector2i(22, 5)), "pero no aguanta un vehículo")
	verificar_igual(nevado.estorbos_de_vehiculo()[5 * nevado.ancho + 22], 1, "también al revisar el mapa entero")
	verificar(not nevado.esta_despejado(Rect2i(21, 5, 3, 3)), "encima no se construye")


func prueba_a_pie_se_cruza_el_hielo_y_en_vehiculo_solo_por_el_puente() -> void:
	var sim := Simulacion.new(MapaSim.desde_datos(_datos(true)), 1)
	var soldado := sim.crear_unidad(FUSILERO, 0, Vector2(12.5, 6.5))
	var pasos := {}
	sim.ordenar(Orden.mover(0, [soldado.id], Vector2(34.5, 6.5)))
	sim.avanzar()
	while soldado.tarea and sim.tick < 2400:
		sim.avanzar()
		pasos[sim.mapa.tipo(Vector2i(soldado.posicion.floor()))] = true
	verificar(soldado.posicion.distance_to(Vector2(34.5, 6.5)) < 2.0, "el soldado llega")
	verificar(pasos.has(Celda.HIELO), "por el hielo")
	var carro := sim.crear_unidad(BLINDADO, 0, Vector2(10.5, 20.5))
	pasos.clear()
	sim.ordenar(Orden.mover(0, [carro.id], Vector2(36.5, 20.5)))
	sim.avanzar()
	while carro.tarea and sim.tick < 6000:
		sim.avanzar()
		pasos[sim.mapa.tipo(Vector2i(carro.posicion.floor()))] = true
	verificar(carro.posicion.distance_to(Vector2(36.5, 20.5)) < 3.0, "el blindado llega")
	verificar(pasos.has(Celda.PUENTE) and not pasos.has(Celda.HIELO), "y solo por el puente")


func prueba_sin_puente_el_vehiculo_no_cruza() -> void:
	var sim := Simulacion.new(MapaSim.desde_datos(_datos(true, false)), 1)
	var carro := sim.crear_unidad(BLINDADO, 0, Vector2(10.5, 20.5))
	_tardar(sim, carro, Vector2(36.5, 20.5))
	verificar(carro.posicion.x < 21.0, "se queda en su orilla: x %.1f" % carro.posicion.x)


func prueba_en_la_nieve_se_anda_mas_despacio_y_en_el_hielo_mas() -> void:
	var tiempos: Array[float] = []
	for nieve: bool in [false, true]:
		var sim := Simulacion.new(MapaSim.desde_datos(_datos(nieve)), 1)
		tiempos.append(_tardar(sim, sim.crear_unidad(FUSILERO, 0, Vector2(28.5, 4.5)), Vector2(28.5, 28.5)))
	var veces := tiempos[1] / tiempos[0]
	verificar(veces > 1.05 and veces < 1.25, "un poco más: %.1f contra %.1f s" % [tiempos[1], tiempos[0]])
	var mapa := MapaSim.desde_datos(_datos(true))
	verificar(mapa.freno_al_andar(Vector2i(22, 5)) < mapa.freno_al_andar(Vector2i(5, 5)), "el hielo frena más que la nieve")
	verificar_igual(mapa.freno_al_andar(Vector2i(22, 34)), 1.0, "el puente no frena")


func prueba_varn_en_invierno_es_el_mismo_pueblo() -> void:
	var seco: DatosMapa = load(VARN)
	var nevado: DatosMapa = load(INVIERNO)
	verificar(nevado.nieve and not seco.nieve, "solo uno está nevado")
	verificar_igual(nevado.filas, seco.filas, "mismo trazo: si cambia Varn, se corre invierno.py")
	verificar_igual(nevado.puntos_suministro, seco.puntos_suministro, "mismos puntos")
	verificar_igual(EstadoPartida.restaurar_mapa(EstadoPartida.guardar_mapa(nevado)), nevado, "se guarda y se abre")


func prueba_quien_pasa_deja_huellas_y_solo_si_se_ve() -> void:
	var datos := _datos(true)
	var mapa := MapaSim.desde_datos(datos)
	var suelo := VistaMapa.new()
	suelo.dibujar(mapa, datos)
	var invierno := Invierno.new()
	var sol := DirectionalLight3D.new()
	invierno.preparar(mapa, suelo, sol, Environment.new())
	var sim := Simulacion.new(mapa, 1)
	var mio := sim.crear_unidad(FUSILERO, 0, Vector2(4.5, 4.5))
	var suyo := sim.crear_unidad(FUSILERO, 1, Vector2(44.5, 34.5))
	sim.ordenar(Orden.mover(0, [mio.id], Vector2(4.5, 20.5)))
	sim.ordenar(Orden.mover(1, [suyo.id], Vector2(44.5, 20.5)))
	for i in 160:
		sim.avanzar()
		invierno.actualizar(sim, Vector2.ZERO, 0.05)
	var huellas := [0, 0]
	for y in range(20, 35):
		for x in 16:
			var lejos := Vector2(x, 0) / Invierno.DETALLE
			for lado in 2:
				huellas[lado] += int(invierno.pisado(Vector2([2.5, 42.5][lado], [y - 12, y][lado]) + lejos))
	verificar(huellas[0] > 5, "el mío deja pisadas: %d" % huellas[0])
	if not VistaUnidades.la_ve_el_jugador(sim, suyo):
		verificar_igual(huellas[1], 0, "las del enemigo que no veo no lo delatan")
	Invierno.cubrir(false)
	invierno.free()
	suelo.free()
	sol.free()
