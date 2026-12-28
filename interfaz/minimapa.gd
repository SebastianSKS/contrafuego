class_name Minimapa
extends Control
## El mapa entero en una esquina, girado igual que la cámara: lo que está arriba en la
## pantalla está arriba aquí. Clic lleva la cámara; clic derecho manda a los elegidos.
## Solo enseña lo que el jugador sabe.

const LADO := 226.0
const MARGEN := 16.0
const COLOR_BORDE := Color(0.05, 0.05, 0.048, 0.92)
const COLOR_FILO := Color(0.03, 0.03, 0.028, 0.9)
const COLOR_FUEGO := Color(0.88, 0.22, 0.14)
## Cuánto se señala a quien recibió fuego.
const COLOR_HUMO := Color(0.78, 0.77, 0.74, 0.8)
const TICKS_ALERTA := 2 * Simulacion.TICKS_POR_SEGUNDO
## Segundos entre un dibujo de las tropas y otro. Hacerlo en cada cuadro costaba 3 ms.
const INTERVALO := 0.1
const LETRA_ZONA := 15
## Píxeles por lado del punto con que se dibuja a cada soldado.
const LADO_PUNTO := 16

var _simulacion: Simulacion
var _camara: CamaraRts
var _control: ControlOrdenes
var _niebla: NieblaGuerra
## Uno por bando.
var _colores: Array[Color] = []
var _tamano: Vector2
## Píxeles por metro.
var _escala := 1.0
var _imagen: Image
var _textura: ImageTexture
var _fondo := TextureRect.new()
## Bases, puntos y tropas.
var _tropas := Control.new()
var _reloj := 0.0
var _giro := INF
## Un disco blanco con filo oscuro, que toma el color de cada bando.
static var _disco: ImageTexture
static var _aro: ImageTexture
var _moviendo := false
## Quién dice qué zona se está por abrir y por dónde vienen. Null fuera del modo por zonas.
var panel_zonas: PanelZonas
var senales: SenalesZonas
## De dónde sale o a dónde va la ofensiva enemiga. Ver Comandante.parte().
var parte := {}


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	clip_contents = true
	_fondo.show_behind_parent = true
	_fondo.mouse_filter = MOUSE_FILTER_IGNORE
	_fondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(_fondo)
	_tropas.show_behind_parent = true
	_tropas.mouse_filter = MOUSE_FILTER_IGNORE
	_tropas.set_anchors_preset(PRESET_FULL_RECT)
	_tropas.draw.connect(_dibujar_tropas)
	add_child(_tropas)
	if _disco == null:
		_disco = _redondo(0.0)
		_aro = _redondo(0.72)


## Un círculo de borde suave. Con "hueco" mayor que cero queda solo el aro.
static func _redondo(hueco: float) -> ImageTexture:
	var imagen := Image.create_empty(LADO_PUNTO, LADO_PUNTO, false, Image.FORMAT_RGBA8)
	for y in LADO_PUNTO:
		for x in LADO_PUNTO:
			var lejos := (Vector2(x + 0.5, y + 0.5) * 2.0 / LADO_PUNTO - Vector2.ONE).length()
			var cubre := clampf((1.0 - lejos) * LADO_PUNTO / 2.0, 0.0, 1.0)
			if hueco > 0.0:
				imagen.set_pixel(x, y, Color(1, 1, 1, cubre * clampf((lejos - hueco) * LADO_PUNTO / 2.0, 0.0, 1.0)))
			else:
				imagen.set_pixel(x, y, Color(Color.WHITE if lejos < 0.68 else COLOR_FILO, cubre))
	return ImageTexture.create_from_image(imagen)


func preparar(simulacion: Simulacion, ciudad: DatosMapa, facciones: Array[DatosFaccion], camara: CamaraRts,
		control: ControlOrdenes, niebla: NieblaGuerra, frente: Frente) -> void:
	_simulacion = simulacion
	_camara = camara
	_control = control
	_niebla = niebla
	for faccion in facciones:
		_colores.append(faccion.color.lightened(0.3))
	_tamano = Vector2(simulacion.mapa.ancho, simulacion.mapa.alto)
	_escala = LADO / maxf(_tamano.x, _tamano.y)
	var ancho := ceilf((_tamano * _escala).length())
	set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT)
	offset_left = -MARGEN - ancho
	offset_top = -MARGEN - ancho
	offset_right = -MARGEN
	offset_bottom = -MARGEN
	_fondo.size = _tamano * _escala
	_fondo.pivot_offset = _fondo.size / 2.0
	_fondo.position = (Vector2(ancho, ancho) - _fondo.size) / 2.0
	_imagen = PlanoMapa.imagen_de(ciudad)
	_textura = ImageTexture.create_from_image(_imagen)
	_fondo.texture = _textura
	var material_fondo := ShaderMaterial.new()
	material_fondo.shader = preload("res://interfaz/minimapa.gdshader")
	material_fondo.set_shader_parameter(&"frente", frente.textura)
	material_fondo.set_shader_parameter(&"color_mio", _colores[0])
	material_fondo.set_shader_parameter(&"color_suyo", _colores[1])
	_fondo.material = material_fondo
	# Al cargar una partida, lo que ya se había caído.
	for casa in simulacion.casas:
		if casa.vida <= 0.0:
			_pintar(casa.zona)
	for puente in simulacion.puentes:
		if puente.vida <= 0.0:
			_pintar(puente.zona)
	_textura.update(_imagen)


## Algo se cayó o se reparó en esas celdas.
func repintar(zona: Rect2i) -> void:
	_pintar(zona)
	_textura.update(_imagen)


func _pintar(zona: Rect2i) -> void:
	for y in range(zona.position.y, zona.end.y):
		for x in range(zona.position.x, zona.end.x):
			_imagen.set_pixel(x, y, PlanoMapa.COLORES[_simulacion.mapa.tipo(Vector2i(x, y))])


func actualizar(delta: float) -> void:
	_reloj -= delta
	if _reloj <= 0.0 or _giro != _camara.giro():
		_reloj = INTERVALO
		_giro = _camara.giro()
		_fondo.rotation = _giro
		_tropas.queue_redraw()
	(_fondo.material as ShaderMaterial).set_shader_parameter(&"niebla", _niebla.textura())
	if _niebla.cerrado:
		(_fondo.material as ShaderMaterial).set_shader_parameter(&"cerrado", _niebla.cerrado)
	queue_redraw()


## Dónde cae aquí un lugar del mapa, y al revés.
func en_plano(lugar: Vector2) -> Vector2:
	return size / 2.0 + ((lugar - _tamano / 2.0) * _escala).rotated(_camara.giro())


func en_mapa(punto: Vector2) -> Vector2:
	return (punto - size / 2.0).rotated(-_camara.giro()) / _escala + _tamano / 2.0


## Las esquinas quedan fuera del rombo: ahí el clic es para el juego.
func _has_point(punto: Vector2) -> bool:
	return _camara != null and Rect2(Vector2.ZERO, _tamano).has_point(en_mapa(punto))


func _gui_input(evento: InputEvent) -> void:
	var boton := evento as InputEventMouseButton
	if boton and boton.button_index == MOUSE_BUTTON_LEFT:
		_moviendo = boton.pressed and not _control.pulsar_minimapa(en_mapa(boton.position), false, boton.shift_pressed)
		if _moviendo:
			_camara.ir_a(en_mapa(boton.position))
	elif boton and boton.button_index == MOUSE_BUTTON_RIGHT and boton.pressed:
		_control.pulsar_minimapa(en_mapa(boton.position), true, boton.shift_pressed)
	elif evento is InputEventMouseMotion and _moviendo:
		_camara.ir_a(en_mapa(evento.position))


func _draw() -> void:
	if _simulacion == null:
		return
	var esquinas: PackedVector2Array = []
	for esquina: Vector2 in [Vector2.ZERO, Vector2(_tamano.x, 0), _tamano, Vector2(0, _tamano.y), Vector2.ZERO]:
		esquinas.append(en_plano(esquina))
	draw_polyline(esquinas, COLOR_BORDE, 9.0, true)
	draw_polyline(esquinas, Estilo.acento.lerp(Estilo.COLOR_BORDE, 0.25), 2.5, true)
	var vista := _camara.a_la_vista() * _escala
	draw_rect(Rect2(en_plano(_camara.foco()) - vista / 2.0, vista), Color(Estilo.HUESO, 0.9), false, 1.5)


func _dibujar_tropas() -> void:
	if _simulacion == null:
		return
	for i in _simulacion.economia.puntos.size():
		var punto := _simulacion.economia.puntos[i]
		if _simulacion.mapa.esta_cerrada(Vector2i(punto.lugar.floor())):
			continue
		_cuadro(punto.lugar, 7.0 if _simulacion.conquista.centrales.has(i) else 4.0, VistaPuntos.COLOR_NADIE if punto.bando == PuntoSuministro.NADIE else _colores[punto.bando])
	for humo in _simulacion.humos:
		# El humo ajeno, solo si alguien propio alcanza a verlo.
		if _simulacion.unidades.any(func(u: Unidad) -> bool:
				return u.bando == ControlOrdenes.BANDO and u.posicion.distance_to(humo.lugar) <= u.datos.vision):
			_sello(_disco, en_plano(humo.lugar), maxf(humo.radio * _escala, 3.0), COLOR_HUMO)
	for edificio in _simulacion.edificios:
		if edificio.vida > 0.0 and VistaEdificios.lo_conoce_el_jugador(edificio):
			_cuadro(edificio.centro(), 6.0 if edificio.datos.es_nucleo else 3.5, _colores[edificio.bando])
	for fuego in _simulacion.aviacion.fuegos:
		_sello(_disco, en_plano(fuego.lugar), maxf(fuego.radio * _escala, 2.5), COLOR_FUEGO)
	for nave in _simulacion.aviacion.naves:
		if VistaAire.la_ve_el_jugador(_simulacion, nave):
			# Una punta de flecha hacia donde va.
			var centro := en_plano(nave.posicion)
			var hacia := nave.rumbo.rotated(_camara.giro())
			var forma: PackedVector2Array = [centro + hacia * 8.0, centro - hacia * 6.0 + hacia.orthogonal() * 6.0,
				centro - hacia * 3.0, centro - hacia * 6.0 - hacia.orthogonal() * 6.0]
			_tropas.draw_colored_polygon(forma, _colores[nave.bando])
			forma.append(forma[0])
			_tropas.draw_polyline(forma, COLOR_FILO, 1.5)
	# Los enemigos al final, para que nada los tape.
	for bando: int in [ControlOrdenes.BANDO, ControlOrdenes.RIVAL]:
		for unidad in _simulacion.unidades:
			if unidad.bando == bando and VistaUnidades.la_ve_el_jugador(_simulacion, unidad):
				_unidad(unidad)
	for cual in SenalesRadio.abiertas(_simulacion):
		_dibujar_llamada(cual)
	_poner_norte()
	if _simulacion.zonas.activa:
		_dibujar_zonas()
	elif parte.get("lugar", Vector2.INF) != Vector2.INF:
		var pulso := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 180.0)
		_sello(_aro, en_plano(parte.lugar), 9.0 + 5.0 * pulso, COLOR_FUEGO if parte.fase == Comandante.Fase.ASALTO else Estilo.AMARILLO)


## Alguien pide ayuda por radio: un cuadro hueco que late hasta que le contestan.
func _dibujar_llamada(cual: Peticion) -> void:
	var color: Color = Radio.respuesta(_simulacion, cual).color.lightened(0.25)
	var medio := 6.0
	if cual.estado in [Peticion.Estado.ABIERTA, Peticion.Estado.PROPUESTA]:
		medio += 3.0 * (0.5 + 0.5 * sin(Time.get_ticks_msec() / 190.0))
	var centro := en_plano(cual.lugar)
	var marco := Rect2(centro - Vector2.ONE * medio, Vector2.ONE * medio * 2.0)
	_tropas.draw_rect(marco.grow(1.5), COLOR_FILO, false, 4.0)
	_tropas.draw_rect(marco, color, false, 2.0)


## Los soldados dicen "al norte": aquí se ve cuál es.
func _poner_norte() -> void:
	var orilla := en_plano(Vector2(_tamano.x / 2.0, 0.0))
	var base := orilla + en_plano(_tamano / 2.0).direction_to(orilla) * -11.0 + Vector2(-5.0, 5.0)
	_tropas.draw_string_outline(Estilo.NEGRITA, base, "N", HORIZONTAL_ALIGNMENT_LEFT, -1, LETRA_ZONA, 5, COLOR_FILO)
	_tropas.draw_string(Estilo.NEGRITA, base, "N", HORIZONTAL_ALIGNMENT_LEFT, -1, LETRA_ZONA, Estilo.SUAVE)


## El número de cada una en su punto, la que se está por abrir y por dónde vienen.
func _dibujar_zonas() -> void:
	var zonas := _simulacion.zonas
	var pulso := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 180.0)
	for i in zonas.lista.size():
		var centro := en_plano(zonas.lista[i].lugar)
		if i == zonas.atacada or i == panel_zonas.elegida or zonas.contraataque.get("zona", -1) == i:
			_sello(_aro, centro, 13.0 + 4.0 * pulso, Estilo.AMARILLO if i != zonas.contraataque.get("zona", -1) else COLOR_FUEGO)
		var texto := str(i + 1)
		var ancho := Estilo.NEGRITA.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, LETRA_ZONA).x
		var base := centro + Vector2(-ancho / 2.0, -8.0)
		_tropas.draw_string_outline(Estilo.NEGRITA, base, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, LETRA_ZONA, 5, COLOR_FILO)
		_tropas.draw_string(Estilo.NEGRITA, base, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, LETRA_ZONA, Estilo.HUESO)
	for senal in senales.senales:
		_sello(_aro, en_plano(senal.lugar), 6.0 + 6.0 * pulso, COLOR_FUEGO)
		_sello(_disco, en_plano(senal.lugar), 4.0, COLOR_FUEGO)


func _cuadro(lugar: Vector2, medio: float, color: Color) -> void:
	var centro := en_plano(lugar)
	_tropas.draw_rect(Rect2(centro - Vector2.ONE * (medio + 1.0), Vector2.ONE * (medio + 1.0) * 2.0), COLOR_FILO)
	_tropas.draw_rect(Rect2(centro - Vector2.ONE * medio, Vector2.ONE * medio * 2.0), color)


func _unidad(unidad: Unidad) -> void:
	var centro := en_plano(unidad.posicion)
	var radio := 3.9 if unidad.datos.es_vehiculo else 3.0
	var desde := _simulacion.tick - unidad.bajo_fuego_en
	if unidad.bando == ControlOrdenes.BANDO and desde < TICKS_ALERTA:
		_sello(_aro, centro, radio + 2.0 + 5.0 * desde / TICKS_ALERTA, COLOR_FUEGO)
	_sello(_disco, centro, radio, _colores[unidad.bando])


func _sello(cual: ImageTexture, centro: Vector2, radio: float, color: Color) -> void:
	_tropas.draw_texture_rect(cual, Rect2(centro - Vector2.ONE * radio, Vector2.ONE * radio * 2.0), false, color)
