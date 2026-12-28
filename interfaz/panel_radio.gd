class_name PanelRadio
extends VBoxContainer
## Arriba a la izquierda, bajo el parte del frente: quién dirige cada rama y lo que piden las
## tropas por radio, con lo que se les contestó. Solo pide: quien manda la orden es Principal.

signal ver(lugar: Vector2)
## Respuesta a lo que propuso un comandante.
signal contestar(peticion: int, si: bool)
## Clic en el lugar de un comandante, esté o no ocupado.
signal abrir(rama: int)

const ANCHO := 300.0
## Con más llamadas que estas, el panel taparía el mapa: las demás solo se cuentan.
const CUANTAS := 4
## Milisegundos en que no cuenta un clic después de que se movieron los renglones.
const QUIETO := 350
const SIN_MANDO: Array[Texture2D] = [preload("res://arte/iconos/radio_refuerzo.svg"),
	preload("res://arte/iconos/radio_blindado.svg"), preload("res://arte/iconos/radio_aereo.svg")]

var _casillas: Array[Casilla] = []
var _filas: Array[Fila] = []
var _mas: Label
var _movidas := -QUIETO
## Las que ya contestó el jugador: en pausa, la orden espera a que siga el juego.
var _contestadas: Dictionary[int, bool] = {}
var _simulacion: Simulacion
var _bando := 0


func _ready() -> void:
	custom_minimum_size.x = ANCHO
	mouse_filter = MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", 4)
	var marco := PanelContainer.new()
	marco.add_theme_stylebox_override(&"panel", Estilo.placa(Estilo.COLOR_PANEL, Estilo.COLOR_BORDE, Estilo.CORTE, 6))
	add_child(marco)
	var renglon := HBoxContainer.new()
	renglon.add_theme_constant_override(&"separation", 6)
	marco.add_child(renglon)
	for rama in 3:
		var casilla := Casilla.de(SIN_MANDO[rama], "", -1, "", abrir.emit.bind(rama))
		casilla.custom_minimum_size = Vector2(92.0, 74.0)
		casilla.size_flags_horizontal = SIZE_EXPAND_FILL
		renglon.add_child(casilla)
		_casillas.append(casilla)
	for i in CUANTAS:
		var fila := Fila.new()
		fila.ver.connect(func(lugar: Vector2) -> void: ver.emit(lugar))
		fila.contesto.connect(_al_contestar)
		add_child(fila)
		_filas.append(fila)
	_mas = Estilo.letrero("", 14, self)
	_mas.add_theme_color_override(&"font_color", Estilo.SUAVE)
	_mas.mouse_filter = MOUSE_FILTER_IGNORE
	add_to_group(Acciones.GRUPO)


func poner_teclas() -> void:
	for fila in _filas:
		fila.poner_teclas()


func _unhandled_input(evento: InputEvent) -> void:
	if visible and evento.is_action_pressed(&"radio_si"):
		contestar_primera(true)
	elif visible and evento.is_action_pressed(&"radio_no"):
		contestar_primera(false)


## Con el teclado: a la primera que espere una respuesta.
func contestar_primera(si: bool) -> void:
	for cual in a_la_vista(_simulacion, _bando):
		if cual.estado == Peticion.Estado.PROPUESTA and not _contestadas.has(cual.id):
			_al_contestar(cual.id, si)
			return


func actualizar(simulacion: Simulacion, bando: int) -> void:
	_simulacion = simulacion
	_bando = bando
	visible = simulacion.mando.escucha[bando]
	if not visible:
		return
	for id: int in _contestadas.keys():
		var cual := simulacion.mando.peticion(id)
		if cual == null or cual.estado != Peticion.Estado.PROPUESTA:
			_contestadas.erase(id)
	for rama in 3:
		_pintar_mando(_casillas[rama], simulacion, bando, rama)
	var salen := a_la_vista(simulacion, bando)
	_mas.visible = salen.size() > CUANTAS
	_mas.text = "Y %d llamada%s más." % [salen.size() - CUANTAS, "" if salen.size() == CUANTAS + 1 else "s"]
	for i in CUANTAS:
		var cual: Peticion = salen[i] if i < salen.size() else null
		if _filas[i].cual != (cual.id if cual else 0):
			_movidas = Time.get_ticks_msec()
		_filas[i].poner(simulacion, cual, cual != null and _contestadas.has(cual.id))


## Las que esperan una respuesta del jugador, luego las demás. Entre iguales, por orden de llegada.
static func a_la_vista(simulacion: Simulacion, bando: int) -> Array[Peticion]:
	var salen: Array[Peticion] = simulacion.mando.peticiones.filter(func(p: Peticion) -> bool: return p.bando == bando)
	salen.sort_custom(func(a: Peticion, b: Peticion) -> bool:
		var de_a := int(a.estado != Peticion.Estado.PROPUESTA)
		var de_b := int(b.estado != Peticion.Estado.PROPUESTA)
		return a.id < b.id if de_a == de_b else de_a < de_b)
	return salen


static func _pintar_mando(casilla: Casilla, simulacion: Simulacion, bando: int, rama: int) -> void:
	var suyo := simulacion.mando.oficial(bando, rama)
	casilla.modulate = Color.WHITE if suyo else Color(1, 1, 1, 0.62)
	if suyo == null:
		casilla.imagen = SIN_MANDO[rama]
		casilla.nombre = "Vacante"
		casilla.cantidad = -1
		casilla.activa = false
		casilla.explicar("Nadie atiende lo que piden por radio. Designa a un comandante en %s." % Radio.SEDES[rama])
		return
	var atiende := simulacion.mando.peticiones.filter(func(p: Peticion) -> bool:
		return p.bando == bando and p.rama == rama and p.estado in [Peticion.Estado.EN_CAMINO, Peticion.Estado.PROPUESTA])
	casilla.imagen = suyo.datos.retrato if suyo.datos.retrato else SIN_MANDO[rama]
	casilla.nombre = Radio.apellido(suyo.datos)
	casilla.cantidad = atiende.size() if not atiende.is_empty() else -1
	casilla.activa = atiende.any(func(p: Peticion) -> bool: return p.estado == Peticion.Estado.PROPUESTA)
	casilla.explicar("%s. %s: %s\n%s\nLlamadas: %d. A tiempo: %d." % [suyo.datos.nombre, Radio.RAMAS[rama], suyo.datos.rasgo.to_lower(),
		suyo.datos.descripcion, suyo.atendidas, suyo.cumplidas])


func _al_contestar(peticion: int, si: bool) -> void:
	if Time.get_ticks_msec() - _movidas >= QUIETO:
		_contestadas[peticion] = si
		contestar.emit(peticion, si)


## Lo que se lee de cada llamada, para las pruebas.
func textos() -> PackedStringArray:
	var salen: PackedStringArray = []
	for fila in _filas:
		if fila.visible:
			salen.append("%s | %s | %s" % [fila.titulo.text, fila.detalle.text, fila.respuesta.text])
	return salen


## Una llamada: quién, qué le pasa y qué se le contestó. Con un clic, la cámara va ahí.
class Fila:
	extends PanelContainer

	signal ver(lugar: Vector2)
	signal contesto(peticion: int, si: bool)

	var cual := 0
	var titulo := Label.new()
	var detalle := Label.new()
	var respuesta := Label.new()
	var _lugar := Vector2.ZERO
	var _icono: TextureRect
	var _botones := HBoxContainer.new()
	var _si: Button
	var _no: Button
	var _fondo: StyleBoxFlat

	func _ready() -> void:
		_fondo = Estilo.placa(Estilo.COLOR_PANEL, Estilo.COLOR_BORDE, Estilo.CORTE, 7)
		_fondo.border_width_left = 4
		add_theme_stylebox_override(&"panel", _fondo)
		mouse_default_cursor_shape = CURSOR_POINTING_HAND
		tooltip_text = "Clic: ir ahí"
		var renglon := HBoxContainer.new()
		renglon.mouse_filter = MOUSE_FILTER_IGNORE
		renglon.add_theme_constant_override(&"separation", 8)
		add_child(renglon)
		_icono = Estilo.simbolo(null, 26.0, Estilo.HUESO, renglon)
		_icono.size_flags_vertical = SIZE_SHRINK_BEGIN
		var columna := VBoxContainer.new()
		columna.mouse_filter = MOUSE_FILTER_IGNORE
		columna.size_flags_horizontal = SIZE_EXPAND_FILL
		columna.add_theme_constant_override(&"separation", 0)
		renglon.add_child(columna)
		for par: Array in [[titulo, 15], [detalle, 14], [respuesta, 14]]:
			var linea: Label = par[0]
			linea.add_theme_font_size_override(&"font_size", par[1])
			linea.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			linea.custom_minimum_size.x = ANCHO - 56.0
			columna.add_child(linea)
		titulo.add_theme_font_override(&"font", Estilo.NEGRITA)
		titulo.autowrap_mode = TextServer.AUTOWRAP_OFF
		titulo.clip_text = true
		detalle.add_theme_color_override(&"font_color", Estilo.HUESO)
		_botones.add_theme_constant_override(&"separation", 6)
		columna.add_child(_botones)
		_si = Estilo.boton("", func() -> void: contesto.emit(cual, true))
		_no = Estilo.boton("", func() -> void: contesto.emit(cual, false))
		for boton: Button in [_si, _no]:
			boton.custom_minimum_size.y = 30
			boton.size_flags_horizontal = SIZE_EXPAND_FILL
			boton.add_theme_font_size_override(&"font_size", 14)
			_botones.add_child(boton)
		poner_teclas()
		hide()

	func poner_teclas() -> void:
		_si.text = "Hazlo (%s)" % Estilo.tecla(&"radio_si")
		_no.text = "No (%s)" % Estilo.tecla(&"radio_no")

	func _gui_input(evento: InputEvent) -> void:
		var boton := evento as InputEventMouseButton
		if boton and boton.pressed and boton.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			ver.emit(_lugar)

	func poner(simulacion: Simulacion, peticion: Peticion, contestada: bool) -> void:
		visible = peticion != null
		cual = peticion.id if peticion else 0
		if peticion == null:
			return
		_lugar = peticion.lugar
		_icono.texture = Radio.ICONOS[peticion.tipo]
		titulo.text = "%s · %s" % [Radio.quien(simulacion, peticion), Radio.donde(peticion.lugar)]
		var dicho := Radio.respuesta(simulacion, peticion)
		var pregunta := peticion.estado == Peticion.Estado.PROPUESTA
		detalle.text = Radio.que(simulacion, peticion)
		detalle.visible = peticion.abierta()
		var de := simulacion.mando.oficial(peticion.bando, peticion.rama) if peticion.rama != -1 else null
		respuesta.text = "Enterado." if contestada \
			else "%s: %s" % [Radio.apellido(de.datos), dicho.texto] if de and peticion.estado != Peticion.Estado.CUMPLIDA else dicho.texto
		Estilo.entintar(respuesta, dicho.color.lightened(0.2))
		_icono.modulate = dicho.color.lightened(0.3)
		Estilo.orillar(_fondo, dicho.color)
		_botones.visible = pregunta and not contestada
		# Lo que ya terminó no compite con lo que urge.
		modulate.a = 1.0 if peticion.abierta() else 0.72
