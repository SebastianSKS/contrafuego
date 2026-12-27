extends Caso
## Ingeniero, costales, alambre, minas y trincheras.

const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const INGENIERO := preload("res://datos/unidades/ingeniero.tres")
const BLINDADO := preload("res://datos/unidades/blindado.tres")
const CAMION := preload("res://datos/unidades/camion.tres")
const PUESTO := preload("res://datos/edificios/puesto_de_mando.tres")
const COSTALES := 0
const ALAMBRE := 1
const MINAS := 2
const TRINCHERA := 3
const ERIZOS := 4
const RED := 5
const REFUGIO := 6
const TANQUE := preload("res://datos/unidades/tanque.tres")
const OPERADOR := preload("res://datos/unidades/operador_dron.tres")


func _campo(semilla := 1) -> Simulacion:
	var filas: PackedStringArray = []
	for y in 80:
		filas.append(".".repeat(80))
	var datos := DatosMapa.new()
	datos.filas = filas
	var sim := Simulacion.new(MapaSim.desde_datos(datos), semilla)
	sim.economia.suministros = [1000, 1000]
	return sim


func _segundos(sim: Simulacion, cuantos: float) -> void:
	for i in roundi(cuantos * Simulacion.TICKS_POR_SEGUNDO):
		sim.avanzar()


## Una defensa ya terminada, a lo largo de Y salvo que se diga otra cosa.
func _poner(sim: Simulacion, cual: int, bando: int, centro: Vector2, vertical := true) -> Defensa:
	var datos := INGENIERO.defensas[cual]
	var defensa := sim.ingenieria.empezar(sim, datos, bando, Ingenieria.zona_de(datos, vertical, centro))
	sim.ingenieria.terminar(sim, defensa)
	return defensa


## Sin arma útil: para medir caminatas y minas sin que se disparen.
func _manso(datos: DatosUnidad, vida := 0.0) -> DatosUnidad:
	var copia: DatosUnidad = datos.duplicate()
	if copia.arma:
		copia.arma = copia.arma.duplicate()
		copia.arma.alcance = 0.1
	if vida > 0.0:
		copia.vida = vida
	return copia


func prueba_el_ingeniero_va_paga_y_construye_cada_defensa() -> void:
	for cual in INGENIERO.defensas.size():
		var datos := INGENIERO.defensas[cual]
		var sim := _campo()
		var ingeniero := sim.crear_unidad(INGENIERO, 0, Vector2(30, 40))
		var antes := int(datos.sobre_zanja)
		if datos.sobre_zanja:
			_poner(sim, TRINCHERA, 0, Vector2(40.5, 40))
		sim.ordenar(Orden.fortificar(0, [ingeniero.id], cual, true, Vector2(40.5, 40)))
		_segundos(sim, 1.0)
		verificar_igual(sim.economia.suministros[0], 1000, datos.nombre + ": no se paga al ordenar")
		_segundos(sim, 3.0)
		verificar_igual(sim.defensas.size(), antes + 1, datos.nombre + ": empieza al llegar")
		verificar_igual(sim.economia.suministros[0], 1000 - datos.costo, datos.nombre + ": y entonces paga")
		verificar(not sim.defensas[-1].terminada(), datos.nombre + ": tarda")
		_segundos(sim, datos.duracion)
		verificar(sim.defensas[-1].terminada(), datos.nombre + ": la termina")
		verificar(ingeniero.tarea == null and ingeniero.labora == 0, datos.nombre + ": y queda libre")


func prueba_entre_dos_se_tarda_la_mitad() -> void:
	var sim := _campo()
	var ids: PackedInt32Array = [sim.crear_unidad(INGENIERO, 0, Vector2(39, 40)).id,
		sim.crear_unidad(INGENIERO, 0, Vector2(39, 42)).id]
	sim.ordenar(Orden.fortificar(0, ids, TRINCHERA, true, Vector2(40.5, 41)))
	_segundos(sim, 14.0)
	verificar(sim.defensas.size() == 1 and sim.defensas[0].terminada(), "24 s de trabajo en menos de 14")


func prueba_sin_dinero_o_sin_lugar_no_se_construye_y_se_avisa() -> void:
	for caso in 2:
		var sim := _campo()
		var ingeniero := sim.crear_unidad(INGENIERO, 0, Vector2(37, 40))
		if caso == 0:
			sim.economia.suministros[0] = 5
		else:
			_poner(sim, COSTALES, 0, Vector2(40.5, 40))
		sim.ordenar(Orden.fortificar(0, [ingeniero.id], ALAMBRE, true, Vector2(40.5, 40)))
		var motivo := -1
		for i in 100:
			sim.avanzar()
			for evento in sim.eventos:
				if evento.tipo == Simulacion.Evento.DEFENSA_IMPEDIDA:
					motivo = evento.motivo
		verificar_igual(motivo, [Simulacion.Impedimento.SIN_SUMINISTROS, Simulacion.Impedimento.OCUPADO][caso], "se avisa por qué")
		verificar(ingeniero.tarea == null, "y no se queda esperando")


func prueba_obedece_aunque_este_construyendo_y_luego_la_termina() -> void:
	var sim := _campo()
	var ingeniero := sim.crear_unidad(INGENIERO, 0, Vector2(39, 40))
	sim.ordenar(Orden.fortificar(0, [ingeniero.id], TRINCHERA, true, Vector2(40.5, 40)))
	_segundos(sim, 5.0)
	sim.ordenar(Orden.mover(0, [ingeniero.id], Vector2(20.5, 40.5)))
	_segundos(sim, 0.5)
	verificar(ingeniero.camina() and ingeniero.labora == 0, "suelta la obra de inmediato")
	_segundos(sim, 9.0)
	verificar(ingeniero.posicion.distance_to(Vector2(20.5, 40.5)) < 1.0, "y llega a donde se le mandó")
	var avance := sim.defensas[0].avance()
	verificar(avance > 0.1 and avance < 0.4, "la obra se queda a medias: %.2f" % avance)
	verificar_igual(sim.mapa.mejor_cobertura(Vector2i(40, 40)), MapaSim.Cobertura.NINGUNA, "y así no cubre")
	sim.ordenar(Orden.mover(0, [ingeniero.id], Vector2(34.5, 40.5)))
	_segundos(sim, 32.0)
	verificar(sim.defensas[0].terminada(), "si se queda cerca, la termina por su cuenta")
	verificar_igual(sim.economia.suministros[0], 1000, "la trinchera es gratis")
	_segundos(sim, 5.0)
	verificar(ingeniero.posicion.distance_to(Vector2(34.5, 40.5)) < 1.5, "y regresa a su lugar")


func prueba_costales_y_trinchera_cubren() -> void:
	var sim := _campo()
	var costales := _poner(sim, COSTALES, 0, Vector2(40.5, 40))
	verificar_igual(sim.mapa.proteccion(Vector2(39.5, 40.5), Vector2(60, 40.5)), 0.5, "tras los costales")
	verificar_igual(sim.mapa.proteccion(Vector2(39.5, 40.5), Vector2(20, 40.5)), 0.0, "por la espalda, nada")
	sim.ingenieria.quitar(sim, costales)
	verificar_igual(sim.mapa.proteccion(Vector2(39.5, 40.5), Vector2(60, 40.5)), 0.0, "si se quitan, ya no")
	_poner(sim, TRINCHERA, 0, Vector2(40.5, 40))
	for angulo in range(0, 360, 45):
		verificar_igual(sim.mapa.proteccion(Vector2(40.5, 40.5), Vector2(40.5, 40.5) + Vector2.from_angle(deg_to_rad(angulo)) * 15.0),
			0.65, "la trinchera cubre contra %d°" % angulo)
	verificar_igual(sim.mapa.mejor_cobertura(Vector2i(41, 40)), MapaSim.Cobertura.NINGUNA, "fuera de ella no")


func prueba_el_soldado_usa_la_trinchera_por_su_cuenta() -> void:
	var sim := _campo()
	_poner(sim, TRINCHERA, 0, Vector2(40.5, 40))
	var soldado := sim.crear_unidad(_manso(FUSILERO, 100000.0), 0, Vector2(37.5, 40.5))
	sim.crear_unidad(FUSILERO, 1, Vector2(62.5, 40.5))
	_segundos(sim, 8.0)
	verificar(sim.mapa.es_zanja(Vector2i(soldado.posicion.floor())), "se metió: está en %s" % soldado.posicion)


## Segundos en cruzar un muro de esa defensa que tapa todo el campo.
func _cruzar(cual: int, datos: DatosUnidad) -> float:
	var sim := _campo()
	if cual >= 0:
		var largo := INGENIERO.defensas[cual].largo
		for y in range(0, 80 / largo):
			_poner(sim, cual, 1, Vector2(40.5, y * largo + largo / 2.0))
	var unidad := sim.crear_unidad(datos, 0, Vector2(30, 40))
	sim.ordenar(Orden.mover(0, [unidad.id], Vector2(50.5, 40.5)))
	while unidad.tarea or sim.tick < 5:
		sim.avanzar()
		if sim.tick > 60 * Simulacion.TICKS_POR_SEGUNDO:
			break
	verificar(unidad.posicion.distance_to(Vector2(50.5, 40.5)) < 2.0, "%s llega al otro lado" % datos.nombre)
	return sim.tick / float(Simulacion.TICKS_POR_SEGUNDO)


func prueba_ninguna_defensa_cierra_el_paso() -> void:
	for datos: DatosUnidad in [_manso(FUSILERO), CAMION]:
		var libre := _cruzar(-1, datos)
		var costales := _cruzar(COSTALES, datos)
		var alambre := _cruzar(ALAMBRE, datos)
		verificar(costales > libre + 0.1, "%s: los costales estorban (%.1f contra %.1f s)" % [datos.nombre, costales, libre])
		verificar(alambre > costales + 0.2, "%s: el alambre, más (%.1f s)" % [datos.nombre, alambre])
		verificar(_cruzar(TRINCHERA, datos) < libre + (2.0 if datos.es_vehiculo else 0.6), "%s: la trinchera casi no" % datos.nombre)


func prueba_rodean_el_alambre_si_es_corto() -> void:
	var sim := _campo()
	var alambre := _poner(sim, ALAMBRE, 1, Vector2(40.5, 40.5))
	var soldado := sim.crear_unidad(_manso(FUSILERO), 0, Vector2(30, 40))
	sim.ordenar(Orden.mover(0, [soldado.id], Vector2(50.5, 40.5)))
	for i in 10 * Simulacion.TICKS_POR_SEGUNDO:
		sim.avanzar()
		if sim.ingenieria.en_celda(Vector2i(soldado.posicion.floor())) == alambre:
			verificar(false, "pasó por el alambre")
			return
	verificar(soldado.posicion.distance_to(Vector2(50.5, 40.5)) < 1.0, "y llegó")


func prueba_nadie_se_queda_sobre_los_costales() -> void:
	var sim := _campo()
	_poner(sim, COSTALES, 0, Vector2(40.5, 40))
	var ids: PackedInt32Array = []
	for i in 12:
		ids.append(sim.crear_unidad(_manso(FUSILERO), 0, Vector2(30, 36 + i % 6)).id)
	sim.ordenar(Orden.mover(0, ids, Vector2(40.5, 40.5)))
	_segundos(sim, 12.0)
	for unidad in sim.unidades:
		verificar(sim.ingenieria.en_celda(Vector2i(unidad.posicion.floor())) == null, "uno quedó encima, en %s" % unidad.posicion)


func prueba_el_blindado_aplasta_lo_del_rival_y_respeta_lo_suyo() -> void:
	for bando in 2:
		var sim := _campo()
		for cual: int in [COSTALES, ALAMBRE]:
			_poner(sim, cual, bando, Vector2(40.5 + cual * 5, 40))
		var tanque := sim.crear_unidad(BLINDADO, 0, Vector2(30, 40))
		sim.ordenar(Orden.mover(0, [tanque.id], Vector2(55, 40)))
		_segundos(sim, 12.0)
		verificar_igual(sim.defensas.size(), 2 if bando == 0 else 0, "defensas del bando %d que quedan" % bando)


func prueba_las_minas_solo_estallan_con_el_rival() -> void:
	for caso: Array in [[FUSILERO, 100.0], [BLINDADO, 600.0]]:
		var sim := _campo()
		var minas := _poner(sim, MINAS, 0, Vector2(40.5, 40.5))
		var propio := sim.crear_unidad(_manso(caso[0]), 0, Vector2(35.5, 40.5))
		sim.ordenar(Orden.mover(0, [propio.id], Vector2(45.5, 40.5)))
		_segundos(sim, 6.0)
		verificar_igual(minas.cargas.size(), 3, "el propio pasa sin peligro")
		propio.vida = 0.0
		propio.sin_remedio = true
		var rival := sim.crear_unidad(_manso(caso[0], 1000.0), 1, Vector2(35.5, 40.5))
		sim.ordenar(Orden.mover(1, [rival.id], Vector2(45.5, 40.5)))
		var estallidos := 0
		for i in 120:
			sim.avanzar()
			for evento in sim.eventos:
				estallidos += int(evento.tipo == Simulacion.Evento.MINA)
		verificar(estallidos >= 1, "el rival las pisa")
		verificar(1000.0 - rival.vida >= (45.0 if caso[0] == FUSILERO else 260.0), "y le duele: %.0f" % (1000.0 - rival.vida))
		verificar(minas.descubierta, "ya se sabe que están ahí")


func prueba_las_minas_no_se_ven_y_el_ingeniero_las_descubre_y_quita() -> void:
	var sim := _campo()
	var minas := _poner(sim, MINAS, 1, Vector2(40.5, 40.5))
	var soldado := sim.crear_unidad(_manso(FUSILERO), 0, Vector2(37, 40))
	_segundos(sim, 2.0)
	verificar(not minas.descubierta, "un fusilero a 3 m no las nota")
	var zona := Ingenieria.zona_de(INGENIERO.defensas[COSTALES], true, Vector2(40.5, 40))
	verificar_igual(sim.ingenieria.impedimento(sim, INGENIERO.defensas[COSTALES], 0, zona), Simulacion.Impedimento.NINGUNO,
		"y querer poner algo encima no las delata")
	sim.ordenar(Orden.retirar(0, [soldado.id], minas.id))
	sim.avanzar()
	verificar(soldado.tarea == null, "un fusilero no sabe quitarlas")
	var ingeniero := sim.crear_unidad(INGENIERO, 0, Vector2(32.5, 40.5))
	_segundos(sim, 1.0)
	verificar(minas.descubierta, "el ingeniero sí las nota")
	_segundos(sim, 10.0)
	verificar(sim.defensas.is_empty(), "y sin que se lo pidan, las quita")
	verificar_igual(ingeniero.vida, INGENIERO.vida, "sin un rasguño")


func prueba_los_explosivos_deshacen_costales_y_la_trinchera_protege() -> void:
	var sim := _campo()
	var costales := _poner(sim, COSTALES, 0, Vector2(40.5, 40))
	sim.ingenieria.golpear(sim, Vector2(40, 40), 200.0)
	verificar(sim.defensas.has(costales), "aguantan uno")
	sim.ingenieria.golpear(sim, Vector2(20, 20), 200.0)
	verificar_igual(costales.vida, 50.0, "de lejos no les hace nada")
	sim.ingenieria.golpear(sim, Vector2(40, 40), 200.0)
	verificar(sim.defensas.is_empty(), "y caen con el segundo")
	verificar_igual(sim.mapa.freno(Vector2i(40, 40)), 1.0, "el terreno queda como estaba")
	var danos: PackedFloat32Array = []
	for en_trinchera: bool in [false, true]:
		var otra := _campo()
		if en_trinchera:
			_poner(otra, TRINCHERA, 0, Vector2(40.5, 40))
		var soldado := otra.crear_unidad(_manso(FUSILERO, 1000.0), 0, Vector2(40.5, 40.5))
		var operador := otra.crear_unidad(load("res://datos/unidades/operador_dron.tres"), 1, Vector2(70, 40))
		soldado.visto_hasta = 10000
		otra.ordenar(Orden.dron(1, [operador.id], Vector2.ZERO, soldado.id))
		_segundos(otra, 8.0)
		danos.append(1000.0 - soldado.vida)
	verificar(danos[0] > 0.0 and is_equal_approx(danos[1], danos[0] / 2.0), "de un dron, en la trinchera, la mitad: %s" % danos)


func prueba_repara_los_vehiculos_que_tiene_al_lado() -> void:
	var sim := _campo()
	var tanque := sim.crear_unidad(BLINDADO, 0, Vector2(40, 40))
	var lejano := sim.crear_unidad(BLINDADO, 0, Vector2(60, 40))
	tanque.vida = 300.0
	lejano.vida = 300.0
	sim.crear_unidad(INGENIERO, 0, Vector2(43, 40))
	_segundos(sim, 10.0)
	verificar(tanque.vida >= 350.0 and tanque.vida <= 370.0, "en 10 s: %.0f" % tanque.vida)
	verificar_igual(lejano.vida, 300.0, "al de lejos no")


func prueba_no_se_puede_pasar_del_maximo() -> void:
	var sim := _campo()
	for i in Ingenieria.MAXIMO:
		_poner(sim, COSTALES, 0, Vector2(5.5 + i * 2, 20))
	var zona := Ingenieria.zona_de(INGENIERO.defensas[ALAMBRE], true, Vector2(40.5, 50))
	verificar_igual(sim.ingenieria.impedimento(sim, INGENIERO.defensas[ALAMBRE], 0, zona),
		Simulacion.Impedimento.MUCHAS_DEFENSAS, "tope")
	verificar_igual(sim.ingenieria.impedimento(sim, INGENIERO.defensas[ALAMBRE], 1, zona),
		Simulacion.Impedimento.NINGUNO, "el rival tiene el suyo")


func prueba_guardar_a_media_obra_y_seguir_da_lo_mismo() -> void:
	var sim := _campo(7)
	_poner(sim, MINAS, 0, Vector2(44.5, 40.5))
	_poner(sim, COSTALES, 0, Vector2(38.5, 40))
	var ingeniero := sim.crear_unidad(INGENIERO, 0, Vector2(36, 38))
	sim.ordenar(Orden.fortificar(0, [ingeniero.id], TRINCHERA, true, Vector2(34.5, 40)))
	sim.ordenar(Orden.fortificar(0, [ingeniero.id], ALAMBRE, true, Vector2(42.5, 40), true))
	for i in 5:
		sim.crear_unidad(FUSILERO, 1, Vector2(68, 38 + i))
	sim.ordenar(Orden.avanzar(1, [4, 5, 6, 7, 8], Vector2(30, 40)))
	_segundos(sim, 6.0)
	var datos := DatosMapa.new()
	for y in 80:
		datos.filas.append(".".repeat(80))
	var copia := EstadoPartida.restaurar(bytes_to_var(var_to_bytes(EstadoPartida.guardar(sim))), MapaSim.desde_datos(datos))
	verificar(copia != null, "se abre")
	verificar_igual(copia.huella(), sim.huella(), "recién cargada")
	for i in 40 * Simulacion.TICKS_POR_SEGUNDO:
		sim.avanzar()
		copia.avanzar()
	verificar_igual(copia.huella(), sim.huella(), "40 s después")


## Seis atacantes contra cuatro defensores. Devuelve si la posición aguanta.
func _asalto(semilla: int, preparada: bool) -> bool:
	var sim := _campo(semilla)
	if preparada:
		for y: float in [36, 40, 44]:
			_poner(sim, COSTALES, 1, Vector2(42.5, y))
		for y: float in [37.5, 42.5]:
			_poner(sim, TRINCHERA, 1, Vector2(43.5, y))
		for y: float in [35.5, 40.5, 45.5]:
			_poner(sim, ALAMBRE, 1, Vector2(36.5, y))
		_poner(sim, MINAS, 1, Vector2(33.5, 40.5))
	for i in 4:
		sim.crear_unidad(FUSILERO, 1, Vector2(43, 37 + i * 2))
	var ids: PackedInt32Array = []
	for i in 6:
		ids.append(sim.crear_unidad(FUSILERO, 0, Vector2(8, 35 + i * 2)).id)
	sim.ordenar(Orden.avanzar(0, ids, Vector2(43, 40)))
	for i in 150 * Simulacion.TICKS_POR_SEGUNDO:
		sim.avanzar()
		var quedan := [0, 0]
		for unidad in sim.unidades:
			quedan[unidad.bando] += 1
		if quedan[0] == 0 or quedan[1] == 0:
			return quedan[1] > 0
	return true


func prueba_una_defensa_preparada_cambia_el_resultado() -> void:
	const PARTIDAS := 80
	var resultados: Array[Vector2i] = []
	resultados.resize(PARTIDAS)
	var tarea := WorkerThreadPool.add_group_task(func(i: int) -> void:
		resultados[i] = Vector2i(int(_asalto(i + 1, false)), int(_asalto(i + 1, true))), PARTIDAS)
	WorkerThreadPool.wait_for_group_task_completion(tarea)
	var suma := Vector2i.ZERO
	for resultado in resultados:
		suma += resultado
	print("         4 contra 6: sin preparar aguanta %.0f %%, con defensas %.0f %%"
		% [100.0 * suma.x / PARTIDAS, 100.0 * suma.y / PARTIDAS])
	verificar(100.0 * (suma.y - suma.x) / PARTIDAS >= 50.0, "preparar la posición cambia el resultado")


func prueba_la_computadora_fortifica_lo_que_domina() -> void:
	var datos: DatosMapa = load("res://datos/mapas/paso_de_varn.tres")
	var mapa := MapaSim.desde_datos(datos)
	var sim := Simulacion.new(mapa, 3)
	sim.crear_edificio(PUESTO, 0, mapa.puesto_jugador)
	sim.crear_edificio(PUESTO, 1, mapa.puesto_enemigo)
	for lugar in datos.puntos_suministro:
		var punto := PuntoSuministro.new()
		punto.lugar = lugar
		sim.economia.puntos.append(punto)
	sim.economia.suministros = [0, 2000]
	sim.crear_unidad(INGENIERO, 1, Vector2(mapa.inicio_enemigo))
	for i in 3:
		sim.crear_unidad(FUSILERO, 1, Vector2(mapa.inicio_enemigo) + Vector2(i, 2))
	var comandante := Comandante.new(1, mapa, 9)
	for i in 240 * Simulacion.TICKS_POR_SEGUNDO:
		comandante.avanzar(sim)
		sim.avanzar()
	var tipos: Dictionary[String, int] = {}
	for defensa in sim.defensas:
		tipos[defensa.datos.nombre] = tipos.get(defensa.datos.nombre, 0) + int(defensa.terminada())
	for cada in INGENIERO.defensas:
		verificar(tipos.has(cada.nombre), "usa %s: %s" % [cada.nombre, tipos])
	verificar(tipos.has(Ingenieria.POZO.nombre), "y los que cuidan cavan su pozo: %s" % tipos)
	verificar(sim.defensas.all(func(d: Defensa) -> bool: return d.bando == 1), "todas suyas")


func prueba_un_trazo_no_deja_huecos_y_llega() -> void:
	var trinchera := INGENIERO.defensas[TRINCHERA]
	for meta: Vector2 in [Vector2(35.5, 10.5), Vector2(10.5, 32.5), Vector2(30.5, 24.5), Vector2(15.5, 3.5), Vector2(2.5, 1.5)]:
		var desde := Vector2(12.5, 10.5)
		var tramos := Ingenieria.trazo(trinchera, desde, meta)
		verificar(not tramos.is_empty(), "%s: hay tramos" % meta)
		var celdas: Dictionary[Vector2i, bool] = {}
		for tramo in tramos:
			verificar_igual(maxi(tramo.size.x, tramo.size.y), trinchera.largo, "%s: cada uno mide lo suyo" % meta)
			verificar_igual(mini(tramo.size.x, tramo.size.y), 1, "%s: y es de una celda" % meta)
			var toca := celdas.is_empty()
			for y in range(tramo.position.y, tramo.end.y):
				for x in range(tramo.position.x, tramo.end.x):
					verificar(not celdas.has(Vector2i(x, y)), "%s: no se enciman" % meta)
					for lado in MapaSim.LADOS:
						toca = toca or celdas.has(Vector2i(x, y) + lado)
			verificar(toca, "%s: sigue de la anterior" % meta)
			for y in range(tramo.position.y, tramo.end.y):
				for x in range(tramo.position.x, tramo.end.x):
					celdas[Vector2i(x, y)] = true
		verificar(celdas.has(Vector2i(12, 10)), "%s: empieza donde se pulsó" % meta)
		var cerca := INF
		for celda in celdas:
			cerca = minf(cerca, (Vector2(celda) + Vector2(0.5, 0.5)).distance_to(meta))
		verificar(cerca <= trinchera.largo, "%s: llega, a %.1f m" % [meta, cerca])
	verificar_igual(Ingenieria.trazo(trinchera, Vector2(0.5, 0.5), Vector2(400, 0.5)).size(), Ingenieria.TRAZO, "con un máximo")


func prueba_se_atrincheran_cada_quien_en_lo_suyo() -> void:
	var sim := _campo()
	var ids: PackedInt32Array = []
	for i in 4:
		ids.append(sim.crear_unidad(FUSILERO, 0, Vector2(40.4 + i * 0.7, 40.4)).id)
	var tanque := sim.crear_unidad(TANQUE, 0, Vector2(50, 40))
	sim.ordenar(Orden.atrincherarse(0, ids + PackedInt32Array([tanque.id])))
	_segundos(sim, 6.0)
	verificar(tanque.tarea == null, "un vehículo no cava")
	verificar_igual(sim.defensas.size(), 4, "un pozo por soldado")
	verificar(not sim.defensas[0].terminada(), "tarda")
	_segundos(sim, 9.0)
	var usadas: Dictionary[Vector2i, bool] = {}
	for id in ids:
		var soldado := sim.unidad(id)
		usadas[Vector2i(soldado.posicion.floor())] = true
		verificar(soldado.tarea == null and soldado.labora == 0, "al terminar queda libre")
		verificar(sim.mapa.es_zanja(Vector2i(soldado.posicion.floor())), "y dentro de su pozo")
		verificar(sim.mapa.proteccion(soldado.posicion, soldado.posicion + Vector2(0, 20)) > 0.6, "que lo cubre")
	verificar_igual(usadas.size(), 4, "sin compartirlo")
	verificar_igual(Ingenieria.cuantas(sim, 0, INGENIERO.defensas[COSTALES]), 0, "no quitan lugar a las del ingeniero")
	sim.ordenar(Orden.atrincherarse(0, ids))
	_segundos(sim, 1.0)
	verificar_igual(sim.defensas.size(), 4, "si ya tiene, no cava otro")


func prueba_cavando_se_defiende_y_obedece() -> void:
	var sim := _campo()
	var soldado := sim.crear_unidad(FUSILERO, 0, Vector2(40.5, 40.5))
	var rival := sim.crear_unidad(_manso(FUSILERO, 5000.0), 1, Vector2(52.5, 40.5))
	sim.ordenar(Orden.mantener(1, [rival.id]))
	sim.ordenar(Orden.atrincherarse(0, [soldado.id]))
	_segundos(sim, 8.0)
	verificar(rival.vida < 5000.0, "tira mientras cava")
	verificar(sim.defensas[0].avance() > 0.1 and sim.defensas[0].avance() < 0.6, "y avanza más lento: %.2f" % sim.defensas[0].avance())
	sim.ordenar(Orden.mover(0, [soldado.id], Vector2(20.5, 40.5)))
	_segundos(sim, 0.5)
	verificar(soldado.camina(), "la orden nueva gana")


func prueba_los_pozos_viejos_y_vacios_se_tapan() -> void:
	var sim := _campo()
	var cuida := sim.crear_unidad(FUSILERO, 0, Vector2(2.5, 2.5))
	for i in Ingenieria.POZOS + 3:
		sim.ingenieria.terminar(sim, sim.ingenieria.empezar(sim, Ingenieria.POZO, 0, Rect2i(2 + i % 20 * 2, 2 + i / 20 * 2, 1, 1), 0))
	verificar_igual(sim.defensas.size(), Ingenieria.POZOS, "nunca pasan del máximo")
	verificar(sim.ingenieria.en_celda(Vector2i(cuida.posicion.floor())) != null, "el que está en uso se queda")
	verificar(sim.ingenieria.en_celda(Vector2i(4, 2)) == null, "se va el más viejo vacío")


func prueba_hacer_escuadra_parte_y_junta() -> void:
	var sim := _campo()
	var ids: PackedInt32Array = []
	for i in 6:
		ids.append(sim.crear_unidad(FUSILERO, 0, Vector2(30 + i, 40)).id)
	sim.agrupar(ids)
	sim.ordenar(Orden.mover(0, ids, Vector2(60, 40)))
	sim.ordenar(Orden.hacer_escuadra(0, ids.slice(0, 2)))
	sim.avanzar()
	var primera := sim.unidad(ids[0]).escuadra
	verificar(primera != 0 and primera == sim.unidad(ids[1]).escuadra, "los elegidos van juntos")
	verificar(primera != sim.unidad(ids[2]).escuadra, "aparte de los demás")
	verificar(sim.unidad(ids[0]).tarea != null, "sin dejar lo que hacían")
	sim.ordenar(Orden.hacer_escuadra(0, [ids[2]]))
	sim.avanzar()
	verificar_igual(sim.unidad(ids[2]).escuadra, 0, "uno solo queda suelto")
	sim.ordenar(Orden.hacer_escuadra(0, ids))
	sim.avanzar()
	verificar(Array(ids).all(func(id: int) -> bool: return sim.unidad(id).escuadra == sim.unidad(ids[0]).escuadra), "y se vuelven a juntar")


func prueba_los_erizos_frenan_vehiculos_y_no_a_la_gente() -> void:
	# Una muralla de lado a lado: no hay por dónde rodearla.
	for datos: DatosUnidad in [BLINDADO, TANQUE, FUSILERO]:
		var tiempos: Array[int] = []
		for con in 2:
			var sim := _campo()
			if con:
				for k in 20:
					_poner(sim, ERIZOS, 0, Vector2(40.5, k * 4 + 2))
			var quien := sim.crear_unidad(_manso(datos), 1, Vector2(34, 40))
			sim.ordenar(Orden.mover(1, [quien.id], Vector2(47, 40)))
			while quien.posicion.x < 45.0 and sim.tick < 4000:
				sim.avanzar()
			tiempos.append(sim.tick)
			if con:
				verificar_igual(sim.defensas.size(), 20, datos.nombre + ": no los aplasta")
		verificar(tiempos[1] < 4000, datos.nombre + ": nunca cierran del todo")
		if datos.es_vehiculo:
			verificar(tiempos[1] > tiempos[0] * 3, "%s: lo frenan: %s" % [datos.nombre, tiempos])
		else:
			verificar(tiempos[1] <= tiempos[0] + 2, "a pie se pasa igual: %s" % [tiempos])
	var sim := _campo()
	var puesto := _poner(sim, ERIZOS, 0, Vector2(40.5, 40))
	verificar(sim.mapa.freno_de_vehiculos(Vector2i(41, 40)) < 1.0, "también junto a ellos")
	var tanque := sim.crear_unidad(_manso(TANQUE), 1, Vector2(30, 40))
	sim.ordenar(Orden.mover(1, [tanque.id], Vector2(50, 40)))
	_segundos(sim, 10.0)
	verificar(tanque.posicion.distance_to(Vector2(50, 40)) < 2.0, "si hay por dónde, los rodea: %s" % tanque.posicion)
	sim.ingenieria.golpear(sim, puesto.centro(), 1000.0)
	verificar(sim.defensas.is_empty() and sim.mapa.freno_de_vehiculos(Vector2i(41, 40)) == 1.0, "una explosión los quita y el paso queda libre")


func prueba_la_red_atrapa_un_dron_y_se_rompe() -> void:
	var sim := _campo()
	var blanco := sim.crear_unidad(_manso(FUSILERO), 0, Vector2(40.5, 40.5))
	sim.ordenar(Orden.mantener(0, [blanco.id]))
	var operador := sim.crear_unidad(_manso(OPERADOR), 1, Vector2(60, 40))
	_poner(sim, TRINCHERA, 0, Vector2(40.5, 40.5))
	_poner(sim, RED, 0, Vector2(40.5, 40.5))
	verificar_igual(sim.defensas.size(), 2, "cabe encima de una trinchera")
	for vez in 2:
		var antes := blanco.vida
		operador.dron_listo_en = 0
		blanco.visto_hasta = sim.tick + 400
		sim.ordenar(Orden.dron(1, [operador.id], Vector2.ZERO, blanco.id))
		_segundos(sim, 10.0)
		verificar(sim.drones.is_empty(), "el dron se perdió")
		if vez == 0:
			verificar_igual(blanco.vida, antes, "el primero se enreda")
			verificar_igual(sim.defensas.size(), 1, "y se lleva la red")
		else:
			verificar(blanco.vida < antes, "el segundo sí llega")


func prueba_el_refugio_va_sobre_una_trinchera_y_cubre_de_arriba() -> void:
	var danos: Array[float] = []
	for con in 2:
		var sim := _campo()
		var datos := INGENIERO.defensas[REFUGIO]
		var zona := Ingenieria.zona_de(datos, true, Vector2(40.5, 40.5))
		verificar_igual(sim.ingenieria.impedimento(sim, datos, 0, zona), Simulacion.Impedimento.SIN_ZANJA, "sin trinchera no se puede")
		var zanja := _poner(sim, TRINCHERA, 0, Vector2(40.5, 40.5))
		verificar_igual(sim.ingenieria.impedimento(sim, datos, 1, zona), Simulacion.Impedimento.SIN_ZANJA, "ni en la del rival")
		if con:
			_poner(sim, REFUGIO, 0, Vector2(40.5, 40.5))
			verificar_igual(sim.ingenieria.impedimento(sim, datos, 0, zona), Simulacion.Impedimento.OCUPADO, "ni dos encimados")
		danos.append(sim.ingenieria.en_zanja(Vector2i(40, 40)))
		verificar(sim.mapa.proteccion(Vector2(40.5, 40.5), Vector2(60.5, 40.5)) > 0.6, "de frente cubre la trinchera")
		if con:
			sim.ingenieria.quitar(sim, zanja)
			verificar(sim.defensas.is_empty(), "sin su trinchera se viene abajo")
			_poner(sim, TRINCHERA, 0, Vector2(40.5, 40.5))
			_poner(sim, REFUGIO, 0, Vector2(40.5, 40.5))
			_poner(sim, ERIZOS, 0, Vector2(50.5, 40.5))
			var copia := EstadoPartida.restaurar(bytes_to_var(var_to_bytes(EstadoPartida.guardar(sim))), sim.mapa)
			verificar_igual(copia.huella(), sim.huella(), "se guarda igual")
			verificar(copia.ingenieria.techo_en(Vector2i(40, 40)) != null and copia.mapa.freno_de_vehiculos(Vector2i(50, 40)) < 1.0, "con su techo y sus erizos")
	verificar(danos[1] < danos[0] * 0.5, "abajo llega mucho menos: %s" % [danos])


func prueba_mandados_junto_a_una_trinchera_se_meten_en_ella() -> void:
	for clic: Vector2 in [Vector2(40.5, 32.5), Vector2(42.0, 32.5), Vector2(37.5, 32.5)]:
		var sim := _campo()
		for i in 3:
			_poner(sim, TRINCHERA, 0, Vector2(40.5, 27.5 + i * 5))
		var ids: PackedInt32Array = []
		for i in 9:
			ids.append(sim.crear_unidad(FUSILERO, 0, Vector2(30 + i % 3 * 2, 30 + i / 3 * 2)).id)
		sim.ordenar(Orden.mover(0, ids, clic))
		_segundos(sim, 10)
		for id in ids:
			verificar(sim.mapa.es_zanja(Vector2i(sim.unidad(id).posicion.floor())), "%s: todos adentro" % clic)
	var otro := _campo()
	_poner(otro, TRINCHERA, 1, Vector2(40.5, 32.5))
	var solo := otro.crear_unidad(FUSILERO, 0, Vector2(5, 5))
	otro.ordenar(Orden.mover(0, [solo.id], Vector2(42.2, 32.5)))
	otro.avanzar()
	verificar(solo.destino_final().distance_to(Vector2(42.2, 32.5)) < 0.01, "una del rival que no ha visto no se delata")


func prueba_dos_trincheras_se_cruzan_y_se_unen() -> void:
	var sim := _campo()
	var datos := INGENIERO.defensas[TRINCHERA]
	var primera := _poner(sim, TRINCHERA, 0, Vector2(40.5, 32.5))
	var zona := Rect2i(38, 32, 5, 1)
	verificar_igual(sim.ingenieria.impedimento(sim, datos, 0, zona), Simulacion.Impedimento.NINGUNO, "se puede cruzar")
	verificar_igual(sim.ingenieria.impedimento(sim, datos, 0, primera.zona), Simulacion.Impedimento.OCUPADO, "encima de la misma, no")
	var ingeniero := sim.crear_unidad(INGENIERO, 0, Vector2(37, 34))
	sim.ordenar(Orden.fortificar(0, [ingeniero.id], TRINCHERA, false, Rect2(zona).get_center()))
	_segundos(sim, datos.duracion * 0.8 + 4.0)
	for x in 5:
		verificar(sim.mapa.es_zanja(Vector2i(38 + x, 32)), "cavada de lado a lado")
	verificar(ingeniero.tarea == null, "tarda menos: una celda ya estaba")
	sim.ingenieria.quitar(sim, primera)
	verificar(sim.mapa.es_zanja(Vector2i(40, 32)), "al quitar una, el cruce es de la otra")
	verificar(not sim.mapa.es_zanja(Vector2i(40, 30)), "y lo demás vuelve a ser suelo")


func prueba_una_trinchera_topa_con_un_muro_y_sigue() -> void:
	var sim := _campo()
	sim.mapa.cambiar(Vector2i(40, 32), MapaSim.Celda.MURO_ALTO)
	var defensa := _poner(sim, TRINCHERA, 0, Vector2(40.5, 32.5))
	verificar_igual(defensa.celdas().size(), 4, "todo menos el muro")
	verificar(sim.mapa.es_zanja(Vector2i(40, 31)) and not sim.mapa.es_zanja(Vector2i(40, 32)), "el muro sigue ahí")


func prueba_se_construye_sobre_la_trinchera_propia() -> void:
	var sim := _campo()
	sim.crear_edificio(PUESTO, 0, Vector2i(24, 28))
	var cuartel: DatosEdificio = load("res://datos/edificios/cuartel.tres")
	for bando in 2:
		var suya := _poner(sim, TRINCHERA, bando, Vector2(38.5, 32.5 + bando * 5))
		suya.descubierta = true
	verificar_igual(sim.impedimento(cuartel, 0, Vector2i(38, 27)), Simulacion.Impedimento.NINGUNO, "sobre la suya, sí")
	verificar_igual(sim.impedimento(cuartel, 0, Vector2i(38, 34)), Simulacion.Impedimento.OCUPADO, "sobre la del rival, no")
	var nuevo := sim.crear_edificio(cuartel, 0, Vector2i(38, 27))
	var queda := sim.defensas[0]
	verificar(queda.celdas().size() < 5 and not queda.celdas().is_empty(), "solo se tapa lo de abajo")
	for celda in queda.celdas():
		verificar(not nuevo.zona.has_point(celda) and sim.mapa.es_zanja(celda), "lo demás sirve")


func prueba_los_obuses_derrumban_la_trinchera_por_partes() -> void:
	var sim := _campo()
	var defensa := _poner(sim, TRINCHERA, 0, Vector2(40.5, 32.5))
	var golpes := 0
	while defensa.celdas().size() == 5 and golpes < 100:
		sim.ingenieria.golpear(sim, Vector2(40.5, 30.5), 168.0, 1.2)
		golpes += 1
	verificar_igual(golpes, 5, "cinco obuses en el mismo sitio")
	verificar(not sim.mapa.es_zanja(Vector2i(40, 30)) and sim.mapa.es_zanja(Vector2i(40, 34)), "cae donde pegó")
	verificar_igual(sim.ingenieria.impedimento(sim, defensa.datos, 0, defensa.zona), Simulacion.Impedimento.NINGUNO, "se vuelve a cavar encima")
	var copia := EstadoPartida.restaurar(EstadoPartida.guardar(sim), _campo().mapa)
	verificar_igual(copia.huella(), sim.huella(), "se guarda igual")
	verificar(not copia.mapa.es_zanja(Vector2i(40, 30)) and copia.mapa.es_zanja(Vector2i(40, 34)), "con su hueco")


func prueba_las_trincheras_no_quitan_lugar_y_frenan_vehiculos() -> void:
	var sim := _campo()
	for i in Ingenieria.MAXIMO:
		_poner(sim, TRINCHERA, 0, Vector2(5.5 + i * 2, 20))
	verificar_igual(sim.ingenieria.impedimento(sim, INGENIERO.defensas[COSTALES], 0, Rect2i(40, 50, 4, 1)),
		Simulacion.Impedimento.NINGUNO, "los costales tienen su propio máximo")
	var tarda := func(con: bool) -> int:
		var campo := _campo()
		if con:
			for y in range(2, 78, 5):
				_poner(campo, TRINCHERA, 1, Vector2(40.5, y + 0.5))
		var tanque := campo.crear_unidad(_manso(TANQUE), 0, Vector2(30, 40))
		campo.ordenar(Orden.mover(0, [tanque.id], Vector2(50, 40)))
		var ticks := 0
		while tanque.posicion.x < 45.0 and ticks < 1000:
			campo.avanzar()
			ticks += 1
		return ticks
	verificar(tarda.call(true) > tarda.call(false) + 6, "cruzarla cuesta tiempo")
