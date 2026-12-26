extends Caso
## Las casas del pueblo: quién las tira, qué dejan al caer y que nada más cambie.

const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const ANTIBLINDAJE := preload("res://datos/unidades/antiblindaje.tres")
const BLINDADO := preload("res://datos/unidades/blindado.tres")
const PUESTO := preload("res://datos/edificios/puesto_de_mando.tres")
const CUARTEL := preload("res://datos/edificios/cuartel.tres")
const VARN := preload("res://datos/mapas/paso_de_varn.tres")
const Celda := MapaSim.Celda
const CASA := Rect2i(37, 16, 6, 8)


## 80 x 40 con una casa en medio. Con "cerrado", la casa cierra un muro de lado a lado.
func _campo(cerrado := false, semilla := 1) -> Simulacion:
	var datos := DatosMapa.new()
	for y in 40:
		var fila := ".".repeat(80)
		if y >= CASA.position.y and y < CASA.end.y:
			fila = ".".repeat(37) + "BBBBBB" + ".".repeat(37)
		elif cerrado:
			fila = ".".repeat(39) + "##" + ".".repeat(39)
		datos.filas.append(fila)
	return Simulacion.new(MapaSim.desde_datos(datos), semilla)


func _segundos(sim: Simulacion, cuantos: float) -> void:
	for i in roundi(cuantos * Simulacion.TICKS_POR_SEGUNDO):
		sim.avanzar()


## Avanza hasta que cae esa casa. Devuelve los segundos, o INF si no cayó.
func _hasta_que_caiga(sim: Simulacion, casa: Casa, limite: float) -> float:
	var inicio := sim.tick
	while casa.vida > 0.0:
		if sim.tick - inicio > limite * Simulacion.TICKS_POR_SEGUNDO:
			return INF
		sim.avanzar()
	return (sim.tick - inicio) * Simulacion.DURACION_TICK


func _tirar(sim: Simulacion, casa: Casa) -> void:
	casa.vida = 1.0
	var quien := sim.crear_unidad(ANTIBLINDAJE, 0, casa.centro() - Vector2(18, 0))
	sim.ordenar(Orden.atacar(0, [quien.id], casa.id))
	verificar(_hasta_que_caiga(sim, casa, 20.0) != INF, "la casa cae")


func prueba_el_mapa_trae_sus_casas_enteras() -> void:
	var sim := Simulacion.new(MapaSim.desde_datos(VARN))
	verificar_igual(sim.casas.size(), 22, "casas")
	sim.crear_edificio(PUESTO, 0, sim.mapa.puesto_jugador)
	verificar_igual(sim.mapa.casas.size(), 22, "los edificios de los bandos no cuentan")
	for casa in sim.casas:
		verificar(casa.estado() == Casa.Estado.ENTERA and sim.casa(casa.id) == casa
			and sim.construccion(casa.id) == casa and sim.edificio(casa.id) == null, "casa %d" % casa.id)


func prueba_los_cohetes_la_tiran_y_las_balas_no() -> void:
	var sim := _campo()
	var casa := sim.casas[0]
	var soldado := sim.crear_unidad(FUSILERO, 0, Vector2(25, 20))
	sim.ordenar(Orden.atacar(0, [soldado.id], casa.id))
	_segundos(sim, 10.0)
	verificar(soldado.tarea == null and soldado.objetivo == 0, "al fusilero no se le puede mandar")
	verificar_igual(casa.vida, casa.vida_maxima(), "sin un rasguño")
	var cohetes := sim.crear_unidad(ANTIBLINDAJE, 0, Vector2(20, 22))
	sim.ordenar(Orden.atacar(0, [soldado.id, cohetes.id], casa.id))
	var estados: Array = []
	for i in 90 * Simulacion.TICKS_POR_SEGUNDO:
		sim.avanzar()
		if not casa.estado() in estados:
			estados.append(casa.estado())
	verificar_igual(estados, [Casa.Estado.ENTERA, Casa.Estado.DANADA, Casa.Estado.ESCOMBRO], "pasa por los tres aspectos")
	verificar(cohetes.tarea == null and cohetes.objetivo == 0, "al caer, termina la orden")


func prueba_el_blindado_tarda_mucho_mas() -> void:
	var tiempos: Array[float] = []
	for datos: DatosUnidad in [ANTIBLINDAJE, BLINDADO]:
		var sim := _campo()
		var quien := sim.crear_unidad(datos, 0, Vector2(20, 20))
		sim.ordenar(Orden.atacar(0, [quien.id], sim.casas[0].id))
		tiempos.append(_hasta_que_caiga(sim, sim.casas[0], 400.0))
	verificar(tiempos[0] < 70.0, "un lanzacohetes la tira en %.0f s" % tiempos[0])
	verificar(tiempos[1] != INF and tiempos[1] > tiempos[0] * 2.0, "el blindado, en %.0f s" % tiempos[1])


func prueba_el_escombro_abre_paso_y_tiros() -> void:
	var sim := _campo(true)
	var casa := sim.casas[0]
	var uno := sim.crear_unidad(FUSILERO, 0, Vector2(30, 20))
	var otro := sim.crear_unidad(FUSILERO, 1, Vector2(50, 20))
	verificar(not sim.mapa.vista_libre(uno.posicion, otro.posicion), "la casa tapa")
	verificar(sim.rutas.ruta(uno.posicion, otro.posicion).is_empty(), "y cierra el paso")
	otro.vida = 1000000.0
	_tirar(sim, casa)
	verificar(sim.mapa.vista_libre(uno.posicion, otro.posicion), "el escombro no tapa")
	_segundos(sim, 3.0)
	verificar(sim.es_visible(otro) and otro.vida < 1000000.0, "se ven y se disparan")
	sim.ordenar(Orden.mover(0, [uno.id], Vector2(60, 20)))
	uno.vida = 1000000.0
	_segundos(sim, 25.0)
	verificar(uno.posicion.distance_to(Vector2(60, 20)) < 1.5, "cruza por encima: quedó en %s" % uno.posicion)


func prueba_el_escombro_cubre_y_frena_a_los_vehiculos() -> void:
	var sim := _campo(true)
	var blindado := sim.crear_unidad(BLINDADO, 0, Vector2(25, 20))
	_tirar(sim, sim.casas[0])
	for celda: Vector2i in [Vector2i(40, 20), Vector2i(36, 18)]:
		verificar(sim.mapa.mejor_cobertura(celda) == MapaSim.Cobertura.BAJA, "cobertura baja en %s" % celda)
	verificar_igual(sim.mapa.cobertura(Vector2i(36, 18), 2), MapaSim.Cobertura.NINGUNA, "del otro lado no cubre")
	for vuelta in 2:
		sim.ordenar(Orden.mover(0, [blindado.id], Vector2(60, 20)))
		_segundos(sim, 15.0)
		verificar(blindado.posicion.x < 39.0 and not sim.mapa.estorba_a_vehiculos(Vector2i(blindado.posicion)), "el blindado no lo cruza: %s" % blindado.posicion)
		# Aunque algo más obligue a revisar todas las rutas.
		sim.rutas.revisar_mapa()
		sim.rutas_vehiculo.revisar_mapa()


func prueba_no_se_construye_sobre_el_escombro() -> void:
	var sim := _campo()
	sim.economia.suministros = [5000, 5000]
	sim.construibles = [[CUARTEL], [CUARTEL]]
	sim.crear_edificio(PUESTO, 0, Vector2i(24, 17))
	_tirar(sim, sim.casas[0])
	verificar_igual(sim.impedimento(CUARTEL, 0, Vector2i(38, 18)), Simulacion.Impedimento.OCUPADO, "encima")
	verificar(sim.crear_edificio(CUARTEL, 0, Vector2i(38, 18)) == null, "ni al preparar la partida")


func prueba_los_cascotes_hieren_pero_no_matan() -> void:
	var sim := _campo()
	var pegado := sim.crear_unidad(FUSILERO, 1, Vector2(43.5, 20))
	var herido := sim.crear_unidad(FUSILERO, 0, Vector2(43.5, 22))
	var lejos := sim.crear_unidad(FUSILERO, 1, Vector2(70, 20))
	for unidad: Unidad in [pegado, herido, lejos]:
		sim.ordenar(Orden.mantener(unidad.bando, [unidad.id]))
	# Sin que se disparen entre ellos.
	herido.bando = 1
	herido.vida = 10.0
	_tirar(sim, sim.casas[0])
	verificar_igual(pegado.vida, FUSILERO.vida - Casa.DANO_CASCOTES, "el que estaba pegado")
	verificar_igual(herido.vida, 1.0, "el malherido queda vivo")
	verificar_igual(lejos.vida, FUSILERO.vida, "el que estaba lejos")
	verificar_igual(sim.bajas, PackedInt32Array([0, 0]), "nadie muere")


func prueba_un_cohete_perdido_tambien_la_dana() -> void:
	var danos := 0
	for semilla in range(1, 9):
		var sim := _campo(false, semilla)
		var blanco := sim.crear_unidad(FUSILERO.duplicate(), 1, Vector2(38.5, 15.5))
		blanco.vida = 1000000.0
		sim.ordenar(Orden.mantener(1, [blanco.id]))
		var tirador := sim.crear_unidad(ANTIBLINDAJE, 0, Vector2(18, 6))
		tirador.vida = 1000000.0
		_segundos(sim, 60.0)
		var golpes := (sim.casas[0].vida_maxima() - sim.casas[0].vida) / 135.0
		verificar(is_equal_approx(golpes, roundf(golpes)), "el daño es de cohetes enteros")
		danos += roundi(golpes)
	verificar(danos > 3, "cohetes perdidos que pegaron en la casa: %d" % danos)


func prueba_nadie_tira_casas_por_su_cuenta() -> void:
	var sim := Simulacion.new(MapaSim.desde_datos(VARN))
	for casa in sim.casas:
		sim.crear_unidad(ANTIBLINDAJE, 0, casa.centro() + Vector2(casa.zona.size.x / 2.0 + 2.0, 0))
	_segundos(sim, 20.0)
	for casa in sim.casas:
		verificar_igual(casa.vida, casa.vida_maxima(), "casa %d" % casa.id)


func prueba_otra_orden_interrumpe_el_derribo() -> void:
	var sim := _campo()
	var quien := sim.crear_unidad(ANTIBLINDAJE, 0, Vector2(20, 20))
	sim.ordenar(Orden.atacar(0, [quien.id], sim.casas[0].id))
	_segundos(sim, 8.0)
	verificar_igual(quien.objetivo, sim.casas[0].id, "le dispara")
	sim.ordenar(Orden.mover(0, [quien.id], Vector2(10, 30)))
	_segundos(sim, 12.0)
	var vida := sim.casas[0].vida
	verificar(quien.posicion.distance_to(Vector2(10, 30)) < 1.0, "se va a donde le dicen")
	_segundos(sim, 10.0)
	verificar_igual(sim.casas[0].vida, vida, "y deja la casa en paz")


func prueba_se_puede_derribar_cualquier_casa_del_mapa() -> void:
	var cuantas := MapaSim.desde_datos(VARN).casas.size()
	var problemas: PackedStringArray = []
	problemas.resize(cuantas * 2)
	var tarea := WorkerThreadPool.add_group_task(func(i: int) -> void:
		var sim := Simulacion.new(MapaSim.desde_datos(VARN))
		var datos: DatosUnidad = BLINDADO if i % 2 else ANTIBLINDAJE
		var quien := sim.crear_unidad(datos, 0, Vector2(sim.mapa.inicio_jugador))
		var casa := sim.casas[i / 2]
		casa.vida = 100.0
		sim.ordenar(Orden.atacar(0, [quien.id], casa.id))
		if _hasta_que_caiga(sim, casa, 120.0) == INF:
			problemas[i] = "%s no tira la casa de %s" % [datos.nombre, casa.zona], cuantas * 2)
	WorkerThreadPool.wait_for_group_task_completion(tarea)
	for problema in problemas:
		verificar(problema.is_empty(), problema)


func prueba_nadie_queda_encerrado_al_caer_todas() -> void:
	var sim := Simulacion.new(MapaSim.desde_datos(VARN))
	var antes := sim.rutas_vehiculo._zonas.duplicate()
	for casa in sim.casas:
		casa.vida = 0.0
		sim.anotar({tipo = Simulacion.Evento.DERRUMBE_CASA, id = casa.id})
	sim._retirar_ruinas()
	var zonas: Dictionary[int, bool] = {}
	for y in sim.mapa.alto:
		for x in sim.mapa.ancho:
			if sim.mapa.es_transitable(Vector2i(x, y)):
				zonas[sim.rutas.zona(Vector2i(x, y))] = true
	verificar_igual(zonas.keys(), [1], "todo el terreno se comunica")
	sim.rutas_vehiculo.revisar_mapa()
	verificar(sim.rutas_vehiculo._zonas == antes, "los vehículos pasan por donde siempre")


## Actualizar solo el hueco debe dar lo mismo que revisar el mapa entero.
func prueba_abrir_un_hueco_equivale_a_revisar_todo() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 5
	var abiertos := 0
	for vuelta in 4:
		var mapa := MapaSim.desde_datos(VARN)
		# Edificios regados, también pegados a muros, árboles y casas.
		var bloques: Array[Rect2i] = []
		while bloques.size() < 12:
			var zona := Rect2i(azar.randi_range(1, 121), azar.randi_range(1, 121), 5, 5)
			if mapa.esta_despejado(zona):
				mapa.edificar(zona)
				bloques.append(zona)
		var rutas := BuscadorRutas.new(mapa)
		var de_vehiculo := BuscadorRutas.new(mapa, rutas)
		for i in 12:
			var es_casa := i % 2 == 0
			var hueco: Rect2i = mapa.casas[azar.randi() % mapa.casas.size()] if es_casa else bloques[i]
			if es_casa:
				mapa.derrumbar(hueco)
			else:
				mapa.despejar(hueco)
			rutas.abrir_bloque(hueco)
			if not es_casa:
				de_vehiculo.abrir_bloque(hueco.grow(1))
			var enteras := BuscadorRutas.new(mapa)
			verificar(_equivalen(rutas, enteras), "soldados, hueco %s" % hueco)
			verificar(_equivalen(de_vehiculo, BuscadorRutas.new(mapa, enteras)), "vehículos, hueco %s" % hueco)
			abiertos += 1
	verificar_igual(abiertos, 48, "huecos")


## Mismas celdas libres y mismas zonas, aunque se numeren distinto.
func _equivalen(unas: BuscadorRutas, otras: BuscadorRutas) -> bool:
	var pares: Dictionary[int, int] = {}
	var de_vuelta: Dictionary[int, int] = {}
	for i in unas._zonas.size():
		var a := unas._zonas[i]
		var b := otras._zonas[i]
		if pares.get_or_add(a, b) != b or de_vuelta.get_or_add(b, a) != a or (a == 0) != (b == 0):
			return false
		var celda := Vector2i(i % 128, i / 128)
		if unas._rejilla.is_point_solid(celda) != otras._rejilla.is_point_solid(celda):
			return false
	return unas._despejadas == otras._despejadas


func prueba_la_partida_guardada_las_recuerda() -> void:
	var sim := Simulacion.new(MapaSim.desde_datos(VARN), 3)
	sim.crear_edificio(PUESTO, 0, sim.mapa.puesto_jugador)
	sim.crear_edificio(PUESTO, 1, sim.mapa.puesto_enemigo)
	_tirar(sim, sim.casas[13])
	var quien := sim.crear_unidad(ANTIBLINDAJE, 0, Vector2(40, 70))
	sim.ordenar(Orden.atacar(0, [quien.id], sim.casas[11].id))
	_segundos(sim, 8.4)
	verificar(sim.casas[11].vida < sim.casas[11].vida_maxima(), "una a medio derribar")
	var copia := EstadoPartida.restaurar(
		bytes_to_var(var_to_bytes(EstadoPartida.guardar(sim))), MapaSim.desde_datos(VARN))
	verificar_igual(copia.huella(), sim.huella(), "misma huella al cargar")
	verificar(copia.mapa._celdas == sim.mapa._celdas and copia.rutas._zonas == sim.rutas._zonas
		and copia.rutas_vehiculo._zonas == sim.rutas_vehiculo._zonas, "mismo terreno y mismas rutas")
	_segundos(sim, 60.0)
	_segundos(copia, 60.0)
	verificar_igual(copia.huella(), sim.huella(), "y sigue igual")
	verificar(copia.casas[11].estado() == Casa.Estado.ESCOMBRO, "la segunda también cayó")


func prueba_la_computadora_solo_tira_la_que_le_estorba() -> void:
	for estorba: bool in [true, false]:
		var sim := _campo()
		sim.crear_edificio(PUESTO, 1, Vector2i(4, 17))
		var meta := sim.crear_edificio(PUESTO, 0, Vector2i(52, 17) if estorba else Vector2i(52, 3))
		var comandante := Comandante.new(1, sim.mapa, 1)
		comandante.fase = Comandante.Fase.ASALTO
		for i in 3:
			comandante._grupo.append(sim.crear_unidad(ANTIBLINDAJE, 1, Vector2(30, 18 + i * 2)).id)
		comandante._tamano_inicial = 3
		comandante._asaltar(sim, sim.edificios[0], meta, [])
		sim.avanzar()
		var van := comandante._grupo.size() if estorba else 0
		for id in comandante._grupo:
			var tarea := sim.unidad(id).tarea
			van -= int(tarea.objetivo == sim.casas[0].id)
		verificar_igual(van, 0, "van por la casa solo si tapa (%s)" % estorba)
		if estorba:
			verificar(_hasta_que_caiga(sim, sim.casas[0], 60.0) != INF, "la tiran")
			_segundos(sim, 1.0)
			verificar(sim.unidad(comandante._grupo[0]).tarea.tipo == Orden.Tipo.AVANZAR, "y siguen con el asalto")
