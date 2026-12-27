extends Caso
## Tanque, mortero y obús: cómo tiran, por dónde se les entra y que lo que ya
## existía alcanza para frenarlos.

const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const ANTIBLINDAJE := preload("res://datos/unidades/antiblindaje.tres")
const OPERADOR := preload("res://datos/unidades/operador_dron.tres")
const CAMIONETA := preload("res://datos/unidades/camioneta.tres")
const BLINDADO := preload("res://datos/unidades/blindado.tres")
const TANQUE := preload("res://datos/unidades/tanque.tres")
const MORTERO := preload("res://datos/unidades/morterista.tres")
const OBUS := preload("res://datos/unidades/obus.tres")
const PUESTO := preload("res://datos/edificios/puesto_de_mando.tres")
const CUARTEL := preload("res://datos/edificios/cuartel.tres")
const TALLER := preload("res://datos/edificios/taller.tres")
const TRINCHERA := preload("res://datos/defensas/trinchera.tres")
const MINAS := preload("res://datos/defensas/minas.tres")
const VARN := preload("res://datos/mapas/paso_de_varn.tres")


## 120 x 40 de suelo libre, con un muro alto en x = 40 si se pide.
func _campo(semilla := 1, con_muro := false) -> Simulacion:
	var datos := DatosMapa.new()
	for y in 40:
		datos.filas.append(".".repeat(40) + ("#" if con_muro and y > 2 else ".") + ".".repeat(79))
	return Simulacion.new(MapaSim.desde_datos(datos), semilla)


func _segundos(sim: Simulacion, cuantos: float) -> void:
	for i in roundi(cuantos * Simulacion.TICKS_POR_SEGUNDO):
		sim.avanzar()


## De tanta vida que aguanta toda la prueba, y sin arma.
func _maniqui(normal: DatosUnidad) -> DatosUnidad:
	var datos: DatosUnidad = normal.duplicate()
	datos.vida = 1000000.0
	datos.arma = preload("res://datos/armas/sin_arma.tres")
	return datos


func _disparos_de(sim: Simulacion, id: int, segundos: float) -> Array[Dictionary]:
	var hechos: Array[Dictionary] = []
	for i in roundi(segundos * Simulacion.TICKS_POR_SEGUNDO):
		sim.avanzar()
		for evento in sim.eventos:
			if evento.tipo == Simulacion.Evento.DISPARO and evento.id == id:
				hechos.append(evento)
	return hechos


func _por_semilla(cuantas: int, partida: Callable) -> int:
	var resultados: PackedInt32Array = []
	resultados.resize(cuantas)
	var aparte := func(i: int) -> void: resultados[i] = int(partida.call(i + 1))
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(aparte, cuantas))
	return Array(resultados).reduce(func(a: int, b: int) -> int: return a + b, 0)


func prueba_el_mortero_tira_sobre_el_muro_solo_si_alguien_ve() -> void:
	var sim := _campo(1, true)
	var mortero := sim.crear_unidad(MORTERO, 0, Vector2(20.5, 20.5))
	var enemigo := sim.crear_unidad(_maniqui(FUSILERO), 1, Vector2(55.5, 20.5))
	verificar_igual(_disparos_de(sim, mortero.id, 10.0).size(), 0, "nadie lo ve: no tira")
	sim.crear_unidad(_maniqui(FUSILERO), 0, Vector2(50.5, 30.5))
	verificar(_disparos_de(sim, mortero.id, 20.0).size() >= 3, "un compañero lo ve: tira por encima")
	_segundos(sim, 4.0)
	verificar(enemigo.vida < enemigo.datos.vida, "y le hace daño")


func prueba_de_cerca_no_puede_tirar() -> void:
	var sim := _campo()
	var mortero := sim.crear_unidad(MORTERO, 0, Vector2(20.5, 20.5))
	sim.crear_unidad(_maniqui(FUSILERO), 1, Vector2(30.5, 20.5))
	verificar_igual(_disparos_de(sim, mortero.id, 10.0).size(), 0, "a 10 m no puede")
	var enemigo := sim.unidades[1]
	sim.ordenar(Orden.atacar(0, [mortero.id], enemigo.id))
	_segundos(sim, 3.0)
	verificar(mortero.posicion.distance_to(Vector2(20.5, 20.5)) < 0.5, "y no camina hacia él")


func prueba_se_prepara_despues_de_moverse_y_se_delata_al_tirar() -> void:
	var sim := _campo(1, true)
	var obus := sim.crear_unidad(OBUS, 0, Vector2(10.5, 20.5))
	sim.crear_unidad(_maniqui(FUSILERO), 0, Vector2(50.5, 20.5))
	sim.crear_unidad(_maniqui(FUSILERO), 1, Vector2(70.5, 20.5))
	sim.ordenar(Orden.mover(0, [obus.id], Vector2(20.5, 20.5)))
	var paro := 0
	while sim.tick < 1200 and obus.disparo_en < 0:
		sim.avanzar()
		if obus.camina():
			paro = sim.tick
			verificar(not sim.es_visible(obus), "tras el muro nadie lo ve")
	var espera := (obus.disparo_en - paro) / 20.0
	verificar(espera >= 3.9 and espera < 5.0, "tarda %.1f s en quedar listo" % espera)
	verificar(sim.es_visible(obus), "al tirar queda a la vista")
	_segundos(sim, 3.5)
	verificar(not sim.es_visible(obus), "y luego se pierde otra vez")


func prueba_bombardear_un_lugar_es_una_salva_y_obedece() -> void:
	var sim := _campo(1, true)
	var mortero := sim.crear_unidad(MORTERO, 0, Vector2(20.5, 20.5))
	var lejos := Vector2(100.5, 20.5)
	sim.ordenar(Orden.bombardear(0, [mortero.id], Vector2(60.5, 20.5)))
	var tiros := _disparos_de(sim, mortero.id, 40.0)
	verificar_igual(tiros.size(), Combate.SALVA, "una orden es una salva")
	verificar(mortero.tarea == null and mortero.posicion.distance_to(Vector2(20.5, 20.5)) < 0.5, "sin moverse")
	for tiro in tiros:
		verificar(tiro.hasta.distance_to(Vector2(60.5, 20.5)) <= MORTERO.arma.dispersion * Combate.A_CIEGAS, "cae cerca")
	sim.ordenar(Orden.bombardear(0, [mortero.id], lejos))
	tiros = _disparos_de(sim, mortero.id, 60.0)
	verificar_igual(tiros.size(), Combate.SALVA, "si no alcanza, se acerca y tira")
	verificar(tiros[0].desde.distance_to(lejos) <= MORTERO.arma.alcance, "desde donde alcanza")
	sim.ordenar(Orden.bombardear(0, [mortero.id], Vector2(60.5, 20.5)))
	_segundos(sim, 2.0)
	sim.ordenar(Orden.mover(0, [mortero.id], Vector2(20.5, 35.5)))
	sim.avanzar()
	sim.avanzar()
	verificar(mortero.camina(), "otra orden lo saca del bombardeo de inmediato")
	# A quien no es artillero la orden no le dice nada.
	var fusilero := sim.crear_unidad(FUSILERO, 0, Vector2(10.5, 10.5))
	sim.ordenar(Orden.bombardear(0, [fusilero.id], lejos))
	sim.avanzar()
	verificar(fusilero.tarea == null, "un fusilero no bombardea")


func prueba_a_ciegas_se_desvia_mas() -> void:
	var desvios: Array[float] = []
	for con_observador: bool in [true, false]:
		var sim := _campo(3)
		var datos: DatosUnidad = OBUS.duplicate()
		datos.arma = OBUS.arma.duplicate()
		datos.arma.pausa = 0.2
		datos.vision = 10.0
		var obus := sim.crear_unidad(datos, 0, Vector2(10.5, 20.5))
		if con_observador:
			sim.crear_unidad(_maniqui(FUSILERO), 0, Vector2(70.5, 30.5))
		var suma := 0.0
		var tiros: Array[Dictionary] = []
		for i in 20:
			sim.ordenar(Orden.bombardear(0, [obus.id], Vector2(80.5, 20.5), i > 0))
		tiros = _disparos_de(sim, obus.id, 25.0)
		for tiro in tiros:
			suma += tiro.hasta.distance_to(Vector2(80.5, 20.5))
		verificar(tiros.size() >= 60, "%d tiros" % tiros.size())
		desvios.append(suma / tiros.size())
	verificar(desvios[1] > desvios[0] * 1.6, "%.1f m con observador y %.1f a ciegas" % [desvios[0], desvios[1]])


func prueba_quien_se_mueve_se_salva() -> void:
	var perdido: Array[float] = []
	for camina: bool in [false, true]:
		var sim := _campo(5)
		var obus := sim.crear_unidad(OBUS, 0, Vector2(10.5, 20.5))
		var enemigos: Array[Unidad] = []
		for i in 4:
			enemigos.append(sim.crear_unidad(_maniqui(FUSILERO), 1, Vector2(70.5, 17.5 + i * 2)))
		sim.crear_unidad(_maniqui(FUSILERO), 0, Vector2(70.5, 38.5))
		if camina:
			for vuelta in 4:
				for x: float in [95.5, 62.5]:
					sim.ordenar(Orden.mover(1, enemigos.map(func(u: Unidad) -> int: return u.id), Vector2(x, 20.5), true))
		verificar(_disparos_de(sim, obus.id, 60.0).size() >= 4, "el obús tira")
		perdido.append(enemigos.reduce(func(a: float, u: Unidad) -> float: return a + u.datos.vida - u.vida, 0.0))
	verificar(perdido[1] < perdido[0] * 0.35, "quietos pierden %.0f de vida; en marcha, %.0f" % perdido)


func prueba_la_trinchera_protege_de_lo_que_cae() -> void:
	var perdido: Array[float] = []
	for en_zanja: bool in [false, true]:
		var sim := _campo(7)
		if en_zanja:
			var zanja := sim.ingenieria.empezar(sim, TRINCHERA, 1, Rect2i(50, 18, 1, 5))
			zanja.trabajo = 1000000.0
			sim.ingenieria.terminar(sim, zanja)
		var enemigo := sim.crear_unidad(_maniqui(FUSILERO), 1, Vector2(50.5, 20.5))
		enemigo.mantener = true
		sim.crear_unidad(MORTERO, 0, Vector2(20.5, 20.5))
		_segundos(sim, 90.0)
		perdido.append(enemigo.datos.vida - enemigo.vida)
	verificar(perdido[0] > 0.0 and absf(perdido[1] / perdido[0] - 0.5) < 0.01,
		"al descubierto %.0f y en la trinchera %.0f" % perdido)


func prueba_no_hiere_a_los_suyos() -> void:
	var sim := _campo()
	var mio := sim.crear_unidad(FUSILERO, 0, Vector2(60.5, 20.5))
	var mortero := sim.crear_unidad(MORTERO, 0, Vector2(20.5, 20.5))
	sim.ordenar(Orden.bombardear(0, [mortero.id], mio.posicion))
	_segundos(sim, 40.0)
	verificar_igual(mio.vida, mio.datos.vida, "ni una herida")


func prueba_el_obus_derriba_edificios_y_casas() -> void:
	var sim := _campo()
	var obus := sim.crear_unidad(OBUS, 0, Vector2(10.5, 20.5))
	var puesto := sim.crear_edificio(PUESTO, 1, Vector2i(70, 18))
	_segundos(sim, 40.0)
	verificar_igual(puesto.vida, puesto.datos.vida, "sin haberlo visto no le tira")
	sim.crear_unidad(_maniqui(FUSILERO), 0, Vector2(55.5, 20.5))
	_segundos(sim, 60.0)
	verificar(puesto.vida < puesto.datos.vida - 300.0, "con un observador sí: queda en %.0f" % puesto.vida)
	verificar(sim.es_visible(obus) or obus.disparo_en > 0, "tiró")
	var varn := Simulacion.new(MapaSim.desde_datos(VARN))
	var casa: Casa = varn.casas[0]
	var lugar := varn.rutas_vehiculo.celda_cercana(casa.centro() + Vector2(45, 45), 1, {})
	var otro := varn.crear_unidad(OBUS, 0, Vector2(lugar))
	verificar(otro != null, "cabe")
	varn.ordenar(Orden.atacar(0, [otro.id], casa.id))
	_segundos(varn, 180.0)
	verificar(casa.vida < casa.vida_maxima() * 0.5, "la casa queda en %.0f de %.0f" % [casa.vida, casa.vida_maxima()])


func prueba_el_tanque_aguanta_de_frente_y_no_por_detras() -> void:
	var sim := _campo()
	var tanque := sim.crear_unidad(TANQUE, 0, Vector2(40.5, 20.5))
	tanque.mirando = Vector2.RIGHT
	var danos: Array[float] = []
	for lugar: Vector2 in [Vector2(60.5, 20.5), Vector2(40.5, 5.5), Vector2(20.5, 20.5)]:
		var cohete := sim.crear_unidad(ANTIBLINDAJE, 1, lugar)
		danos.append(sim.combate.dano_a(cohete, tanque))
	var tiros := danos.map(func(d: float) -> int: return ceili(TANQUE.vida / d))
	verificar_igual(tiros, [9, 6, 3], "cohetes de frente, de lado y por detrás")
	var fusilero := sim.crear_unidad(FUSILERO, 1, Vector2(60.5, 22.5))
	verificar(sim.combate.dano_a(fusilero, tanque) < 1.0, "las balas de frente no le hacen casi nada")


func prueba_el_canon_dana_a_todo_el_grupo_y_la_cobertura_ayuda() -> void:
	var sim := _campo()
	sim.crear_unidad(TANQUE, 0, Vector2(20.5, 20.5))
	var enemigos: Array[Unidad] = []
	for i in 3:
		enemigos.append(sim.crear_unidad(_maniqui(FUSILERO), 1, Vector2(48.5, 19.5 + i)))
	_segundos(sim, 40.0)
	verificar(enemigos.all(func(u: Unidad) -> bool: return u.vida < u.datos.vida - 80.0), "los tres reciben")
	var casos := {}
	for cubierto: bool in [false, true]:
		var otra := _campo(2)
		if cubierto:
			var fila := sim.ingenieria.empezar(otra, preload("res://datos/defensas/costales.tres"), 1, Rect2i(47, 18, 1, 5))
			fila.trabajo = 1000000.0
			otra.ingenieria.terminar(otra, fila)
			fila.vida = 1000000.0
		otra.crear_unidad(TANQUE, 0, Vector2(20.5, 20.5))
		var solo := otra.crear_unidad(_maniqui(FUSILERO), 1, Vector2(48.5, 20.5))
		solo.mantener = true
		_segundos(otra, 120.0)
		casos[cubierto] = solo.datos.vida - solo.vida
	verificar(casos[true] < casos[false] * 0.85, "sin cubrirse %.0f, cubierto %.0f" % [casos[false], casos[true]])


## Todos por menos dinero que el tanque: 520.
func prueba_al_tanque_lo_frenan_cohetes_drones_y_minas() -> void:
	var con_cohetes := _por_semilla(40, func(semilla: int) -> bool:
		var sim := _campo(semilla)
		var tanque := sim.crear_unidad(TANQUE, 1, Vector2(70.5, 20.5))
		# Dos por cada lado.
		var ids: PackedInt32Array = []
		for y: float in [4.5, 7.5, 33.5, 36.5]:
			ids.append(sim.crear_unidad(ANTIBLINDAJE, 0, Vector2(52.5, y)).id)
		sim.ordenar(Orden.avanzar(1, [tanque.id], Vector2(20.5, 20.5)))
		sim.ordenar(Orden.avanzar(0, ids, Vector2(60.5, 20.5)))
		_segundos(sim, 90.0)
		return sim.unidad(tanque.id) == null)
	print("         4 cohetes (440) destruyen al tanque en %d de 40" % con_cohetes)
	verificar(con_cohetes >= 28, "cuatro antiblindaje por los lados ganan %d de 40" % con_cohetes)
	var con_drones := _por_semilla(10, func(semilla: int) -> bool:
		var sim := _campo(semilla)
		var tanque := sim.crear_unidad(TANQUE, 1, Vector2(70.5, 20.5))
		var ids: PackedInt32Array = []
		for i in 3:
			ids.append(sim.crear_unidad(OPERADOR, 0, Vector2(14.5, 12.5 + i * 8)).id)
		sim.crear_unidad(_maniqui(FUSILERO), 0, Vector2(36.5, 20.5))
		for i in 30:
			_segundos(sim, 1.0)
			for id in ids:
				sim.ordenar(Orden.dron(0, [id], Vector2.ZERO, tanque.id))
		return sim.unidad(tanque.id) == null)
	verificar(con_drones >= 8, "tres drones lo destruyen %d de 10" % con_drones)
	var sim := _campo()
	var fila := sim.ingenieria.empezar(sim, MINAS, 0, Rect2i(40, 18, 1, 5))
	fila.trabajo = 1000000.0
	sim.ingenieria.terminar(sim, fila)
	var tanque := sim.crear_unidad(TANQUE, 1, Vector2(60.5, 20.5))
	sim.ordenar(Orden.mover(1, [tanque.id], Vector2(20.5, 20.5)))
	_segundos(sim, 20.0)
	verificar(tanque.vida <= TANQUE.vida - 260.0, "las minas le quitan %.0f" % (TANQUE.vida - tanque.vida))


func prueba_a_la_artilleria_la_frenan_un_dron_y_quien_llegue_cerca() -> void:
	for blanco: DatosUnidad in [OBUS, MORTERO]:
		var sim := _campo(1, true)
		var pieza := sim.crear_unidad(blanco, 1, Vector2(70.5, 20.5))
		sim.crear_unidad(_maniqui(FUSILERO), 1, Vector2(38.5, 5.5))
		# Que aguante: aquí se mide si el dron llega, no quién tira primero.
		var datos: DatosUnidad = OPERADOR.duplicate()
		datos.vida = 5000.0
		var operador := sim.crear_unidad(datos, 0, Vector2(20.5, 20.5))
		sim.crear_unidad(_maniqui(FUSILERO), 0, Vector2(20.5, 25.5))
		var intentos := 0
		while sim.unidad(pieza.id) and sim.tick < 90 * 20:
			sim.avanzar()
			if sim.es_visible(pieza) and Vuelo.disponible(sim, operador) and operador.dron == 0:
				intentos += 1
				sim.ordenar(Orden.dron(0, [operador.id], Vector2.ZERO, pieza.id))
		verificar(sim.unidad(pieza.id) == null, "%s: al tirar se delata y el dron lo destruye (%d)" % [blanco.nombre, intentos])
	var ganan := _por_semilla(20, func(semilla: int) -> bool:
		var sim := _campo(semilla)
		var obus := sim.crear_unidad(OBUS, 1, Vector2(100.5, 20.5))
		var ids: PackedInt32Array = []
		for i in 4:
			ids.append(sim.crear_unidad(FUSILERO, 0, Vector2(30.5, 11.5 + i * 6)).id)
		sim.ordenar(Orden.avanzar(0, ids, Vector2(95.5, 20.5)))
		_segundos(sim, 60.0)
		return sim.unidad(obus.id) == null)
	print("         4 fusileros (200) llegan hasta el obús (420) y lo destruyen en %d de 20" % ganan)
	verificar(ganan >= 15, "%d de 20" % ganan)


func prueba_guardar_con_granadas_en_el_aire() -> void:
	var sim := _campo(4, true)
	sim.crear_unidad(OBUS, 0, Vector2(10.5, 20.5))
	var mortero := sim.crear_unidad(MORTERO, 0, Vector2(30.5, 20.5))
	sim.crear_unidad(TANQUE, 0, Vector2(50.5, 20.5))
	for i in 4:
		sim.crear_unidad(FUSILERO, 1, Vector2(76.5, 14.5 + i * 3))
	sim.ordenar(Orden.bombardear(0, [mortero.id], Vector2(76.5, 20.5)))
	while sim.combate._en_vuelo.is_empty() and sim.tick < 400:
		sim.avanzar()
	verificar(not sim.combate._en_vuelo.is_empty(), "hay algo en el aire")
	var copia := EstadoPartida.restaurar(bytes_to_var(var_to_bytes(EstadoPartida.guardar(sim))), _campo(4, true).mapa)
	verificar_igual(copia.huella(), sim.huella(), "se carga igual")
	_segundos(sim, 30.0)
	_segundos(copia, 30.0)
	verificar_igual(copia.huella(), sim.huella(), "y sigue igual")


## Llena su ejército en pocos pelotones y elige con azar: lo que se le exige es que en unas
## cuantas partidas use de todo.
func prueba_el_comandante_usa_las_tres_y_va_por_la_bateria() -> void:
	var vistos := {}
	for semilla in [5, 7, 9, 10]:
		_partida_con_bateria(semilla, vistos)
	for datos: DatosUnidad in [TANQUE, MORTERO, OBUS]:
		verificar(vistos.has(datos), "pide %s" % datos.nombre)


func _partida_con_bateria(semilla: int, vistos: Dictionary) -> void:
	var sim := _campo(2)
	sim.crear_edificio(PUESTO, 0, Vector2i(4, 16))
	sim.crear_edificio(PUESTO, 1, Vector2i(110, 16))
	sim.construibles = [[CUARTEL, TALLER], [CUARTEL, TALLER]]
	sim.crear_edificio(CUARTEL, 1, Vector2i(100, 4))
	sim.crear_edificio(TALLER, 1, Vector2i(100, 30))
	for i in 24:
		sim.crear_unidad(FUSILERO, 1, Vector2(104.5, 15.5))
	var comandante := Comandante.new(1, sim.mapa, semilla)
	comandante._proximo_asalto = 1000000
	for i in 300 * Simulacion.TICKS_POR_SEGUNDO:
		sim.economia.suministros[1] = 1000
		comandante.avanzar(sim)
		sim.avanzar()
		if i % 100 == 0:
			for unidad in sim.unidades:
				vistos[unidad.datos] = true
	# Un obús del jugador se delata: van por él.
	var obus := sim.crear_unidad(OBUS, 0, Vector2(30.5, 20.5))
	obus.visto_hasta = sim.tick + 100
	for i in 45:
		comandante.avanzar(sim)
		sim.avanzar()
	var van := sim.unidades.filter(func(u: Unidad) -> bool: return u.bando == 1 and u.tarea != null \
		and u.tarea.tipo == Orden.Tipo.AVANZAR and u.tarea.destino.distance_to(obus.posicion) < 8.0)
	verificar(van.size() >= Comandante.CAZADORES_DE_BATERIA, "%d soldados van por el obús" % van.size())
