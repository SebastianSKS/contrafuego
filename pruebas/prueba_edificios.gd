extends Caso
## Edificios girados, obras que se ayudan, reparaciones y pedidos que se repiten.

const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const INGENIERO := preload("res://datos/unidades/ingeniero.tres")
const PUESTO := preload("res://datos/edificios/puesto_de_mando.tres")
const CUARTEL := preload("res://datos/edificios/cuartel.tres")
const TALLER := preload("res://datos/edificios/taller.tres")
const Impedimento := Simulacion.Impedimento
const DE_LADO := 1


func _campo() -> Simulacion:
	var datos := DatosMapa.new()
	for y in 60:
		datos.filas.append(".".repeat(40) + ("#" if y < 20 else ".") + ".".repeat(39))
	var sim := Simulacion.new(MapaSim.desde_datos(datos), 1)
	sim.crear_edificio(PUESTO, 0, Vector2i(5, 28))
	sim.crear_edificio(PUESTO, 1, Vector2i(70, 28))
	sim.construibles = [[CUARTEL, TALLER], [CUARTEL, TALLER]]
	sim.economia.convoyes.activos = false
	sim.crear_unidad(FUSILERO, 0, Vector2(2.5, 2.5))
	sim.crear_unidad(FUSILERO, 1, Vector2(77.5, 57.5))
	sim.economia.suministros = [5000, 5000]
	return sim


func _segundos(sim: Simulacion, cuantos: float) -> void:
	for i in roundi(cuantos * Simulacion.TICKS_POR_SEGUNDO):
		sim.avanzar()


func prueba_girado_ocupa_su_terreno_de_lado() -> void:
	var sim := _campo()
	for giro in 4:
		sim.ordenar(Orden.construir(0, 0, Vector2i(14, 17 + giro * 8), giro))
	sim.ordenar(Orden.construir(0, 0, Vector2i(24, 30), 7))
	_segundos(sim, 0.1)
	var hechos := sim.edificios.slice(2)
	verificar_igual(hechos.size(), 5, "se levantan todos")
	for giro in 4:
		var suyo: Edificio = hechos[giro]
		verificar_igual(suyo.giro, giro, "guarda su giro")
		verificar_igual(suyo.zona.size, CUARTEL.tamano if giro % 2 == 0 else Vector2i(CUARTEL.tamano.y, CUARTEL.tamano.x),
			"con giro %d ocupa lo que se ve" % giro)
		verificar(not sim.mapa.es_transitable(suyo.zona.end - Vector2i.ONE), "y ahí no se pasa")
	verificar_igual(hechos[4].giro, 3, "siete cuartos de vuelta son tres")
	verificar_igual(hechos[4].datos, CUARTEL, "y sigue siendo lo que se pidió")


func prueba_de_lado_cabe_donde_no_cabia() -> void:
	var sim := _campo()
	# Entre el muro y otro edificio quedan seis metros: no cabe a lo largo y sí de lado.
	sim.crear_edificio(TALLER, 0, Vector2i(28, 4))
	var hueco := Vector2i(35, 5)
	verificar_igual(sim.impedimento(CUARTEL, 0, hueco, 0), Impedimento.OCUPADO, "derecho no cabe")
	verificar_igual(sim.impedimento(CUARTEL, 0, hueco, DE_LADO), Impedimento.NINGUNO, "de lado sí")


func prueba_los_estorbos_son_las_celdas_que_lo_impiden() -> void:
	var sim := _campo()
	verificar(sim.estorbos(Rect2i(16, 40, 6, 4), 0).is_empty(), "donde cabe no hay ninguno")
	var contra_el_muro := sim.estorbos(Rect2i(38, 5, 6, 4), 0)
	verificar(not contra_el_muro.is_empty() and contra_el_muro.all(func(c: Vector2i) -> bool: return c.x == 40),
		"contra un muro, solo el muro: %s" % [contra_el_muro])
	sim.crear_unidad(FUSILERO, 0, Vector2(18.5, 41.5))
	var bajo_el_soldado := sim.estorbos(Rect2i(16, 40, 6, 4), 0)
	verificar(Vector2i(18, 41) in bajo_el_soldado and bajo_el_soldado.all(func(c: Vector2i) -> bool:
		return c.distance_to(Vector2i(18, 41)) < 1.5), "y donde está parado el soldado: %s" % [bajo_el_soldado])
	for lugar: Vector2i in [Vector2i(16, 40), Vector2i(8, 26), Vector2i(4, 27), Vector2i(22, 30), Vector2i(18, 38)]:
		var libre := sim.estorbos(Rect2i(lugar, CUARTEL.tamano), 0).is_empty()
		verificar_igual(libre, sim.impedimento(CUARTEL, 0, lugar) not in [Impedimento.OCUPADO, Impedimento.HAY_SOLDADOS],
			"en %s las celdas rojas dicen lo mismo que la regla" % lugar)


func prueba_un_pedido_se_repite_hasta_que_se_le_diga() -> void:
	var sim := _campo()
	var cuartel := sim.crear_edificio(CUARTEL, 0, Vector2i(16, 30))
	var cual: int = CUARTEL.primeros()[0]
	var dura := CUARTEL.duracion_de(cual)
	var son := CUARTEL.miembros_de(cual).size()
	var antes := sim.unidades.size()
	sim.ordenar(Orden.repetir(0, cuartel.id, cual))
	_segundos(sim, dura * 2.0 + 3.0)
	verificar_igual(sim.unidades.size() - antes, son * 2, "en dos turnos salieron dos")
	verificar_igual(Array(cuartel.cola), [cual], "y ya va el tercero")
	verificar_igual(sim.economia.cuentas[0].tropas, -3 * CUARTEL.costo_de(cual), "pagados uno por uno")
	sim.ordenar(Orden.repetir(0, cuartel.id, -1))
	_segundos(sim, dura * 2.0)
	verificar_igual(sim.unidades.size() - antes, son * 3, "al parar solo termina el que estaba")
	verificar(cuartel.cola.is_empty(), "y no pide más")


func prueba_repetir_espera_a_que_alcance_y_cancelar_lo_detiene() -> void:
	var sim := _campo()
	var cuartel := sim.crear_edificio(CUARTEL, 0, Vector2i(16, 30))
	var cual: int = CUARTEL.primeros()[0]
	sim.economia.suministros[0] = 0
	sim.ordenar(Orden.repetir(0, cuartel.id, cual))
	_segundos(sim, 2.0)
	verificar(cuartel.cola.is_empty() and cuartel.repite == cual, "sin dinero espera sin olvidarlo")
	sim.economia.suministros[0] = CUARTEL.costo_de(cual)
	_segundos(sim, 1.0)
	verificar_igual(Array(cuartel.cola), [cual], "en cuanto alcanza, lo pide")
	verificar(sim.economia.suministros[0] < CUARTEL.costo_de(cual), "y lo paga")
	sim.ordenar(Orden.cancelar_recluta(0, cuartel.id))
	_segundos(sim, 2.0)
	verificar(cuartel.cola.is_empty() and cuartel.repite == -1, "cancelar el que queda también deja de repetir")
	verificar(sim.economia.suministros[0] >= CUARTEL.costo_de(cual), "y devuelve lo pagado")
	sim.ordenar(Orden.repetir(1, cuartel.id, cual))
	sim.ordenar(Orden.repetir(0, cuartel.id, 99))
	_segundos(sim, 0.2)
	verificar_igual(cuartel.repite, -1, "ni el rival ni un número que no existe lo encienden")


func prueba_los_ingenieros_apuran_la_obra() -> void:
	var tardo: Array[float] = []
	for cuantos: int in [0, 1, 3]:
		var sim := _campo()
		var ids: PackedInt32Array = []
		for i in cuantos:
			ids.append(sim.crear_unidad(INGENIERO, 0, Vector2(18.5 + i, 36.5)).id)
		sim.ordenar(Orden.construir(0, 0, Vector2i(16, 30)))
		sim.avanzar()
		var obra: Edificio = sim.edificios[2]
		if ids:
			sim.ordenar(Orden.reparar(0, ids, obra.id))
		while not obra.terminado() and sim.tick < 1200:
			sim.avanzar()
		tardo.append(sim.tick / float(Simulacion.TICKS_POR_SEGUNDO))
		verificar_igual(obra.vida, CUARTEL.vida, "queda entera")
		_segundos(sim, 0.2)
		for id in ids:
			verificar(sim.unidad(id).tarea == null, "y el ingeniero queda libre")
	verificar(absf(tardo[0] - CUARTEL.duracion) < 0.3, "sin nadie, lo que dice: %.1f s" % tardo[0])
	verificar(absf(tardo[1] - tardo[0] / 1.35) < 1.0, "con uno, un tercio más rápido: %.1f s" % tardo[1])
	verificar(absf(tardo[2] - tardo[0] / 2.05) < 1.0, "con tres, el doble: %.1f s" % tardo[2])


func prueba_un_ingeniero_repara_lo_danado_por_orden_o_por_su_cuenta() -> void:
	for con_orden: bool in [true, false]:
		var sim := _campo()
		var cuartel := sim.crear_edificio(CUARTEL, 0, Vector2i(16, 30))
		cuartel.vida = CUARTEL.vida - 150.0
		var suyo := sim.crear_unidad(INGENIERO, 0, Vector2(20.5, 42.5) if not con_orden else Vector2(30.5, 45.5))
		if con_orden:
			sim.ordenar(Orden.reparar(0, [suyo.id], cuartel.id))
		_segundos(sim, 16.0)
		verificar_igual(cuartel.vida, CUARTEL.vida, "%s: queda como nuevo" % ("con orden" if con_orden else "por su cuenta"))
		verificar(suyo.labora == 0 and suyo.tarea == null, "y termina")
	var otra := _campo()
	var ajeno := otra.crear_edificio(CUARTEL, 1, Vector2i(50, 30))
	ajeno.vida = 300.0
	var mio := otra.crear_unidad(INGENIERO, 0, Vector2(48.5, 31.5))
	mio.sin_fuego = true
	otra.ordenar(Orden.reparar(0, [mio.id], ajeno.id))
	_segundos(otra, 5.0)
	verificar_igual(ajeno.vida, 300.0, "lo del rival no se repara")


func prueba_con_el_enemigo_a_la_vista_no_se_pone_a_reparar_solo() -> void:
	var sim := _campo()
	var cuartel := sim.crear_edificio(CUARTEL, 0, Vector2i(16, 30))
	cuartel.vida = 300.0
	var suyo := sim.crear_unidad(INGENIERO, 0, Vector2(26.5, 31.5))
	var rival := sim.crear_unidad(FUSILERO, 1, Vector2(48.5, 31.5))
	rival.vida = 100000.0
	suyo.vida = 100000.0
	_segundos(sim, 6.0)
	verificar(cuartel.vida <= 300.0, "primero pelea")
	verificar(suyo.posicion.distance_to(Vector2(26.5, 31.5)) < IASoldado.RADIO + 0.5, "y no deja su lugar para ir a trabajar")


func prueba_guardar_a_media_obra_y_repitiendo() -> void:
	var sim := _campo()
	var cuartel := sim.crear_edificio(CUARTEL, 0, Vector2i(16, 30))
	sim.ordenar(Orden.repetir(0, cuartel.id, CUARTEL.primeros()[1]))
	sim.ordenar(Orden.construir(0, 1, Vector2i(16, 40), DE_LADO))
	var ingeniero := sim.crear_unidad(INGENIERO, 0, Vector2(25.5, 42.5))
	_segundos(sim, 1.0)
	sim.ordenar(Orden.reparar(0, [ingeniero.id], sim.edificios[-1].id))
	_segundos(sim, 6.0)
	var datos := DatosMapa.new()
	for y in 60:
		datos.filas.append(".".repeat(40) + ("#" if y < 20 else ".") + ".".repeat(39))
	var copia := EstadoPartida.restaurar(bytes_to_var(var_to_bytes(EstadoPartida.guardar(sim))), MapaSim.desde_datos(datos))
	verificar(copia != null, "se abre")
	verificar_igual(copia.edificios[-1].giro, DE_LADO, "sigue de lado")
	verificar_igual(copia.edificios[2].repite, cuartel.repite, "y repitiendo")
	for i in 40 * Simulacion.TICKS_POR_SEGUNDO:
		sim.avanzar()
		copia.avanzar()
	verificar_igual(copia.huella(), sim.huella(), "40 s después son iguales")
