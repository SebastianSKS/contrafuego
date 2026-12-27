class_name PilotoDron
extends Control
## El jugador vuela un dron viendo por su cámara. Solo da órdenes, como un clic en el
## mapa: la simulación mueve el dron igual que siempre.

signal aviso(texto: String)
signal termino

## Metros por delante a los que se le manda, para que no frene entre una orden y otra.
const ADELANTE := 16.0
## Segundos entre una orden y otra.
const PAUSA := 0.15
const GIRO := 1.7
const INCLINACION := deg_to_rad(-34.0)
const CAMPO := 62.0
const LEJOS := 140.0
## Metros de la cámara al centro del dron: queda delante, para no verlo.
const DELANTE := 0.6
## Pixeles alrededor de la mira donde cuenta el clic.
const RADIO_MIRA := 70.0
const COLOR_MIRA := Color(0.7, 1.0, 0.8, 0.95)
const COLOR_BLANCO := Color(1.0, 0.35, 0.25)
const TAMANO := 17
const AYUDA := "W y S: adelante y atrás     A y D: girar     Clic: estrellarlo en el enemigo marcado     {volar_dron} o Esc: soltarlo"
const INTERFERENCIA := "Interferencia enemiga: el dron perdió la señal y regresa solo."
## Teclas que siguen sirviendo mientras se vuela.
const LIBRES: Array[StringName] = [&"pausa", &"volumen", &"pantalla_completa", &"guardar"]

var activo := false
var operador := 0
var _simulacion: Simulacion
var _camara := Camera3D.new()
var _vista: VistaDrones
var _rumbo := 0.0
var _reloj := 0.0
var _mandado := false
var _marcado := 0
var _raton := Vector2.ZERO
var _ultima := Vector3.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	hide()
	var filtro := ColorRect.new()
	filtro.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	filtro.mouse_filter = MOUSE_FILTER_IGNORE
	filtro.show_behind_parent = true
	var material_filtro := ShaderMaterial.new()
	material_filtro.shader = preload("res://interfaz/camara_dron.gdshader")
	filtro.material = material_filtro
	add_child(filtro)
	_camara.fov = CAMPO
	_camara.near = 0.3
	_camara.far = LEJOS
	add_child(_camara)


## "giro" es hacia dónde mira la cámara de siempre: de ahí arranca.
func empezar(simulacion: Simulacion, vista: VistaDrones, de_quien: int, giro: float) -> void:
	_simulacion = simulacion
	_vista = vista
	operador = de_quien
	_rumbo = -PI / 2.0 - giro
	_reloj = PAUSA
	_marcado = 0
	_raton = size / 2.0
	activo = true
	var volando := simulacion.dron(simulacion.unidad(operador).dron)
	var desde := volando.posicion if volando else simulacion.unidad(operador).posicion
	_mandado = true
	simulacion.ordenar(Orden.dron(ControlOrdenes.BANDO, [operador], desde + Vector2.from_angle(_rumbo) * ADELANTE))
	_colocar(desde, 1.0)
	_camara.make_current()
	show()


func salir() -> void:
	if not activo:
		return
	activo = false
	hide()
	termino.emit()


## El dron que vuela, o null.
func dron() -> Dron:
	var quien := _simulacion.unidad(operador)
	return _simulacion.dron(quien.dron) if quien else null


func lugar() -> Vector2:
	return Vector2(_ultima.x, _ultima.z)


func actualizar(fraccion: float, delta: float) -> void:
	if not activo:
		return
	var actual := dron()
	if actual == null:
		# Recién pedido, despega en el siguiente tick.
		if not _mandado or _simulacion.unidad(operador) == null:
			aviso.emit("Se perdió la señal del dron.")
			salir()
		return
	if _mandado:
		_mandado = false
	if actual.regresa:
		aviso.emit(INTERFERENCIA if actual.cortado else "El dron regresa: sin batería o muy lejos de su operador.")
		salir()
		return
	_colocar(actual.posicion_anterior.lerp(actual.posicion, fraccion), 1.0 - exp(-10.0 * delta))
	_marcado = 0 if actual.objetivo else _bajo_la_mira()
	if actual.objetivo == 0 and delta > 0.0:
		_conducir(actual, delta)
	queue_redraw()


func _conducir(actual: Dron, delta: float) -> void:
	var giro := _eje(KEY_A, KEY_D, &"camara_izquierda", &"camara_derecha")
	var marcha := _eje(KEY_S, KEY_W, &"camara_abajo", &"camara_arriba")
	_rumbo += giro * GIRO * delta
	_reloj += delta
	if _reloj < PAUSA:
		return
	_reloj = 0.0
	var meta := actual.posicion + Vector2.from_angle(_rumbo) * marcha * ADELANTE
	if actual.destino.distance_to(meta) > 0.5:
		_simulacion.ordenar(Orden.dron(ControlOrdenes.BANDO, [operador], meta))


static func _eje(menos: Key, mas: Key, accion_menos: StringName, accion_mas: StringName) -> float:
	return clampf(float(Input.is_physical_key_pressed(mas)) - float(Input.is_physical_key_pressed(menos))
		+ Input.get_axis(accion_menos, accion_mas), -1.0, 1.0)


func _colocar(donde: Vector2, avance: float) -> void:
	var modelo := _vista.modelo_de(dron().id) if dron() else null
	var alto := modelo.position.y if modelo else VistaDrones.ALTURA
	var hacia := Vector2.from_angle(_rumbo)
	_ultima = Vector3(donde.x, maxf(alto, 1.2), donde.y)
	_camara.position = _ultima + Vector3(hacia.x, -0.1, hacia.y) * DELANTE
	var picada := dron() != null and dron().objetivo != 0
	if picada:
		var blanco := _simulacion.punto_de_mira(dron().objetivo, donde)
		if blanco != Vector2.INF and blanco.distance_to(donde) > 1.0:
			_rumbo = lerp_angle(_rumbo, donde.angle_to_point(blanco), avance)
	_camara.rotation = Vector3(INCLINACION, -_rumbo - PI / 2.0, 0.0)


## El enemigo a la vista más cercano a la mira y al alcance, o 0.
func _bajo_la_mira() -> int:
	var mejor := 0
	var cerca := RADIO_MIRA
	var quien := _simulacion.unidad(operador)
	for unidad in _simulacion.unidades:
		if unidad.bando == ControlOrdenes.BANDO or not VistaUnidades.la_ve_el_jugador(_simulacion, unidad) \
				or unidad.posicion.distance_to(quien.posicion) > quien.datos.dron.alcance:
			continue
		var punto := VistaUnidades.pies_de(_simulacion, unidad, 1.0) + Vector3.UP * unidad.datos.altura * 0.5
		if _camara.is_position_behind(punto):
			continue
		var lejos := _camara.unproject_position(punto).distance_to(_raton)
		if lejos < cerca:
			cerca = lejos
			mejor = unidad.id
	return mejor


## Va antes que el resto del juego: mientras se vuela, las teclas son del dron.
func _input(evento: InputEvent) -> void:
	if not activo or LIBRES.any(func(accion: StringName) -> bool: return evento.is_action(accion)):
		return
	var boton := evento as InputEventMouseButton
	if evento is InputEventMouseMotion:
		_raton = evento.position
	elif evento.is_action_pressed(&"cancelar") or evento.is_action_pressed(&"volar_dron"):
		salir()
	elif boton and boton.pressed and boton.button_index == MOUSE_BUTTON_LEFT:
		_raton = boton.position
		_marcado = _bajo_la_mira() if dron() else 0
		if _marcado:
			_simulacion.ordenar(Orden.dron(ControlOrdenes.BANDO, [operador], Vector2.ZERO, _marcado))
		else:
			aviso.emit("Pon la mira sobre un enemigo.")
	elif not (boton or evento is InputEventKey):
		return
	get_viewport().set_input_as_handled()


func _draw() -> void:
	var actual := dron() if _simulacion else null
	if actual == null:
		return
	var letra := get_theme_default_font()
	for lado: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		draw_line(_raton + lado * 9.0, _raton + lado * 24.0, COLOR_MIRA, 2.0)
	draw_circle(_raton, 2.0, COLOR_MIRA)
	var fijo := _simulacion.unidad(actual.objetivo if actual.objetivo else _marcado)
	if fijo:
		var centro := _camara.unproject_position(VistaUnidades.pies_de(_simulacion, fijo, 1.0) + Vector3.UP * fijo.datos.altura * 0.5)
		draw_rect(Rect2(centro - Vector2(26, 26), Vector2(52, 52)), COLOR_BLANCO, false, 2.5)
		draw_string(letra, centro + Vector2(32, 5), fijo.datos.nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANO, COLOR_BLANCO)
	var quien := _simulacion.unidad(operador)
	var datos := "Batería: %d s     Señal: %d de %d m" % [maxi(actual.bateria / Simulacion.TICKS_POR_SEGUNDO, 0),
		roundi(actual.posicion.distance_to(quien.posicion)), roundi(actual.datos.alcance)]
	for renglon: Array in [[datos, 46.0], [Acciones.con_teclas(AYUDA), size.y - 28.0]]:
		draw_string_outline(letra, Vector2(0, renglon[1]), renglon[0], HORIZONTAL_ALIGNMENT_CENTER, size.x, TAMANO, 6, Color(0, 0, 0, 0.8))
		draw_string(letra, Vector2(0, renglon[1]), renglon[0], HORIZONTAL_ALIGNMENT_CENTER, size.x, TAMANO, COLOR_MIRA)
