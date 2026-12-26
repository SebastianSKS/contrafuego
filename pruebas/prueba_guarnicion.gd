extends Caso
## Entrar a las casas, tirar desde sus ventanas y sacar a quien se metió.

const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const ANTIBLINDAJE := preload("res://datos/unidades/antiblindaje.tres")
const BLINDADO := preload("res://datos/unidades/blindado.tres")
const MORTERO := preload("res://datos/unidades/morterista.tres")
const VARN := preload("res://datos/mapas/paso_de_varn.tres")
const PUERTO := preload("res://datos/mapas/puerto_coral.tres")
const PUESTO := preload("res://datos/edificios/puesto_de_mando.tres")
const CASA := Rect2i(37, 16, 6, 8)


## 80 x 40 con una casa en medio.
func _campo(semilla := 1) -> Simulacion:
	var datos := DatosMapa.new()
	for y in 40:
		datos.filas.append(".".repeat(37) + "BBBBBB" + ".".repeat(37) if y >= CASA.position.y and y < CASA.end.y
			else ".".repeat(80))
	return Simulacion.new(MapaSim.desde_datos(datos), semilla)


func _segundos(sim: Simulacion, cuantos: float) -> void:
	for i in roundi(cuantos * Simulacion.TICKS_POR_SEGUNDO):
		sim.avanzar()


## Tantos fusileros de ese bando, ya dentro.
func _meter(sim: Simulacion, bando: int, cuantos: int, datos: DatosUnidad = FUSILERO) -> Array[Unidad]:
	var suyos: Array[Unidad] = []
	var ids: PackedInt32Array = []
	for i in cuantos:
		suyos.append(sim.crear_unidad(datos, bando, Vector2(33.5, 16.5 + i)))
		ids.append(suyos[-1].id)
	sim.ordenar(Orden.entrar(bando, ids, sim.casas[0].id))
	_segundos(sim, 6.0)
	for unidad in suyos:
		verificar_igual(unidad.dentro, sim.casas[0].id, "el soldado %d entró" % unidad.id)
	return suyos


func prueba_entran_hasta_el_cupo_y_los_demas_esperan_junto() -> void:
	var sim := _campo()
	var casa := sim.casas[0]
	var ids: PackedInt32Array = []
	for i in 8:
		ids.append(sim.crear_unidad(FUSILERO, 0, Vector2(20.5, 14.5 + i)).id)
	ids.append(sim.crear_unidad(BLINDADO, 0, Vector2(15.5, 20.5)).id)
	ids.append(sim.crear_unidad(MORTERO, 0, Vector2(20.5, 24.5)).id)
	sim.ordenar(Orden.entrar(0, ids, casa.id))
	_segundos(sim, 25.0)
	verificar_igual(casa.cupo(), 6, "caben")
	verificar_igual(Guarnicion.ocupantes(sim, casa).size(), 6, "dentro")
	var lugares: Dictionary[Vector2, bool] = {}
	for unidad in sim.unidades:
		verificar(unidad.tarea == null, "la unidad %d terminó" % unidad.id)
		if unidad.dentro:
			lugares[unidad.posicion] = true
			verificar(casa.ventanas().has(unidad.posicion), "está en una ventana")
			verificar(Guarnicion.puede_entrar(unidad.datos), "ni vehículos ni morteros")
		else:
			verificar(casa.fachada(unidad.posicion).distance_to(unidad.posicion) < 8.0, "la unidad %d espera junto" % unidad.id)
	verificar_igual(lugares.size(), 6, "una ventana para cada uno")


func prueba_obedecen_al_salir() -> void:
	var sim := _campo()
	var suyos := _meter(sim, 0, 3)
	sim.ordenar(Orden.alto(0, [suyos[0].id]))
	sim.ordenar(Orden.mover(0, [suyos[1].id], Vector2(60.5, 20.5)))
	sim.ordenar(Orden.avanzar(0, [suyos[2].id], Vector2(20.5, 30.5)))
	_segundos(sim, 0.2)
	verificar(suyos[1].dentro == 0 and suyos[2].dentro == 0, "salen en cuanto se les ordena")
	_segundos(sim, 15.0)
	verificar(suyos[0].dentro != 0, "con alto se queda dentro")
	verificar(suyos[1].posicion.distance_to(Vector2(60.5, 20.5)) < 1.0, "mover: llega")
	verificar(suyos[2].posicion.distance_to(Vector2(20.5, 30.5)) < 5.0, "avanzar: llega")


func prueba_disparan_por_todos_los_lados_y_protegidos() -> void:
	for rumbo: Vector2 in [Vector2(-20, 0), Vector2(20, 0), Vector2(0, -15), Vector2(0, 15)]:
		var sim := _campo()
		var suyo: Unidad = _meter(sim, 0, 1)[0]
		var enemigo := sim.crear_unidad(FUSILERO, 1, sim.casas[0].centro() + rumbo)
		sim.ordenar(Orden.mantener(1, [enemigo.id]))
		_segundos(sim, 3.0)
		verificar(suyo.disparo_en > 0 and suyo.objetivo == enemigo.id, "dispara hacia %s" % rumbo)
		verificar(sim.mapa.vista_libre(suyo.posicion, enemigo.posicion), "desde una ventana de ese lado")
		sim.combate._sim = sim
		verificar(is_equal_approx(sim.combate.cubierta_contra(suyo, enemigo.posicion), Guarnicion.PROTECCION), "protegido")
		sim.casas[0].vida = sim.casas[0].vida_maxima() * 0.3
		verificar(is_equal_approx(sim.combate.cubierta_contra(suyo, enemigo.posicion), Guarnicion.PROTECCION_DANADA), "menos si está destrozada")
		sim.combate._sim = null


func prueba_callado_no_lo_ven_de_lejos() -> void:
	var sim := _campo()
	var suyo: Unidad = _meter(sim, 0, 1)[0]
	suyo.listo_en = 1 << 30
	var enemigo := sim.crear_unidad(FUSILERO, 1, Vector2(15.5, 20.5))
	sim.ordenar(Orden.mantener(1, [enemigo.id]))
	_segundos(sim, 6.0)
	verificar(not sim.es_visible(suyo) and sim.es_visible(enemigo), "él ve sin que lo vean")
	suyo.listo_en = 0
	_segundos(sim, 1.0)
	verificar(sim.es_visible(suyo), "al disparar se delata")


## Diez peleas de tres contra tres: los de adentro ganan casi siempre.
func prueba_la_casa_da_ventaja() -> void:
	var ganan := 0
	for semilla in 10:
		var sim := _campo(semilla + 1)
		_meter(sim, 0, 3)
		var ids: PackedInt32Array = []
		for i in 3:
			ids.append(sim.crear_unidad(FUSILERO, 1, Vector2(12.5, 18.5 + i * 2)).id)
		sim.ordenar(Orden.avanzar(1, ids, Vector2(30.5, 20.5)))
		_segundos(sim, 90.0)
		ganan += int(sim.unidades.all(func(u: Unidad) -> bool: return u.bando == 0))
	verificar(ganan >= 8, "ganaron %d de 10" % ganan)


## A la fuerza: ocho entran a la mala donde hay dos.
func prueba_se_toma_por_asalto() -> void:
	var tomadas := 0
	for semilla in 5:
		var sim := _campo(semilla + 1)
		_meter(sim, 0, 2)
		var ids: PackedInt32Array = []
		for i in 8:
			ids.append(sim.crear_unidad(FUSILERO, 1, Vector2(24.5, 16.5 + i)).id)
		sim.ordenar(Orden.entrar(1, ids, sim.casas[0].id))
		_segundos(sim, 60.0)
		var hay := Guarnicion.ocupantes(sim, sim.casas[0])
		var bandos: Dictionary[int, bool] = {}
		for unidad in hay:
			bandos[unidad.bando] = true
		verificar(bandos.size() <= 1, "nunca los dos bandos dentro")
		verificar(sim.unidades.all(func(u: Unidad) -> bool: return u.tarea == null), "nadie se queda esperando")
		tomadas += int(bandos.has(1))
	verificar(tomadas >= 4, "la tomaron %d de 5 veces" % tomadas)


func prueba_los_cohetes_se_la_tiran_encima() -> void:
	var sim := _campo()
	var suyos := _meter(sim, 0, 2)
	for i in 4:
		sim.crear_unidad(ANTIBLINDAJE, 1, Vector2(14.5, 14.5 + i * 3))
	sim.ordenar(Orden.atacar(1, [3, 4, 5, 6], sim.casas[0].id))
	for i in 60 * Simulacion.TICKS_POR_SEGUNDO:
		if sim.casas[0].vida <= 0.0:
			break
		sim.avanzar()
	verificar(sim.casas[0].vida <= 0.0, "la casa cae")
	for unidad in suyos:
		verificar_igual(unidad.dentro, 0, "ya no hay casa")
		verificar(sim.unidad(unidad.id) == null, "queda fuera de combate")
	verificar(sim.heridos.size() + sim.bajas[0] == 2, "heridos o muertos, ninguno se pierde")
	for caido in sim.heridos:
		verificar(sim.rutas.cabe(caido.posicion), "un médico puede llegar a él")


func prueba_atacar_desde_dentro_solo_sale_si_no_alcanza() -> void:
	var sim := _campo()
	var suyo: Unidad = _meter(sim, 0, 1)[0]
	suyo.vida = 100000.0
	var cerca := sim.crear_unidad(FUSILERO, 1, Vector2(55.5, 20.5))
	cerca.vida = 100000.0
	sim.ordenar(Orden.mantener(1, [cerca.id]))
	_segundos(sim, 1.0)
	sim.ordenar(Orden.atacar(0, [suyo.id], cerca.id))
	_segundos(sim, 3.0)
	verificar(suyo.dentro != 0 and suyo.objetivo == cerca.id, "lo tiene a tiro: se queda")
	cerca.posicion = Vector2(78.5, 38.5)
	cerca.puesto = cerca.posicion
	cerca.visto_hasta = sim.tick + 10
	_segundos(sim, 2.0)
	verificar_igual(suyo.dentro, 0, "ya no lo alcanza: sale por él")


func prueba_se_guarda_y_sigue_igual() -> void:
	var sim := _campo()
	_meter(sim, 0, 3)
	sim.crear_unidad(ANTIBLINDAJE, 1, Vector2(14.5, 20.5))
	_segundos(sim, 1.0)
	var mapa := _campo().mapa
	var copia := EstadoPartida.restaurar(EstadoPartida.guardar(sim), mapa)
	verificar_igual(copia.huella(), sim.huella(), "al cargar")
	for i in 400:
		sim.avanzar()
		copia.avanzar()
	verificar_igual(copia.huella(), sim.huella(), "20 segundos después")


## En las dos ciudades, a toda casa se puede entrar.
func prueba_se_entra_a_todas_las_casas_de_las_ciudades() -> void:
	for datos: DatosMapa in [VARN, PUERTO]:
		var sim := Simulacion.new(MapaSim.desde_datos(datos))
		var quienes: Array[Unidad] = []
		for casa in sim.casas:
			var cerca := sim.crear_unidad(FUSILERO, 0, casa.fachada(casa.centro() + Vector2(0, 20)) + Vector2(0, 2))
			verificar(cerca != null, "%s: hay lugar junto a la casa %s" % [datos.nombre, casa.zona])
			quienes.append(cerca)
			sim.ordenar(Orden.entrar(0, [cerca.id], casa.id))
		_segundos(sim, 20.0)
		for i in quienes.size():
			verificar_igual(quienes[i].dentro, sim.casas[i].id, "%s: entra a %s" % [datos.nombre, sim.casas[i].zona])


## La computadora cuida sus puntos desde las casas, y no por eso deja de atacar.
func prueba_el_comandante_mete_gente_a_las_casas() -> void:
	for datos: DatosMapa in [VARN, PUERTO]:
		var mapa := MapaSim.desde_datos(datos)
		var sim := Simulacion.new(mapa, 3)
		sim.crear_edificio(PUESTO, 0, mapa.puesto_jugador)
		sim.crear_edificio(PUESTO, 1, mapa.puesto_enemigo)
		for lugar in datos.puntos_suministro:
			var punto := PuntoSuministro.new()
			punto.lugar = lugar
			punto.bando = 1
			punto.dominio = -1.0
			sim.economia.puntos.append(punto)
		for i in 15:
			sim.crear_unidad(FUSILERO, 1, Vector2(mapa.inicio_enemigo) - Vector2(i % 5, i / 5))
		var comandante := Comandante.new(1, mapa, 3)
		var dentro := 0
		for i in 60 * Simulacion.TICKS_POR_SEGUNDO:
			comandante.avanzar(sim)
			sim.avanzar()
		for unidad in sim.unidades:
			dentro += int(unidad.dentro != 0)
		verificar(dentro >= 2 and dentro <= 6, "%s: hay %d en casas" % [datos.nombre, dentro])


## Si a su asalto le tiran desde una casa, la tira con cohetes o la toma a la fuerza.
func prueba_el_comandante_saca_a_quien_se_mete_en_una_casa() -> void:
	for con_cohetes: bool in [true, false]:
		var sim := _campo(4)
		sim.crear_edificio(PUESTO, 0, Vector2i(4, 18))
		sim.crear_edificio(PUESTO, 1, Vector2i(72, 18))
		var suyo: Unidad = _meter(sim, 0, 1)[0]
		var comandante := Comandante.new(1, sim.mapa, 2)
		comandante.fase = Comandante.Fase.ASALTO
		for i in 6:
			var quien := sim.crear_unidad(ANTIBLINDAJE if con_cohetes and i < 2 else FUSILERO, 1, Vector2(62.5, 14.5 + i * 2))
			comandante._grupo.append(quien.id)
		comandante._tamano_inicial = 6
		suyo.visto_hasta = sim.tick + 10
		comandante._sacar_de_casas(sim, sim.nucleo(0))
		verificar_igual(sim._ordenes.size(), 2, "da la orden y encadena el asalto")
		verificar_igual(sim._ordenes[0].tipo, Orden.Tipo.ATACAR if con_cohetes else Orden.Tipo.ENTRAR, "con cohetes la tira; sin ellos entra")
		sim._ordenes.clear()
		suyo.visto_hasta = -1
		comandante._sacar_de_casas(sim, sim.nucleo(0))
		verificar(sim._ordenes.is_empty(), "si no lo ve, no sabe que está ahí")
