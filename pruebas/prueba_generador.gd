extends Caso
## Mapas generados: siempre salen, siempre son justos y se pueden elegir, jugar y guardar.
## Lo demás que toda ciudad cumple lo revisa prueba_ciudades.gd con dos de ellos.

const Principal := preload("res://principal.gd")
const MAPAS := 80
const PUESTO := preload("res://datos/edificios/puesto_de_mando.tres")


func prueba_todos_salen_son_justos_y_distintos() -> void:
	var fallas: Array[String] = []
	fallas.resize(MAPAS)
	var filas: Array[int] = []
	filas.resize(MAPAS)
	var rios: Array[bool] = []
	rios.resize(MAPAS)
	var grupo := WorkerThreadPool.add_group_task(func(i: int) -> void:
		var datos := GeneradorMapas.crear(i * 7919 % GeneradorMapas.NUMERO_MAXIMO + 1)
		fallas[i] = _revisar_mapa(datos)
		if datos:
			filas[i] = hash(datos.filas)
			rios[i] = "~" in "".join(datos.filas), MAPAS)
	WorkerThreadPool.wait_for_group_task_completion(grupo)
	var unicos := {}
	for i in MAPAS:
		verificar(fallas[i].is_empty(), "mapa %d: %s" % [i, fallas[i]])
		unicos[filas[i]] = true
	verificar_igual(unicos.size(), MAPAS, "ninguno se repite")
	verificar(rios.count(true) > MAPAS / 3 and rios.count(false) > MAPAS / 8, "unos con río y otros sin él: %d" % rios.count(true))


## Lo que tenga de malo, o vacío.
func _revisar_mapa(datos: DatosMapa) -> String:
	if datos == null:
		return "no salió"
	var mapa := MapaSim.desde_datos(datos)
	if mapa == null:
		return "no es válido"
	var esquina := Vector2i(mapa.ancho - 1, mapa.alto - 1)
	for y in mapa.alto:
		for x in mapa.ancho:
			if mapa.tipo(Vector2i(x, y)) != mapa.tipo(esquina - Vector2i(x, y)):
				return "no es igual para los dos en %d, %d" % [x, y]
	var sim := Simulacion.new(mapa)
	if sim.casas.size() < 24:
		return "solo tiene %d casas" % sim.casas.size()
	var con_rio := "~" in "".join(datos.filas)
	if sim.puentes.size() != (5 if con_rio else 0):
		return "tiene %d puentes" % sim.puentes.size()
	if sim.crear_edificio(PUESTO, 0, datos.puesto_jugador) == null or sim.crear_edificio(PUESTO, 1, datos.puesto_enemigo) == null:
		return "no caben los Puestos"
	return ""


func prueba_el_mismo_numero_da_el_mismo_mapa() -> void:
	var uno := GeneradorMapas.crear(4321)
	var otro := GeneradorMapas.crear(4321)
	verificar_igual(EstadoPartida.campos(uno), EstadoPartida.campos(otro), "idénticos")
	verificar_igual(uno.numero, 4321, "y recuerda su número")


func prueba_se_pide_se_juega_se_guarda_y_se_sigue() -> void:
	var ruta := Guardado.ruta
	Guardado.ruta = "user://prueba_generador.guardado"
	var inicio: Control = load("res://inicio.tscn").instantiate()
	arbol.root.add_child(inicio)
	arbol.current_scene = inicio
	inicio._portada.get_node("Nueva").pressed.emit()
	verificar(not inicio._jugar.disabled, "con una ciudad ya hecha se juega enseguida")
	inicio._lista.get_node("generado").pressed.emit()
	var boton: Button = inicio._jugar
	verificar(boton.disabled, "mientras se traza no se puede jugar")
	await _esperar_mapa(inicio)
	var primero: DatosMapa = inicio.generado
	verificar(primero != null and not boton.disabled, "llega solo")
	inicio._del_generado.get_node("Otro").pressed.emit()
	await _esperar_mapa(inicio)
	verificar(inicio.generado != null and inicio.generado.numero != primero.numero, "Otro mapa da otro")
	inicio._numero.text = "hola"
	inicio._numero.text_submitted.emit("hola")
	verificar("Escribe un número" in inicio._aviso.text, "lo que no es número se avisa")
	inicio._numero.text = "777"
	inicio._numero.text_submitted.emit("777")
	await _esperar_mapa(inicio)
	verificar_igual(inicio.generado.numero, 777, "se puede pedir por número")
	var caben := inicio._nueva.get_combined_minimum_size() as Vector2
	verificar(caben.x <= 1600 and caben.y <= 900, "todo cabe en la pantalla: %s" % caben)
	boton.pressed.emit()
	await esperar_cuadros(4)
	var juego := arbol.current_scene
	verificar_igual(juego.datos_mapa.numero, 777, "se juega en él")
	for i in 100:
		juego.simulacion.avanzar()
	juego.guardar_partida()
	var huella: int = juego.simulacion.huella()
	var nombre: String = juego.datos_mapa.nombre
	# Aunque lo último elegido sea otro, la partida abre el suyo.
	Principal.ciudad = null
	juego.cargar_partida()
	await esperar_cuadros(4)
	juego = arbol.current_scene
	verificar_igual(juego.datos_mapa.nombre, nombre, "la partida abre en su mapa")
	verificar_igual(juego.simulacion.huella(), huella, "y donde iba")
	juego.free()
	Principal.ciudad = null
	DirAccess.remove_absolute(Guardado.ruta)
	Guardado.ruta = ruta


func _esperar_mapa(inicio: Control) -> void:
	for i in 2000:
		if inicio._trazando == -1:
			return
		await esperar_cuadros(1)


func prueba_un_mapa_guardado_que_no_sirve_se_rechaza() -> void:
	verificar(EstadoPartida.restaurar_mapa({}) == null, "vacío")
	verificar(EstadoPartida.restaurar_mapa("user://otro.tres") == null, "de fuera del juego")
	verificar(EstadoPartida.restaurar_mapa(7) == null, "que no es un mapa")
	var datos := EstadoPartida.campos(GeneradorMapas.crear(5))
	datos.filas = PackedStringArray(["...", ".?."])
	verificar(EstadoPartida.restaurar_mapa(datos) == null, "con símbolos que no existen")
