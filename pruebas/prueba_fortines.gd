extends Caso
## Fortines: gente fija, trinchera hasta la base avanzada y cambio de manos.

const FORTIN := preload("res://datos/edificios/fortin.tres")
const AVANZADA := preload("res://datos/edificios/base_avanzada.tres")
const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const MORTERO := preload("res://datos/unidades/morterista.tres")
const FACCION := preload("res://datos/facciones/guardia_litoral.tres")


func _campo() -> Simulacion:
	return Simulacion.new(_llano(), 3)


func _llano() -> MapaSim:
	var datos := DatosMapa.new()
	for y in 60:
		datos.filas.append(".".repeat(80))
	return MapaSim.desde_datos(datos)


## Un fortín del bando 0 con su base avanzada a la izquierda.
func _con_fortin() -> Array:
	var sim := _campo()
	sim.crear_edificio(AVANZADA, 0, Vector2i(18, 26))
	var fortin := sim.crear_edificio(FORTIN, 0, Vector2i(32, 32))
	sim.avanzar()
	return [sim, fortin]


func _correr(sim: Simulacion, segundos: float) -> void:
	for i in int(segundos * Simulacion.TICKS_POR_SEGUNDO):
		sim.avanzar()


func prueba_solo_junto_a_la_avanzada_y_hasta_seis() -> void:
	var sim := _campo()
	sim.construibles = [FACCION.edificios, FACCION.edificios]
	sim.economia.suministros[0] = 1000
	verificar_igual(sim.impedimento(FORTIN, 0, Vector2i(32, 32)), Simulacion.Impedimento.SIN_AVANZADA, "sin base no")
	sim.crear_edificio(AVANZADA, 0, Vector2i(18, 26))
	verificar_igual(sim.impedimento(FORTIN, 0, Vector2i(32, 32)), Simulacion.Impedimento.NINGUNO, "con base sí")
	verificar_igual(sim.impedimento(FORTIN, 0, Vector2i(60, 32)), Simulacion.Impedimento.SIN_AVANZADA, "lejos no")
	sim.ordenar(Orden.construir(0, FACCION.edificios.find(FORTIN), Vector2i(32, 32)))
	sim.avanzar()
	verificar_igual(sim.economia.suministros[0], 1000 - FORTIN.costo, "se paga")
	verificar_igual(Fortines.gente(sim.edificios[1]), 0, "en obra no hay gente")
	verificar(not Fortines.esta_vacio(sim.edificios[1]), "ni se puede tomar")
	_correr(sim, FORTIN.duracion + 1.0)
	verificar_igual(Fortines.gente(sim.edificios[1]), 3, "terminado llegan tres")
	for esquina: Vector2i in [Vector2i(18, 14), Vector2i(8, 26), Vector2i(18, 40), Vector2i(8, 14), Vector2i(8, 40)]:
		sim.crear_edificio(FORTIN, 0, esquina)
	verificar_igual(sim.impedimento(FORTIN, 0, Vector2i(32, 20)), Simulacion.Impedimento.MUCHOS_FORTINES, "siete no")


func prueba_la_trinchera_llega_a_la_base() -> void:
	var partes := _con_fortin()
	var sim: Simulacion = partes[0]
	_correr(sim, 130.0)
	verificar(sim.defensas.size() >= 2, "hay varios tramos: %d" % sim.defensas.size())
	verificar(sim.defensas.all(func(d: Defensa) -> bool: return d.terminada() and d.datos.zanja), "todos cavados")
	var de_base := sim.defensas.map(func(d: Defensa) -> float: return sim.edificios[0].fachada(d.centro()).distance_to(d.centro()))
	var de_fortin := sim.defensas.map(func(d: Defensa) -> float: return sim.edificios[1].fachada(d.centro()).distance_to(d.centro()))
	verificar(de_base.min() < 3.5 and de_fortin.min() < 3.5, "une los dos")


func prueba_dispara_solo_y_lo_dejan_sin_gente() -> void:
	var partes := _con_fortin()
	var sim: Simulacion = partes[0]
	var fortin: Edificio = partes[1]
	var lejano := sim.crear_unidad(FUSILERO, 1, Vector2(60, 34))
	lejano.sin_fuego = true
	_correr(sim, 12.0)
	verificar(sim.unidad(lejano.id) == null or lejano.vida < FUSILERO.vida, "le dieron")
	for i in 8:
		sim.crear_unidad(FUSILERO, 1, Vector2(56, 26 + i * 2))
	var vacio := false
	for i in 60 * Simulacion.TICKS_POR_SEGUNDO:
		sim.avanzar()
		vacio = vacio or sim.eventos.any(func(e: Dictionary) -> bool: return e.tipo == Simulacion.Evento.FORTIN_VACIO)
		if vacio:
			break
	verificar(vacio, "ocho fusileros lo callan")
	verificar(fortin.vida > FORTIN.vida * 0.5, "el fortín sigue entero")
	_correr(sim, 1.0)
	verificar(sim.unidades.all(func(u: Unidad) -> bool: return u.objetivo != fortin.id), "y ya no le gastan balas")


func prueba_lo_tapa_una_pared() -> void:
	var sim := _campo()
	sim.mapa.edificar(Rect2i(44, 28, 2, 12))
	var fortin := sim.crear_edificio(FORTIN, 0, Vector2i(32, 32))
	var tapado := sim.crear_unidad(FUSILERO, 1, Vector2(52, 34))
	tapado.sin_fuego = true
	_correr(sim, 5.0)
	verificar_igual(tapado.vida, FUSILERO.vida, "no tira a través de la pared")
	verificar_igual(fortin.objetivo, 0, "ni lo ve")


func prueba_vacio_es_de_quien_llegue() -> void:
	var partes := _con_fortin()
	var sim: Simulacion = partes[0]
	var fortin: Edificio = partes[1]
	_correr(sim, 60.0)
	sim.fortines.herir(sim, fortin, 1000.0)
	var rival := sim.crear_unidad(FUSILERO, 1, Vector2(37.5, 34.5))
	var mio := sim.crear_unidad(FUSILERO, 0, Vector2(34.5, 37.5))
	rival.sin_fuego = true
	mio.sin_fuego = true
	_correr(sim, 5.0)
	verificar_igual(fortin.bando, 0, "con los dos al lado no cambia")
	verificar_igual(Fortines.gente(fortin), 0, "ni entra nadie")
	mio.vida = 0.0
	_correr(sim, 3.2)
	verificar_igual(fortin.bando, 1, "se fue el mío: es suyo")
	verificar(fortin.gente >= 100.0 and fortin.gente < 110.0, "con uno adentro")
	verificar(sim.defensas.all(func(d: Defensa) -> bool: return d.bando == 1), "y la trinchera")


## Base avanzada y tres fortines hacia la derecha, a 14 m uno de otro.
func _con_cadena() -> Array:
	var sim := _campo()
	var base := sim.crear_edificio(AVANZADA, 0, Vector2i(10, 26))
	var cadena: Array[Edificio] = []
	for x: int in [26, 40, 54]:
		cadena.append(sim.crear_edificio(FORTIN, 0, Vector2i(x, 27)))
	sim.avanzar()
	return [sim, base, cadena]


func _eslabones(cadena: Array[Edificio]) -> Array:
	return cadena.map(func(e: Edificio) -> int: return e.eslabon)


func prueba_un_fortin_sostiene_al_siguiente() -> void:
	var sim := _campo()
	sim.construibles = [FACCION.edificios, FACCION.edificios]
	sim.economia.suministros[0] = 1000
	sim.crear_edificio(AVANZADA, 0, Vector2i(10, 26))
	var lejos := Vector2i(40, 27)
	verificar_igual(sim.impedimento(FORTIN, 0, lejos), Simulacion.Impedimento.SIN_AVANZADA, "a 30 m de la base, solo, no")
	sim.ordenar(Orden.construir(0, FACCION.edificios.find(FORTIN), Vector2i(26, 27)))
	sim.avanzar()
	verificar_igual(sim.impedimento(FORTIN, 0, lejos), Simulacion.Impedimento.SIN_AVANZADA, "con el primero en obra, tampoco")
	_correr(sim, FORTIN.duracion + 1.0)
	verificar_igual(sim.impedimento(FORTIN, 0, lejos), Simulacion.Impedimento.NINGUNO, "terminado, sí")
	verificar_igual(sim.impedimento(FORTIN, 1, lejos), Simulacion.Impedimento.SIN_AVANZADA, "al rival no le sirve")
	sim.ordenar(Orden.construir(0, FACCION.edificios.find(FORTIN), lejos))
	_correr(sim, FORTIN.duracion + 60.0)
	verificar_igual(sim.edificios[2].eslabon, 2, "es el segundo")
	var suyas := sim.defensas.filter(func(d: Defensa) -> bool: return d.autor == sim.edificios[2].id)
	verificar(not suyas.is_empty() and suyas.all(func(d: Defensa) -> bool: return d.centro().x > 28.0 and d.centro().x < 42.0),
		"su trinchera va al primero")


func prueba_si_cae_uno_los_de_adelante_quedan_aislados() -> void:
	var partes := _con_cadena()
	var sim: Simulacion = partes[0]
	var cadena: Array[Edificio] = partes[2]
	verificar_igual(_eslabones(cadena), [1, 2, 3], "tres eslabones")
	sim.fortines.herir(sim, cadena[0], 1000.0)
	sim.eventos.clear()
	sim.avanzar()
	verificar_igual(_eslabones(cadena), [1, 0, 0], "vacío el primero, los otros quedan solos")
	var cortes := sim.eventos.filter(func(e: Dictionary) -> bool: return e.tipo == Simulacion.Evento.CADENA_CORTADA)
	verificar_igual(cortes.size(), 1, "se avisa una vez")
	verificar_igual(cortes[0].ids.size() if cortes else 0, 2, "por los dos")
	sim.fortines.herir(sim, cadena[2], 200.0)
	_correr(sim, 32.0)
	verificar_igual(Fortines.gente(cadena[2]), 2, "aislado, el relevo tarda 30 s")
	sim.crear_unidad(FUSILERO, 0, cadena[0].centro() + Vector2(0, 3.0))
	_correr(sim, 5.0)
	verificar_igual(_eslabones(cadena), [1, 2, 3], "al ocuparlo se vuelve a unir")
	partes[1].vida = 0.0
	sim.avanzar()
	verificar_igual(_eslabones(cadena), [0, 0, 0], "sin base no hay cadena")


func prueba_un_fortin_tomado_se_une_a_la_cadena_de_quien_lo_toma() -> void:
	var partes := _con_cadena()
	var sim: Simulacion = partes[0]
	var cadena: Array[Edificio] = partes[2]
	sim.crear_edificio(AVANZADA, 1, Vector2i(66, 40))
	partes[1].vida = 0.0
	cadena[1].vida = 0.0
	sim.fortines.herir(sim, cadena[2], 1000.0)
	sim.crear_unidad(FUSILERO, 1, cadena[2].centro() + Vector2(0, 3.0))
	_correr(sim, 5.0)
	verificar_igual([cadena[2].bando, cadena[2].eslabon], [1, 1], "ahora es del rival y cuelga de su base")


func prueba_la_cadena_se_guarda() -> void:
	var partes := _con_cadena()
	var sim: Simulacion = partes[0]
	var copia := EstadoPartida.restaurar(EstadoPartida.guardar(sim), _llano())
	verificar_igual(copia.edificios.map(func(e: Edificio) -> int: return e.eslabon), [0, 1, 2, 3], "mismos eslabones")
	verificar_igual(copia.huella(), sim.huella(), "misma huella")


func prueba_los_relevos() -> void:
	var partes := _con_fortin()
	var sim: Simulacion = partes[0]
	var fortin: Edificio = partes[1]
	sim.fortines.herir(sim, fortin, 200.0)
	_correr(sim, 5.0)
	verificar_igual(Fortines.gente(fortin), 1, "bajo fuego no llega nadie")
	_correr(sim, 27.0)
	verificar_igual(Fortines.gente(fortin), 3, "luego llegan de la base")
	sim.edificios[0].vida = 0.0
	sim.fortines.herir(sim, fortin, 200.0)
	_correr(sim, 32.0)
	verificar_igual(Fortines.gente(fortin), 2, "sin base tardan más")


func prueba_explosiones_y_granadas_llegan_a_la_gente() -> void:
	var partes := _con_fortin()
	var sim: Simulacion = partes[0]
	var fortin: Edificio = partes[1]
	var mortero := sim.crear_unidad(MORTERO, 1, Vector2(76, 34))
	sim.ordenar(Orden.atacar(1, [mortero.id], fortin.id))
	_correr(sim, 30.0)
	verificar(fortin.gente < 300.0, "el mortero los hiere: %.0f" % fortin.gente)


func prueba_se_guarda_igual() -> void:
	var partes := _con_fortin()
	var sim: Simulacion = partes[0]
	for i in 3:
		sim.crear_unidad(FUSILERO, 1, Vector2(58, 30 + i * 3))
	_correr(sim, 6.0)
	var copia := EstadoPartida.restaurar(EstadoPartida.guardar(sim), _llano())
	verificar_igual(copia.huella(), sim.huella(), "igual al cargar")
	_correr(sim, 10.0)
	_correr(copia, 10.0)
	verificar_igual(copia.huella(), sim.huella(), "y siguen igual")


func prueba_la_computadora_lo_construye_y_ocupa_los_vacios() -> void:
	var sim := _campo()
	sim.construibles = [FACCION.edificios, FACCION.edificios]
	sim.crear_edificio(FACCION.puesto, 0, Vector2i(2, 26))
	sim.crear_edificio(FACCION.puesto, 1, Vector2i(70, 26))
	sim.crear_edificio(AVANZADA, 1, Vector2i(44, 26))
	for i in FACCION.edificios.find(FORTIN):
		sim.crear_edificio(FACCION.edificios[i], 1, Vector2i(56 + i % 2 * 7, 6 + i / 2 * 8))
	for i in 14:
		sim.crear_unidad(FUSILERO, 1, Vector2(50 + i % 5, 40 + i / 5))
	sim.economia.suministros[1] = 400
	var rival := Comandante.new(1, sim.mapa, 1)
	for i in 40 * Simulacion.TICKS_POR_SEGUNDO:
		rival.avanzar(sim)
		sim.avanzar()
	var suyos := sim.edificios.filter(func(e: Edificio) -> bool: return Fortines.es_fortin(e))
	verificar(suyos.size() > 0, "lo construye")
	if suyos.size() > 0:
		var suyo: Edificio = suyos[0]
		verificar(suyo.centro().x < sim.edificios[2].centro().x, "del lado del rival")
		sim.fortines.herir(sim, suyo, 1000.0)
		for i in 25 * Simulacion.TICKS_POR_SEGUNDO:
			rival.avanzar(sim)
			sim.avanzar()
		verificar(Fortines.gente(suyo) > 0, "lo vuelve a ocupar")


func prueba_la_computadora_alarga_su_cadena() -> void:
	var datos := DatosMapa.new()
	for y in 60:
		datos.filas.append(".".repeat(170))
	var sim := Simulacion.new(MapaSim.desde_datos(datos), 3)
	sim.construibles = [FACCION.edificios, FACCION.edificios]
	sim.crear_edificio(FACCION.puesto, 0, Vector2i(2, 26))
	sim.crear_edificio(FACCION.puesto, 1, Vector2i(160, 26))
	sim.crear_edificio(AVANZADA, 1, Vector2i(110, 26))
	for i in FACCION.edificios.find(FORTIN):
		sim.crear_edificio(FACCION.edificios[i], 1, Vector2i(146 + i % 2 * 7, 6 + i / 2 * 8))
	for i in 30:
		sim.crear_unidad(FUSILERO, 1, Vector2(125 + i % 6, 40 + i / 6))
	var rival := Comandante.new(1, sim.mapa, 1)
	for i in 100 * Simulacion.TICKS_POR_SEGUNDO:
		# Mientras espera a que termine uno, gasta en tropa.
		sim.economia.suministros[1] = 400
		rival.avanzar(sim)
		sim.avanzar()
	var suyos := sim.edificios.filter(func(e: Edificio) -> bool: return Fortines.es_fortin(e) and e.terminado())
	verificar_igual(_eslabones(Array(suyos, TYPE_OBJECT, &"RefCounted", Edificio)), [1, 2, 3], "tres, uno tras otro")
	verificar(suyos.size() == 3 and suyos[2].centro().x < suyos[1].centro().x and suyos[1].centro().x < suyos[0].centro().x,
		"cada uno más cerca del rival")


func prueba_se_ve_y_cambia_de_color() -> void:
	arbol.root.size = Vector2i(1600, 900)
	var juego: Node3D = load("res://principal.tscn").instantiate()
	arbol.root.add_child(juego)
	juego.comandante = null
	juego.set_process(false)
	var sim: Simulacion = juego.simulacion
	var esquina := Vector2i.ZERO
	for y in range(10, sim.mapa.alto - 10):
		for x in range(10, sim.mapa.ancho - 10):
			if esquina == Vector2i.ZERO and sim.mapa.esta_despejado(Rect2i(x, y, 6, 6)):
				esquina = Vector2i(x + 1, y + 1)
	var fortin := sim.crear_edificio(FORTIN, 0, esquina)
	juego._process(0.06)
	juego._process(0.06)
	var modelo: ModeloFortin = juego._vista_edificios.modelo_de(fortin.id)
	verificar_igual(modelo.a_la_vista(), 3, "se ven los tres")
	verificar(juego._barras.fortines_rotulados().has("Fortín: 3 de 3, aislado"), "y su letrero")
	fortin.gente = 0.0
	fortin.bando = 1
	fortin.descubierto = true
	juego._process(0.06)
	modelo = juego._vista_edificios.modelo_de(fortin.id)
	verificar_igual(modelo.a_la_vista(), 0, "vacío no hay nadie")
	verificar_igual(modelo.color_bando, juego.facciones[1].color, "con el color de su dueño")
	juego.free()
