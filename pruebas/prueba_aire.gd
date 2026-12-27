extends Caso
## Aviones, helicópteros y antiaéreos: se piden, atacan, se derriban y se guardan.

const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const ANTIAEREO := preload("res://datos/unidades/antiaereo.tres")
const BLINDADO := preload("res://datos/unidades/blindado.tres")
const PUESTO := preload("res://datos/edificios/puesto_de_mando.tres")
const TALLER := preload("res://datos/edificios/taller.tres")
const Impedimento := Simulacion.Impedimento
const LUGAR := Vector2(60, 40)


func _sim(con_taller := true) -> Simulacion:
	var datos := DatosMapa.new()
	for y in 80:
		datos.filas.append(".".repeat(120))
	datos.puesto_jugador = Vector2i(4, 36)
	datos.puesto_enemigo = Vector2i(108, 36)
	var sim := Simulacion.new(MapaSim.desde_datos(datos), 3)
	sim.crear_edificio(PUESTO, 0, datos.puesto_jugador)
	sim.crear_edificio(PUESTO, 1, datos.puesto_enemigo)
	if con_taller:
		sim.crear_edificio(TALLER, 0, Vector2i(4, 20))
	sim.economia.suministros = [2000, 2000]
	return sim


func _correr(sim: Simulacion, segundos: float) -> Dictionary:
	var vistos := {}
	for i in roundi(segundos * Simulacion.TICKS_POR_SEGUNDO):
		sim.avanzar()
		for evento in sim.eventos:
			vistos[evento.tipo] = vistos.get(evento.tipo, 0) + 1
	return vistos


## En rombo apretado alrededor de un punto.
func _tropa(sim: Simulacion, datos: DatosUnidad, bando: int, donde: Vector2, cuantos: int) -> Array[Unidad]:
	var suyos: Array[Unidad] = []
	for i in cuantos:
		suyos.append(sim.crear_unidad(datos, bando, donde + Vector2(i % 4, i / 4) * 1.5))
	return suyos


func prueba_pide_taller_dinero_y_espera() -> void:
	var sin_taller := _sim(false)
	verificar_igual(sin_taller.aviacion.impedimento(sin_taller, 0, 0, LUGAR), Impedimento.SIN_TALLER, "sin taller no")
	var sim := _sim()
	verificar_igual(sim.aviacion.impedimento(sim, 0, 0, Vector2(-5, 5)), Impedimento.OCUPADO, "fuera del mapa no")
	sim.economia.suministros[0] = 10
	verificar_igual(sim.aviacion.impedimento(sim, 0, 0, LUGAR), Impedimento.SIN_SUMINISTROS, "sin dinero no")
	sim.economia.suministros[0] = 1000
	sim.ordenar(Orden.aereo(0, Aviacion.AVION, LUGAR, PI / 2.0))
	sim.avanzar()
	verificar_igual(sim.economia.suministros[0], 1000 - Aviacion.CATALOGO[0].costo, "se cobra una vez")
	verificar_igual(sim.aviacion.naves.size(), 1, "y viene uno")
	verificar(sim.aviacion.naves[0].rumbo.distance_to(Vector2.DOWN) < 0.02, "con el rumbo pedido")
	sim.ordenar(Orden.aereo(0, Aviacion.AVION, LUGAR))
	sim.avanzar()
	verificar_igual(sim.aviacion.naves.size(), 1, "otro, hasta que pase la espera")


func prueba_el_avion_avisa_quema_la_franja_y_se_va() -> void:
	var sim := _sim()
	var dentro := _tropa(sim, FUSILERO, 1, LUGAR - Vector2(2, 1), 8)
	var fuera := _tropa(sim, FUSILERO, 1, LUGAR + Vector2(0, 16), 4)
	var mios := _tropa(sim, FUSILERO, 0, LUGAR + Vector2(-4, 5), 2)
	for unidad: Unidad in dentro + fuera + mios:
		unidad.sin_fuego = true
	sim.ordenar(Orden.mantener(1, PackedInt32Array(dentro.map(func(u: Unidad) -> int: return u.id))))
	sim.ordenar(Orden.aereo(0, Aviacion.AVION, LUGAR))
	_correr(sim, Aviacion.CATALOGO[0].aviso - 1.0)
	verificar(sim.aviacion.fuegos.is_empty() and dentro.all(func(u: Unidad) -> bool: return u.vida == 100.0), "primero avisa")
	var vistos := _correr(sim, 12.0)
	verificar_igual(vistos.get(Simulacion.Evento.BOMBA, 0), Aviacion.CATALOGO[0].bombas, "suelta todas")
	verificar(sim.unidades.filter(func(u: Unidad) -> bool: return u.bando == 1).size() <= 4, "quienes se quedan, caen")
	verificar(fuera.all(func(u: Unidad) -> bool: return u.vida == 100.0), "los de lejos, nada")
	verificar(mios.all(func(u: Unidad) -> bool: return u.vida == 100.0), "a los propios no les hace")
	_correr(sim, 12.0)
	verificar(sim.aviacion.naves.is_empty() and sim.aviacion.fuegos.is_empty(), "se fue y se apagó")


func prueba_quien_esta_libre_se_quita_del_fuego() -> void:
	var sim := _sim()
	var suyos := _tropa(sim, FUSILERO, 1, LUGAR - Vector2(2, 1), 6)
	sim.ordenar(Orden.aereo(0, Aviacion.AVION, LUGAR))
	_correr(sim, 14.0)
	var vivos := suyos.filter(func(u: Unidad) -> bool: return sim.unidad(u.id) != null)
	verificar(vivos.size() >= 2, "los que corren se salvan: %d de 6" % vivos.size())
	for unidad: Unidad in vivos:
		verificar(absf(unidad.posicion.y - LUGAR.y) > 4.0, "salió por un lado: %s" % unidad.posicion)


func prueba_derribado_antes_de_llegar_no_suelta_nada() -> void:
	var sim := _sim()
	sim.ordenar(Orden.aereo(0, Aviacion.AVION, LUGAR))
	_correr(sim, 3.0)
	sim.aviacion.naves[0].vida = 0.0
	var vistos := _correr(sim, 8.0)
	verificar_igual(vistos.get(Simulacion.Evento.AIRE_CAE, 0), 1, "cae")
	verificar(not vistos.has(Simulacion.Evento.BOMBA), "sin bombas")


func prueba_dos_antiaereas_casi_siempre_tiran_el_avion() -> void:
	var tirados := [0, 0]
	for caso in 2:
		for semilla in 12:
			var sim := _sim()
			sim.combate._azar.seed = semilla + 1
			for i in [0, 2][caso]:
				sim.crear_unidad(ANTIAEREO, 1, LUGAR + Vector2(i * 6, 10))
			_tropa(sim, FUSILERO, 1, LUGAR, 8)
			sim.ordenar(Orden.aereo(0, Aviacion.AVION, LUGAR))
			tirados[caso] += _correr(sim, 9.0).get(Simulacion.Evento.AIRE_CAE, 0)
	verificar(tirados[1] >= 9, "con dos antiaéreas: %d de 12" % tirados[1])
	verificar(tirados[0] <= 2, "con puros fusiles casi nunca: %d de 12" % tirados[0])


func prueba_el_helicoptero_llega_pelea_y_regresa() -> void:
	var sim := _sim()
	var suyos := _tropa(sim, FUSILERO, 1, LUGAR, 4)
	for unidad in suyos:
		unidad.sin_fuego = true
	sim.ordenar(Orden.aereo(0, Aviacion.HELICOPTERO, LUGAR - Vector2(8, 0)))
	_correr(sim, 1.0)
	verificar(sim.aviacion.naves[0].posicion.x < 4.0, "sale de su lado")
	_correr(sim, 30.0)
	verificar(sim.unidades.size() < 4 or suyos.any(func(u: Unidad) -> bool: return u.vida < 100.0), "les pega")
	verificar(sim.aviacion.de(0, Aviacion.HELICOPTERO) != null, "sigue ahí")
	var pague := sim.economia.suministros[0]
	sim.ordenar(Orden.aereo(0, Aviacion.HELICOPTERO, Vector2(60, 60)))
	sim.avanzar()
	verificar(sim.economia.suministros[0] >= pague, "moverlo no cuesta")
	verificar_igual(sim.aviacion.naves[0].destino, Vector2(60, 60), "y va al lugar nuevo")
	_correr(sim, 60.0)
	verificar(sim.aviacion.naves.is_empty(), "a su hora se va")


func prueba_al_helicoptero_tambien_lo_tiran() -> void:
	var tardan: Array[float] = []
	for armados: int in [0, 1]:
		var sim := _sim()
		if armados:
			sim.crear_unidad(ANTIAEREO, 1, LUGAR + Vector2(10, 0)).vida = 5000.0
		else:
			for unidad in _tropa(sim, FUSILERO, 1, LUGAR, 12):
				unidad.vida = 5000.0
		sim.ordenar(Orden.aereo(0, Aviacion.HELICOPTERO, LUGAR - Vector2(8, 0)))
		while not sim.aviacion.naves.is_empty() or sim.tick < 5:
			sim.avanzar()
			if sim.eventos.any(func(e: Dictionary) -> bool: return e.tipo == Simulacion.Evento.AIRE_CAE):
				tardan.append(sim.tick / 20.0)
	verificar_igual(tardan.size(), 2, "doce fusileros también pueden: %s" % [tardan])
	if tardan.size() == 2:
		verificar(tardan[1] < tardan[0], "pero una antiaérea lo hace antes: %s" % [tardan])


func prueba_los_soldados_le_tiran_a_lo_que_vuela_sin_dejar_de_pelear() -> void:
	var sim := _sim()
	var mio := _tropa(sim, FUSILERO, 1, LUGAR, 1)[0]
	var antiaereo := sim.crear_unidad(ANTIAEREO, 1, LUGAR + Vector2(6, 6))
	_tropa(sim, FUSILERO, 0, LUGAR - Vector2(15, 0), 1)[0].vida = 9000.0
	mio.vida = 9000.0
	antiaereo.vida = 9000.0
	sim.ordenar(Orden.aereo(0, Aviacion.HELICOPTERO, LUGAR - Vector2(10, 0)))
	_correr(sim, 2.0)
	sim.aviacion.naves[0].posicion = LUGAR - Vector2(12, 0)
	sim.aviacion.naves[0].vida = 9000.0
	_correr(sim, 1.0)
	verificar(sim.volador(mio.objetivo) == null and mio.objetivo != 0, "el fusilero, primero al de enfrente")
	verificar(sim.volador(antiaereo.objetivo) != null, "la antiaérea, primero al cielo")


func prueba_se_guarda_y_sigue_igual() -> void:
	var sim := _sim()
	_tropa(sim, FUSILERO, 1, LUGAR, 6)
	sim.ordenar(Orden.aereo(0, Aviacion.HELICOPTERO, LUGAR - Vector2(8, 0)))
	sim.ordenar(Orden.aereo(0, Aviacion.AVION, LUGAR, 0.7))
	_correr(sim, 7.0)
	verificar(sim.aviacion.naves.size() == 2 and not sim.aviacion.fuegos.is_empty(), "todo en el aire y ardiendo")
	var texto := var_to_bytes(EstadoPartida.guardar(sim))
	var otra := EstadoPartida.restaurar(bytes_to_var(texto), sim.mapa)
	verificar(otra != null, "abre")
	if otra:
		verificar_igual(otra.huella(), sim.huella(), "igual")
		_correr(sim, 1.0)
		_correr(otra, 1.0)
		verificar_igual(otra.aviacion.estado(), sim.aviacion.estado(), "y sigue igual")


func prueba_la_computadora_pide_aire_y_se_defiende_de_el() -> void:
	var sim := _sim(false)
	sim.crear_edificio(load("res://datos/edificios/taller_interior.tres"), 1, Vector2i(106, 20))
	var faccion: DatosFaccion = load("res://datos/facciones/mando_interior.tres")
	sim.construibles[1] = faccion.edificios
	var rival := Comandante.new(1, sim.mapa, 4, faccion)
	_tropa(sim, FUSILERO, 1, Vector2(70, 40), 14)
	for unidad in _tropa(sim, FUSILERO, 0, LUGAR - Vector2(12, 1), 8):
		unidad.vida = 9000.0
	var hubo := {}
	for i in 1200:
		rival.avanzar(sim)
		sim.avanzar()
		for nave in sim.aviacion.naves:
			hubo[nave.datos] = nave.bando
	verificar_igual(hubo.get(Aviacion.CATALOGO[0]), 1, "ve a ocho juntos y manda el avión")
	var facil := Comandante.new(1, sim.mapa, 4, faccion, load("res://datos/dificultades/facil.tres"))
	verificar(not facil.dificultad.pide_aire, "en Fácil no pide")
	# Ahora vuela el mío: aprende a llevar antiaéreas.
	sim.crear_edificio(TALLER, 0, Vector2i(4, 20))
	sim.economia.suministros = [2000, 2000]
	sim.ordenar(Orden.aereo(0, Aviacion.HELICOPTERO, Vector2(75, 40)))
	for i in 1500:
		rival.avanzar(sim)
		sim.avanzar()
	verificar(rival._vio_aire, "lo vio")
	verificar(rival._cuantos_tiene(sim, load("res://datos/unidades/antiaereo_interior.tres")) > 0, "y ya tiene o encargó una")


## Si gastara cada peso en soldados, nunca juntaría para un avión.
func prueba_la_computadora_ahorra_para_el_aire() -> void:
	for toca: bool in [false, true]:
		var sim := _sim(false)
		sim.crear_edificio(load("res://datos/edificios/taller_interior.tres"), 1, Vector2i(106, 20))
		var faccion: DatosFaccion = load("res://datos/facciones/mando_interior.tres")
		# Sin nada que construir: solo recluta o ahorra.
		var rival := Comandante.new(1, sim.mapa, 4, faccion)
		_tropa(sim, FUSILERO, 1, Vector2(98, 50), 12)
		sim.economia.suministros[1] = 200
		rival._proximo_apoyo = 0 if toca else 999999
		for i in 200:
			rival.avanzar(sim)
			sim.avanzar()
		verificar_igual(sim.economia.suministros[1] >= 200, toca, "si le toca, guarda: %d" % sim.economia.suministros[1])
		rival._proximo_apoyo = sim.tick - Comandante.AHORRA_PARA_EL_AIRE
		verificar(not rival._ahorra_para_el_aire(sim, 12) and rival._proximo_apoyo > sim.tick, "y no espera sin fin")


## Con el taller en pie, dos bandos parejos se reparan sin fin: en una partida larga va primero.
func prueba_en_una_partida_larga_ataca_primero_el_taller() -> void:
	var sim := _sim()
	var rival := Comandante.new(1, sim.mapa, 4, load("res://datos/facciones/mando_interior.tres"))
	var taller: Edificio = sim.edificios.filter(func(e: Edificio) -> bool: return e.datos == TALLER)[0]
	var casa := sim.nucleo(1)
	var meta := sim.nucleo(0)
	taller.descubierto = true
	verificar_igual(rival._a_donde(sim, casa, meta), meta.centro(), "al principio va al Puesto")
	sim.tick = Comandante.PARTIDA_LARGA
	verificar_igual(rival._a_donde(sim, casa, meta), taller.centro(), "luego, al taller")
	taller.descubierto = false
	verificar_igual(rival._a_donde(sim, casa, meta), meta.centro(), "si no lo ha visto, no lo adivina")
	taller.descubierto = true
	taller.vida = 0.0
	verificar_igual(rival._a_donde(sim, casa, meta), meta.centro(), "caído el taller, al Puesto")


func prueba_los_paracaidistas_caen_juntos_en_una_escuadra() -> void:
	var sim := _sim()
	var cuantos := sim.aviacion.gente(0).size()
	verificar_igual(sim.aviacion.impedimento(sim, 0, Aviacion.PARACAIDISTAS, Vector2(100, 40)), Impedimento.JUNTO_AL_RIVAL, "junto al Puesto rival no")
	sim.ordenar(Orden.aereo(0, Aviacion.PARACAIDISTAS, LUGAR))
	sim.avanzar()
	verificar_igual(sim.economia.suministros[0], 2000 - Aviacion.CATALOGO[Aviacion.PARACAIDISTAS].costo, "se cobra")
	verificar_igual(sim.tropas(0), cuantos, "ya cuentan para el máximo")
	var hubo := 0
	for i in 20 * Simulacion.TICKS_POR_SEGUNDO:
		sim.avanzar()
		hubo = maxi(hubo, sim.aviacion.saltos.size())
	verificar(hubo >= 3, "se les ve caer: %d a la vez" % hubo)
	verificar_igual(sim.unidades.size(), cuantos, "llegan todos")
	verificar_igual(sim.tropas(0), cuantos, "sin contarlos dos veces")
	for unidad in sim.unidades:
		verificar(unidad.escuadra != 0 and unidad.escuadra == sim.unidades[0].escuadra, "en una sola escuadra")
		verificar(unidad.posicion.distance_to(LUGAR) < 12.0, "cerca de donde se dijo: %s" % unidad.posicion)
	verificar(sim.aviacion.naves.is_empty() and sim.aviacion.saltos.is_empty(), "y el avión se fue")


func prueba_si_derriban_el_avion_se_pierden_los_que_faltan() -> void:
	var sim := _sim()
	sim.ordenar(Orden.aereo(0, Aviacion.PARACAIDISTAS, LUGAR))
	_correr(sim, 1.0)
	sim.aviacion.naves[0].vida = 0.0
	sim.avanzar()
	var caidas := sim.eventos.filter(func(e: Dictionary) -> bool: return e.tipo == Simulacion.Evento.AIRE_CAE)
	verificar(caidas.size() == 1 and caidas[0].perdidos == sim.aviacion.gente(0).size(), "avisa cuántos iban")
	verificar_igual(sim.bajas[0], sim.aviacion.gente(0).size(), "cuentan como bajas")
	_correr(sim, 15.0)
	verificar(sim.unidades.is_empty(), "no cae nadie")


func prueba_nadie_cae_en_un_techo_ni_en_el_agua() -> void:
	for ruta: String in ["res://datos/mapas/paso_de_varn.tres", "res://datos/mapas/puerto_coral.tres"]:
		var datos: DatosMapa = load(ruta)
		var mapa := MapaSim.desde_datos(datos)
		var sim := Simulacion.new(mapa, 5)
		var base := sim.rutas.zona(mapa.inicio_jugador)
		var mal := 0
		var hubo := 0
		for y in range(20, mapa.alto - 20, 7):
			for x in range(20, mapa.ancho - 20, 7):
				var lugar := sim.aviacion._donde_cae(sim, 0, Vector2(x, y))
				hubo += 1
				mal += int(sim.rutas.zona(Vector2i(lugar.floor())) != base)
		verificar(mal * 50 <= hubo, "%s: %d de %d caen donde no se puede andar" % [datos.nombre, mal, hubo])


func prueba_una_partida_guardada_a_medio_salto_sigue_igual() -> void:
	var sim := _sim()
	sim.ordenar(Orden.aereo(0, Aviacion.PARACAIDISTAS, LUGAR))
	while sim.aviacion.saltos.size() < 2 and sim.tick < 1000:
		sim.avanzar()
	var guardado := EstadoPartida.guardar(sim)
	var otra := EstadoPartida.restaurar(bytes_to_var(var_to_bytes(guardado)), sim.mapa)
	verificar_igual(otra.huella(), sim.huella(), "se restaura igual")
	_correr(sim, 12.0)
	_correr(otra, 12.0)
	verificar_igual(otra.huella(), sim.huella(), "y termina igual")
	guardado.aire_listo_en = [[0, 0], [0, 0]]
	guardado.erase("saltos")
	var vieja := EstadoPartida.restaurar(guardado, sim.mapa)
	verificar_igual(vieja.aviacion.listo_en[1].size(), Aviacion.CATALOGO.size(), "una partida de antes también abre")
