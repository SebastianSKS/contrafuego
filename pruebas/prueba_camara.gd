extends Caso

const LIMITES := Rect2(0, 0, 128, 128)
const CENTRO := Vector2(64, 64)
const TOLERANCIA := 0.05

var _camara: CamaraRts


func _crear() -> void:
	Acciones.registrar()
	arbol.root.size = Vector2i(1600, 900)
	_camara = CamaraRts.new()
	_camara.bordes_activos = false
	arbol.root.add_child(_camara)
	_camara.preparar(LIMITES, CENTRO)
	# El tiempo lo llevan las pruebas, para no depender de la velocidad de la PC.
	_camara.set_process(false)


func _avanzar(segundos: float) -> void:
	for i in roundi(segundos * 60.0):
		_camara._process(1.0 / 60.0)


func _tecla(tecla: Key, pulsada: bool) -> void:
	var evento := InputEventKey.new()
	evento.physical_keycode = tecla
	evento.pressed = pulsada
	Input.parse_input_event(evento)
	Input.flush_buffered_events()


func _pantalla() -> Vector2:
	return arbol.root.get_visible_rect().size


func prueba_empieza_mirando_la_base() -> void:
	_crear()
	var visto := _camara.punto_en_suelo(_pantalla() / 2.0)
	verificar(visto.distance_to(CENTRO) < TOLERANCIA, "el centro de la pantalla ve %s" % visto)
	_camara.free()


func prueba_las_flechas_mueven_segun_el_giro() -> void:
	_crear()
	for cuartos in 4:
		for caso: Array in [[KEY_UP, Vector2(0, -1)], [KEY_DOWN, Vector2(0, 1)],
				[KEY_LEFT, Vector2(-1, 0)], [KEY_RIGHT, Vector2(1, 0)]]:
			_camara.preparar(LIMITES, CENTRO)
			var antes := _camara.foco()
			_tecla(caso[0], true)
			_avanzar(0.3)
			_tecla(caso[0], false)
			_avanzar(1.0)
			# Donde estaba el centro ahora debe verse hacia el lado contrario.
			var viejo := _camara.unproject_position(Vector3(antes.x, 0, antes.y)) - _pantalla() / 2.0
			var alineado := -viejo.normalized().dot(caso[1])
			verificar(viejo.length() > 50.0 and alineado > 0.99,
				"giro %d, tecla %s: %s" % [cuartos, OS.get_keycode_string(caso[0]), viejo])
		_camara.girar(1)
		_avanzar(1.5)
	_camara.free()


func prueba_nunca_sale_del_mapa() -> void:
	_crear()
	var topes: Array[Vector2] = []
	for tecla: Key in [KEY_UP, KEY_RIGHT, KEY_DOWN, KEY_LEFT]:
		_tecla(tecla, true)
		_avanzar(6.0)
		_tecla(tecla, false)
		_avanzar(1.0)
		topes.append(_camara.foco())
		verificar(LIMITES.grow(TOLERANCIA).has_point(_camara.foco()), "foco en %s" % _camara.foco())
	verificar(topes[0].distance_to(topes[2]) > 100.0, "sí recorre el mapa: %s" % [topes])
	_camara.ir_a(Vector2(-500, 900))
	_avanzar(2.0)
	verificar(_camara.foco().distance_to(Vector2(0, 128)) < TOLERANCIA, "ir_a respeta los límites")
	_camara.free()


func prueba_el_zoom_respeta_limites_y_cursor() -> void:
	_crear()
	var cursor := _pantalla() * Vector2(0.7, 0.3)
	var antes := _camara.punto_en_suelo(cursor)
	for i in 4:
		_camara.acercar(1.0, cursor)
		_avanzar(0.05)
	_avanzar(1.5)
	var despues := _camara.punto_en_suelo(cursor)
	verificar(antes.distance_to(despues) < TOLERANCIA, "el cursor pasó de %s a %s" % [antes, despues])
	_camara.acercar(100.0, cursor)
	_avanzar(2.0)
	verificar(absf(_camara.size - CamaraRts.ZOOM_CERCA) < TOLERANCIA, "tope de cerca")
	_camara.acercar(-100.0, cursor)
	_avanzar(2.0)
	verificar(absf(_camara.size - CamaraRts.ZOOM_LEJOS) < TOLERANCIA, "tope de lejos")
	_camara.free()


func prueba_girar_cuatro_veces_vuelve_al_inicio() -> void:
	_crear()
	var inicial := _camara.basis
	_tecla(KEY_E, true)
	_tecla(KEY_E, false)
	await esperar_cuadros(1)
	_avanzar(1.5)
	verificar(absf(_camara.basis.x.dot(inicial.x)) < 0.01, "E gira 90 grados")
	_camara.girar(3)
	_avanzar(2.0)
	verificar(_camara.basis.is_equal_approx(inicial) or _camara.basis.x.dot(inicial.x) > 0.9999,
		"cuatro giros dan la vuelta completa")
	verificar(_camara.foco().distance_to(CENTRO) < TOLERANCIA, "girar no mueve el foco")
	_camara.free()


func prueba_arrastrar_lleva_el_suelo_con_el_cursor() -> void:
	_crear()
	var desde := _pantalla() / 2.0
	var hasta := desde + Vector2(180, -90)
	var agarrado := _camara.punto_en_suelo(desde)
	var boton := InputEventMouseButton.new()
	boton.button_index = MOUSE_BUTTON_MIDDLE
	boton.pressed = true
	_camara._unhandled_input(boton)
	var movimiento := InputEventMouseMotion.new()
	movimiento.position = hasta
	movimiento.relative = hasta - desde
	_camara._unhandled_input(movimiento)
	verificar(_camara.punto_en_suelo(hasta).distance_to(agarrado) < TOLERANCIA, "sigue al cursor")
	boton.pressed = false
	_camara._unhandled_input(boton)
	var foco := _camara.foco()
	_camara._unhandled_input(movimiento)
	verificar_igual(_camara.foco(), foco, "al soltar deja de moverse")
	_camara.free()


func prueba_bordes_de_pantalla() -> void:
	var pantalla := Vector2(1600, 900)
	for caso: Array in [
			[Vector2(800, 450), Vector2.ZERO], [Vector2(0, 450), Vector2.LEFT],
			[Vector2(1599, 450), Vector2.RIGHT], [Vector2(800, 0), Vector2.UP],
			[Vector2(1599, 899), Vector2.ONE], [Vector2(-5, 450), Vector2.ZERO]]:
		verificar_igual(CamaraRts.direccion_borde(caso[0], pantalla), caso[1], "ratón en %s" % caso[0])


func prueba_el_borde_solo_empuja_con_el_raton_dentro() -> void:
	_crear()
	_camara.bordes_activos = true
	_avanzar(0.5)
	verificar_igual(_camara.foco(), CENTRO, "no se mueve sola al abrir")
	verificar(not _camara._raton_dentro, "sin ratón al empezar")
	_camara._input(InputEventMouseMotion.new())
	verificar(_camara._raton_dentro, "se activa al mover el ratón")
	_camara.notification(Node.NOTIFICATION_WM_MOUSE_EXIT)
	verificar(not _camara._raton_dentro, "se apaga al salir de la ventana")
	_camara.free()
