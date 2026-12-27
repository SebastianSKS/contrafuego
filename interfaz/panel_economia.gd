extends PanelContainer
## Arriba a la derecha: suministros, lo que se cobra y los botones de construir.

const DURA_ENTREGA := 3000

signal construir(indice: int)
signal apoyo(cual: int)
signal menu

var _suministros := Label.new()
var _ingreso := Label.new()
## Lo último que entregaron los camiones, un momento junto a la cuenta.
var _entregado := 0
var _entrega_en := -DURA_ENTREGA

var _botones: Array[Button] = []
var _catalogo: Array[DatosEdificio] = []
## Uno por apoyo aéreo, en el orden de Aviacion.CATALOGO.
var _apoyos: Array[Button] = []
const TECLAS_APOYO: Array[StringName] = [&"apoyo_avion", &"apoyo_helicoptero"]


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
	for i in Aviacion.CATALOGO.size():
		var boton := Estilo.boton("", func() -> void: apoyo.emit(i))
		boton.tooltip_text = Aviacion.CATALOGO[i].descripcion
		boton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		columna.add_child(boton)
		_apoyos.append(boton)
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
	for i in _apoyos.size():
		var texto := texto_apoyo(simulacion, i)
		if _apoyos[i].text != texto:
			_apoyos[i].text = texto
		_apoyos[i].modulate = Color.WHITE if simulacion.aviacion.impedimento(simulacion, ControlOrdenes.BANDO, i,
			simulacion.nucleo(ControlOrdenes.BANDO).centro() if simulacion.nucleo(ControlOrdenes.BANDO) else Vector2.ZERO) == Simulacion.Impedimento.NINGUNO \
			else Estilo.COLOR_IMPEDIDO


## Lo que cuesta, cuánto falta para volver a pedirlo o, si ya está arriba, que se puede mover.
static func texto_apoyo(simulacion: Simulacion, cual: int) -> String:
	var datos := Aviacion.CATALOGO[cual]
	var tecla := Estilo.tecla(TECLAS_APOYO[cual])
	if cual == Aviacion.HELICOPTERO and simulacion.aviacion.de(ControlOrdenes.BANDO, cual):
		return "%s: moverlo   (%s)" % [datos.nombre, tecla]
	var falta := ceili(float(simulacion.aviacion.listo_en[ControlOrdenes.BANDO][cual] - simulacion.tick) / Simulacion.TICKS_POR_SEGUNDO)
	return "%s: en %d s" % [datos.nombre, falta] if falta > 0 else "%s: %d   (%s)" % [datos.nombre, datos.costo, tecla]
