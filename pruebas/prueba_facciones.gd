extends Caso
## Los dos bandos: distintos, completos y parejos. Y que las dos bases del mapa den lo mismo.

const LITORAL := preload("res://datos/facciones/guardia_litoral.tres")
const INTERIOR := preload("res://datos/facciones/mando_interior.tres")
const VARN := preload("res://datos/mapas/paso_de_varn.tres")
const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const MILICIANO := preload("res://datos/unidades/fusilero_interior.tres")


func _por_semilla(cuantas: int, partida: Callable) -> int:
	var resultados: PackedInt32Array = []
	resultados.resize(cuantas)
	var aparte := func(i: int) -> void: resultados[i] = int(partida.call(i + 1))
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(aparte, cuantas))
	return Array(resultados).reduce(func(a: int, b: int) -> int: return a + b, 0)


## Pelean a campo abierto hasta que un lado se queda sin nadie. Devuelve si ganan los del Litoral.
func _combate(semilla: int, fusileros: int, milicianos: int) -> bool:
	var datos := DatosMapa.new()
	for y in 60:
		datos.filas.append(".".repeat(80))
	var sim := Simulacion.new(MapaSim.desde_datos(datos), semilla)
	# La mitad de las veces cada quien empieza de un lado.
	var al_reves := semilla % 2 == 0
	var bandos: Array[PackedInt32Array] = [[], []]
	for bando in 2:
		var cuantos: int = [fusileros, milicianos][bando]
		for i in cuantos:
			var x := 20.5 if (bando == 0) != al_reves else 59.5
			bandos[bando].append(sim.crear_unidad([FUSILERO, MILICIANO][bando], bando,
				Vector2(x, 30.5 + (i - cuantos / 2.0) * 2.0)).id)
	for bando in 2:
		sim.ordenar(Orden.avanzar(bando, bandos[bando], Vector2(40.5, 30.5)))
	var quedan := [fusileros, milicianos]
	while quedan.min() > 0 and sim.tick < 180 * Simulacion.TICKS_POR_SEGUNDO:
		sim.avanzar()
		quedan = [0, 1].map(func(b: int) -> int:
			return sim.unidades.filter(func(u: Unidad) -> bool: return u.bando == b).size())
	return quedan[0] > quedan[1]


func prueba_cada_bando_tiene_lo_suyo_y_en_el_mismo_orden() -> void:
	verificar_igual(INTERIOR.edificios.size(), LITORAL.edificios.size(), "los mismos edificios")
	for faccion: DatosFaccion in [LITORAL, INTERIOR]:
		verificar(faccion.puesto.es_nucleo and faccion.puesto.recluta[0].captura, "%s empieza con quien captura" % faccion.nombre)
		verificar(not faccion.descripcion.is_empty(), "%s dice en qué se distingue" % faccion.nombre)
	var sobra := [LITORAL, INTERIOR].map(func(f: DatosFaccion) -> int:
		return f.suministros_iniciales - f.puesto.escuadras[0].costo())
	verificar(absi(sobra[0] - sobra[1]) <= 10 and sobra.min() > 0, "tras el primer pelotón les queda lo mismo: %s" % [sobra])
	var del_litoral: Array = [LITORAL.puesto] + LITORAL.edificios
	var del_interior: Array = [INTERIOR.puesto] + INTERIOR.edificios
	for i in del_litoral.size():
		verificar_igual(del_interior[i].recluta.size(), del_litoral[i].recluta.size(), "%s recluta lo mismo" % del_litoral[i].nombre)
		for k in del_litoral[i].recluta.size():
			var suyo: DatosUnidad = del_interior[i].recluta[k]
			var nuestro: DatosUnidad = del_litoral[i].recluta[k]
			verificar(suyo != nuestro and suyo.costo < nuestro.costo and suyo.duracion < nuestro.duracion,
				"%s: más barato y rápido que %s" % [suyo.nombre, nuestro.nombre])
			verificar(suyo.es_vehiculo == nuestro.es_vehiculo and suyo.captura == nuestro.captura
				and suyo.sana == nuestro.sana and suyo.vida <= nuestro.vida
				and suyo.arma.precision <= nuestro.arma.precision
				and suyo.arma.dispersion >= nuestro.arma.dispersion, "y hace lo mismo, no mejor")


func prueba_uno_a_uno_gana_el_litoral_y_por_el_mismo_dinero_estan_parejos() -> void:
	var duelos := _por_semilla(200, func(s: int) -> bool: return _combate(s, 1, 1))
	# Como cada bala hiere menos, un duelo dura más y la suerte pesa menos.
	verificar(duelos >= 140 and duelos <= 195, "de 200 duelos el fusilero gana %d" % duelos)
	# 400 de cada lado.
	var parejos := _por_semilla(60, func(s: int) -> bool: return _combate(s, 8, 400 / MILICIANO.costo))
	print("         duelos: %d de 200. Con 400 cada uno, el Litoral gana %d de 60" % [duelos, parejos])
	verificar(parejos >= 15 and parejos <= 45, "con 400 cada uno el Litoral gana %d de 60" % parejos)


## Lo barato rinde más donde hay muchos puntos que tomar. Esto lo compensa sin tocar los mapas chicos.
func prueba_de_lejos_el_camion_del_litoral_trae_mas_y_de_cerca_lo_mismo() -> void:
	var de_cada_uno: Array[DatosUnidad] = []
	for faccion: DatosFaccion in [LITORAL, INTERIOR]:
		var sim := Simulacion.new(MapaSim.desde_datos(VARN))
		sim.construibles = [faccion.edificios, faccion.edificios]
		de_cada_uno.append(Convoyes.camion_de(sim, 0))
	for metros: float in [30.0, 60.0]:
		verificar_igual(Acarreo.por_metros(metros, de_cada_uno[0]), Acarreo.por_metros(metros, de_cada_uno[1]), "a %d m, lo mismo" % metros)
	verificar_igual(de_cada_uno.map(func(d: DatosUnidad) -> int: return Acarreo.por_metros(160.0, d)), [155, 105], "a 160 m, la mitad más")


func prueba_las_dos_bases_construyen_en_espejo() -> void:
	var mapa := MapaSim.desde_datos(VARN)
	var sim := Simulacion.new(mapa)
	var bases := [sim.crear_edificio(LITORAL.puesto, 0, mapa.puesto_jugador),
		sim.crear_edificio(LITORAL.puesto, 1, mapa.puesto_enemigo)]
	sim.construibles = [LITORAL.edificios, LITORAL.edificios]
	sim.economia.suministros.assign([5000, 5000])
	for lugar in VARN.puntos_suministro:
		var punto := PuntoSuministro.new()
		punto.lugar = lugar
		punto.bando = int(lugar.distance_to(bases[1].centro()) < lugar.distance_to(bases[0].centro()))
		sim.economia.puntos.append(punto)
	for datos in LITORAL.edificios:
		var zonas: Array[Rect2i] = []
		for bando in 2:
			var comandante := Comandante.new(bando, mapa, 1)
			zonas.append(Rect2i(comandante._lugar_para(sim, datos, bases[bando], bases[1 - bando]), datos.tamano))
		var espejo := Rect2i(Vector2i(mapa.ancho, mapa.alto) - zonas[0].end, zonas[0].size)
		verificar_igual(zonas[1], espejo, "%s, en el lugar opuesto" % datos.nombre)
		for bando in 2:
			sim.crear_edificio(datos, bando, zonas[bando].position)


func prueba_el_interior_prefiere_camionetas() -> void:
	var mapa := MapaSim.desde_datos(VARN)
	var regular := Comandante.new(0, mapa, 1, LITORAL)
	var irregular := Comandante.new(1, mapa, 1, INTERIOR)
	verificar(irregular._camionetas_maximas > regular._camionetas_maximas
		and irregular._tropas_por_camioneta < regular._tropas_por_camioneta, "más, y antes")


func prueba_la_partida_empieza_con_los_suyos_y_lo_dice() -> void:
	var juego: Node3D = load("res://principal.tscn").instantiate()
	arbol.root.add_child(juego)
	for unidad: Unidad in juego.simulacion.unidades:
		verificar_igual(unidad.datos, [FUSILERO, MILICIANO][unidad.bando], "bando %d" % unidad.bando)
	verificar_igual(juego.simulacion.unidades.size(), 8, "cuatro y cuatro")
	verificar_igual(juego.simulacion.nucleo(1).datos, INTERIOR.puesto, "su Puesto")
	verificar(INTERIOR.nombre in juego.get_node("Interfaz/Avisos").text, "avisa contra quién es")
	juego.free()
