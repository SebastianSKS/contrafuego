extends Caso
## Pausa, opciones, partidas guardadas, bando y dificultad.

const Principal := preload("res://principal.gd")
const LITORAL := preload("res://datos/facciones/guardia_litoral.tres")
const INTERIOR := preload("res://datos/facciones/mando_interior.tres")

var _juego: Node3D
var _menu: MenuPausa


func _abrir() -> void:
	_juego = load("res://principal.tscn").instantiate()
	Ritmo.valor = 1.0
	arbol.root.add_child(_juego)
	arbol.current_scene = _juego
	_juego.get_node("Camara").bordes_activos = false
	_menu = _juego.get_node("Interfaz/Menu")


func _cerrar() -> void:
	arbol.current_scene.free()
	Principal.lado = 0
	Principal.dificultad = load("res://datos/dificultades/normal.tres")
	Principal.ciudad = null
	for partida in Guardado.lista():
		Guardado.borrar(partida.ruta)


func _tecla(cual: Key) -> void:
	for abajo: bool in [true, false]:
		var evento := InputEventKey.new()
		evento.physical_keycode = cual
		evento.pressed = abajo
		arbol.root.push_input(evento)


func _boton(en: Node, texto: String) -> Button:
	for boton: Button in en.find_children("*", "Button", true, false):
		if boton.text.to_lower().begins_with(texto.to_lower()) and boton.is_visible_in_tree():
			return boton
	verificar(false, "falta el botón %s" % texto)
	return Button.new()


func prueba_esc_abre_la_pausa_y_regresa_como_estaba() -> void:
	_abrir()
	_juego.seleccion.elegir([1])
	_tecla(KEY_A)
	_tecla(KEY_ESCAPE)
	verificar(not _menu.visible and _juego._control.modo() == &"", "con una orden a medias, Esc solo la cancela")
	_tecla(KEY_ESCAPE)
	verificar(_menu.visible and _juego.pausado, "sin nada que cancelar, abre el menú")
	var tick: int = _juego.simulacion.tick
	_juego._process(0.5)
	verificar_igual(_juego.simulacion.tick, tick, "el juego se detiene")
	_tecla(KEY_SPACE)
	_tecla(KEY_S)
	_tecla(KEY_F5)
	verificar(_juego.pausado and not Guardado.existe(), "las teclas del juego no pasan")
	_tecla(KEY_ESCAPE)
	verificar(not _menu.visible and not _juego.pausado, "Esc lo cierra y el juego sigue")
	_tecla(KEY_SPACE)
	_boton(_juego.get_node("Interfaz/PanelEconomia"), "Menú").pressed.emit()
	verificar(_menu.visible, "también con su botón")
	_boton(_menu, "Opciones").pressed.emit()
	verificar(_menu.opciones.visible, "abre las opciones")
	_tecla(KEY_ESCAPE)
	verificar(_menu.visible and not _menu.opciones.visible, "Esc regresa un paso")
	_boton(_menu, "Continuar").pressed.emit()
	verificar(_juego.pausado, "si ya estaba en pausa, sigue en pausa")
	_cerrar()


func prueba_lo_que_pierde_la_partida_se_pregunta() -> void:
	_abrir()
	_tecla(KEY_ESCAPE)
	var primera := _juego.get_instance_id()
	var boton := _boton(_menu, "Empezar de nuevo")
	boton.pressed.emit()
	await esperar_cuadros(3)
	verificar_igual(arbol.current_scene.get_instance_id(), primera, "el primer clic solo pregunta")
	verificar("¿Seguro?" in boton.text, "y lo dice")
	boton.mouse_exited.emit()
	verificar_igual(boton.text, "Empezar de nuevo", "al quitar el ratón se arrepiente")
	boton.pressed.emit()
	boton.pressed.emit()
	await esperar_cuadros(4)
	verificar(arbol.current_scene.get_instance_id() != primera, "el segundo sí empieza otra")
	_cerrar()


func prueba_varias_partidas_guardadas() -> void:
	_abrir()
	for i in 60:
		_juego.simulacion.avanzar()
	_tecla(KEY_ESCAPE)
	_boton(_menu, "Guardar partida").pressed.emit()
	verificar("Paso de Varn" in _menu.partidas._nombre.text, "propone un nombre: %s" % _menu.partidas._nombre.text)
	_menu.partidas._nombre.text = "Antes del puente"
	_boton(_menu, "Guardar como nueva").pressed.emit()
	var huella: int = _juego.simulacion.huella()
	for i in 60:
		_juego.simulacion.avanzar()
	_menu.partidas._nombre.text = "Otra"
	_boton(_menu, "Guardar como nueva").pressed.emit()
	_juego.guardar_partida()
	var lista := Guardado.lista()
	verificar_igual(lista.size(), 3, "dos con nombre y la rápida")
	var nombres := lista.map(PanelPartidas.nombre_de)
	verificar("Antes del puente" in nombres and "Otra" in nombres and "Guardado rápido" in nombres, "cada una con el suyo: %s" % [nombres])
	var primera: Dictionary = lista[nombres.find("Antes del puente")]
	verificar_igual([primera.ficha.ciudad, primera.ficha.tick, primera.ficha.bando, primera.ficha.dificultad],
		["Paso de Varn", 60, LITORAL.nombre, "Normal"], "y su ficha")
	# Guardar encima pide confirmar y no crea otra.
	_menu.partidas._nombre.text = "Otra vez"
	var reemplazar := _boton(_menu, "Reemplazar")
	reemplazar.pressed.emit()
	verificar(not "Otra vez" in Guardado.lista().map(PanelPartidas.nombre_de), "el primer clic no reemplaza")
	reemplazar.pressed.emit()
	verificar_igual(Guardado.lista().size(), 3, "reemplaza, no agrega")
	verificar("Otra vez" in Guardado.lista().map(PanelPartidas.nombre_de), "con el nombre nuevo")
	verificar("guardada" in _menu.partidas._aviso.text, "y avisa: %s" % _menu.partidas._aviso.text)
	# La de arriba era la segunda: la primera sigue igual.
	_menu.cargar.emit(primera.ruta)
	await esperar_cuadros(4)
	_juego = arbol.current_scene
	verificar_igual(_juego.simulacion.huella(), huella, "se abre donde iba")
	verificar(_juego.pausado, "en pausa")
	# Una rota se lista, avisa al abrirla y se puede borrar.
	var rota := Guardado.ruta_nueva()
	FileAccess.open(rota, FileAccess.WRITE).store_string("no es una partida")
	verificar_igual(Guardado.lista().size(), 4, "una rota no estorba a las demás")
	_menu = _juego.get_node("Interfaz/Menu")
	_juego.abrir_menu()
	_boton(_menu, "Cargar partida").pressed.emit()
	_menu.cargar.emit(rota)
	verificar("no es una partida" in _menu.partidas._aviso.text, "dice qué le pasa")
	var borrar := _boton(_menu, "Borrar")
	borrar.pressed.emit()
	verificar_igual(Guardado.lista().size(), 4, "borrar también pregunta")
	borrar.pressed.emit()
	verificar_igual(Guardado.lista().size(), 3, "y luego borra una sola")
	_cerrar()


func prueba_las_teclas_se_cambian_y_se_recuerdan() -> void:
	_abrir()
	_juego.seleccion.elegir([1])
	_juego._process(0.0)
	_tecla(KEY_ESCAPE)
	_boton(_menu, "Opciones").pressed.emit()
	var opciones := _menu.opciones
	opciones._teclas[&"orden_avanzar"].pressed.emit()
	verificar_igual(opciones.esperando, &"orden_avanzar", "espera la tecla")
	_tecla(KEY_3)
	verificar_igual(Acciones.tecla(&"orden_avanzar"), KEY_A, "los números no: son de los grupos")
	_tecla(KEY_H)
	verificar_igual([Acciones.tecla(&"orden_avanzar"), Acciones.tecla(&"orden_mantener")], [KEY_H, KEY_A], "si estaba ocupada, se intercambian")
	verificar("Mantener" in opciones._aviso.text, "y se dice: %s" % opciones._aviso.text)
	opciones._teclas[&"orden_alto"].pressed.emit()
	_tecla(KEY_ESCAPE)
	verificar(Acciones.tecla(&"orden_alto") == KEY_S and opciones.visible, "Esc la deja igual y no cierra")
	_tecla(KEY_ESCAPE)
	_tecla(KEY_ESCAPE)
	verificar_igual(_juego.get_node("Interfaz/PanelSeleccion")._avanzar.tecla, "H", "los botones lo enseñan")
	verificar("atacando: H y clic" in _juego.get_node("Interfaz/Panel")._controles, "y la lista de controles")
	_tecla(KEY_H)
	verificar_igual(_juego._control.modo(), &"orden_avanzar", "la tecla nueva funciona")
	_tecla(KEY_ESCAPE)
	_tecla(KEY_A)
	_juego._process(0.06)
	verificar(_juego.simulacion.unidad(1).mantener and _juego._control.modo() == &"", "y la vieja ya hace lo otro")
	# Como si se abriera otra vez el juego.
	_olvidar_teclas()
	Acciones.registrar()
	verificar_igual(Acciones.tecla(&"orden_avanzar"), KEY_H, "se recuerda")
	# Un archivo con dos acciones en la misma tecla no deja al juego sin una.
	Ajustes.poner("teclas", "orden_alto", int(KEY_H))
	_olvidar_teclas()
	Acciones.registrar()
	verificar_igual([Acciones.tecla(&"orden_avanzar"), Acciones.tecla(&"orden_alto")], [KEY_A, KEY_S], "repetidas: usa las originales")
	Acciones.restablecer()
	verificar_igual(Ajustes.leer("teclas", "orden_avanzar", 0), 0, "restablecer olvida los cambios")
	_cerrar()


func _olvidar_teclas() -> void:
	Acciones._cambiadas.clear()
	for accion in Acciones.TECLAS:
		InputMap.erase_action(accion)


func prueba_toda_tecla_sale_en_las_opciones_y_ninguna_se_repite() -> void:
	var usadas: Dictionary[Key, bool] = {}
	for accion in Acciones.TECLAS:
		verificar(accion == &"cancelar" or Acciones.nombre(accion) != "", "%s tiene nombre" % accion)
		verificar(not usadas.has(Acciones.TECLAS[accion]), "%s: tecla propia" % accion)
		usadas[Acciones.TECLAS[accion]] = true
	verificar(not "{" in Acciones.con_teclas(load("res://interfaz/panel_prueba.gd").CONTROLES), "la lista no deja huecos")


func prueba_el_volumen_por_partes_y_la_camara() -> void:
	_abrir()
	var opciones := _menu.opciones
	var mundo: HSlider = opciones.find_child("Combate y ambiente", true, false)
	mundo.value = 0.5
	var bus := AudioServer.get_bus_index(Sonido.BUS_MUNDO)
	verificar(absf(AudioServer.get_bus_volume_linear(bus) - 0.5) < 0.01, "baja el combate")
	verificar_igual(AudioServer.get_bus_volume_linear(0), 1.0, "sin tocar lo demás")
	mundo.value = 0.0
	verificar(AudioServer.is_bus_mute(bus), "en cero, callado")
	verificar_igual(Ajustes.leer("sonido", "volumen_mundo", 1.0), 0.0, "se recuerda")
	mundo.value = 1.0
	(opciones.find_child("Mover la cámara con los bordes", true, false) as CheckButton).button_pressed = false
	verificar(not CamaraRts.con_bordes and not Ajustes.leer("camara", "bordes", true), "los bordes se apagan")
	(opciones.find_child("Rapidez de la cámara", true, false) as HSlider).value = 1.5
	verificar_igual(CamaraRts.rapidez, 1.5, "la cámara va más rápido")
	Ajustes.poner("camara", "rapidez", "roto")
	verificar_igual(Ajustes.leer("camara", "rapidez", 1.0), 1.0, "un ajuste roto no se usa")
	CamaraRts.con_bordes = true
	CamaraRts.rapidez = 1.0
	Ajustes.olvidar("camara")
	_cerrar()


func prueba_se_juega_con_el_otro_bando_y_se_guarda() -> void:
	var inicio: Control = load("res://inicio.tscn").instantiate()
	arbol.root.add_child(inicio)
	arbol.current_scene = inicio
	_boton(inicio, "Nueva partida").pressed.emit()
	_boton(inicio, INTERIOR.nombre).pressed.emit()
	_boton(inicio, "Difícil").pressed.emit()
	verificar_igual(inicio._del_bando.text, INTERIOR.descripcion, "se lee en qué se distingue")
	inicio.jugar(load("res://datos/mapas/paso_de_varn.tres"))
	await esperar_cuadros(4)
	_juego = arbol.current_scene
	var sim: Simulacion = _juego.simulacion
	verificar_igual([sim.nucleo(0).datos, sim.nucleo(1).datos], [INTERIOR.puesto, LITORAL.puesto], "cada base es de quien toca")
	verificar_igual(sim.construibles[0], INTERIOR.edificios, "y construye lo suyo")
	verificar_igual(_juego.comandante.dificultad.nombre, "Difícil", "el rival, difícil")
	_juego._process(0.06)
	_juego.guardar_partida()
	var huella: int = sim.huella()
	# Aunque después se elija otra cosa, la partida guardada manda.
	Principal.lado = 0
	Principal.dificultad = load("res://datos/dificultades/facil.tres")
	_juego.cargar_partida()
	await esperar_cuadros(4)
	_juego = arbol.current_scene
	verificar_igual(_juego.facciones[0], INTERIOR, "sigue con su bando")
	verificar_igual(_juego.comandante.dificultad.nombre, "Difícil", "y su dificultad")
	verificar_igual(_juego.simulacion.huella(), huella, "donde iba")
	arbol.reload_current_scene()
	await esperar_cuadros(4)
	verificar_igual([arbol.current_scene.facciones[0], arbol.current_scene.comandante.dificultad.nombre], [INTERIOR, "Difícil"], "jugar otra vez, igual")
	arbol.current_scene.free()
	inicio = load("res://inicio.tscn").instantiate()
	arbol.root.add_child(inicio)
	arbol.current_scene = inicio
	_boton(inicio, "Nueva partida").pressed.emit()
	verificar(_boton(inicio, INTERIOR.nombre).button_pressed and _boton(inicio, "Difícil").button_pressed, "el inicio recuerda la última elección")
	Ajustes.olvidar("partida")
	_cerrar()


func prueba_la_dificultad_cambia_como_decide_no_lo_que_cobra() -> void:
	var mapa := MapaSim.desde_datos(load("res://datos/mapas/paso_de_varn.tres"))
	var normal: DatosDificultad = load("res://datos/dificultades/normal.tres")
	var de_fabrica := DatosDificultad.new()
	for propiedad in ["segundos_entre_decisiones", "segundos_primer_asalto", "segundos_de_descanso", "segundos_de_aviso",
			"segundos_de_respiro", "salva", "tropas_primer_asalto",
			"tropas_para_asaltar", "tropas_maximas", "equipos_de_captura", "puntos_que_busca",
			"tropas_para_puntos_lejanos", "por_ciento_en_casas", "por_ciento_de_guardia"]:
		verificar_igual(normal.get(propiedad), de_fabrica.get(propiedad), "Normal es la de siempre: %s" % propiedad)
	var facil: DatosDificultad = load("res://datos/dificultades/facil.tres")
	verificar(Comandante.new(1, mapa, 1, INTERIOR, facil)._proximo_asalto > Comandante.new(1, mapa, 1, INTERIOR, normal)._proximo_asalto,
		"en Fácil el primer asalto llega después")
	var mas := 0
	for semilla in 3:
		var sim := Simulacion.new(MapaSim.desde_datos(load("res://datos/mapas/paso_de_varn.tres")), semilla)
		sim.crear_edificio(LITORAL.puesto, 0, sim.mapa.puesto_jugador)
		sim.crear_edificio(INTERIOR.puesto, 1, sim.mapa.puesto_enemigo)
		sim.construibles = [LITORAL.edificios, INTERIOR.edificios]
		for lugar: Vector2 in load("res://datos/mapas/paso_de_varn.tres").puntos_suministro:
			var punto := PuntoSuministro.new()
			punto.lugar = lugar
			sim.economia.puntos.append(punto)
		var comandante := Comandante.new(1, sim.mapa, semilla, INTERIOR, facil)
		for i in 180 * Simulacion.TICKS_POR_SEGUNDO:
			comandante.avanzar(sim)
			sim.avanzar()
			mas = maxi(mas, sim.economia.puntos_de(1))
	verificar_igual(mas, 1, "en Fácil se queda con un punto")
