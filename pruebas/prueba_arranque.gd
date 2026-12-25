extends Caso


func prueba_el_juego_abre_y_dibuja_el_mapa() -> void:
	var juego: Node3D = load("res://principal.tscn").instantiate()
	arbol.root.add_child(juego)
	await esperar_cuadros(5)
	var camara: CamaraRts = juego.get_node("Camara")
	verificar_igual(camara.foco(), Vector2(juego.mapa.inicio_jugador), "la cámara empieza en la base")
	verificar(juego.get_node("VistaMapa").get_child_count() >= 8, "se dibujan todas las piezas del mapa")
	juego.free()


func prueba_f3_oculta_y_muestra_el_panel() -> void:
	var juego: Node3D = load("res://principal.tscn").instantiate()
	arbol.root.add_child(juego)
	await esperar_cuadros(1)
	var panel: Control = juego.get_node("Interfaz/Panel")
	for esperado: bool in [false, true]:
		var evento := InputEventKey.new()
		evento.physical_keycode = KEY_F3
		evento.pressed = true
		Input.parse_input_event(evento)
		await esperar_cuadros(2)
		verificar_igual(panel.visible, esperado, "visible tras F3")
	juego.free()
