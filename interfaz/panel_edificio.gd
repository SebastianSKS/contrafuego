extends PanelContainer
## Abajo al centro: el edificio propio elegido, sus soldados y la cola de reclutas.

signal reclutar(cual: int)
signal cancelar

## Botones por renglón: los ocho soldados del Cuartel no caben en uno.
const POR_FILA := 4

var _titulo := Label.new()
var _estado := Label.new()
var _avance := ProgressBar.new()
var _fila := GridContainer.new()
var _cancelar: Button
var _botones: Array[Button] = []
## De qué tipo de edificio son los botones que se ven.
var _datos: DatosEdificio


func _ready() -> void:
	add_theme_stylebox_override(&"panel", Estilo.fondo_panel())
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override(&"separation", 8)
	add_child(columna)
	_titulo.add_theme_font_size_override(&"font_size", 20)
	_estado.add_theme_font_size_override(&"font_size", 15)
	_avance.custom_minimum_size.y = 10
	_avance.max_value = 1.0
	_avance.step = 0.001
	_avance.show_percentage = false
	_fila.columns = POR_FILA
	_fila.add_theme_constant_override(&"h_separation", 8)
	_fila.add_theme_constant_override(&"v_separation", 8)
	_cancelar = Estilo.boton("Cancelar el último", func() -> void: cancelar.emit())
	for parte: Control in [_titulo, _estado, _avance, _fila]:
		columna.add_child(parte)
	add_to_group(Acciones.GRUPO)
	hide()


## Los botones se vuelven a hacer la próxima vez que se dibuje.
func poner_teclas() -> void:
	_datos = null


func actualizar(simulacion: Simulacion, seleccion: Seleccion) -> void:
	var edificio := simulacion.edificio(seleccion.edificio)
	visible = edificio != null
	if edificio == null:
		return
	if edificio.datos != _datos:
		_poner_botones(edificio.datos)
	_titulo.text = "%s     Vida: %d de %d" % [
		edificio.datos.nombre, ceili(edificio.vida), edificio.datos.vida]
	if Fortines.es_fortin(edificio) and edificio.terminado():
		_titulo.text += "     Gente: %d de %d" % [Fortines.gente(edificio), edificio.datos.dotacion]
	_estado.text = descripcion(edificio)
	_avance.visible = not edificio.terminado() or not edificio.cola.is_empty()
	_avance.value = edificio.avance_recluta if edificio.terminado() else edificio.avance
	_fila.visible = edificio.terminado() and not _botones.is_empty()
	_cancelar.visible = not edificio.cola.is_empty()
	for i in _botones.size():
		_botones[i].modulate = Color.WHITE if simulacion.impedimento_recluta(edificio, i) \
			== Simulacion.Impedimento.NINGUNO else Estilo.COLOR_IMPEDIDO


static func descripcion(edificio: Edificio) -> String:
	if not edificio.terminado():
		return "En construcción"
	if edificio.cola.is_empty():
		if edificio.datos.recluta.is_empty():
			return edificio.datos.descripcion
		return edificio.datos.descripcion + " Clic derecho en el suelo: a dónde irán."
	var nombres: PackedStringArray = []
	for cual in edificio.cola:
		nombres.append(edificio.datos.recluta[cual].nombre)
	return "Preparando: " + ", ".join(nombres)


func _poner_botones(datos: DatosEdificio) -> void:
	_datos = datos
	if _cancelar.get_parent():
		_fila.remove_child(_cancelar)
	for boton in _botones:
		boton.queue_free()
	_botones.clear()
	for i in datos.recluta.size():
		var boton := Estilo.boton("%s: %d   (%s)" % [datos.recluta[i].nombre, datos.recluta[i].costo,
			Estilo.tecla(ControlOrdenes.TECLAS_RECLUTAR[i])], func() -> void: reclutar.emit(i))
		_fila.add_child(boton)
		_botones.append(boton)
	_fila.add_child(_cancelar)


func _exit_tree() -> void:
	# Sin edificio elegido no está en ninguna parte y nadie más lo liberaría.
	if not _cancelar.get_parent():
		_cancelar.free()
