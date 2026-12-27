extends Caso
## Los camiones de suministros y la camioneta: rutas, botín, obediencia y emboscadas.

const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const BLINDADO := preload("res://datos/unidades/blindado.tres")
const CAMIONETA := preload("res://datos/unidades/camioneta.tres")
const CAMION := preload("res://datos/unidades/camion.tres")
const PUESTO := preload("res://datos/edificios/puesto_de_mando.tres")
const TALLER := preload("res://datos/edificios/taller.tres")
const VARN := preload("res://datos/mapas/paso_de_varn.tres")


## 80 x 40 sin obstáculos, con el Puesto a la izquierda y un punto en cada x.
func _campo(puntos: Array = [40.5], semilla := 1) -> Simulacion:
	var datos := DatosMapa.new()
	for y in 40:
		datos.filas.append(".".repeat(80))
	var sim := Simulacion.new(MapaSim.desde_datos(datos), semilla)
	sim.crear_edificio(PUESTO, 0, Vector2i(3, 18))
	for x: float in puntos:
		var punto := PuntoSuministro.new()
		punto.lugar = Vector2(x, 20.5)
		punto.bando = 0
		punto.dominio = 1.0
		sim.economia.puntos.append(punto)
	return sim


func _segundos(sim: Simulacion, cuantos: float) -> void:
	for i in roundi(cuantos * Simulacion.TICKS_POR_SEGUNDO):
		sim.avanzar()


## Avanza hasta que se cumpla. Devuelve los segundos que tardó, o INF.
func _hasta(sim: Simulacion, limite: float, condicion: Callable) -> float:
	for i in int(limite * Simulacion.TICKS_POR_SEGUNDO):
		if condicion.call():
			return i * Simulacion.DURACION_TICK
		sim.avanzar()
	return INF


## Lo cobrado aparte de lo que pagan los puntos.
func _extra(sim: Simulacion, desde: int) -> int:
	return sim.economia.suministros[0] - desde \
		- sim.economia.pago(0) * (sim.tick / Economia.TICKS_POR_PAGO)


func prueba_trabaja_solo_y_el_punto_paga_igual() -> void:
	var sim := _campo()
	var camion := sim.crear_unidad(CAMION, 0, Vector2(12, 20))
	var habia := sim.economia.suministros[0]
	var trae := Acarreo.carga_de(sim, CAMION, 0, 0)
	verificar_igual(trae, 18, "medio suministro por metro")
	verificar(_hasta(sim, 30.0, func() -> bool: return camion.carga > 0) < INF, "carga sin que nadie se lo pida")
	verificar_igual(_extra(sim, habia), 0, "cargar todavía no paga")
	verificar(_hasta(sim, 30.0, func() -> bool: return camion.carga == 0) < INF, "y lo entrega")
	verificar_igual(_extra(sim, habia), trae, "llega completo y aparte del pago del punto")
	verificar(sim.eventos.any(func(e: Dictionary) -> bool:
		return e.tipo == Simulacion.Evento.ENTREGA and e.cantidad == trae), "y se avisa")
	verificar(_hasta(sim, 60.0, func() -> bool: return _extra(sim, habia) == trae * 2) < INF, "sigue dando vueltas")


func prueba_un_camion_por_punto_y_mas_lejos_trae_mas() -> void:
	var sim := _campo([30.5, 60.5])
	var camiones: Array[Unidad] = []
	for i in 3:
		camiones.append(sim.crear_unidad(CAMION, 0, Vector2(12, 14 + i * 5)))
	_segundos(sim, 2.0)
	var rutas := camiones.map(func(u: Unidad) -> int: return u.punto)
	rutas.sort()
	verificar_igual(rutas, [-1, 0, 1], "cada punto lleva un camión y el tercero espera")
	verificar(Acarreo.carga_de(sim, CAMION, 0, 1) > Acarreo.carga_de(sim, CAMION, 0, 0) + 10, "lejos paga más")
	sim.economia.puntos[1].bando = 1
	_segundos(sim, 1.0)
	verificar(not camiones.any(func(u: Unidad) -> bool: return u.punto == 1), "si se pierde el punto, lo deja")


func prueba_ir_lejos_conviene() -> void:
	var datos := DatosMapa.new()
	for y in 40:
		datos.filas.append(".".repeat(200))
	var sim := Simulacion.new(MapaSim.desde_datos(datos))
	var casa := sim.crear_edificio(PUESTO, 0, Vector2i(3, 18)).centro()
	for metros: float in [40.0, 60.0, 160.0]:
		var punto := PuntoSuministro.new()
		punto.lugar = casa + Vector2(metros, 0)
		punto.bando = 0
		punto.dominio = 1.0
		sim.economia.puntos.append(punto)
	verificar_igual(range(3).map(func(i: int) -> int: return Acarreo.carga_de(sim, CAMION, 0, i)), [20, 30, 105],
		"medio por metro y, desde 60 m, tres cuartos")
	var rinden: Array[float] = []
	for i: int in [0, 2]:
		var camion := sim.crear_unidad(CAMION, 0, casa + Vector2(9, 0))
		sim.ordenar(Orden.mover(0, [camion.id], sim.economia.puntos[i].lugar))
		_hasta(sim, 120.0, func() -> bool: return camion.carga > 0)
		_hasta(sim, 120.0, func() -> bool: return camion.carga == 0)
		var tardo := _hasta(sim, 200.0, func() -> bool: return camion.carga > 0) + _hasta(sim, 120.0, func() -> bool: return camion.carga == 0)
		rinden.append(Acarreo.carga_de(sim, CAMION, 0, i) * 60.0 / tardo)
		camion.vida = 0.0
		sim.avanzar()
	print("         por minuto: a 40 m, %.0f; a 160 m, %.0f" % [rinden[0], rinden[1]])
	verificar(rinden[1] > rinden[0] * 1.5, "por minuto, lejos rinde la mitad más")


func prueba_la_computadora_manda_su_camion_a_lo_que_mas_paga() -> void:
	var sim := _campo([24.5, 60.5])
	sim.crear_edificio(PUESTO, 1, Vector2i(72, 18))
	for punto in sim.economia.puntos:
		punto.bando = 1
		punto.dominio = -1.0
	var camion := sim.crear_unidad(CAMION, 1, Vector2(66, 20))
	var comandante := Comandante.new(1, sim.mapa, 3)
	var avanza := func(segundos: int) -> void:
		for i in segundos * Simulacion.TICKS_POR_SEGUNDO:
			comandante.avanzar(sim)
			sim.avanzar()
	avanza.call(12)
	verificar_igual(camion.punto, 0, "va al de lejos, que paga más")
	camion.posicion = Vector2(66, 20)
	Acarreo.ordenar(sim, camion, sim.nucleo(1).fachada(camion.posicion))
	sim.crear_unidad(FUSILERO, 1, Vector2(34, 14))
	var duro: DatosUnidad = FUSILERO.duplicate()
	duro.vida = 1000000.0
	sim.crear_unidad(duro, 0, Vector2(24, 14)).sin_fuego = true
	avanza.call(12)
	verificar_igual(camion.punto, 1, "con un enemigo ahí, al seguro")


func prueba_la_orden_del_jugador_gana() -> void:
	var sim := _campo([30.5, 60.5])
	var camion := sim.crear_unidad(CAMION, 0, Vector2(12, 20))
	var otro := sim.crear_unidad(CAMION, 0, Vector2(12, 26))
	_segundos(sim, 2.0)
	verificar_igual(camion.punto, 0, "eligió el cercano")
	sim.ordenar(Orden.alto(0, [camion.id]))
	_segundos(sim, 1.0)
	var quieto := camion.posicion
	_segundos(sim, 20.0)
	verificar(camion.posicion.distance_to(quieto) < 0.5, "con alto no se mueve")
	sim.ordenar(Orden.mover(0, [camion.id], Vector2(20, 35)))
	_segundos(sim, 25.0)
	verificar(camion.posicion.distance_to(Vector2(20, 35)) < 2.0, "va a donde le dicen y ahí se queda")
	sim.ordenar(Orden.mover(0, [camion.id], Vector2(60.5, 20.5)))
	sim.avanzar()
	verificar(camion.punto == 1 and otro.punto != 1, "un punto propio es su nueva ruta, y el otro la suelta")
	verificar(_hasta(sim, 60.0, func() -> bool: return camion.carga > 25) < INF, "y carga ahí")
	sim.ordenar(Orden.alto(0, [camion.id]))
	_segundos(sim, 1.0)
	sim.ordenar(Orden.mover(0, [camion.id], Vector2(10, 20)))
	verificar(_hasta(sim, 40.0, func() -> bool: return camion.carga == 0) < INF, "junto al Puesto entrega")
	_segundos(sim, 2.0)
	verificar(camion.acarrea and camion.punto != -1, "y vuelve a trabajar solo")


func prueba_sale_del_taller_a_trabajar() -> void:
	var sim := _campo()
	var taller := sim.crear_edificio(TALLER, 0, Vector2i(12, 28))
	sim.economia.suministros[0] = 100
	sim.ordenar(Orden.reunir(0, taller.id, Vector2(70, 5)))
	sim.ordenar(Orden.reclutar(0, taller.id, 2))
	_segundos(sim, 13.0)
	verificar_igual(sim.unidades.size(), 1, "sale por 100")
	verificar(sim.unidades[0].acarrea and sim.unidades[0].punto == 0, "no espera en la reunión")


func prueba_quien_lo_embosca_se_lleva_la_mitad() -> void:
	var sim := _campo()
	var camion := sim.crear_unidad(CAMION, 0, Vector2(35, 20))
	_hasta(sim, 30.0, func() -> bool: return camion.carga > 0)
	var carga := camion.carga
	var habia := sim.economia.suministros[1]
	for i in 4:
		sim.crear_unidad(FUSILERO, 1, Vector2(28, 14 + i))
	verificar(_hasta(sim, 20.0, func() -> bool: return sim.unidad(camion.id) == null) < INF,
		"cuatro fusileros bastan: no tiene blindaje")
	verificar_igual(sim.economia.suministros[1] - habia, roundi(carga * 0.5), "la mitad es botín")
	var baja: Dictionary = sim.eventos.filter(func(e: Dictionary) -> bool: return e.tipo == Simulacion.Evento.BAJA)[0]
	verificar(baja.camion and baja.carga == carga and baja.botin == roundi(carga * 0.5), "y se avisa cuánto")
	verificar_igual(sim.bajas[0], 1, "cuenta como baja")


func prueba_el_camion_no_ataca_ni_persigue() -> void:
	var sim := _campo([])
	var camion := sim.crear_unidad(CAMION, 0, Vector2(12, 20))
	var rival := sim.crear_unidad(FUSILERO, 1, Vector2(30, 20))
	rival.vida = 100000.0
	_segundos(sim, 1.0)
	sim.ordenar(Orden.atacar(0, [camion.id], rival.id))
	_segundos(sim, 2.0)
	verificar(camion.tarea == null and camion.objetivo == 0, "sin arma, ignora la orden de atacar")


func prueba_las_balas_detienen_a_la_camioneta_y_no_al_blindado() -> void:
	var restante := {}
	for datos: DatosUnidad in [CAMIONETA, BLINDADO]:
		var sim := _campo([])
		var blanco := sim.crear_unidad(datos, 0, Vector2(40, 20))
		for i in 4:
			sim.crear_unidad(FUSILERO, 1, Vector2(60, 17 + i * 2)).vida = 100000.0
		_segundos(sim, 12.0)
		restante[datos] = blanco.vida / datos.vida
	verificar(restante[CAMIONETA] <= 0.0, "cuatro fusileros la destruyen: %.2f" % restante[CAMIONETA])
	verificar(restante[BLINDADO] > 0.8, "al blindado casi nada: %.2f" % restante[BLINDADO])


func prueba_la_camioneta_alcanza_y_destruye_al_camion() -> void:
	var ganadas := 0
	for semilla in range(1, 9):
		var sim := _campo([60.5], semilla)
		var camion := sim.crear_unidad(CAMION, 0, Vector2(50, 20))
		var cazadora := sim.crear_unidad(CAMIONETA, 1, Vector2(70, 35))
		_segundos(sim, 1.0)
		sim.ordenar(Orden.atacar(1, [cazadora.id], camion.id))
		_segundos(sim, 40.0)
		ganadas += int(sim.unidad(camion.id) == null)
	verificar(ganadas >= 7, "lo caza %d de 8 veces" % ganadas)


func prueba_llega_a_todos_los_puntos_del_mapa() -> void:
	for bando in 2:
		var mapa := MapaSim.desde_datos(VARN)
		var sim := Simulacion.new(mapa)
		var puesto := sim.crear_edificio(PUESTO, bando, mapa.puesto_jugador if bando == 0 else mapa.puesto_enemigo)
		for lugar in VARN.puntos_suministro:
			var punto := PuntoSuministro.new()
			punto.lugar = lugar
			punto.bando = bando
			sim.economia.puntos.append(punto)
			sim.crear_unidad(CAMION, bando, puesto.centro() + Vector2(0, 9 if bando == 1 else -9))
		var entregaron := {}
		for i in 150 * Simulacion.TICKS_POR_SEGUNDO:
			sim.avanzar()
			for evento in sim.eventos:
				if evento.tipo == Simulacion.Evento.ENTREGA:
					entregaron[evento.id] = entregaron.get(evento.id, 0) + 1
		verificar_igual(entregaron.size(), 4, "los cuatro entregan, bando %d: %s" % [bando, entregaron])


func prueba_se_guarda_a_medio_viaje() -> void:
	var sim := _campo([30.5, 60.5])
	for i in 2:
		sim.crear_unidad(CAMION, 0, Vector2(12, 16 + i * 6))
	_segundos(sim, 14.0)
	verificar(sim.unidades.any(func(u: Unidad) -> bool: return u.carga > 0 or u.faena > 0), "alguno va a medias")
	var datos := DatosMapa.new()
	for y in 40:
		datos.filas.append(".".repeat(80))
	var copia := EstadoPartida.restaurar(EstadoPartida.guardar(sim), MapaSim.desde_datos(datos))
	verificar_igual(copia.huella(), sim.huella(), "igual al cargar")
	_segundos(sim, 30.0)
	_segundos(copia, 30.0)
	verificar_igual(copia.huella(), sim.huella(), "y sigue igual después")


func prueba_el_comandante_acarrea_y_embosca() -> void:
	var sim := _campo([40.5])
	var punto := sim.economia.puntos[0]
	punto.bando = 1
	punto.dominio = -1.0
	sim.crear_edificio(PUESTO, 1, Vector2i(72, 18))
	sim.crear_edificio(TALLER, 1, Vector2i(66, 28))
	for i in 9:
		sim.crear_unidad(FUSILERO, 1, Vector2(68, 6 + i))
	sim.economia.suministros[1] = 150
	var comandante := Comandante.new(1, sim.mapa, 3)
	for i in 60 * Simulacion.TICKS_POR_SEGUNDO:
		comandante.avanzar(sim)
		sim.avanzar()
	verificar(sim.unidades.any(func(u: Unidad) -> bool: return u.bando == 1 and Acarreo.es_camion(u.datos)),
		"con un punto y un taller, pide un camión")
	# Ahora el punto es del jugador y tiene una camioneta libre.
	for unidad in sim.unidades:
		if unidad.bando == 1:
			unidad.vida = 0.0
	punto.bando = 0
	punto.dominio = 1.0
	var camion := sim.crear_unidad(CAMION, 0, Vector2(12, 20))
	var cazadora := sim.crear_unidad(CAMIONETA, 1, Vector2(68, 14))
	sim.economia.suministros[1] = 0
	var cayo := false
	for i in 90 * Simulacion.TICKS_POR_SEGUNDO:
		comandante.avanzar(sim)
		sim.avanzar()
		cayo = cayo or sim.unidad(camion.id) == null
	verificar(cayo, "la camioneta espera en el punto y destruye el camión (quedó en %s)" % cazadora.posicion)
