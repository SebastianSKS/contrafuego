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
		sim.ordenar(Orden.fortificar(0, [ingeniero.id], cual, true, Vector2(40.5, 40)))
		_segundos(sim, 1.0)
		verificar_igual(sim.economia.suministros[0], 1000, datos.nombre + ": no se paga al ordenar")
		_segundos(sim, 3.0)
		verificar_igual(sim.defensas.size(), 1, datos.nombre + ": empieza al llegar")
		verificar_igual(sim.economia.suministros[0], 1000 - datos.costo, datos.nombre + ": y entonces paga")
		verificar(not sim.defensas[0].terminada(), datos.nombre + ": tarda")
		_segundos(sim, datos.duracion)
		verificar(sim.defensas[0].terminada(), datos.nombre + ": la termina")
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
		verificar(_cruzar(TRINCHERA, datos) < libre + 0.6, "%s: la trinchera no" % datos.nombre)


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
	verificar(tipos.size() == 4, "usa las cuatro: %s" % tipos)
	verificar(sim.defensas.all(func(d: Defensa) -> bool: return d.bando == 1), "todas suyas")
