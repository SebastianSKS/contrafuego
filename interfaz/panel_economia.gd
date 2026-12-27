extends PanelContainer
## Arriba a la derecha: suministros, lo que se cobra y los botones de construir.

const DURA_ENTREGA := 3000

signal construir(indice: int)
signal menu

var _suministros := Label.new()
var _ingreso := Label.new()
## Lo último que entregaron los camiones, un momento junto a la cuenta.
var _entregado := 0
var _entrega_en := -DURA_ENTREGA

var _botones: Array[Button] = []
var _catalogo: Array[DatosEdificio] = []


func _ready() -> void:
	add_theme_stylebox_override(&"panel", Estilo.fondo_panel())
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
		var boton := Estilo.boton("", func() -> void: construir.emit(i))
		boton.tooltip_text = catalogo[i].descripcion
		boton.custom_minimum_size.x = 190
		boton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		columna.add_child(boton)
		_botones.append(boton)
	columna.add_child(Estilo.boton("Menú   (Esc)", menu.emit))
	add_to_group(Acciones.GRUPO)
	poner_teclas()


func poner_teclas() -> void:
	for i in _botones.size():
		_botones[i].text = "%s: %d   (%s)" % [_catalogo[i].nombre, _catalogo[i].costo,
			Estilo.tecla(ControlOrdenes.TECLAS_CONSTRUIR[i])]


## Un camión acaba de entregar.
func sumar(cantidad: int) -> void:
	var ahora := Time.get_ticks_msec()
	_entregado = cantidad + (_entregado if ahora - _entrega_en < DURA_ENTREGA else 0)
	_entrega_en = ahora


func actualizar(simulacion: Simulacion) -> void:
	var economia := simulacion.economia
	var tengo := economia.suministros[ControlOrdenes.BANDO]
	_suministros.text = "Suministros: %d" % tengo
	if Time.get_ticks_msec() - _entrega_en < DURA_ENTREGA:
		_suministros.text += "   +%d" % _entregado
	_ingreso.text = "+%d por minuto     Puntos: %d de %d\nTropas: %d de %d" % [
		economia.pago_por_minuto(ControlOrdenes.BANDO),
		economia.puntos_de(ControlOrdenes.BANDO), economia.puntos.size(),
		simulacion.tropas(ControlOrdenes.BANDO), Simulacion.TROPAS_MAXIMAS]
	for i in _botones.size():
		_botones[i].modulate = Color.WHITE if tengo >= _catalogo[i].costo else Estilo.COLOR_IMPEDIDO
