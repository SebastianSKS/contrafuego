extends PanelContainer
## Arriba a la derecha: suministros, lo que se cobra y las casillas de construir.

const DURA_ENTREGA := 3000
const POR_FILA := 4

signal construir(indice: int)
signal apoyo(cual: int)
signal menu
signal ritmo(hacia: int)
signal ayuda

var _suministros := Label.new()
var _ingreso: Label
var _puntos: Label
var _tropas: Label
## Lo último que entregaron los camiones, un momento junto a la cuenta.
var _entregado := 0
var _entrega_en := -DURA_ENTREGA

var _botones: Array[Casilla] = []
var _catalogo: Array[DatosEdificio] = []
## Una por apoyo aéreo, en el orden de Aviacion.CATALOGO.
var _apoyos: Array[Casilla] = []
var _ayuda: Button
var _ritmo: Label
const TECLAS_APOYO: Array[StringName] = [&"apoyo_avion", &"apoyo_helicoptero", &"apoyo_paracaidistas"]


func _ready() -> void:
	add_theme_stylebox_override(&"panel", Estilo.fondo_panel())


func preparar(faccion: DatosFaccion) -> void:
	_catalogo = faccion.edificios
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override(&"separation", 8)
	add_child(columna)
	_poner_cuentas(columna)
	var rejilla := GridContainer.new()
	rejilla.columns = POR_FILA
	rejilla.add_theme_constant_override(&"h_separation", 6)
	rejilla.add_theme_constant_override(&"v_separation", 6)
	columna.add_child(rejilla)
	for i in _catalogo.size():
		var datos := _catalogo[i]
		_botones.append(Casilla.de(faccion.retrato_de(datos.icono), datos.nombre, datos.costo, datos.descripcion, construir.emit.bind(i)))
		rejilla.add_child(_botones[i])
	for i in Aviacion.CATALOGO.size():
		var datos := Aviacion.CATALOGO[i]
		_apoyos.append(Casilla.de(faccion.retrato_de(datos.icono), datos.nombre, datos.costo, datos.descripcion, apoyo.emit.bind(i)))
		rejilla.add_child(_apoyos[i])
	_poner_ritmo(columna)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override(&"separation", 6)
	columna.add_child(fila)
	_ayuda = Estilo.boton("", ayuda.emit)
	fila.add_child(_ayuda)
	fila.add_child(Estilo.boton("Menú   (Esc)", menu.emit))
	for boton: Button in fila.get_children():
		boton.custom_minimum_size.y = 32
		boton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_to_group(Acciones.GRUPO)
	poner_teclas()


## Un renglón: lo que tienes y cobras, tus banderas y tu gente.
func _poner_cuentas(en: Control) -> void:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override(&"separation", 6)
	en.add_child(fila)
	Estilo.simbolo(preload("res://arte/iconos/suministros.svg"), 24, Estilo.AMARILLO, fila)
	_suministros.add_theme_font_override(&"font", Estilo.NEGRITA)
	_suministros.add_theme_font_size_override(&"font_size", 25)
	_suministros.add_theme_color_override(&"font_color", Estilo.AMARILLO)
	fila.add_child(_suministros)
	_ingreso = Estilo.letrero("", 14, fila)
	_ingreso.add_theme_color_override(&"font_color", Estilo.SUAVE)
	_ingreso.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Estilo.simbolo(preload("res://arte/iconos/bandera.svg"), 19, Estilo.HUESO, fila)
	_ingreso.mouse_filter = Control.MOUSE_FILTER_PASS
	_puntos = Estilo.letrero("", 17, fila)
	_puntos.tooltip_text = "Banderas tuyas. Cada una da suministros"
	Estilo.simbolo(preload("res://arte/iconos/tropas.svg"), 19, Estilo.HUESO, fila)
	_tropas = Estilo.letrero("", 17, fila)
	_tropas.tooltip_text = "Tropas tuyas, y cuántas puedes tener"
	for letrero: Label in [_puntos, _tropas]:
		letrero.mouse_filter = Control.MOUSE_FILTER_PASS


## Más despacio o más rápido, siempre a la mano.
func _poner_ritmo(en: Control) -> void:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override(&"separation", 6)
	en.add_child(fila)
	for hacia: int in [-1, 1]:
		var boton := Estilo.boton("−" if hacia < 0 else "+", ritmo.emit.bind(hacia))
		boton.custom_minimum_size = Vector2(44, 28)
		fila.add_child(boton)
	_ritmo = Estilo.letrero("", 15, fila)
	_ritmo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ritmo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fila.move_child(_ritmo, 1)


func poner_teclas() -> void:
	for i in _botones.size():
		_botones[i].tecla = Estilo.tecla(ControlOrdenes.TECLAS_CONSTRUIR[i])
	for i in _apoyos.size():
		_apoyos[i].tecla = Estilo.tecla(TECLAS_APOYO[i])
	_ayuda.text = "Controles   (%s)" % Estilo.tecla(&"ver_panel")


## Un camión acaba de entregar.
func sumar(cantidad: int) -> void:
	var ahora := Time.get_ticks_msec()
	_entregado = cantidad + (_entregado if ahora - _entrega_en < DURA_ENTREGA else 0)
	_entrega_en = ahora


func actualizar(simulacion: Simulacion) -> void:
	var economia := simulacion.economia
	var tengo := economia.suministros[ControlOrdenes.BANDO]
	_suministros.text = str(tengo)
	_ritmo.text = "Ritmo: %s" % Ritmo.nombre().to_lower()
	_ritmo.modulate = Color.WHITE if Ritmo.lugar() == 1 else Estilo.AMARILLO
	if Time.get_ticks_msec() - _entrega_en < DURA_ENTREGA:
		_suministros.text += " +%d" % _entregado
	var camiones := Convoyes.por_minuto(simulacion, ControlOrdenes.BANDO)
	_ingreso.text = "+%d/min" % (economia.pago_por_minuto(ControlOrdenes.BANDO) + camiones) if simulacion.zonas.produce() else "en el tope"
	_ingreso.tooltip_text = "Tus camiones de la retaguardia: %d de esos" % camiones
	_puntos.text = "%d/%d" % [economia.puntos_de(ControlOrdenes.BANDO), economia.puntos.size()]
	_tropas.text = "%d/%d" % [simulacion.tropas(ControlOrdenes.BANDO), Simulacion.TROPAS_MAXIMAS]
	for i in _botones.size():
		_botones[i].costo = simulacion.costo(_catalogo[i], ControlOrdenes.BANDO)
		_botones[i].modulate = Color.WHITE if tengo >= _botones[i].costo else Estilo.COLOR_IMPEDIDO
		if _catalogo[i].avanzada:
			_botones[i].nota = "3 de 3" if simulacion.avanzadas(ControlOrdenes.BANDO) >= Simulacion.AVANZADAS else ""
	var nucleo := simulacion.nucleo(ControlOrdenes.BANDO)
	for i in _apoyos.size():
		_apoyos[i].nota = nota_de_apoyo(simulacion, i)
		_apoyos[i].modulate = Color.WHITE if simulacion.aviacion.impedimento(simulacion, ControlOrdenes.BANDO, i,
			nucleo.centro() if nucleo else Vector2.ZERO) == Simulacion.Impedimento.NINGUNO else Estilo.COLOR_IMPEDIDO


## Cuánto falta para volver a pedirlo o, si ya está arriba, que se puede mover.
static func nota_de_apoyo(simulacion: Simulacion, cual: int) -> String:
	if cual == Aviacion.HELICOPTERO and simulacion.aviacion.de(ControlOrdenes.BANDO, cual):
		return "Moverlo"
	var falta := ceili(float(simulacion.aviacion.listo_en[ControlOrdenes.BANDO][cual] - simulacion.tick) / Simulacion.TICKS_POR_SEGUNDO)
	return "%d s" % falta if falta > 0 else ""
