extends Caso
## Lo que se le compra a cada edificio, desmontarlo y la torre.

const PUESTO := preload("res://datos/edificios/puesto_de_mando.tres")
const CUARTEL := preload("res://datos/edificios/cuartel.tres")
const TALLER := preload("res://datos/edificios/taller.tres")
const HOSPITAL := preload("res://datos/edificios/hospital_litoral.tres")
const AVANZADA := preload("res://datos/edificios/base_avanzada.tres")
const FORTIN := preload("res://datos/edificios/fortin.tres")
const TORRE := preload("res://datos/edificios/torre.tres")
const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const BLINDADO := preload("res://datos/unidades/blindado.tres")
const LITORAL := preload("res://datos/facciones/guardia_litoral.tres")
const RIVAL := preload("res://datos/facciones/mando_interior.tres")


func _campo() -> Simulacion:
	var datos := DatosMapa.new()
	for y in 70:
		datos.filas.append(".".repeat(110))
	var sim := Simulacion.new(MapaSim.desde_datos(datos), 5)
	sim.construibles = [LITORAL.edificios, RIVAL.edificios]
	sim.economia.suministros.assign([2000, 2000])
	return sim


func _correr(sim: Simulacion, segundos: float) -> void:
	for i in int(segundos * Simulacion.TICKS_POR_SEGUNDO):
		sim.avanzar()


## La da por hecha.
func _con(edificio: Edificio, mejora: String) -> void:
	var cual := edificio.datos.mejoras.find_custom(func(m: DatosMejora) -> bool: return m.resource_path.get_file() == mejora + ".tres")
	verificar(cual != -1, "%s ofrece %s" % [edificio.datos.nombre, mejora])
	edificio.mejoras.append(cual)


func prueba_todas_hacen_algo_y_estan_completas() -> void:
	var limpia := DatosMejora.new()
	const EFECTOS: Array[StringName] = [&"rapidez", &"rango", &"dano_al_edificio", &"dano_a_los_que_salen", &"servicio", &"radio",
		&"cura", &"vision", &"interferencia", &"camiones", &"arma", &"mortero"]
	var vistas := {}
	for faccion: DatosFaccion in [LITORAL, RIVAL]:
		for datos: DatosEdificio in [faccion.puesto] + faccion.edificios:
			verificar(not datos.mejoras.is_empty(), "%s tiene mejoras" % datos.nombre)
			for mejora in datos.mejoras:
				vistas[mejora] = true
				verificar(EFECTOS.any(func(e: StringName) -> bool: return mejora.get(e) != limpia.get(e)), "%s cambia algo" % mejora.nombre)
				verificar(mejora.icono != null and Figuras.tiene(ModeloEdificio.MEJORAS, mejora.pieza), "%s se ve" % mejora.nombre)
				verificar(mejora.costo > 0 and mejora.duracion > 0.0 and mejora.descripcion.length() > 10, "%s está completa" % mejora.nombre)
	verificar_igual(vistas.size(), ResourceLoader.list_directory("res://datos/mejoras").size() - 1, "ninguna sobra")


func prueba_se_paga_tarda_y_se_cancela() -> void:
	var sim := _campo()
	var cuartel := sim.crear_edificio(CUARTEL, 0, Vector2i(20, 30))
	var primera := CUARTEL.mejoras[0]
	sim.ordenar(Orden.mejorar(0, cuartel.id, 0))
	sim.avanzar()
	verificar_igual([sim.economia.suministros[0], cuartel.mejora], [2000 - primera.costo, 0], "se paga al pedirla")
	verificar_igual(sim.impedimento_mejora(cuartel, 1), Simulacion.Impedimento.OCUPADO_CON_OTRA, "de una en una")
	sim.ordenar(Orden.mejorar(0, cuartel.id, 0))
	sim.avanzar()
	verificar_igual([sim.economia.suministros[0], cuartel.mejora], [2000, -1], "pedirla otra vez la cancela")
	sim.ordenar(Orden.mejorar(0, cuartel.id, 0))
	_correr(sim, primera.duracion + 0.5)
	verificar_igual(Array(cuartel.mejoras), [0], "queda puesta")
	verificar_igual(sim.impedimento_mejora(cuartel, 0), Simulacion.Impedimento.YA_HAY, "y no se repite")
	sim.ordenar(Orden.mejorar(1, cuartel.id, 1))
	sim.ordenar(Orden.mejorar(0, cuartel.id, 99))
	sim.avanzar()
	verificar_igual(cuartel.mejora, -1, "el rival no la pide, ni se pide lo que no hay")


func prueba_turno_de_noche_y_otro_cuartel_apuran() -> void:
	var sim := _campo()
	var uno := sim.crear_edificio(CUARTEL, 0, Vector2i(20, 30))
	verificar_igual(Economia.rapidez(sim, uno), 1.0, "solo, lo normal")
	for i in 6:
		sim.crear_edificio(CUARTEL, 0, Vector2i(8 + i * 12, 50))
		if i == 0:
			verificar_igual(Economia.rapidez(sim, uno), 1.25, "con otro igual, un cuarto más")
	verificar_igual(Economia.rapidez(sim, uno), 2.0, "hasta el doble")
	_con(uno, "turno_de_noche")
	verificar_igual(Economia.rapidez(sim, uno), 2.6, "más el turno de noche")


func prueba_los_que_salen_traen_rango_y_chaleco() -> void:
	var sim := _campo()
	var cuartel := sim.crear_edificio(CUARTEL, 0, Vector2i(20, 30))
	_con(cuartel, "instruccion")
	_con(cuartel, "chalecos")
	verificar(sim.desplegar([FUSILERO], cuartel), "sale")
	var nuevo := sim.unidades[-1]
	verificar_igual([nuevo.rango, nuevo.refuerzo], [1, 0.85], "con rango y chaleco")
	var comun := sim.crear_unidad(FUSILERO, 0, Vector2(60, 40))
	# La misma granada a los pies de los dos.
	sim.combate._sim = sim
	sim.combate._enemigos.assign([[], [nuevo, comun]])
	for herido: Unidad in [nuevo, comun]:
		sim.combate._estallar({acierta = false, objetivo = 0, hasta = herido.posicion, bando = 1, autor = 0},
			{radio = 3.0, dano = 30.0, contra_vehiculos = 1.0, contra_casas = 0.0, contra_edificios = 0.0, de_arriba = true, desde = Vector2(90, 40)})
	verificar(is_equal_approx((FUSILERO.vida - nuevo.vida) / (FUSILERO.vida - comun.vida), 0.85), "y le duele menos: %.1f contra %.1f" % [nuevo.vida, comun.vida])
	verificar_igual(comun.refuerzo, 1.0, "los demás, no")


func prueba_los_muros_aguantan_mas() -> void:
	var sim := _campo()
	var uno := sim.crear_edificio(HOSPITAL, 0, Vector2i(20, 30))
	var otro := sim.crear_edificio(HOSPITAL, 0, Vector2i(40, 30))
	_con(uno, "muros")
	sim.combate._sim = sim
	sim.combate._danar(uno, 100.0)
	sim.combate._danar(otro, 100.0)
	verificar_igual([uno.vida, otro.vida], [HOSPITAL.vida - 60.0, HOSPITAL.vida - 100.0], "40 % menos")


func prueba_hospital_y_taller_atienden_mejor() -> void:
	var sim := _campo()
	var hospital := sim.crear_edificio(HOSPITAL, 0, Vector2i(20, 30))
	var taller := sim.crear_edificio(TALLER, 0, Vector2i(60, 30))
	var lejos := sim.crear_unidad(FUSILERO, 0, Vector2(23, 47.5))
	verificar(not Economia.atendido(sim, lejos), "a 12 m no llega")
	_con(hospital, "camilleros")
	verificar(Economia.atendido(sim, lejos), "con camilleros, sí")
	verificar_igual(Economia.servicio(sim, lejos), 1.0, "igual de rápido")
	_con(hospital, "quirofano")
	verificar_igual(Economia.servicio(sim, lejos), 1.75, "con quirófano, más")
	var roto := sim.crear_unidad(BLINDADO, 0, Vector2(64, 42))
	verificar_igual(Economia.servicio(sim, roto), 1.0, "el taller repara")
	_con(taller, "grua")
	verificar_igual(Economia.servicio(sim, roto), 2.0, "y con grúa, al doble")


func prueba_el_nido_defiende_la_base() -> void:
	var sin := _asalto("")
	var con := _asalto("nido")
	verificar_igual(sin, 0.0, "sin nido no les pasa nada")
	verificar(con > 40.0, "con nido les cuesta: %.0f de vida" % con)


## Cuánta vida pierden tres del rival parados a 25 m de una base sin nadie.
func _asalto(mejora: String) -> float:
	var sim := _campo()
	var base := sim.crear_edificio(AVANZADA, 0, Vector2i(20, 30))
	if mejora:
		_con(base, mejora)
	var ids: Array[Unidad] = []
	for i in 3:
		ids.append(sim.crear_unidad(FUSILERO, 1, Vector2(50, 30 + i * 2)))
	_correr(sim, 20.0)
	return ids.reduce(func(suma: float, u: Unidad) -> float: return suma + FUSILERO.vida - maxf(u.vida, 0.0), 0.0)


func prueba_puestos_del_fortin_uno_solo() -> void:
	var sim := _campo()
	sim.crear_edificio(AVANZADA, 0, Vector2i(14, 30))
	var fortin := sim.crear_edificio(FORTIN, 0, Vector2i(30, 32))
	_correr(sim, 1.0)
	verificar_igual(sim.impedimento_mejora(fortin, 1), Simulacion.Impedimento.NINGUNO, "cualquiera")
	_con(fortin, "mortero")
	verificar_igual(sim.impedimento_mejora(fortin, 0), Simulacion.Impedimento.UNA_SOLA, "pero solo uno")
	# Alguien señala a un enemigo que la ametralladora no alcanza.
	sim.crear_unidad(FUSILERO, 0, Vector2(60, 34))
	var blanco := sim.crear_unidad(FUSILERO, 1, Vector2(78, 34))
	blanco.sin_fuego = true
	var tiros := 0
	for i in 30 * Simulacion.TICKS_POR_SEGUNDO:
		sim.avanzar()
		for evento in sim.eventos:
			tiros += int(evento.tipo == Simulacion.Evento.DISPARO and evento.id == fortin.id and evento.has("llega"))
	verificar(tiros >= 2, "el mortero le tira: %d" % tiros)
	fortin.gente = 0.0
	verificar(fortin.vision() == 0.0 and not fortin.dispara(), "sin gente no hace nada")


func prueba_enfermeria_del_fortin_cura() -> void:
	var sim := _campo()
	sim.crear_edificio(AVANZADA, 0, Vector2i(14, 30))
	var fortin := sim.crear_edificio(FORTIN, 0, Vector2i(30, 32))
	var herido := sim.crear_unidad(FUSILERO, 0, Vector2(38, 34))
	herido.vida = 40.0
	_correr(sim, 8.0)
	verificar_igual(herido.vida, 40.0, "sin ella no")
	_con(fortin, "enfermeria")
	_correr(sim, 8.0)
	verificar(herido.vida > 60.0, "con ella sí: %.0f" % herido.vida)


func prueba_la_radio_y_la_torre_ven_solas() -> void:
	var sim := _campo()
	var puesto := sim.crear_edificio(PUESTO, 0, Vector2i(10, 30))
	var otro := sim.crear_unidad(FUSILERO, 1, Vector2(52, 32))
	otro.sin_fuego = true
	_correr(sim, 1.0)
	verificar(not sim.es_visible(otro), "nadie lo ve")
	_con(puesto, "radio")
	_correr(sim, 1.0)
	verificar(sim.es_visible(otro), "la radio, sí")
	var punto := PuntoSuministro.new()
	punto.lugar = Vector2(60, 50)
	punto.bando = 0
	sim.economia.puntos.append(punto)
	verificar_igual(sim.impedimento(TORRE, 0, Vector2i(68, 52)), Simulacion.Impedimento.NINGUNO, "la torre va junto a un punto")
	verificar_igual(sim.impedimento(CUARTEL, 0, Vector2i(68, 52)), Simulacion.Impedimento.LEJOS, "un cuartel no")
	var torre := sim.crear_edificio(TORRE, 0, Vector2i(68, 52))
	var lejano := sim.crear_unidad(FUSILERO, 1, Vector2(100, 30))
	_correr(sim, 1.0)
	verificar(sim.es_visible(lejano), "y ve a 42 m")
	verificar_igual(sim.impedimento(CUARTEL, 0, Vector2i(74, 54)), Simulacion.Impedimento.LEJOS, "junto a una torre no se construye")
	var antes := lejano.vida
	_con(torre, "tirador")
	_correr(sim, 25.0)
	verificar(lejano.vida < antes, "con un tirador, además dispara")


func prueba_desmontar_devuelve_la_mitad() -> void:
	var sim := _campo()
	var puesto := sim.crear_edificio(PUESTO, 0, Vector2i(10, 30))
	var cuartel := sim.crear_edificio(CUARTEL, 0, Vector2i(24, 30))
	sim.crear_edificio(RIVAL.puesto, 1, Vector2i(95, 30))
	sim.economia.suministros[0] = 1000
	sim.ordenar(Orden.desmontar(0, puesto.id))
	sim.ordenar(Orden.desmontar(1, cuartel.id))
	sim.avanzar()
	verificar(puesto.vida > 0.0 and cuartel.vida > 0.0, "ni el Puesto ni lo ajeno")
	sim.ordenar(Orden.reclutar(0, cuartel.id, CUARTEL.recluta.size()))
	sim.ordenar(Orden.mejorar(0, cuartel.id, 0))
	sim.avanzar()
	cuartel.atacado_en = sim.tick
	verificar_igual(sim.impedimento_desmontar(cuartel), Simulacion.Impedimento.BAJO_FUEGO, "bajo fuego no")
	cuartel.atacado_en = -9999
	cuartel.vida = CUARTEL.vida / 2.0
	sim.ordenar(Orden.desmontar(0, cuartel.id))
	sim.avanzar()
	verificar_igual(sim.economia.suministros[0], 1000 + roundi(CUARTEL.costo / 4.0), "a media vida, un cuarto; y vuelve entero lo que estaba en cola")
	verificar(sim.mapa.esta_despejado(cuartel.zona), "el lugar queda libre")
	verificar(sim.desenlace.is_empty(), "y la partida sigue")
