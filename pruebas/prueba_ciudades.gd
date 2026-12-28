extends Caso
## Lo que toda ciudad debe cumplir, y la pantalla donde se elige. Las ciudades
## salen de inicio.tscn: una nueva queda probada con solo agregarla ahí.

const Principal := preload("res://principal.gd")
const BLINDADO := preload("res://datos/unidades/blindado.tres")
const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const VARN := "res://datos/mapas/paso_de_varn.tres"
const TIPOS: Array[String] = ["fusilero", "fusilero", "ametrallador", "blindado", "fusilero", "camion", "fusilero", "tanque"]
const VIAJES := 12
const GENERADAS: Array[int] = [1, 4]
const PARTIDAS := 6
const TICKS_MAXIMOS := 60 * 60 * Simulacion.TICKS_POR_SEGUNDO


func _ciudades() -> Array[DatosMapa]:
	var inicio: Control = load("res://inicio.tscn").instantiate()
	var lista: Array[DatosMapa] = inicio.ciudades.duplicate()
	inicio.free()
	# También dos trazadas por el generador: con río y sin él.
	for numero: int in GENERADAS:
		lista.append(GeneradorMapas.crear(numero))
	return lista


func prueba_cada_ciudad_es_valida_y_justa() -> void:
	for datos in _ciudades():
		verificar_igual(MapaSim.problemas_de(datos), PackedStringArray(), "%s es válida" % datos.nombre)
		verificar(not datos.nombre.is_empty() and not datos.descripcion.is_empty(), "tiene nombre y descripción")
		var mapa := MapaSim.desde_datos(datos)
		var esquina := Vector2i(mapa.ancho - 1, mapa.alto - 1)
		verificar_igual(mapa.inicio_enemigo, esquina - mapa.inicio_jugador, "inicios opuestos")
		var distintas := 0
		for y in mapa.alto:
			for x in mapa.ancho:
				distintas += int(mapa.tipo(Vector2i(x, y)) != mapa.tipo(esquina - Vector2i(x, y)))
		verificar_igual(distintas, 0, "%s: mismo terreno para los dos" % datos.nombre)
		for punto in datos.puntos_suministro:
			verificar(datos.puntos_suministro.has(Vector2(mapa.ancho, mapa.alto) - punto), "el punto %s tiene pareja" % punto)
			verificar(mapa.es_transitable(Vector2i(punto)), "y se puede pisar")


func prueba_en_cada_ciudad_se_llega_a_todos_lados() -> void:
	for datos in _ciudades():
		var mapa := MapaSim.desde_datos(datos)
		var sim := Simulacion.new(mapa)
		for tipo: DatosUnidad in [FUSILERO, BLINDADO]:
			var rutas := sim.rutas_de(tipo)
			var base := rutas.zona(mapa.inicio_jugador)
			verificar(base != 0, "%s: %s cabe en la base" % [datos.nombre, tipo.nombre])
			verificar_igual(rutas.zona(mapa.inicio_enemigo), base, "y llega a la enemiga")
			for punto in datos.puntos_suministro:
				verificar_igual(rutas.zona(Vector2i(punto)), base, "y al punto %s" % punto)
		var encerradas := 0
		for y in mapa.alto:
			for x in mapa.ancho:
				encerradas += int(mapa.es_transitable(Vector2i(x, y))
					and sim.rutas.zona(Vector2i(x, y)) != sim.rutas.zona(mapa.inicio_jugador))
		verificar_igual(encerradas, 0, "%s: sin rincones encerrados" % datos.nombre)


func prueba_cada_ciudad_se_dibuja_completa() -> void:
	for datos in _ciudades():
		var mapa := MapaSim.desde_datos(datos)
		var vista := VistaMapa.new()
		vista.dibujar(mapa, datos)
		var arboles := 0
		for nodo in vista.get_children():
			if nodo is MultiMeshInstance3D:
				verificar(nodo.multimesh.mesh != null and nodo.multimesh.mesh.get_surface_count() == 1, "%s tiene malla" % nodo.name)
				if nodo.get_meta(&"pieza") in datos.arboles:
					arboles += nodo.multimesh.instance_count
		var esperados := 0
		var cubos: Array[AABB] = []
		for pieza in datos.adornos:
			var caja := Figuras.malla(PiezasMapa.FIGURAS, pieza).get_aabb()
			for sitio in datos.adornos[pieza]:
				verificar(Array(datos.adornos[pieza]).any(func(otro: Vector3) -> bool:
					return Vector2(otro.x, otro.y).distance_to(Vector2(mapa.ancho - sitio.x, mapa.alto - sitio.y)) < 0.01),
					"%s: %s tiene pareja en el otro lado" % [datos.nombre, pieza])
				cubos.append(Transform3D(Basis(Vector3.UP, deg_to_rad(sitio.z)), Vector3(sitio.x, 0, sitio.y)) * caja)
		for y in mapa.alto:
			for x in mapa.ancho:
				var tipo := mapa.tipo(Vector2i(x, y))
				esperados += int(tipo == MapaSim.Celda.ARBOL)
				if tipo == MapaSim.Celda.ESTORBO:
					verificar(cubos.any(func(cubo: AABB) -> bool: return cubo.has_point(Vector3(x + 0.5, 0.5, y + 0.5))),
						"%s: lo que estorba en %d, %d se ve" % [datos.nombre, x, y])
		verificar_igual(arboles, esperados, "%s: un árbol por celda de árbol" % datos.nombre)
		vista.free()


func prueba_villa_salitre_lleva_las_marcas_chuscas_y_las_demas_las_de_cada_bando() -> void:
	for datos in _ciudades():
		var mapa := MapaSim.desde_datos(datos)
		var vista := VistaMapa.new()
		vista.dibujar(mapa, datos)
		var familias: Dictionary[String, int] = {}
		var anuncios := 0
		for nodo in vista.casas.get_children():
			if nodo is MultiMeshInstance3D and nodo.has_meta(&"pieza"):
				var pieza: String = nodo.get_meta(&"pieza")
				if pieza.begins_with("comercio_"):
					familias[pieza.get_slice("_", 1)] = 1
				anuncios += nodo.multimesh.instance_count if pieza.begins_with("anuncio_") else 0
		if datos.marcas:
			verificar_igual(familias.keys(), [datos.marcas], "%s: una sola familia de marcas" % datos.nombre)
			verificar(anuncios >= 10, "%s: %d anuncios de azotea" % [datos.nombre, anuncios])
		else:
			verificar(familias.size() > 0 and not familias.has("chusco"), "%s conserva las marcas de cada bando" % datos.nombre)
			verificar_igual(anuncios, 0, "%s sin anuncios de azotea" % datos.nombre)
		vista.free()


func prueba_cada_familia_de_marcas_tiene_todas_sus_piezas() -> void:
	for familia in VistaCasas.MARCAS:
		for i in range(1, VistaCasas.MARCAS[familia] + 1):
			var piezas: Array[String] = ["comercio_%s_%d" % [familia, i]]
			if familia in VistaCasas.CON_ANUNCIOS:
				piezas.append_array(["anuncio_%s_%d" % [familia, i], "espectacular_%s_%d" % [familia, i]] as Array[String])
				for tramo in range(1, VistaMapa.LARGO_BARDA + 1):
					piezas.append("barda_%s_%d_%d" % [familia, i, tramo])
			for pieza in piezas:
				verificar(Figuras.malla(PiezasMapa.FIGURAS, pieza) != null, "existe %s" % pieza)


func prueba_los_anuncios_ilustrados_apuntan_a_su_dibujo_en_la_hoja() -> void:
	var sitios: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://arte/anuncios/hoja.json"))
	var de_quien := {3: "suspiro", 13: "rapida", 14: "si_te_vi", 15: "concha", 16: "tiroteo", 17: "cero"}
	var piezas: Dictionary[String, String] = {}
	for i: int in de_quien:
		for pieza: String in ["anuncio_chusco_%d", "espectacular_chusco_%d", "barda_chusco_%d_3"]:
			piezas[pieza % i] = "lona_" + de_quien[i]
	for i in VistaCasas.AFICHES:
		piezas["afiche_%d" % (i + 1)] = "afiche_" + ["suspiro", "tiroteo", "cero"][i]
	for i in VistaMapa.CAMPANAS:
		piezas["barda_campana_%d_2" % (i + 1)] = "campana_" + ["dinosaurio", "rabioso", "aguila"][i]
	for pieza in piezas:
		var datos := Figuras.malla(PiezasMapa.FIGURAS, pieza).surface_get_arrays(0)
		var esquinas: PackedVector2Array = datos[Mesh.ARRAY_TEX_UV]
		var sitio: Array = sitios[piezas[pieza]]
		var suyo := Rect2(sitio[0], sitio[1], sitio[2] - sitio[0], sitio[3] - sitio[1]).grow(0.001)
		var ilustradas := 0
		for uv in esquinas:
			if uv.x > 1.5:
				ilustradas += 1
				verificar(suyo.has_point(uv - Vector2(2, 0)), "%s: %s se sale de su dibujo" % [pieza, uv])
		verificar(ilustradas >= 4, "%s lleva dibujo" % pieza)


func prueba_hay_carteles_en_todas_las_ciudades() -> void:
	for datos in _ciudades():
		var vista := VistaMapa.new()
		vista.dibujar(MapaSim.desde_datos(datos), datos)
		var cuantos := 0
		for nodo in vista.casas.get_children():
			if nodo is MultiMeshInstance3D and str(nodo.get_meta(&"pieza", "")).begins_with("afiche_"):
				cuantos += nodo.multimesh.instance_count
		verificar(cuantos >= 5, "%s: %d carteles" % [datos.nombre, cuantos])
		vista.free()


func prueba_solo_algunas_bardas_son_de_campana() -> void:
	var de_quien: Dictionary[String, int] = {}
	for datos in _ciudades():
		var vista := VistaMapa.new()
		vista.dibujar(MapaSim.desde_datos(datos), datos)
		var pintadas := 0
		var largas := 0
		for zona in MapaSim.desde_datos(datos).rectangulos(MapaSim.Celda.MURO_ALTO):
			largas += int(mini(zona.size.x, zona.size.y) == 1 and maxi(zona.size.x, zona.size.y) >= VistaMapa.LARGO_BARDA)
		for celda in vista._rompibles:
			var pieza: String = vista._rompibles[celda][0]
			if pieza.begins_with("barda_campana_") and pieza.ends_with("_1"):
				pintadas += 1
				de_quien[pieza] = 1
		verificar(pintadas <= ceili(largas * 0.4) + 1, "%s: %d de %d" % [datos.nombre, pintadas, largas])
		if vista._imagen.get_width() > 500:
			verificar(pintadas >= 5, "%s: se topa uno con ellas: %d" % [datos.nombre, pintadas])
		print("	%s: %d de %d" % [datos.nombre, pintadas, largas])
		vista.free()
	verificar_igual(de_quien.size(), VistaMapa.CAMPANAS, "los tres candidatos")


func prueba_las_bardas_llevan_su_anuncio_en_orden_y_se_rompen_por_metros() -> void:
	var datos: DatosMapa = load("res://datos/mapas/villa_salitre.tres")
	var mapa := MapaSim.desde_datos(datos)
	var vista := VistaMapa.new()
	vista.dibujar(mapa, datos)
	var marcas: Dictionary[int, int] = {}
	var primeras: Array[Vector2i] = []
	for celda in vista._rompibles:
		var pieza: String = vista._rompibles[celda][0]
		if not pieza.begins_with("barda_chusco_") or not pieza.ends_with("_1"):
			continue
		primeras.append(celda)
		var marca := pieza.trim_suffix("_1")
		marcas[marca.get_slice("_", 2).to_int()] = 1
		var sitio: Transform3D = vista._rompibles[celda][1]
		for tramo in VistaMapa.LARGO_BARDA:
			# El anuncio avanza hacia el +X de la pieza: así se lee de corrido.
			var lugar := sitio * Vector3(tramo, 0, 0)
			var copia: Array = vista._rompibles.get(Vector2i(floori(lugar.x), floori(lugar.z)), [""])
			verificar_igual(copia[0], "%s_%d" % [marca, tramo + 1], "tramo %d de la barda en %s" % [tramo + 1, celda])
	verificar(marcas.size() >= 10, "hay muchas marcas en las bardas: %d" % marcas.size())
	var sim := Simulacion.new(mapa)
	var antes := vista._rompibles.size()
	sim.destrozos.golpear(sim, Vector2(primeras[0]) + Vector2(0.5, 0.5), 5000.0, 0.3, Vector2(primeras[0]) - Vector2(5, 5))
	sim.avanzar()
	vista.destrozos.actualizar(sim, false)
	verificar(not vista._rompibles.has(primeras[0]), "el pedazo golpeado se cae")
	verificar(sim.destrozos.rotas.size() < VistaMapa.LARGO_BARDA, "no se cae toda la barda")
	verificar_igual(vista._rompibles.size(), antes - sim.destrozos.rotas.size(), "y los demás pedazos siguen en pie")
	vista.free()


func prueba_grupos_mixtos_cruzan_cada_ciudad_sin_atorarse() -> void:
	# Se cargan aquí: hacerlo dentro de un hilo bloquea a Godot.
	var tipos: Array[DatosUnidad] = []
	for tipo in TIPOS:
		tipos.append(load("res://datos/unidades/%s.tres" % tipo))
	for datos in _ciudades():
		var viajes: Array[Dictionary] = []
		viajes.resize(VIAJES)
		var tarea := WorkerThreadPool.add_group_task(func(i: int) -> void:
			viajes[i] = _viajar(datos, tipos, i + 1), VIAJES)
		WorkerThreadPool.wait_for_group_task_completion(tarea)
		var largo := 0.0
		for viaje in viajes:
			verificar_igual(viaje.faltan, 0, "%s: de %s a %s llegan todos" % [datos.nombre, viaje.desde, viaje.hasta])
			largo = maxf(largo, viaje.segundos)
		print("         %s: %d viajes de 24 unidades, el más largo de %.0f s" % [datos.nombre, VIAJES, largo])


func _viajar(datos: DatosMapa, tipos: Array[DatosUnidad], semilla: int) -> Dictionary:
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	var mapa := MapaSim.desde_datos(datos)
	var sim := Simulacion.new(mapa, semilla)
	var extremos: Array[Vector2i] = []
	while extremos.size() < 2:
		var celda := Vector2i(azar.randi() % mapa.ancho, azar.randi() % mapa.alto)
		if mapa.es_transitable(celda) and (extremos.is_empty() or Vector2(extremos[0]).distance_to(celda) > 60.0):
			extremos.append(celda)
	var ids: PackedInt32Array = []
	for i in 24:
		var nueva := sim.crear_unidad(tipos[i % tipos.size()], 0, Vector2(extremos[0]) + Vector2(0.5, 0.5))
		if nueva:
			ids.append(nueva.id)
	var meta := Vector2(extremos[1]) + Vector2(0.5, 0.5)
	sim.ordenar(Orden.mover(0, ids, meta))
	sim.avanzar()
	# Dos minutos en un mapa de 128 m, y en proporción en los más grandes.
	while sim.tick < maxi(mapa.ancho, 128) * 120 / 128 * Simulacion.TICKS_POR_SEGUNDO \
			and sim.unidades.any(func(unidad: Unidad) -> bool: return unidad.tarea != null):
		sim.avanzar()
	var faltan := 24 - ids.size()
	for unidad in sim.unidades:
		faltan += int(unidad.tarea != null or unidad.posicion.distance_to(meta) > 22.0)
	return {faltan = faltan, segundos = sim.tick / float(Simulacion.TICKS_POR_SEGUNDO), desde = extremos[0], hasta = extremos[1]}


## Con el juego de verdad, para que facciones, soldados y puntos sean los suyos.
func prueba_en_cada_ciudad_las_partidas_terminan() -> void:
	for datos in _ciudades():
		if datos.resource_path == VARN:
			continue # Ya la juega prueba_partida.
		var juego: Node3D = load("res://principal.tscn").instantiate()
		juego.datos_mapa = datos
		arbol.root.add_child(juego)
		verificar_igual(juego.simulacion.edificios.size(), 2, "%s: caben los dos Puestos" % datos.nombre)
		var soldados: Array[Array] = []
		for unidad: Unidad in juego.simulacion.unidades:
			soldados.append([unidad.datos, unidad.bando, unidad.posicion])
		var facciones: Array[DatosFaccion] = juego.facciones.duplicate()
		juego.free()
		var finales: Array[Dictionary] = []
		finales.resize(PARTIDAS)
		var tarea := WorkerThreadPool.add_group_task(func(i: int) -> void:
			finales[i] = _jugar(datos, facciones, soldados, i + 1), PARTIDAS)
		WorkerThreadPool.wait_for_group_task_completion(tarea)
		var largo := 0
		var gana: PackedInt32Array = [0, 0]
		for final in finales:
			verificar(final.ganador != -9, "%s: la partida termina" % datos.nombre)
			if final.ganador >= 0:
				gana[final.ganador] += 1
			largo = maxi(largo, final.tick)
		print("         %s: %d partidas, %d y %d; la más larga, %.1f min"
			% [datos.nombre, PARTIDAS, gana[0], gana[1], largo / 1200.0])


func _jugar(datos: DatosMapa, facciones: Array[DatosFaccion], soldados: Array[Array], semilla: int) -> Dictionary:
	var mapa := MapaSim.desde_datos(datos)
	var sim := Simulacion.new(mapa, semilla)
	sim.crear_edificio(facciones[0].puesto, 0, mapa.puesto_jugador)
	sim.crear_edificio(facciones[1].puesto, 1, mapa.puesto_enemigo)
	for lugar in datos.puntos_suministro:
		var punto := PuntoSuministro.new()
		punto.lugar = lugar
		sim.economia.puntos.append(punto)
	sim.construibles = [facciones[0].edificios, facciones[1].edificios]
	for bando in 2:
		sim.economia.empezar_con(bando, facciones[bando].suministros_iniciales)
	for soldado in soldados:
		sim.crear_unidad(soldado[0], soldado[1], soldado[2])
	var mandos: Array[Comandante] = []
	for bando in 2:
		mandos.append(Comandante.new(bando, mapa, semilla + 100 * (bando + 1), facciones[bando]))
	while sim.desenlace.is_empty() and sim.tick < TICKS_MAXIMOS:
		for mando in mandos:
			mando.avanzar(sim)
		sim.avanzar()
	return {ganador = sim.desenlace.get("ganador", -9), tick = sim.tick}


func prueba_se_elige_ciudad_se_juega_ahi_y_se_puede_cambiar() -> void:
	var ruta := Guardado.ruta
	Guardado.ruta = "user://prueba_ciudades.guardado"
	if Guardado.existe():
		DirAccess.remove_absolute(Guardado.ruta)
	var inicio := _abrir_inicio()
	verificar(not inicio._continuar.visible, "sin partida guardada no ofrece seguirla")
	verificar_igual(inicio._lista.get_child_count(), inicio.ciudades.size() + 1, "un renglón por ciudad y el del mapa nuevo")
	verificar(inicio._portada.visible and not inicio._nueva.visible, "primero, la portada")
	inicio._portada.get_node("Nueva").pressed.emit()
	verificar(inicio._nueva.visible and not inicio._portada.visible, "de ahí se pasa a elegir")
	inicio._lista.get_node("puerto_coral").pressed.emit()
	verificar_igual(inicio._nombre.text, "Puerto Coral", "se enseña la que se señaló")
	inicio._jugar.pressed.emit()
	await esperar_cuadros(4)
	var juego := arbol.current_scene
	verificar_igual(juego.datos_mapa.nombre, "Puerto Coral", "se juega en la elegida")
	juego.guardar_partida()
	arbol.reload_current_scene()
	await esperar_cuadros(4)
	verificar_igual(arbol.current_scene.datos_mapa.nombre, "Puerto Coral", "otra partida sigue en la misma ciudad")
	arbol.current_scene.get_node("Interfaz/Final/Columna/Botones/Ciudad").pressed.emit()
	await esperar_cuadros(4)
	inicio = arbol.current_scene
	verificar(inicio.name == &"Inicio" and inicio._nueva.visible, "Otra ciudad regresa a elegir")
	# La guardada manda sobre lo último que se eligió.
	Principal.ciudad = load(VARN)
	var continuar: Button = inicio._continuar
	verificar(continuar.visible, "ahora sí ofrece seguir la guardada")
	continuar.pressed.emit()
	await esperar_cuadros(4)
	verificar_igual(arbol.current_scene.datos_mapa.nombre, "Puerto Coral", "y la abre en su ciudad")
	verificar(arbol.current_scene.pausado, "en pausa")
	arbol.current_scene.free()
	# Una guardada que no sirve se avisa sin salir de ahí.
	var dañada := FileAccess.open(Guardado.ruta, FileAccess.WRITE)
	dañada.store_string("no es una partida")
	dañada.close()
	inicio = _abrir_inicio()
	inicio._continuar.pressed.emit()
	await esperar_cuadros(3)
	verificar_igual(arbol.current_scene, inicio, "sigue en la pantalla de inicio")
	verificar(inicio._aviso_portada.text != "", "y dice qué pasó")
	inicio.free()
	Principal.ciudad = null
	DirAccess.remove_absolute(Guardado.ruta)
	Guardado.ruta = ruta


func _abrir_inicio() -> Control:
	var inicio: Control = load("res://inicio.tscn").instantiate()
	arbol.root.add_child(inicio)
	arbol.current_scene = inicio
	return inicio
