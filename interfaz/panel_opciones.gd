class_name PanelOpciones
extends PanelContainer
## Volumen, pantalla, cámara y teclas. Se abre desde el inicio y desde la pausa.
## Todo se aplica y se recuerda en el momento: no hay que aceptar.

signal cerrar

const VOLUMENES: Dictionary[StringName, String] = {
	Sonido.BUS_TODO: "General", Sonido.BUS_MUNDO: "Combate y ambiente", Sonido.BUS_INTERFAZ: "Avisos y botones"}
const ALTO_TECLAS := 520
const AYUDA := "Clic en una tecla para cambiarla"

## Acción que espera su tecla nueva, o nada.
var esperando := &""

var _aviso: Label
var _teclas: Dictionary[StringName, Button] = {}
var _pantalla: CheckButton

static var _aplicado := false


## Pone lo guardado. Se llama al abrir cualquier escena; solo hace falta la primera vez.
static func aplicar(ventana: Window) -> void:
	Acciones.registrar()
	if _aplicado:
		return
	_aplicado = true
	Sonido.leer_volumenes()
	CamaraRts.con_bordes = Ajustes.leer("camara", "bordes", true)
	CamaraRts.rapidez = clampf(Ajustes.leer("camara", "rapidez", 1.0), 0.5, 2.0)
	LetrerosMapa.con_frases = Ajustes.leer("pantalla", "frases", true)
	if Ajustes.leer("pantalla", "completa", false):
		ventana.mode = Window.MODE_FULLSCREEN


static func poner_pantalla_completa(ventana: Window, si: bool) -> void:
	ventana.mode = Window.MODE_FULLSCREEN if si else Window.MODE_MAXIMIZED
	Ajustes.poner("pantalla", "completa", si)


func _ready() -> void:
	add_theme_stylebox_override(&"panel", Estilo.fondo_menu())
	var todo := VBoxContainer.new()
	todo.add_theme_constant_override(&"separation", 16)
	add_child(todo)
	Estilo.letrero("Opciones", 28, todo)
	var lados := HBoxContainer.new()
	lados.add_theme_constant_override(&"separation", 48)
	todo.add_child(lados)
	_poner_generales(lados)
	_poner_teclas(lados)
	todo.add_child(Estilo.boton("Volver", cerrar.emit))
	visibility_changed.connect(_al_mostrar)
	_escribir_teclas()


func _al_mostrar() -> void:
	esperando = &""
	_escribir_teclas()
	_aviso.text = AYUDA
	if is_visible_in_tree():
		_pantalla.set_pressed_no_signal(get_window().mode == Window.MODE_FULLSCREEN)


func _poner_generales(en: Control) -> void:
	var columna := VBoxContainer.new()
	columna.custom_minimum_size.x = 380
	columna.add_theme_constant_override(&"separation", 10)
	en.add_child(columna)
	Estilo.letrero("Volumen", 20, columna)
	for bus in VOLUMENES:
		_deslizador(columna, VOLUMENES[bus], 0.0, 1.0, Sonido.volumen(bus), Sonido.poner_volumen.bind(bus))
	columna.add_child(HSeparator.new())
	Estilo.letrero("Pantalla y cámara", 20, columna)
	_pantalla = _interruptor(columna, "Pantalla completa", get_window().mode == Window.MODE_FULLSCREEN,
		func(si: bool) -> void: poner_pantalla_completa(get_window(), si))
	_interruptor(columna, "Mover la cámara con los bordes", CamaraRts.con_bordes, func(si: bool) -> void:
		CamaraRts.con_bordes = si
		Ajustes.poner("camara", "bordes", si))
	_interruptor(columna, "Frases de los soldados", LetrerosMapa.con_frases, func(si: bool) -> void:
		LetrerosMapa.con_frases = si
		Ajustes.poner("pantalla", "frases", si))
	_deslizador(columna, "Rapidez de la cámara", 0.5, 2.0, CamaraRts.rapidez, func(valor: float) -> void:
		CamaraRts.rapidez = valor
		Ajustes.poner("camara", "rapidez", valor))


func _deslizador(en: Control, texto: String, desde: float, hasta: float, valor: float, al_mover: Callable) -> void:
	var fila := HBoxContainer.new()
	en.add_child(fila)
	Estilo.letrero(texto, 16, fila).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var cuanto := Estilo.letrero("%d %%" % roundi(valor * 100.0), 16, fila)
	var barra := HSlider.new()
	barra.name = texto
	barra.min_value = desde
	barra.max_value = hasta
	barra.step = 0.05
	barra.value = valor
	barra.custom_minimum_size.y = 24
	barra.focus_mode = Control.FOCUS_NONE
	barra.value_changed.connect(func(nuevo: float) -> void:
		cuanto.text = "%d %%" % roundi(nuevo * 100.0)
		al_mover.call(nuevo))
	en.add_child(barra)


func _interruptor(en: Control, texto: String, valor: bool, al_cambiar: Callable) -> CheckButton:
	var nuevo := CheckButton.new()
	nuevo.name = texto
	nuevo.text = texto
	nuevo.button_pressed = valor
	nuevo.focus_mode = Control.FOCUS_NONE
	nuevo.toggled.connect(al_cambiar)
	en.add_child(nuevo)
	return nuevo


func _poner_teclas(en: Control) -> void:
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override(&"separation", 10)
	en.add_child(columna)
	Estilo.letrero("Teclas", 20, columna)
	_aviso = Estilo.letrero(AYUDA, 15, columna)
	var marco := ScrollContainer.new()
	marco.custom_minimum_size = Vector2(470, ALTO_TECLAS)
	marco.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	columna.add_child(marco)
	var lista := VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	marco.add_child(lista)
	for grupo in Acciones.NOMBRES:
		Estilo.letrero(grupo, 16, lista).modulate = Color(0.55, 0.95, 0.75)
		for accion: StringName in Acciones.NOMBRES[grupo]:
			var fila := HBoxContainer.new()
			lista.add_child(fila)
			Estilo.letrero("   " + Acciones.NOMBRES[grupo][accion], 16, fila).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var boton := Estilo.boton("", _esperar.bind(accion))
			boton.custom_minimum_size = Vector2(150, 32)
			fila.add_child(boton)
			_teclas[accion] = boton
			var margen := Control.new()
			margen.custom_minimum_size.x = 8
			fila.add_child(margen)
	columna.add_child(Estilo.boton_seguro("Volver a las teclas originales", "¿Seguro? Pulsa otra vez", func() -> void:
		Acciones.restablecer()
		_avisar_cambio("Teclas originales.")))


func _esperar(accion: StringName) -> void:
	esperando = accion
	_escribir_teclas()
	_aviso.text = "Pulsa la tecla para: %s.   Esc: dejarla igual" % Acciones.nombre(accion).to_lower()


## Antes que nadie, para que la tecla no haga además lo suyo.
func _input(evento: InputEvent) -> void:
	var tecla := evento as InputEventKey
	if not esperando or tecla == null or not is_visible_in_tree():
		return
	get_viewport().set_input_as_handled()
	if not tecla.pressed or tecla.echo:
		return
	var nueva := tecla.physical_keycode
	if nueva == KEY_ESCAPE:
		_avisar_cambio(AYUDA)
	elif nueva in Acciones.RESERVADAS:
		_aviso.text = "Esa no se puede: los números son de los grupos, y Mayús, Ctrl y Alt acompañan clics."
	else:
		var accion := esperando
		var otra := Acciones.cambiar(accion, nueva)
		_avisar_cambio("Listo." if not otra else "Esa la usaba «%s»: ahora tiene %s." % [Acciones.nombre(otra), Acciones.letrero(otra)])


func _avisar_cambio(texto: String) -> void:
	esperando = &""
	_escribir_teclas()
	_aviso.text = texto
	get_tree().call_group(Acciones.GRUPO, &"poner_teclas")


func _escribir_teclas() -> void:
	for accion in _teclas:
		_teclas[accion].text = "..." if accion == esperando else Acciones.letrero(accion)
