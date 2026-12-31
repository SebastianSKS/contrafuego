extends Caso
## Quién ve a quién, quién dispara y qué pasa con las órdenes durante el combate.

const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const AMETRALLADOR := preload("res://datos/unidades/ametrallador.tres")
const ANTIBLINDAJE := preload("res://datos/unidades/antiblindaje.tres")
const HOSPITAL := preload("res://datos/edificios/hospital_litoral.tres")
const FORTIN := preload("res://datos/edificios/fortin.tres")
const DISPARO := Simulacion.Evento.DISPARO


## Campo abierto de 80 x 30 con una columna de "pared" en x = 40, si se pide.
func _campo(pared := ".", semilla := 1) -> Simulacion:
	var filas: PackedStringArray = []
	for y in 30:
		filas.append(".".repeat(40) + (pared if y > 0 else ".") + ".".repeat(39))
	var datos := DatosMapa.new()
	datos.filas = filas
	return Simulacion.new(MapaSim.desde_datos(datos), semilla)


## Una copia que aguanta todo, para observar sin que la partida se acabe.
func _duro(datos: DatosUnidad) -> DatosUnidad:
	var copia: DatosUnidad = datos.duplicate()
	copia.vida = 1000000.0
	return copia


func _disparos_de(sim: Simulacion, id: int, segundos: float) -> int:
	var cuenta := 0
	for i in roundi(segundos * Simulacion.TICKS_POR_SEGUNDO):
		sim.avanzar()
		for evento in sim.eventos:
			if evento.tipo == DISPARO and evento.id == id:
				cuenta += 1
	return cuenta


func prueba_un_muro_alto_impide_ver_y_disparar() -> void:
	var sim := _campo("#")
	var uno := sim.crear_unidad(FUSILERO, 0, Vector2(35, 20))
	var otro := sim.crear_unidad(FUSILERO, 1, Vector2(46, 20))
	verificar_igual(_disparos_de(sim, uno.id, 30.0), 0, "disparos a través del muro")
	verificar(not sim.es_visible(otro) and not sim.es_visible(uno), "ninguno se descubre")
	verificar_igual([uno.vida, otro.vida], [100.0, 100.0], "nadie pierde vida")


func prueba_sin_muro_el_mismo_duelo_termina_con_una_baja() -> void:
	var sim := _campo()
	var uno := sim.crear_unidad(FUSILERO, 0, Vector2(35, 20))
	var otro := sim.crear_unidad(FUSILERO, 1, Vector2(46, 20))
	var heridos := 0
	var muertos := 0
	for i in 110 * Simulacion.TICKS_POR_SEGUNDO:
		sim.avanzar()
		for evento in sim.eventos:
			heridos += int(evento.tipo == Simulacion.Evento.HERIDO)
			muertos += int(evento.tipo == Simulacion.Evento.BAJA)
	verificar_igual([heridos, muertos], [1, 1], "uno cae herido y, sin médico, muere")
	verificar_igual(sim.unidades.size(), 1, "queda uno")
	verificar(sim.unidad(uno.id) == null or sim.unidad(otro.id) == null, "el caído ya no existe")
	verificar_igual(sim.unidades[0].objetivo, 0, "el que queda deja de apuntar")


func prueba_un_muro_bajo_deja_ver_y_disparar() -> void:
	var sim := _campo("+")
	var uno := sim.crear_unidad(_duro(FUSILERO), 0, Vector2(35, 20))
	sim.crear_unidad(_duro(FUSILERO), 1, Vector2(46, 20))
	verificar(sim.mapa.tipo(Vector2i(40, 20)) == MapaSim.Celda.MURO_BAJO, "hay un muro bajo")
	verificar(_disparos_de(sim, uno.id, 10.0) > 5, "dispara por encima")


func prueba_la_vista_es_mutua_y_nunca_cruza_un_obstaculo() -> void:
	var mapa := MapaSim.desde_datos(load("res://datos/mapas/paso_de_varn.tres"))
	var azar := RandomNumberGenerator.new()
	azar.seed = 4
	var libres := 0
	var tapadas := 0
	var distintas := 0
	var atravesadas := 0
	for i in 6000:
		# La mitad en centros de celda, donde las diagonales pasan justo por esquinas.
		var a := Vector2(azar.randf_range(5, 123), azar.randf_range(5, 123))
		var b := a + Vector2(azar.randf_range(-30, 30), azar.randf_range(-30, 30))
		b = b.clamp(Vector2.ONE, Vector2(126, 126))
		if i % 2:
			a = a.floor() + Vector2(0.5, 0.5)
			b = b.floor() + Vector2(0.5, 0.5)
		var libre := mapa.vista_libre(a, b)
		if libre != mapa.vista_libre(b, a):
			distintas += 1
		if not libre:
			tapadas += 1
			continue
		libres += 1
		for paso in 301:
			if mapa.tapa_vista(Vector2i(a.lerp(b, paso / 300.0).floor())):
				atravesadas += 1
				break
	verificar(libres > 500 and tapadas > 500, "hay de los dos casos: %d y %d" % [libres, tapadas])
	verificar_igual(distintas, 0, "pares donde solo uno ve al otro")
	verificar_igual(atravesadas, 0, "líneas libres que cruzan un obstáculo")


func prueba_en_batallas_reales_nadie_dispara_a_traves_de_paredes() -> void:
	var datos_mapa: DatosMapa = load("res://datos/mapas/paso_de_varn.tres")
	var resultados: Array[Dictionary] = []
	resultados.resize(8)
	var tarea := WorkerThreadPool.add_group_task(func(i: int) -> void:
		resultados[i] = _batalla(datos_mapa, i + 1), resultados.size())
	WorkerThreadPool.wait_for_group_task_completion(tarea)
	for i in resultados.size():
		var r := resultados[i]
		verificar(r.disparos > 200, "semilla %d: hubo combate (%d disparos)" % [i + 1, r.disparos])
		verificar(r.bajas > 5, "semilla %d: hubo bajas (%d)" % [i + 1, r.bajas])
		verificar_igual(r.ilegales, 0, "semilla %d: disparos sin línea de visión o alcance" % (i + 1))
		verificar_igual(r.en_muro, 0, "semilla %d: soldados dentro de un muro" % (i + 1))


func _batalla(datos_mapa: DatosMapa, semilla: int) -> Dictionary:
	var sim := Simulacion.new(MapaSim.desde_datos(datos_mapa), semilla)
	var ids: Array[PackedInt32Array] = [[], []]
	for i in 60:
		var datos: DatosUnidad = [FUSILERO, FUSILERO, AMETRALLADOR, ANTIBLINDAJE][i / 2 % 4]
		var sitio := Vector2(52, 78) if i % 2 == 0 else Vector2(80, 56)
		ids[i % 2].append(sim.crear_unidad(datos, i % 2, sitio).id)
	sim.ordenar(Orden.avanzar(0, ids[0], Vector2(80, 56)))
	sim.ordenar(Orden.avanzar(1, ids[1], Vector2(52, 78)))
	var r := {disparos = 0, bajas = 0, ilegales = 0, en_muro = 0}
	var todas := {}
	for unidad in sim.unidades:
		todas[unidad.id] = unidad
	for i in 60 * Simulacion.TICKS_POR_SEGUNDO:
		sim.avanzar()
		for evento in sim.eventos:
			if evento.tipo == Simulacion.Evento.BAJA:
				r.bajas += 1
			elif evento.tipo == DISPARO:
				r.disparos += 1
				var tirador: Unidad = todas[evento.id]
				var blanco: Unidad = todas[evento.blanco]
				if not sim.mapa.vista_libre(evento.desde, blanco.posicion) \
						or evento.desde.distance_to(blanco.posicion) > tirador.datos.arma.alcance \
						or tirador.bando == blanco.bando:
					r.ilegales += 1
		for unidad in sim.unidades:
			r.en_muro += int(not sim.mapa.es_transitable(Vector2i(unidad.posicion)))
	return r


func prueba_mover_se_obedece_bajo_fuego_sin_detenerse() -> void:
	for datos: DatosUnidad in [FUSILERO, AMETRALLADOR, ANTIBLINDAJE]:
		var sim := _campo()
		var unidad := sim.crear_unidad(_duro(datos), 0, Vector2(10, 5))
		sim.crear_unidad(_duro(FUSILERO), 1, Vector2(30, 22))
		_disparos_de(sim, unidad.id, 2.0)
		var destino := Vector2(60.5, 5.5)
		var tiempo := unidad.posicion.distance_to(destino) / datos.velocidad
		sim.ordenar(Orden.mover(0, [unidad.id], destino))
		var disparos := 0
		var detenida := 0
		var tardo := 0
		while unidad.se_mueve() or tardo < 2:
			sim.avanzar()
			tardo += 1
			if tardo > 60 * Simulacion.TICKS_POR_SEGUNDO:
				break
			# Al llegar ya puede disparar parado: solo cuentan los del camino.
			if unidad.se_mueve():
				detenida += int(unidad.posicion.distance_to(unidad.posicion_anterior) < 0.05)
				for evento in sim.eventos:
					disparos += int(evento.tipo == DISPARO and evento.id == unidad.id)
		verificar_igual(unidad.posicion, destino, "%s llega" % datos.nombre)
		verificar_igual(detenida, 0, "%s: ticks parado en el camino" % datos.nombre)
		# La supresión frena hasta un 40 %, nunca más.
		verificar(tardo / 20.0 <= tiempo / 0.6 + 0.2,
			"%s tarda %.1f s de %.1f posibles" % [datos.nombre, tardo / 20.0, tiempo / 0.6])
		if datos.arma.dispara_en_marcha:
			verificar(disparos > 0, "%s dispara mientras camina" % datos.nombre)
		else:
			verificar(disparos == 0, "%s no dispara caminando" % datos.nombre)


func prueba_avanzar_se_detiene_a_combatir_y_luego_sigue() -> void:
	var sim := _campo()
	var unidad := sim.crear_unidad(_duro(AMETRALLADOR), 0, Vector2(5, 15))
	var enemigo := sim.crear_unidad(FUSILERO, 1, Vector2(60, 15))
	sim.ordenar(Orden.avanzar(0, [unidad.id], Vector2(74.5, 20.5)))
	var quieto := 0
	for i in 90 * Simulacion.TICKS_POR_SEGUNDO:
		sim.avanzar()
		if sim.unidad(enemigo.id) and unidad.plantada:
			quieto += 1
	verificar(quieto > 20, "se planta a disparar (%d ticks)" % quieto)
	verificar(sim.unidad(enemigo.id) == null, "elimina al enemigo")
	verificar_igual(unidad.posicion, Vector2(74.5, 20.5), "y después termina el recorrido")


func prueba_de_paso_no_sitian_lo_que_no_les_contesta() -> void:
	var sim := _campo()
	var hospital := sim.crear_edificio(HOSPITAL, 1, Vector2i(38, 8))
	var unidad := sim.crear_unidad(FUSILERO, 0, Vector2(10.5, 20.5))
	sim.ordenar(Orden.avanzar(0, [unidad.id], Vector2(74.5, 20.5)))
	var quieto := 0
	while sim.tick < 90 * Simulacion.TICKS_POR_SEGUNDO and unidad.posicion != Vector2(74.5, 20.5):
		sim.avanzar()
		quieto += int(unidad.plantada)
	verificar_igual(unidad.posicion, Vector2(74.5, 20.5), "llega a donde lo mandaron")
	verificar_igual(quieto, 0, "sin pararse")
	verificar(hospital.vida < HOSPITAL.vida, "aunque le tira al pasar: %.0f de %.0f" % [hospital.vida, HOSPITAL.vida])


func prueba_si_lo_mandaron_a_ese_edificio_lo_sitia() -> void:
	var sim := _campo()
	var hospital := sim.crear_edificio(HOSPITAL, 1, Vector2i(38, 8))
	var unidad := sim.crear_unidad(FUSILERO, 0, Vector2(10.5, 11.5))
	sim.ordenar(Orden.avanzar(0, [unidad.id], hospital.centro()))
	for i in 30 * Simulacion.TICKS_POR_SEGUNDO:
		sim.avanzar()
	verificar(unidad.plantada and unidad.objetivo == hospital.id, "se para a tirarle")
	verificar(unidad.posicion.distance_to(hospital.fachada(unidad.posicion)) > 15.0, "desde lejos")


func prueba_de_paso_si_se_paran_ante_un_fortin_con_gente() -> void:
	var sim := _campo()
	var fortin := sim.crear_edificio(FORTIN, 1, Vector2i(38, 18))
	sim.avanzar()
	verificar(fortin.dispara(), "tiene gente")
	var unidad := sim.crear_unidad(_duro(FUSILERO), 0, Vector2(6.5, 20.5))
	sim.ordenar(Orden.avanzar(0, [unidad.id], Vector2(74.5, 20.5)))
	var quieto := 0
	for i in 20 * Simulacion.TICKS_POR_SEGUNDO:
		sim.avanzar()
		quieto += int(unidad.plantada and unidad.objetivo == fortin.id)
	verificar(quieto > 40, "a ese sí le contestan (%d ticks)" % quieto)


func prueba_atacar_persigue_y_prefiere_al_ordenado() -> void:
	var sim := _campo()
	var unidad := sim.crear_unidad(_duro(FUSILERO), 0, Vector2(20, 15))
	var cercano := sim.crear_unidad(_duro(FUSILERO), 1, Vector2(30, 15))
	var lejano := sim.crear_unidad(FUSILERO, 1, Vector2(57, 18))
	_disparos_de(sim, unidad.id, 1.0)
	verificar_igual(unidad.objetivo, cercano.id, "sin orden le tira al cercano")
	sim.ordenar(Orden.atacar(0, [unidad.id], lejano.id))
	var tirados_al_lejano := 0
	for i in 150 * Simulacion.TICKS_POR_SEGUNDO:
		sim.avanzar()
		for evento in sim.eventos:
			if evento.tipo == DISPARO and evento.id == unidad.id and evento.blanco == lejano.id:
				tirados_al_lejano += 1
	verificar(tirados_al_lejano > 0, "se acerca y le dispara")
	verificar(sim.unidad(lejano.id) == null, "lo elimina")
	verificar(unidad.tarea == null, "la orden queda cumplida")


func prueba_atacar_a_quien_huye_no_deja_a_nadie_colgado() -> void:
	var sim := _campo("#")
	var unidad := sim.crear_unidad(_duro(FUSILERO), 0, Vector2(20, 3))
	var presa := sim.crear_unidad(_duro(FUSILERO), 1, Vector2(38, 8))
	_disparos_de(sim, unidad.id, 1.0)
	sim.ordenar(Orden.atacar(0, [unidad.id], presa.id))
	sim.ordenar(Orden.mover(1, [presa.id], Vector2(60, 25)))
	sim.ordenar(Orden.mover(0, [unidad.id], Vector2(10.5, 10.5), true))
	_disparos_de(sim, unidad.id, 1.0)
	verificar(unidad.tarea != null and unidad.tarea.tipo == Orden.Tipo.ATACAR, "lo está atacando")
	# La presa se vuelve intocable: se retira del mapa mientras la persiguen.
	presa.vida = 0.0
	_disparos_de(sim, unidad.id, 40.0)
	verificar(unidad.tarea == null, "no se queda con una orden imposible")
	verificar_igual(unidad.posicion, Vector2(10.5, 10.5), "cumple lo encadenado")


func prueba_si_el_objetivo_se_esconde_lo_busca_y_termina() -> void:
	var sim := _campo("#")
	var unidad := sim.crear_unidad(_duro(AMETRALLADOR), 0, Vector2(12, 28))
	var presa := sim.crear_unidad(_duro(FUSILERO), 1, Vector2(38, 2))
	# Sin esto iría por su cuenta a cubrirse y volvería a dejarse ver.
	sim.ordenar(Orden.mantener(1, [presa.id]))
	_disparos_de(sim, unidad.id, 1.0)
	verificar(sim.es_visible(presa), "al principio la ve")
	sim.ordenar(Orden.atacar(0, [unidad.id], presa.id))
	sim.avanzar()
	# Desaparece tras el muro, donde no la verá desde el último lugar conocido.
	presa.posicion = Vector2(60.5, 28.5)
	presa.puesto = presa.posicion
	presa.visto_hasta = -1
	var vio_la_orden := false
	for i in 90 * Simulacion.TICKS_POR_SEGUNDO:
		sim.avanzar()
		if unidad.tarea and unidad.tarea.buscando:
			vio_la_orden = true
		if vio_la_orden and unidad.tarea == null:
			break
	verificar(vio_la_orden, "fue a buscarla a donde la vio por última vez")
	verificar(unidad.tarea == null, "y al no hallarla dio la orden por terminada")


func prueba_no_se_puede_atacar_lo_que_no_se_ve() -> void:
	var sim := _campo("#")
	var unidad := sim.crear_unidad(FUSILERO, 0, Vector2(20, 20))
	var oculto := sim.crear_unidad(FUSILERO, 1, Vector2(60, 20))
	_disparos_de(sim, unidad.id, 1.0)
	var lugar := unidad.posicion
	sim.ordenar(Orden.atacar(0, [unidad.id], oculto.id))
	sim.ordenar(Orden.atacar(0, [unidad.id], unidad.id))
	sim.ordenar(Orden.atacar(0, [unidad.id], 999))
	_disparos_de(sim, unidad.id, 2.0)
	verificar(unidad.tarea == null and unidad.posicion == lugar, "ninguna se acepta")


func prueba_el_cohete_tarda_en_llegar() -> void:
	var sim := _campo()
	var tirador := sim.crear_unidad(_duro(ANTIBLINDAJE), 0, Vector2(20, 15))
	sim.crear_unidad(_duro(FUSILERO), 1, Vector2(48, 15))
	var salio := -1
	var llego := -1
	for i in 200:
		sim.avanzar()
		for evento in sim.eventos:
			if evento.tipo == DISPARO and evento.id == tirador.id and salio < 0:
				salio = i
			elif evento.tipo == Simulacion.Evento.IMPACTO and evento.proyectil and llego < 0:
				llego = i
	verificar(salio >= 0, "dispara")
	verificar(absi(llego - salio - 13) <= 1, "28 m a 45 m/s son 13 ticks, no %d" % (llego - salio))


func prueba_la_punteria_es_la_que_dicen_los_datos() -> void:
	var sim := _campo()
	var tirador := sim.crear_unidad(_duro(FUSILERO), 0, Vector2(20, 15))
	# El blanco no alcanza a responder: el fuego enemigo quita puntería.
	var manso := _duro(FUSILERO)
	manso.arma = manso.arma.duplicate()
	manso.arma.alcance = 1.0
	var blanco := sim.crear_unidad(manso, 1, Vector2(35, 15))
	var disparos := _disparos_de(sim, tirador.id, 600.0)
	var aciertos := (blanco.datos.vida - blanco.vida) / (FUSILERO.arma.dano * FUSILERO.arma.contra_gente)
	var esperada := FUSILERO.arma.precision * (1.0 - 0.5 * 15.0 / FUSILERO.arma.alcance)
	verificar(disparos > 800, "muestra suficiente: %d" % disparos)
	verificar(absf(aciertos / disparos - esperada) < 0.05,
		"acierta %.3f y debía %.3f" % [aciertos / disparos, esperada])


func prueba_misma_batalla_mismo_resultado() -> void:
	var huellas: Array[int] = []
	for semilla: int in [7, 7, 8]:
		var sim := _campo(".", semilla)
		var ids: Array[PackedInt32Array] = [[], []]
		for i in 24:
			var datos: DatosUnidad = [FUSILERO, AMETRALLADOR, ANTIBLINDAJE][i / 2 % 3]
			ids[i % 2].append(sim.crear_unidad(datos, i % 2, Vector2(20 + 40 * (i % 2), 15)).id)
		sim.ordenar(Orden.avanzar(0, ids[0], Vector2(60, 15)))
		_disparos_de(sim, 0, 20.0)
		huellas.append(sim.huella())
	verificar_igual(huellas[1], huellas[0], "misma semilla")
	verificar(huellas[2] != huellas[0], "otra semilla da otra batalla")


func prueba_una_unidad_inventada_funciona_solo_con_datos() -> void:
	var arma := DatosArma.new()
	arma.alcance = 12.0
	arma.dano = 7.0
	arma.precision = 1.0
	var datos := DatosUnidad.new()
	datos.nombre = "Inventada"
	datos.velocidad = 6.0
	datos.vida = 500.0
	datos.arma = arma
	var sim := _campo()
	var unidad := sim.crear_unidad(datos, 0, Vector2(10, 15))
	var blanco := sim.crear_unidad(_duro(FUSILERO), 1, Vector2(50, 15))
	sim.ordenar(Orden.avanzar(0, [unidad.id], Vector2(45.5, 15.5)))
	verificar(_disparos_de(sim, unidad.id, 12.0) > 0, "dispara con su arma")
	var distancia := unidad.posicion.distance_to(blanco.posicion)
	verificar(distancia <= 12.0 and distancia > 9.0, "se planta a su alcance: %.1f m" % distancia)
	verificar(blanco.vida < blanco.datos.vida, "hace daño")
