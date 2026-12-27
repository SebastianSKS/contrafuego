extends Caso
## Humo automático de los vehículos, zanja antitanque y búnker.

const TANQUE := preload("res://datos/unidades/tanque.tres")
const BLINDADO := preload("res://datos/unidades/blindado.tres")
const TRANSPORTE := preload("res://datos/unidades/transporte.tres")
const CAMIONETA := preload("res://datos/unidades/camioneta.tres")
const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const ANTIBLINDAJE := preload("res://datos/unidades/antiblindaje.tres")
const INGENIERO := preload("res://datos/unidades/ingeniero.tres")
const FOSO := preload("res://datos/defensas/foso.tres")
const TRINCHERA := preload("res://datos/defensas/trinchera.tres")
const BUNKER := preload("res://datos/edificios/bunker.tres")
const FORTIN := preload("res://datos/edificios/fortin.tres")
const AVANZADA := preload("res://datos/edificios/base_avanzada.tres")
const FACCION := preload("res://datos/facciones/guardia_litoral.tres")


func _llano(ancho := 80) -> MapaSim:
	var datos := DatosMapa.new()
	for y in 60:
		datos.filas.append(".".repeat(ancho))
	return MapaSim.desde_datos(datos)


func _campo() -> Simulacion:
	var sim := Simulacion.new(_llano(), 3)
	sim.economia.suministros = [2000, 2000]
	return sim


func _correr(sim: Simulacion, segundos: float) -> void:
	for i in roundi(segundos * Simulacion.TICKS_POR_SEGUNDO):
		sim.avanzar()


## Lo que pasa de verdad: el daño ya entró y se avisa de dónde vino.
func _pegar(sim: Simulacion, unidad: Unidad, desde: Vector2, dano: float) -> void:
	unidad.vida -= dano
	Cortinas.revisar(sim, unidad, desde, dano)


func prueba_malherido_se_tapa_solo() -> void:
	for datos: DatosUnidad in [TANQUE, BLINDADO, TRANSPORTE]:
		var sim := _campo()
		var suyo := sim.crear_unidad(datos, 0, Vector2(30, 30))
		var lejos := Vector2(60, 30)
		_pegar(sim, suyo, lejos, datos.vida * 0.3)
		verificar(sim.humos.is_empty(), datos.nombre + ": con un golpe todavía no")
		_pegar(sim, suyo, lejos, datos.vida * 0.3)
		verificar_igual(sim.humos.size(), 1, datos.nombre + ": malherido, sí")
		verificar(sim.mapa.hay_humo(lejos, suyo.posicion), "tapa a quien le tira")
		_pegar(sim, suyo, lejos, datos.vida * 0.05)
		verificar_igual(sim.humos.size(), 1, "y no la repite")
		verificar_igual(Cortinas.espera(sim, suyo), 60, "tarda un minuto en tener otra")
		_correr(sim, 13.0)
		verificar(sim.humos.is_empty(), "se disipa")
		_correr(sim, 48.0)
		_pegar(sim, suyo, lejos, datos.vida * 0.05)
		verificar_igual(sim.humos.size(), 1, "y al minuto puede otra vez")
	var sim := _campo()
	var ligera := sim.crear_unidad(CAMIONETA, 0, Vector2(30, 30))
	_pegar(sim, ligera, Vector2(60, 30), CAMIONETA.vida * 0.8)
	verificar(sim.humos.is_empty(), "la camioneta no lleva")


func prueba_no_estorba_a_quien_ataca_y_ayuda_al_que_se_va() -> void:
	var sim := _campo()
	var tanque := sim.crear_unidad(TANQUE, 0, Vector2(30, 30))
	var rival := sim.crear_unidad(BLINDADO, 1, Vector2(58, 30))
	rival.sin_fuego = true
	_correr(sim, 0.5)
	sim.ordenar(Orden.atacar(0, [tanque.id], rival.id))
	sim.avanzar()
	_pegar(sim, tanque, rival.posicion, TANQUE.vida * 0.6)
	verificar(sim.humos.is_empty(), "con orden de atacar no se tapa: la orden gana")
	verificar(tanque.tarea != null and tanque.tarea.tipo == Orden.Tipo.ATACAR, "y sigue con ella")
	tanque.vida = TANQUE.vida
	sim.ordenar(Orden.mover(0, [tanque.id], Vector2(6, 30)))
	_correr(sim, 2.0)
	_pegar(sim, tanque, rival.posicion, TANQUE.vida * 0.2)
	verificar_igual(sim.humos.size(), 1, "al retirarse la suelta antes")
	verificar(tanque.tarea != null and tanque.tarea.tipo == Orden.Tipo.MOVER, "sin dejar de caminar")
	_correr(sim, 8.0)
	verificar(tanque.posicion.x < 14.0, "y llega: %s" % tanque.posicion)
	var de_cerca := _campo()
	var otro := de_cerca.crear_unidad(TANQUE, 0, Vector2(30, 30))
	_pegar(de_cerca, otro, Vector2(36, 30), TANQUE.vida * 0.7)
	verificar(de_cerca.humos.is_empty(), "a quemarropa no serviría: la guarda")


func prueba_un_cohete_de_verdad_la_provoca_y_se_guarda() -> void:
	var sim := _campo()
	var tanque := sim.crear_unidad(TANQUE, 0, Vector2(30, 30))
	tanque.vida = TANQUE.vida * 0.55
	tanque.sin_fuego = true
	var rival := sim.crear_unidad(ANTIBLINDAJE, 1, Vector2(58, 30))
	sim.ordenar(Orden.atacar(1, [rival.id], tanque.id))
	var soltada := false
	for i in 40 * Simulacion.TICKS_POR_SEGUNDO:
		sim.avanzar()
		if sim.eventos.any(func(e: Dictionary) -> bool: return e.tipo == Simulacion.Evento.CORTINA and e.id == tanque.id):
			soltada = true
			break
	verificar(soltada, "el cohete la hace salir")
	verificar(tanque.vida > 0.0 and tanque.posicion.distance_to(Vector2(30, 30)) < 1.0, "sin moverse de su lugar: %.0f, %s" % [tanque.vida, tanque.posicion])
	var copia := EstadoPartida.restaurar(EstadoPartida.guardar(sim), _llano())
	verificar_igual(copia.huella(), sim.huella(), "se guarda igual")
	_correr(sim, 5.0)
	_correr(copia, 5.0)
	verificar_igual(copia.huella(), sim.huella(), "y sigue igual")


func _zanja(sim: Simulacion, bando: int, zona: Rect2i) -> Defensa:
	var nueva := sim.ingenieria.empezar(sim, FOSO, bando, zona)
	sim.ingenieria.terminar(sim, nueva)
	return nueva


## Ticks que tarda en cruzar de x = 30 a x = 46.
func _cruce(datos: DatosUnidad, con_zanja: bool) -> int:
	var sim := _campo()
	if con_zanja:
		for k in 10:
			_zanja(sim, 0, Rect2i(38, k * 6, 1, 6))
	var quien := sim.crear_unidad(datos, 1, Vector2(30, 30))
	sim.ordenar(Orden.mover(1, [quien.id], Vector2(48, 30)))
	while quien.posicion.x < 46.0 and sim.tick < 4000:
		sim.avanzar()
	return sim.tick


func prueba_la_zanja_detiene_vehiculos_y_no_encierra_a_nadie() -> void:
	for datos: DatosUnidad in [TANQUE, BLINDADO, CAMIONETA, FUSILERO]:
		var libre := _cruce(datos, false)
		var con := _cruce(datos, true)
		verificar(con < 4000, datos.nombre + ": de lado a lado, aun así se puede cruzar")
		if datos.es_vehiculo:
			verificar(con > libre * 3, "%s: casi se detiene: %d y %d" % [datos.nombre, libre, con])
		else:
			verificar(con > libre and con < libre * 1.6, "a pie se pasa despacio: %d y %d" % [libre, con])
	var sim := _campo()
	var tramo := _zanja(sim, 0, Rect2i(38, 27, 1, 6))
	var tanque := sim.crear_unidad(TANQUE, 1, Vector2(30, 30))
	sim.ordenar(Orden.mover(1, [tanque.id], Vector2(48, 30)))
	_correr(sim, 9.0)
	verificar(tanque.posicion.distance_to(Vector2(48, 30)) < 2.0, "si hay por dónde, la rodea: %s" % tanque.posicion)
	verificar_igual(sim.defensas.size(), 1, "y no la aplasta")
	sim.ingenieria.golpear(sim, tramo.centro(), 5000.0)
	verificar_igual(sim.defensas.size(), 1, "ni la rompe una bomba")
	verificar(not sim.mapa.es_zanja(Vector2i(38, 29)), "no sirve de trinchera")


func prueba_el_ingeniero_la_cava_y_el_rival_la_rellena() -> void:
	var sim := _campo()
	var cual := INGENIERO.defensas.find(FOSO)
	verificar(cual >= 0, "la trae el ingeniero")
	var suyo := sim.crear_unidad(INGENIERO, 0, Vector2(30, 30))
	sim.ordenar(Orden.fortificar(0, [suyo.id], cual, true, Vector2(34.5, 30)))
	_correr(sim, FOSO.duracion + 6.0)
	verificar(sim.defensas.size() == 1 and sim.defensas[0].terminada(), "queda cavada")
	verificar_igual(sim.economia.suministros[0], 2000 - FOSO.costo, "y pagada")
	suyo.vida = 0.0
	var rival := sim.crear_unidad(INGENIERO, 1, Vector2(40, 30))
	rival.sin_fuego = true
	_correr(sim, 1.0)
	sim.ordenar(Orden.retirar(1, [rival.id], sim.defensas[0].id))
	_correr(sim, 30.0)
	verificar(sim.defensas.is_empty(), "el rival la rellena")
	verificar_igual(sim.mapa.freno_de_vehiculos(Vector2i(34, 30)), 1.0, "y el paso queda libre")


## Un búnker del bando 0 junto a su Puesto, ya con gente.
func _con_bunker() -> Array:
	var sim := _campo()
	sim.construibles = [FACCION.edificios, FACCION.edificios]
	sim.crear_edificio(FACCION.puesto, 0, Vector2i(10, 26))
	var bunker := sim.crear_edificio(BUNKER, 0, Vector2i(24, 26))
	sim.avanzar()
	return [sim, bunker]


func prueba_donde_se_puede_un_bunker_y_cuantos() -> void:
	var sim := _campo()
	sim.construibles = [FACCION.edificios, FACCION.edificios]
	verificar_igual(sim.impedimento(BUNKER, 0, Vector2i(24, 26)), Simulacion.Impedimento.SIN_APOYO, "suelto, no")
	sim.crear_edificio(FACCION.puesto, 0, Vector2i(10, 26))
	verificar_igual(sim.impedimento(BUNKER, 0, Vector2i(24, 26)), Simulacion.Impedimento.NINGUNO, "junto al Puesto, sí")
	verificar_igual(sim.impedimento(FORTIN, 0, Vector2i(24, 26)), Simulacion.Impedimento.SIN_AVANZADA, "un fortín ahí, no")
	verificar_igual(sim.impedimento(BUNKER, 0, Vector2i(50, 26)), Simulacion.Impedimento.SIN_APOYO, "lejos, no")
	sim.ordenar(Orden.construir(0, FACCION.edificios.find(BUNKER), Vector2i(24, 26)))
	_correr(sim, BUNKER.duracion + 1.0)
	verificar_igual(Fortines.gente(sim.edificios[1]), 5, "terminado llegan cinco")
	verificar_igual(sim.edificios[1].eslabon, 1, "unido al Puesto")
	sim.crear_edificio(BUNKER, 0, Vector2i(10, 12))
	verificar_igual(sim.impedimento(BUNKER, 0, Vector2i(10, 42)), Simulacion.Impedimento.MUCHOS_FORTINES, "tres no")
	sim.crear_edificio(AVANZADA, 0, Vector2i(50, 40))
	verificar_igual(sim.impedimento(FORTIN, 0, Vector2i(58, 26)), Simulacion.Impedimento.NINGUNO, "y no cuentan entre los fortines")


## Segundos que aguanta su gente contra esos, o 300 si aguantó.
func _aguanta(contra: DatosUnidad, cuantos: int, lejos: float) -> float:
	var partes := _con_bunker()
	var sim: Simulacion = partes[0]
	var bunker: Edificio = partes[1]
	var ids: PackedInt32Array = []
	for i in cuantos:
		ids.append(sim.crear_unidad(contra, 1, Vector2(29.0 + lejos, 20.0 + 16.0 * (i + 0.5) / cuantos)).id)
	sim.ordenar(Orden.atacar(1, ids, bunker.id))
	for i in 180 * Simulacion.TICKS_POR_SEGUNDO:
		sim.avanzar()
		if bunker.vida <= 0.0 or bunker.gente <= 0.0 or not sim.unidades.any(func(u: Unidad) -> bool: return u.bando == 1):
			return sim.tick / 20.0 if bunker.vida <= 0.0 or bunker.gente <= 0.0 else INF
	return INF


func prueba_aguanta_fusiles_y_no_cohetes() -> void:
	verificar_igual(_aguanta(FUSILERO, 8, 24.0), INF, "ocho fusileros no pueden con él")
	var cohetes := _aguanta(ANTIBLINDAJE, 6, 28.0)
	verificar(cohetes < 120.0, "seis antiblindaje sí: %.0f s" % cohetes)
	var tanques := _aguanta(TANQUE, 2, 30.0)
	verificar(tanques < 180.0, "y dos tanques: %.0f s" % tanques)


func prueba_una_granada_entra_por_la_aspillera() -> void:
	var partes := _con_bunker()
	var sim: Simulacion = partes[0]
	var bunker: Edificio = partes[1]
	bunker.gente = 60.0
	var suyo := sim.crear_unidad(FUSILERO, 1, Vector2(42, 28.5))
	suyo.vida = 5000.0
	sim.ordenar(Orden.lanzar(1, [suyo.id], Granadas.FRAGMENTACION, Vector2(28.5, 28.5)))
	_correr(sim, 6.0)
	verificar(Fortines.gente(bunker) == 0, "acaba con el que quedaba: %.0f" % bunker.gente)


func prueba_la_computadora_levanta_uno_a_media_partida() -> void:
	var sim := Simulacion.new(_llano(170), 3)
	sim.construibles = [FACCION.edificios, FACCION.edificios]
	sim.crear_edificio(FACCION.puesto, 0, Vector2i(2, 26))
	var suyo := sim.crear_edificio(FACCION.puesto, 1, Vector2i(150, 26))
	for i in 3:
		sim.crear_edificio(FACCION.edificios[i], 1, Vector2i(156, 6 + i * 16))
	for i in 24:
		sim.crear_unidad(FUSILERO, 1, Vector2(120 + i % 6, 40 + i / 6))
	sim.economia.suministros[1] = 3000
	sim.tick = Comandante.HORA_DEL_BUNKER
	var rival := Comandante.new(1, sim.mapa, 1)
	for i in 90 * Simulacion.TICKS_POR_SEGUNDO:
		rival.avanzar(sim)
		sim.avanzar()
	var suyos := sim.edificios.filter(func(e: Edificio) -> bool: return e.datos == BUNKER)
	verificar_igual(suyos.size(), 1, "uno y solo uno")
	if suyos.size() == 1:
		verificar(suyos[0].centro().x < suyo.centro().x and suyos[0].eslabon == 1, "frente a su Puesto")


func prueba_se_ven_y_se_unen() -> void:
	arbol.root.size = Vector2i(1600, 900)
	var juego: Node3D = load("res://principal.tscn").instantiate()
	arbol.root.add_child(juego)
	juego.comandante = null
	juego.set_process(false)
	var sim: Simulacion = juego.simulacion
	var esquina := Vector2i.ZERO
	for y in range(10, sim.mapa.alto - 20):
		for x in range(10, sim.mapa.ancho - 20):
			if esquina == Vector2i.ZERO and sim.mapa.esta_despejado(Rect2i(x, y, 14, 12)):
				esquina = Vector2i(x + 1, y + 1)
	var bunker := sim.crear_edificio(BUNKER, 0, esquina)
	var una := _zanja(sim, 0, Rect2i(esquina + Vector2i(7, 0), Vector2i(1, 6)))
	var antes := func() -> int: return juego._vista_defensas.nodo_de(una.id).get_child_count()
	juego._process(0.06)
	juego._process(0.06)
	var piezas: int = antes.call()
	_zanja(sim, 0, Rect2i(esquina + Vector2i(7, 6), Vector2i(1, 5)))
	juego._process(0.06)
	verificar(antes.call() < piezas, "al seguirla se quita la punta: %d y %d" % [piezas, antes.call()])
	var modelo: ModeloBunker = juego._vista_edificios.modelo_de(bunker.id)
	verificar_igual(modelo.a_la_vista(), 5, "cinco armas")
	verificar(juego._barras.fortines_rotulados().has("Búnker: 5 de 5, aislado"), "y su letrero")
	verificar(modelo.disparar(0).distance_to(modelo.global_position) < 4.5, "dispara desde una aspillera")
	bunker.gente = 0.0
	juego._process(0.06)
	verificar_igual(modelo.a_la_vista(), 0, "vacío no asoma ninguna")
	juego.free()
