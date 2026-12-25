extends PanelContainer
## Arriba a la derecha: suministros, lo que se cobra y los botones de construir.

signal construir(indice: int)

const COLOR_FALTA := Color(1.0, 1.0, 1.0, 0.5)

const COLORES_BOTON: Dictionary[StringName, Color] = {
	&"normal": Color(0.2, 0.27, 0.29),
	&"hover": Color(0.28, 0.38, 0.4),
	&"pressed": Color(0.14, 0.45, 0.45),
}

var _suministros := Label.new()
var _ingreso := Label.new()
var _botones: Array[Button] = []
var _catalogo: Array[DatosEdificio] = []


func _ready() -> void:
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0.05, 0.07, 0.08, 0.78)
	fondo.set_corner_radius_all(4)
	fondo.set_content_margin_all(12)
	add_theme_stylebox_override(&"panel", fondo)
	_suministros.add_theme_font_size_override(&"font_size", 24)
	_ingreso.add_theme_font_size_override(&"font_size", 15)


func preparar(catalogo: Array[DatosEdificio]) -> void:
	_catalogo = catalogo
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override(&"separation", 6)
	add_child(columna)
	columna.add_child(_suministros)
	columna.add_child(_ingreso)
	for i in catalogo.size():
		var boton := Button.new()
		var tecla := OS.get_keycode_string(Acciones.TECLAS[ControlOrdenes.TECLAS_CONSTRUIR[i]])
		boton.text = "%s: %d   (%s)" % [catalogo[i].nombre, catalogo[i].costo, tecla]
		boton.tooltip_text = catalogo[i].descripcion
		boton.custom_minimum_size = Vector2(190, 38)
		boton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		# Con foco, Espacio lo pulsaría en vez de pausar.
		boton.focus_mode = Control.FOCUS_NONE
		for estado: StringName in [&"normal", &"hover", &"pressed"]:
			boton.add_theme_stylebox_override(estado, _fondo_boton(COLORES_BOTON[estado]))
		boton.pressed.connect(func() -> void: construir.emit(i))
		columna.add_child(boton)
		_botones.append(boton)


func _fondo_boton(color: Color) -> StyleBoxFlat:
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = color
	fondo.set_corner_radius_all(4)
	fondo.content_margin_left = 12
	fondo.content_margin_right = 12
	return fondo


func actualizar(simulacion: Simulacion) -> void:
	var economia := simulacion.economia
	var tengo := economia.suministros[ControlOrdenes.BANDO]
	_suministros.text = "Suministros: %d" % tengo
	_ingreso.text = "+%d por minuto     Puntos: %d de %d" % [
		economia.pago_por_minuto(ControlOrdenes.BANDO),
		economia.puntos_de(ControlOrdenes.BANDO), economia.puntos.size()]
	for i in _botones.size():
		_botones[i].modulate = Color.WHITE if tengo >= _catalogo[i].costo else COLOR_FALTA
