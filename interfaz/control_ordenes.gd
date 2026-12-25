class_name ControlOrdenes
extends Control
## Convierte clics y teclas en selección y órdenes. También dibuja la caja.

const BANDO := 0
## Menos movimiento que esto es un clic, aunque la mano tiemble un poco.
const ARRASTRE_MINIMO := 6.0
const RADIO_CLIC_MINIMO := 12.0
const ALTO_SOLDADO := 1.75
const ANCHO_SOLDADO := 0.4
## Milisegundos para que dos pulsaciones del mismo número centren la cámara.
const DOBLE_PULSACION := 350
const COLOR_CAJA := Color(0.55, 1.0, 0.75)

var _simulacion: Simulacion
var _seleccion: Seleccion
var _camara: CamaraRts
var _vista_ordenes: VistaOrdenes
var _fraccion := 1.0

var _presionado := false
var _es_caja := false
var _inicio_pantalla := Vector2.ZERO
## La esquina se ancla al suelo: la caja no se deforma si la cámara se mueve.
var _inicio_suelo := Vector2.ZERO
var _raton := Vector2.ZERO
var _ultimo_grupo := 0
var _momento_grupo := 0


func preparar(simulacion: Simulacion, seleccion: Seleccion, camara: CamaraRts,
		vista_ordenes: VistaOrdenes) -> void:
	_simulacion = simulacion
	_seleccion = seleccion
	_camara = camara
	_vista_ordenes = vista_ordenes


func actualizar(fraccion: float) -> void:
	_fraccion = fraccion
	if _es_caja:
		queue_redraw()


func _unhandled_input(evento: InputEvent) -> void:
	var boton := evento as InputEventMouseButton
	var tecla := evento as InputEventKey
	if boton:
		if boton.button_index == MOUSE_BUTTON_LEFT:
			if boton.pressed:
				_empezar(boton)
			elif _presionado:
				_terminar(boton)
		elif boton.button_index == MOUSE_BUTTON_RIGHT and boton.pressed:
			_mover_a(boton.position, boton.shift_pressed)
	elif evento is InputEventMouseMotion:
		_raton = evento.position
		if _presionado and _raton.distance_to(_inicio_pantalla) > ARRASTRE_MINIMO:
			_es_caja = true
	elif evento.is_action_pressed(&"orden_alto"):
		if not _seleccion.esta_vacia():
			_simulacion.ordenar(Orden.alto(BANDO, _seleccion.ids()))
	elif tecla and tecla.pressed and not tecla.echo:
		var numero := tecla.physical_keycode - KEY_0
		if numero >= 1 and numero <= 9:
			_usar_grupo(numero, tecla.ctrl_pressed)


func _notification(que: int) -> void:
	if que == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_cancelar_caja()


func _empezar(boton: InputEventMouseButton) -> void:
	_raton = boton.position
	if boton.double_click:
		_elegir_tipo(boton.position, boton.shift_pressed)
		return
	_presionado = true
	_inicio_pantalla = boton.position
	_inicio_suelo = _camara.punto_en_suelo(boton.position)


func _terminar(boton: InputEventMouseButton) -> void:
	_raton = boton.position
	if _es_caja:
		var dentro := unidades_en(_caja())
		if boton.shift_pressed:
			_seleccion.sumar(dentro)
		else:
			_seleccion.elegir(dentro)
	else:
		var id := unidad_en(boton.position)
		if boton.shift_pressed:
			if id:
				_seleccion.alternar(id)
		else:
			_seleccion.elegir([id] if id else [])
	_cancelar_caja()


func _cancelar_caja() -> void:
	_presionado = false
	_es_caja = false
	queue_redraw()


func _elegir_tipo(en_pantalla: Vector2, sumar: bool) -> void:
	var id := unidad_en(en_pantalla)
	if not id:
		return
	var tipo := _simulacion.unidad(id).datos
	var iguales: PackedInt32Array = []
	for visible_id in unidades_en(get_viewport_rect()):
		if _simulacion.unidad(visible_id).datos == tipo:
			iguales.append(visible_id)
	if sumar:
		_seleccion.sumar(iguales)
	else:
		_seleccion.elegir(iguales)


func _mover_a(en_pantalla: Vector2, encadenar: bool) -> void:
	if _seleccion.esta_vacia():
		return
	var punto := _camara.punto_en_suelo(en_pantalla)
	_simulacion.ordenar(Orden.mover(BANDO, _seleccion.ids(), punto, encadenar))
	# Si ahí no se puede pisar, la marca aparece donde de verdad irán.
	var posible := _simulacion.destino_posible(_seleccion.ids()[0], punto)
	var desviada := posible.distance_to(punto) > 1.0
	_vista_ordenes.marcar(posible if desviada else punto, desviada)


func _usar_grupo(numero: int, guardar: bool) -> void:
	if guardar:
		if not _seleccion.esta_vacia():
			_seleccion.guardar_grupo(numero)
		return
	var miembros := _seleccion.grupo(numero)
	if miembros.is_empty():
		return
	_seleccion.elegir(miembros)
	var ahora := Time.get_ticks_msec()
	if numero == _ultimo_grupo and ahora - _momento_grupo < DOBLE_PULSACION:
		var suma := Vector2.ZERO
		for id in miembros:
			suma += _simulacion.unidad(id).posicion
		_camara.ir_a(suma / miembros.size())
	_ultimo_grupo = numero
	_momento_grupo = ahora


## Unidad propia bajo el cursor, o 0. Si hay varias, la más cercana al cursor.
func unidad_en(en_pantalla: Vector2) -> int:
	var pixeles_por_metro := get_viewport_rect().size.y / _camara.size
	var mejor := 0
	var mejor_distancia := maxf(RADIO_CLIC_MINIMO, ANCHO_SOLDADO * pixeles_por_metro)
	for unidad in _simulacion.unidades:
		if unidad.bando != BANDO:
			continue
		var silueta := _silueta(unidad)
		var cerca := Geometry2D.get_closest_point_to_segment(en_pantalla, silueta[0], silueta[1])
		var distancia := cerca.distance_to(en_pantalla)
		if distancia < mejor_distancia:
			mejor_distancia = distancia
			mejor = unidad.id
	return mejor


## Unidades propias que tocan el rectángulo de pantalla, aunque sea en parte.
func unidades_en(zona: Rect2) -> PackedInt32Array:
	var dentro: PackedInt32Array = []
	for unidad in _simulacion.unidades:
		if unidad.bando != BANDO:
			continue
		var silueta := _silueta(unidad)
		if zona.intersects(Rect2(silueta[0], Vector2.ZERO).expand(silueta[1]).grow(2.0)):
			dentro.append(unidad.id)
	return dentro


## Pies y cabeza de la unidad en la pantalla.
func _silueta(unidad: Unidad) -> PackedVector2Array:
	var lugar := VistaUnidades.lugar_visible(unidad, _fraccion)
	return [_camara.unproject_position(Vector3(lugar.x, 0.0, lugar.y)),
		_camara.unproject_position(Vector3(lugar.x, ALTO_SOLDADO, lugar.y))]


func _caja() -> Rect2:
	var esquina := _camara.unproject_position(Vector3(_inicio_suelo.x, 0.0, _inicio_suelo.y))
	return Rect2(esquina, _raton - esquina).abs()


func _draw() -> void:
	if _es_caja:
		draw_rect(_caja(), Color(COLOR_CAJA, 0.12))
		draw_rect(_caja(), Color(COLOR_CAJA, 0.9), false, 1.5)
