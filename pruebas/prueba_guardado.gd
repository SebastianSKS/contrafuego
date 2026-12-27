extends Caso
## Guardar y cargar: la partida sigue exactamente igual.

const MAPA := preload("res://datos/mapas/paso_de_varn.tres")
const FACCION := preload("res://datos/facciones/guardia_litoral.tres")
const PUESTO := preload("res://datos/edificios/puesto_de_mando.tres")
const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const ARCHIVO := "user://prueba.guardado"
## Guardada por la primera versión del formato. No se vuelve a generar: comprueba
## que las partidas viejas se siguen abriendo.
const DE_LA_VERSION_1 := "res://pruebas/partidas/version_1.guardado"
const DE_LA_VERSION_2 := "res://pruebas/partidas/version_2.guardado"

var _antes: String


func _usar_archivo_de_prueba() -> void:
	_antes = Guardado.ruta
	Guardado.ruta = ARCHIVO
	_borrar()


func _borrar() -> void:
	if FileAccess.file_exists(ARCHIVO):
		DirAccess.remove_absolute(ARCHIVO)


func _soltar_archivo() -> void:
	_borrar()
	Guardado.ruta = _antes


func _partida(semilla: int) -> Array:
	var mapa := MapaSim.desde_datos(MAPA)
	var sim := Simulacion.new(mapa, semilla)
	sim.crear_edificio(PUESTO, 0, mapa.puesto_jugador)
	sim.crear_edificio(PUESTO, 1, mapa.puesto_enemigo)
	sim.construibles = [FACCION.edificios, FACCION.edificios]
	sim.economia.convoyes.activos = true
	for lugar in MAPA.puntos_suministro:
		var punto := PuntoSuministro.new()
		punto.lugar = lugar
		sim.economia.puntos.append(punto)
	for i in 4:
		sim.crear_unidad(FUSILERO, 0, Vector2(mapa.inicio_jugador) + Vector2(i, 0) * 2.0)
		sim.crear_unidad(FUSILERO, 1, Vector2(mapa.inicio_enemigo) - Vector2(i, 0) * 2.0)
	return [sim, Comandante.new(0, mapa, semilla + 1), Comandante.new(1, mapa, semilla + 2)]


func _jugar(partida: Array, ticks: int) -> void:
	for i in ticks:
		partida[1].avanzar(partida[0])
		partida[2].avanzar(partida[0])
		partida[0].avanzar()


## Pasa por los bytes del archivo, como al guardar de verdad.
func _copiar(partida: Array) -> Array:
	var datos: Dictionary = bytes_to_var(var_to_bytes({sim = EstadoPartida.guardar(partida[0]),
		uno = partida[1].estado(), dos = partida[2].estado()}))
	var mapa := MapaSim.desde_datos(MAPA)
	var sim := EstadoPartida.restaurar(datos.sim, mapa)
	sim.construibles = [FACCION.edificios, FACCION.edificios]
	var copia: Array = [sim, Comandante.new(0, mapa, 0), Comandante.new(1, mapa, 0)]
	copia[1].restaurar(datos.uno)
	copia[2].restaurar(datos.dos)
	return copia


func prueba_cargar_y_seguir_da_lo_mismo() -> void:
	# Al empezar, en plena economía y en combate, con edificios caídos.
	var momentos: PackedInt32Array = [1, 2003, 4777, 7201, 9511, 12007]
	var fallas: Array[String] = []
	fallas.resize(momentos.size())
	var grupo := WorkerThreadPool.add_group_task(func(k: int) -> void:
		var original := _partida(k + 1)
		_jugar(original, momentos[k])
		# Un edificio destruido y órdenes dadas en pausa, que aún no se aplican.
		var primero: Simulacion = original[0]
		for edificio in primero.edificios:
			if not edificio.datos.es_nucleo and edificio.vida > 0.0:
				edificio.vida = 0.0
				primero.eventos.append({tipo = Simulacion.Evento.DERRUMBE, id = edificio.id})
				primero._retirar_ruinas()
				break
		primero.ordenar(Orden.reclutar(0, -1, 0))
		var copia := _copiar(original)
		if copia[0].huella() != primero.huella():
			fallas[k] = "no es la misma al cargar"
			return
		_jugar(original, 1200)
		_jugar(copia, 1200)
		# Se compara todo lo guardado, no solo la huella.
		if EstadoPartida.guardar(copia[0]) != EstadoPartida.guardar(primero) \
				or copia[1].estado() != original[1].estado() or copia[2].estado() != original[2].estado():
			fallas[k] = "un minuto después ya no coincide", momentos.size())
	WorkerThreadPool.wait_for_group_task_completion(grupo)
	for k in momentos.size():
		verificar(fallas[k].is_empty(), "guardada en el tick %d: %s" % [momentos[k], fallas[k]])


func prueba_guardar_no_cambia_la_partida() -> void:
	var partida := _partida(3)
	_jugar(partida, 1500)
	var antes: int = partida[0].huella()
	var guardada := EstadoPartida.guardar(partida[0])
	verificar_igual(partida[0].huella(), antes, "guardar no toca nada")
	var copia := guardada.duplicate(true)
	_jugar(partida, 200)
	verificar(guardada == copia, "y lo guardado no cambia al seguir jugando")


func prueba_archivos_malos_no_rompen_nada() -> void:
	_usar_archivo_de_prueba()
	verificar("No hay" in Guardado.leer().get("problema", ""), "sin archivo")
	verificar_igual(Guardado.escribir({hola = 1}), OK, "se escribe")
	verificar_igual(Guardado.leer().get("datos"), {hola = 1}, "y se lee")
	verificar(not FileAccess.file_exists(ARCHIVO + ".tmp"), "sin dejar restos")
	var bueno := FileAccess.get_file_as_bytes(ARCHIVO)
	var roto := bueno.duplicate()
	roto[-1] ^= 0xFF
	var nuevo := bueno.duplicate()
	nuevo[Guardado.FIRMA.length()] = 99
	for caso: Array in [[roto, "dañada"], [bueno.slice(0, 20), "no es una partida"],
			[bueno.slice(0, bueno.size() - 4), "dañada"], [nuevo, "más nueva"],
			["un texto cualquiera, bastante más largo que la cabecera del archivo".to_utf8_buffer(), "no es una partida"]]:
		var archivo := FileAccess.open(ARCHIVO, FileAccess.WRITE)
		archivo.store_buffer(caso[0])
		archivo.close()
		verificar(caso[1] in Guardado.leer().get("problema", ""), "avisa: %s" % caso[1])
	_soltar_archivo()


func prueba_las_migraciones_van_en_orden() -> void:
	var pasos: Dictionary[int, Callable] = {
		1: func(d: Dictionary) -> Dictionary: return {lista = d.lista + ["a la 2"]},
		2: func(d: Dictionary) -> Dictionary: return {lista = d.lista + ["a la 3"]},
	}
	verificar_igual(Guardado.migrar({lista = []}, 1, 3, pasos).datos.lista, ["a la 2", "a la 3"], "de la 1 a la 3")
	verificar_igual(Guardado.migrar({lista = []}, 2, 3, pasos).datos.lista, ["a la 3"], "de la 2 a la 3")
	verificar(Guardado.migrar({}, 0, 3, pasos).has("problema"), "sin paso, avisa")


func prueba_no_carga_datos_de_fuera_del_juego() -> void:
	var partida := _partida(1)
	for mala: String in ["user://malo.tres", "res://principal.gd", "res://datos/no_existe.tres",
			"res://datos/edificios/cuartel.tres"]:
		var datos := EstadoPartida.guardar(partida[0])
		datos.unidades[0].datos = mala
		verificar(EstadoPartida.restaurar(datos, MapaSim.desde_datos(MAPA)) == null, "rechaza %s" % mala)


func prueba_se_abre_una_partida_de_la_version_1() -> void:
	_usar_archivo_de_prueba()
	DirAccess.copy_absolute(DE_LA_VERSION_1, ARCHIVO)
	var leida := Guardado.leer()
	verificar(leida.has("datos"), "se lee: %s" % leida.get("problema", ""))
	if leida.has("datos"):
		var mapa := MapaSim.desde_datos(load(leida.datos.mapa))
		var sim := EstadoPartida.restaurar(leida.datos.simulacion, mapa)
		verificar(sim != null and sim.tick > 3000 and sim.edificios.size() > 2, "trae su partida")
		# Entonces los dos bandos usaban los mismos datos.
		for suyo: Variant in sim.edificios + sim.unidades:
			var ruta: String = suyo.datos.resource_path
			verificar("_interior" in ruta if suyo.bando == 1 else not "_interior" in ruta,
				"bando %d con lo suyo: %s" % [suyo.bando, ruta])
			verificar(suyo.vida <= suyo.datos.vida, "sin vida de más")
		var comandante := Comandante.new(1, mapa, 0)
		comandante.restaurar(leida.datos.comandante)
		sim.construibles = [FACCION.edificios, FACCION.edificios]
		for i in 600:
			comandante.avanzar(sim)
			sim.avanzar()
		verificar(not sim.unidades.is_empty(), "y se puede seguir jugando")
	_soltar_archivo()


func prueba_se_abre_una_partida_de_la_version_2() -> void:
	_usar_archivo_de_prueba()
	DirAccess.copy_absolute(DE_LA_VERSION_2, ARCHIVO)
	var leida: Dictionary = load("res://principal.gd").leer_guardada()
	verificar(leida.has("datos"), "se lee: %s" % leida.get("problema", ""))
	if leida.has("datos"):
		verificar_igual(leida.datos.facciones.map(EstadoPartida.recurso), [FACCION, load("res://datos/facciones/mando_interior.tres")], "con los bandos de entonces")
		var comandante := Comandante.new(1, MapaSim.desde_datos(MAPA), 0)
		comandante.restaurar(leida.datos.comandante)
		verificar_igual(comandante.dificultad.nombre, "Normal", "y la dificultad de entonces")
		var ficha: Dictionary = Guardado.lista().filter(func(p: Dictionary) -> bool: return p.ruta == ARCHIVO)[0]
		verificar_igual(PanelPartidas.nombre_de(ficha), "Guardado rápido", "sin ficha también se lista")
	_soltar_archivo()
