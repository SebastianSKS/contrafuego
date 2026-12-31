extends Caso
## Los vehículos de la entrega 33: cohetes, portamisiles, taller móvil y ligeros, y cómo los usa la computadora.

const LITORAL := preload("res://datos/facciones/guardia_litoral.tres")
const INTERIOR := preload("res://datos/facciones/mando_interior.tres")
const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const BLINDADO := preload("res://datos/unidades/blindado.tres")
const TANQUE := preload("res://datos/unidades/tanque.tres")
const CAMIONETA := preload("res://datos/unidades/camioneta.tres")
const COHETES := preload("res://datos/unidades/cohetes.tres")
const PORTAMISILES := preload("res://datos/unidades/portamisiles.tres")
const TALLER_MOVIL := preload("res://datos/unidades/recuperador.tres")
const LIGERO := preload("res://datos/unidades/ligero.tres")
const PUESTO := preload("res://datos/edificios/puesto_de_mando.tres")
const TALLER := preload("res://datos/edificios/taller.tres")
const DE_LA_VERSION_3 := "res://pruebas/partidas/version_3.guardado"


## 40 de alto y ese largo, de suelo libre.
func _campo(semilla := 1, largo := 160) -> Simulacion:
	var datos := DatosMapa.new()
	for y in 40:
		datos.filas.append(".".repeat(largo))
	var sim := Simulacion.new(MapaSim.desde_datos(datos), semilla)
	sim.economia.suministros = [1000, 1000]
	return sim


func _segundos(sim: Simulacion, cuantos: float) -> void:
	for i in roundi(cuantos * Simulacion.TICKS_POR_SEGUNDO):
		sim.avanzar()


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


## Seis juntos a 70 m de la batería y un propio que los ve.
func _con_blanco(sim: Simulacion) -> Array[Unidad]:
	var grupo: Array[Unidad] = []
	for i in 6:
		grupo.append(sim.crear_unidad(_maniqui(FUSILERO), 1, Vector2(90.5 + i % 3 * 2.0, 18.5 + i / 3 * 3.0)))
	return grupo


func prueba_la_salva_sale_completa_y_cae_donde_empezo() -> void:
	var arma := COHETES.arma
	var sim := _campo()
	var bateria := sim.crear_unidad(COHETES, 0, Vector2(20.5, 20.5))
	var vigia := sim.crear_unidad(_maniqui(FUSILERO), 0, Vector2(70.5, 30.5))
	var grupo := _con_blanco(sim)
	var primeros := _disparos_de(sim, bateria.id, 2.5)
	verificar(primeros.size() > 3 and primeros.size() < arma.disparos_por_rafaga, "sale uno tras otro: %d" % primeros.size())
	# Se quedan sin quien los vea y el grupo se va: lo que falta cae igual en el mismo lugar.
	vigia.vida = 0.0
	for unidad in grupo:
		unidad.posicion.x += 40.0
	var tiros := primeros + _disparos_de(sim, bateria.id, 12.0)
	verificar_igual(tiros.size(), arma.disparos_por_rafaga, "toda la salva")
	verificar(tiros.all(func(t: Dictionary) -> bool: return t.hasta.distance_to(Vector2(92.5, 20.0)) < arma.dispersion * Combate.A_CIEGAS + 4.0), "sobre la misma área")
	verificar(tiros.all(func(t: Dictionary) -> bool: return t.centro == tiros[0].centro and t.hasta.distance_to(t.centro) <= t.area), "la que se avisa")
	var ordenes: VistaOrdenes = load("res://vista/ordenes/vista_ordenes.gd").new()
	for tiro in tiros:
		ordenes.avisar_caida(tiro, 0, true)
	verificar_igual(ordenes.caidas_a_la_vista(), 1, "con un solo anillo")
	ordenes.free()
	verificar(bateria.listo_en - sim.tick > 30 * Simulacion.TICKS_POR_SEGUNDO, "y luego recarga")


func prueba_no_gasta_la_salva_en_uno_solo() -> void:
	var sim := _campo()
	var bateria := sim.crear_unidad(COHETES, 0, Vector2(20.5, 20.5))
	sim.crear_unidad(_maniqui(FUSILERO), 0, Vector2(70.5, 30.5))
	var solo := sim.crear_unidad(_maniqui(FUSILERO), 1, Vector2(92.5, 20.5))
	verificar(_disparos_de(sim, bateria.id, 6.0).is_empty(), "a uno solo no le tira por su cuenta")
	sim.ordenar(Orden.atacar(0, [bateria.id], solo.id))
	verificar(not _disparos_de(sim, bateria.id, 4.0).is_empty(), "si se lo ordenan, sí")
	var otra := _campo(2)
	var suya := otra.crear_unidad(COHETES, 0, Vector2(20.5, 20.5))
	otra.crear_unidad(_maniqui(FUSILERO), 0, Vector2(70.5, 30.5))
	_con_blanco(otra)
	verificar(not _disparos_de(otra, suya.id, 4.0).is_empty(), "y a un grupo, también")


func prueba_bombardear_vacia_los_tubos_y_termina() -> void:
	var sim := _campo()
	var bateria := sim.crear_unidad(COHETES, 0, Vector2(20.5, 20.5))
	sim.ordenar(Orden.bombardear(0, [bateria.id], Vector2(90.5, 20.5)))
	verificar_igual(_disparos_de(sim, bateria.id, 9.0).size(), COHETES.arma.disparos_por_rafaga, "todos los cohetes")
	verificar(bateria.tarea == null, "y la orden termina")
	sim.ordenar(Orden.bombardear(0, [bateria.id], Vector2(60.5, 20.5)))
	bateria.listo_en = sim.tick
	verificar(_disparos_de(sim, bateria.id, 1.0).size() > 0, "la siguiente empieza donde se le diga")
	sim.ordenar(Orden.alto_el_fuego(0, [bateria.id], true))
	sim.ordenar(Orden.alto(0, [bateria.id]))
	_segundos(sim, 0.2)
	verificar(_disparos_de(sim, bateria.id, 3.0).is_empty(), "y alto el fuego la corta a media salva")


## Una salva contra diez que no se mueven: hiere a muchos, pero no acaba con todos.
func prueba_una_salva_castiga_a_un_grupo() -> void:
	var dano := 0.0
	var caen := 0
	for semilla in 12:
		var sim := _campo(semilla + 1)
		var bateria := sim.crear_unidad(COHETES, 0, Vector2(20.5, 20.5))
		var grupo: Array[Unidad] = []
		for i in 10:
			grupo.append(sim.crear_unidad(FUSILERO, 1, Vector2(88.5 + i % 5 * 2.5, 18.5 + i / 5 * 4.0)))
			grupo[-1].mantener = true
		sim.crear_unidad(_maniqui(FUSILERO), 0, Vector2(70.5, 34.5))
		sim.ordenar(Orden.bombardear(0, [bateria.id], Vector2(93.5, 20.5)))
		_segundos(sim, 11.0)
		for unidad in grupo:
			dano += FUSILERO.vida - maxf(unidad.vida, 0.0)
			caen += int(unidad.vida <= 0.0)
	print("         por salva caen %.1f de 10 y pierden %.0f de vida" % [caen / 12.0, dano / 12.0])
	verificar(caen / 12.0 >= 0.8 and caen / 12.0 <= 6.0, "caen algunos")


func prueba_el_portamisiles_deja_ardiendo_un_blindado() -> void:
	var gana := 0
	var tarda := 0.0
	for semilla in 10:
		var sim := _campo(semilla + 1)
		var lanza := sim.crear_unidad(PORTAMISILES, 0, Vector2(20.5, 20.5))
		var blindado := sim.crear_unidad(BLINDADO, 1, Vector2(66.5, 20.5))
		blindado.mirando = Vector2.LEFT
		blindado.mantener = true
		while sim.tick < 60 * Simulacion.TICKS_POR_SEGUNDO and blindado.vida > 0.0 and lanza.vida > 0.0:
			sim.avanzar()
		gana += int(blindado.vida <= 0.0)
		tarda += sim.tick / 200.0
	print("         a 46 m gana %d de 10 en %.0f s" % [gana, tarda])
	verificar(gana >= 9, "a su distancia el blindado no le contesta")
	verificar(tarda > 12.0 and tarda < 45.0, "con varios misiles")
	var sim := _campo()
	var lanza := sim.crear_unidad(PORTAMISILES, 0, Vector2(20.5, 20.5))
	sim.crear_unidad(_maniqui(BLINDADO), 1, Vector2(50.5, 30.5))
	sim.ordenar(Orden.mover(0, [lanza.id], Vector2(60.5, 10.5)))
	verificar(_disparos_de(sim, lanza.id, 4.0).is_empty(), "no tira en marcha")
	verificar(PORTAMISILES.arma.contra_gente < 0.5, "y a la gente casi no le hace")


func prueba_el_taller_movil_repara_parado_y_solo_a_los_suyos() -> void:
	var sim := _campo()
	var taller := sim.crear_unidad(TALLER_MOVIL, 0, Vector2(40.5, 20.5))
	var sin_arma: DatosUnidad = TANQUE.duplicate()
	sin_arma.arma = preload("res://datos/armas/sin_arma.tres")
	var roto := sim.crear_unidad(sin_arma, 0, Vector2(48.5, 20.5))
	var lejos := sim.crear_unidad(sin_arma, 0, Vector2(70.5, 20.5))
	var ajeno := sim.crear_unidad(_maniqui(CAMIONETA), 1, Vector2(40.5, 26.5))
	for unidad: Unidad in [roto, lejos, taller]:
		unidad.vida = 100.0
		unidad.bajo_fuego_en = -10000
	ajeno.vida = 100.0
	_segundos(sim, 10.0)
	verificar(roto.vida > 150.0, "repara al de junto: %.0f" % roto.vida)
	verificar_igual([lejos.vida, ajeno.vida, taller.vida], [100.0, 100.0, 100.0], "ni al lejano, ni al rival, ni a sí mismo")
	verificar_igual(EstadoTropa.de(sim, taller).texto, "Repara", "y se lee")
	verificar_igual(EstadoTropa.de(sim, roto).texto, "Lo reparan", "en los dos")
	var antes := roto.vida
	sim.ordenar(Orden.mover(0, [taller.id], Vector2(52.5, 28.5)))
	_segundos(sim, 0.5)
	antes = roto.vida
	_segundos(sim, 1.0)
	verificar(taller.camina() and roto.vida == antes, "andando no repara")
	roto.bajo_fuego_en = sim.tick + 10000
	_segundos(sim, 8.0)
	verificar_igual(roto.vida, antes, "ni bajo el fuego")


func prueba_el_taller_movil_saca_el_doble_de_chatarra() -> void:
	var sim := _campo()
	var taller := sim.crear_unidad(TALLER_MOVIL, 0, Vector2(20.5, 20.5))
	var caido := sim.crear_unidad(TANQUE, 1, Vector2(40.5, 20.5))
	caido.vida = 0.0
	_segundos(sim, 0.2)
	verificar_igual(sim.defensas.size(), 1, "quedan los restos")
	var antes := sim.economia.suministros[0]
	sim.ordenar(Orden.mover(0, [taller.id], Vector2(36.5, 23.5)))
	_segundos(sim, 9.0)
	verificar_igual(EstadoTropa.de(sim, taller).texto, "Desarma", "junto a ellos se pone a desarmarlos")
	_segundos(sim, 10.0)
	verificar(sim.defensas.is_empty(), "y los quita")
	verificar_igual(sim.economia.suministros[0] - antes, roundi(TANQUE.costo * Restos.CHATARRA * Restos.DE_TALLER), "por el doble que un ingeniero")


func prueba_un_vehiculo_se_repliega_al_taller_movil_mas_cercano() -> void:
	var sim := _campo()
	sim.crear_edificio(PUESTO, 0, Vector2i(2, 18))
	var taller := sim.crear_unidad(TALLER_MOVIL, 0, Vector2(80.5, 20.5))
	var roto := sim.crear_unidad(BLINDADO, 0, Vector2(110.5, 20.5))
	var soldado := sim.crear_unidad(FUSILERO, 0, Vector2(110.5, 24.5))
	sim.ordenar(Orden.replegar(0, [roto.id, soldado.id]))
	_segundos(sim, 0.2)
	verificar(roto.tarea and roto.tarea.destino.distance_to(taller.posicion) < taller.datos.repara_a * 0.6, "el blindado, al taller")
	verificar(soldado.tarea and soldado.tarea.destino.x < 20.0, "el soldado, a la base")
	taller.bajo_fuego_en = sim.tick
	sim.ordenar(Orden.replegar(0, [roto.id]))
	_segundos(sim, 0.2)
	verificar(roto.tarea.destino.x < 20.0, "si al taller le tiran, mejor a la base")


func prueba_el_ligero_lleva_a_cuatro_y_saltan_si_les_tiran() -> void:
	var sim := _campo()
	var ligero := sim.crear_unidad(LIGERO, 0, Vector2(20.5, 20.5))
	var ids: PackedInt32Array = []
	for i in 5:
		ids.append(sim.crear_unidad(FUSILERO, 0, Vector2(23.5 + i, 23.5)).id)
	sim.ordenar(Orden.subir(0, ids, ligero.id))
	_segundos(sim, 6.0)
	verificar_igual(Transporte.pasajeros(sim, ligero).size(), 4, "caben cuatro")
	sim.ordenar(Orden.mover(0, [ligero.id], Vector2(110.5, 20.5)))
	_segundos(sim, 5.0)
	verificar(ligero.posicion.x > 55.0, "va rápido: %.0f" % ligero.posicion.x)
	ligero.bajo_fuego_en = sim.tick
	_segundos(sim, 1.0)
	verificar_igual(sim.a_bordo.size(), 0, "saltan")
	for faccion: DatosFaccion in [LITORAL, INTERIOR]:
		var suyos: Array[DatosUnidad] = faccion.edificios.filter(func(e: DatosEdificio) -> bool: return e.repara)[0].recluta
		var ligeros := suyos.filter(func(d: DatosUnidad) -> bool: return Comandante._es_ligero(d))
		verificar(ligeros.size() == 1 and suyos.all(func(d: DatosUnidad) -> bool: return d.velocidad <= ligeros[0].velocidad), "nadie corre más")


## Los datos de cada ejército: los cuatro están y se explican con números de verdad.
func prueba_cada_ejercito_tiene_los_suyos() -> void:
	for faccion: DatosFaccion in [LITORAL, INTERIOR]:
		var suyos: Array[DatosUnidad] = faccion.edificios.filter(func(e: DatosEdificio) -> bool: return e.repara)[0].recluta
		verificar_igual(suyos.size(), 11, "once vehículos")
		for datos in suyos:
			verificar(datos.que_hace().length() > 20 and not "{" in datos.que_hace(), "%s se explica" % datos.nombre)
	verificar("16 cohetes" in COHETES.que_hace() and "95 m" in COHETES.que_hace(), "con sus números: %s" % COHETES.que_hace())


func _jefe(sim: Simulacion, faccion := INTERIOR) -> Comandante:
	sim.crear_edificio(PUESTO, 0, Vector2i(4, 18))
	var largo := sim.mapa.ancho
	sim.crear_edificio(faccion.puesto, 1, Vector2i(largo - 10, 18))
	sim.construibles = [LITORAL.edificios, faccion.edificios]
	sim.mapa.inicio_enemigo = Vector2i(largo - 14, 20)
	sim.mapa.inicio_jugador = Vector2i(12, 20)
	return Comandante.new(1, sim.mapa, 1, faccion)


func prueba_la_computadora_pide_lo_que_le_hace_falta() -> void:
	var sim := _campo()
	var jefe := _jefe(sim)
	var opciones: Array[DatosUnidad] = INTERIOR.edificios.filter(func(e: DatosEdificio) -> bool: return e.repara)[0].recluta
	var pide := func(soldados: int, blindados: int) -> Dictionary:
		var cuales := {}
		for i in 60:
			jefe._deseo_vehiculo = -1
			if jefe._elegir_vehiculo(sim, opciones, soldados, blindados):
				cuales[opciones[jefe._deseo_vehiculo].resource_path.get_file().get_basename()] = true
		return cuales
	jefe._camion_desde = 1000000
	verificar(not pide.call(20, 0).has("portamisiles_interior"), "sin ver blindados no gasta en eso")
	verificar(not pide.call(20, 1).has("recuperador_interior") and pide.call(20, 2).has("recuperador_interior"), "taller móvil, con dos blindados")
	verificar(pide.call(20, 1).has("cohetes_interior") and pide.call(20, 1).has("obus_interior"), "obús o cohetes")
	jefe._vehiculos_vistos = 1
	verificar_igual(pide.call(20, 2).keys(), ["portamisiles_interior"], "en cuanto ve uno, lo primero es con qué pararlo")
	var punto := PuntoSuministro.new()
	punto.lugar = Vector2(80.5, 20.5)
	punto.bando = 0
	sim.economia.puntos.append(punto)
	jefe._vehiculos_vistos = 0
	verificar(pide.call(8, 0).has("ligero_interior"), "y un ligero mientras falten banderas")


func prueba_sus_captores_van_montados() -> void:
	var sim := _campo(1, 260)
	var jefe := _jefe(sim)
	var punto := PuntoSuministro.new()
	punto.lugar = Vector2(140.5, 20.5)
	sim.economia.puntos.append(punto)
	sim.economia.suministros = [0, 0]
	var ligero := sim.crear_unidad(load("res://datos/unidades/ligero_interior.tres"), 1, Vector2(240.5, 24.5))
	for i in 6:
		sim.crear_unidad(load("res://datos/unidades/fusilero_interior.tres"), 1, Vector2(238.5 + i, 28.5))
	var montados := 0
	var bajan_en := INF
	while sim.tick < 90 * Simulacion.TICKS_POR_SEGUNDO and punto.bando != 1:
		jefe.avanzar(sim)
		sim.avanzar()
		if sim.a_bordo.size() > montados:
			montados = sim.a_bordo.size()
		elif montados and sim.a_bordo.is_empty() and bajan_en == INF:
			bajan_en = ligero.posicion.distance_to(punto.lugar)
	print("         a los %d s, montados %d, bajan a %.0f m" % [sim.tick / 20, montados, bajan_en])
	verificar(montados >= 3, "van los que caben")
	verificar(bajan_en > 8.0 and bajan_en < 30.0, "bajan antes de llegar")
	verificar_igual(punto.bando, 1, "y toman el punto")
	for i in 30 * Simulacion.TICKS_POR_SEGUNDO:
		jefe.avanzar(sim)
		sim.avanzar()
	verificar(ligero.posicion.distance_to(sim.nucleo(1).centro()) < 25.0, "el ligero vuelve por otros")


func prueba_el_ligero_no_espera_para_siempre() -> void:
	var sim := _campo(1, 260)
	var jefe := _jefe(sim)
	var punto := PuntoSuministro.new()
	punto.lugar = Vector2(140.5, 20.5)
	sim.economia.puntos.append(punto)
	sim.economia.suministros = [0, 0]
	var sale := Vector2(240.5, 24.5)
	var ligero := sim.crear_unidad(load("res://datos/unidades/ligero_interior.tres"), 1, sale)
	var miliciano: DatosUnidad = load("res://datos/unidades/fusilero_interior.tres")
	var tullido: DatosUnidad = miliciano.duplicate()
	tullido.velocidad = 0.02
	var van: PackedInt32Array = []
	for i in 3:
		van.append(sim.crear_unidad(tullido if i == 2 else miliciano, 1, Vector2(238.5 + i, 28.5)).id)
	jefe._equipos[0] = van
	jefe._viajes[ligero.id] = 0
	jefe._citados[ligero.id] = sim.tick
	sim.ordenar(Orden.subir(1, van, ligero.id))
	_segundos(sim, 0.2)
	var salio := INF
	while sim.tick < 60 * Simulacion.TICKS_POR_SEGUNDO and salio == INF:
		jefe._mover_ligeros(sim, sim.nucleo(1))
		sim.avanzar()
		if ligero.posicion.distance_to(sale) > 8.0:
			salio = sim.tick / float(Simulacion.TICKS_POR_SEGUNDO)
	verificar(salio >= Comandante.ESPERA_A_SUBIR / float(Simulacion.TICKS_POR_SEGUNDO) and salio < 30.0, "sale a los %.0f s sin el que no llega" % salio)
	verificar_igual(sim.a_bordo.size(), 2, "con los otros dos")


func prueba_en_el_asalto_nadie_se_queda_a_bordo() -> void:
	var sim := _campo()
	var jefe := _jefe(sim)
	var camion := sim.crear_unidad(load("res://datos/unidades/transporte_interior.tres"), 1, Vector2(80.5, 20.5))
	var van: PackedInt32Array = []
	for i in 4:
		van.append(sim.crear_unidad(load("res://datos/unidades/fusilero_interior.tres"), 1, Vector2(79.5 + i, 24.5)).id)
	sim.ordenar(Orden.subir(1, van, camion.id))
	_segundos(sim, 12.0)
	verificar_igual(sim.a_bordo.size(), 4, "van cuatro")
	jefe._grupo = [camion.id]
	jefe._embarcados = van
	jefe._cambiar_fase(sim, Comandante.Fase.REUNION)
	jefe._transportar(sim, sim.nucleo(1), [camion])
	_segundos(sim, 0.2)
	verificar_igual(sim.a_bordo.size(), 4, "antes de salir, ahí siguen")
	jefe._cambiar_fase(sim, Comandante.Fase.ASALTO)
	sim.ordenar(Orden.alto(1, [camion.id]))
	_segundos(sim, 0.2)
	jefe._transportar(sim, sim.nucleo(1), [camion])
	_segundos(sim, 4.0)
	verificar(sim.a_bordo.is_empty(), "ya en el asalto y parado, bajan todos")


func prueba_lo_que_no_trae_arma_no_va_al_asalto() -> void:
	var sim := _campo()
	var jefe := _jefe(sim)
	sim.economia.suministros = [0, 0]
	var sin_arma: PackedInt32Array = []
	for cual: String in ["ligero_interior", "recuperador_interior", "camion_interior"]:
		sin_arma.append(sim.crear_unidad(load("res://datos/unidades/%s.tres" % cual), 1, Vector2(140.5, 10.5 + sin_arma.size() * 5)).id)
	for i in 14:
		sim.crear_unidad(load("res://datos/unidades/fusilero_interior.tres"), 1, Vector2(130.5 + i, 28.5))
	jefe._proximo_asalto = 0
	var fueron := false
	for i in 200 * Simulacion.TICKS_POR_SEGUNDO:
		jefe.avanzar(sim)
		sim.avanzar()
		fueron = fueron or jefe.fase == Comandante.Fase.ASALTO
		verificar(not Array(jefe._grupo).any(func(id: int) -> bool: return sin_arma.has(id)), "ninguno va en el grupo") if i % 200 == 0 else null
	verificar(fueron, "sí hubo asalto")


## En la 33 los talleres ofrecen cuatro cosas más: lo pedido antes sigue siendo lo mismo.
func prueba_se_abre_una_partida_de_la_version_3() -> void:
	var leida := Guardado.leer(DE_LA_VERSION_3)
	verificar(leida.has("datos"), "se lee: %s" % leida.get("problema", ""))
	if not leida.has("datos"):
		return
	var sim := EstadoPartida.restaurar(leida.datos.simulacion, MapaSim.desde_datos(load("res://datos/mapas/paso_de_varn.tres")))
	var talleres := sim.edificios.filter(func(e: Edificio) -> bool: return e.datos.repara)
	var nombres := talleres.map(func(t: Edificio) -> Array: return Array(t.cola).map(func(c: int) -> String: return t.datos.nombre_de(c)))
	verificar_igual(nombres, [["Patrulla", "Blindado"], ["Acorazada"]], "los pedidos son los de antes")
	verificar_igual(talleres[1].datos.nombre_de(talleres[1].repite), "Patrulla", "y lo que se repite")
	verificar_igual(talleres[0].datos.nombre_de(int(sim._ordenes[0].destino.x)), "Acorazada", "y la orden que esperaba")


func prueba_el_panel_del_taller_cabe_en_dos_filas() -> void:
	var panel: Control = load("res://interfaz/panel_edificio.gd").new()
	arbol.root.add_child(panel)
	panel.preparar(LITORAL)
	var sim := _campo()
	var edificio := sim.crear_edificio(TALLER, 0, Vector2i(20, 10))
	edificio.avance = 1.0
	edificio.vida = TALLER.vida
	var seleccion := Seleccion.new()
	seleccion.elegir_edificio(edificio.id)
	panel.actualizar(sim, seleccion)
	panel.poner_teclas()
	await esperar_cuadros(3)
	verificar_igual(panel._fila.columns, 6, "seis y cinco")
	verificar(panel.size.x <= 900.0, "de ancho %.0f" % panel.size.x)
	verificar(panel._botones[8].tecla != "" and panel._botones[9].tecla == "", "las teclas alcanzan para nueve")
	verificar("Lleva a 4" in panel._botones[8].tooltip_text, "y cada uno dice para qué sirve: %s" % panel._botones[8].tooltip_text)
	panel.free()
