class_name PanelPartidas
extends PanelContainer
## La lista de partidas guardadas, para abrir una, borrarla o guardar encima.

signal abrir(ruta: String)
signal guardar(ruta: String, nombre: String)
signal cerrar

const ANCHO := 760
const ALTO := 430
const SUAVE := Color(1.0, 1.0, 1.0, 0.65)

## Si al abrir una se pierde la partida en curso: entonces se pregunta.
var hay_partida := false

var _titulo: Label
var _aviso: Label
var _nueva: HBoxContainer
var _nombre: LineEdit
var _filas: VBoxContainer
var _guardando := false


func _ready() -> void:
	add_theme_stylebox_override(&"panel", Estilo.fondo_menu())
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override(&"separation", 14)
	add_child(columna)
	_titulo = Estilo.titulo("", 34, columna)
	_aviso = Estilo.letrero("", 16, columna)
	_nueva = HBoxContainer.new()
	_nueva.add_theme_constant_override(&"separation", 8)
	columna.add_child(_nueva)
	_nombre = LineEdit.new()
	_nombre.max_length = 40
	_nombre.placeholder_text = "Nombre de la partida"
	_nombre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nombre.text_submitted.connect(func(_texto: String) -> void: _guardar_nueva())
	_nueva.add_child(_nombre)
	_nueva.add_child(Estilo.boton("Guardar como nueva", _guardar_nueva))
	var marco := ScrollContainer.new()
	marco.custom_minimum_size = Vector2(ANCHO, ALTO)
	marco.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	columna.add_child(marco)
	_filas = VBoxContainer.new()
	_filas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_filas.add_theme_constant_override(&"separation", 8)
	marco.add_child(_filas)
	columna.add_child(Estilo.boton("Volver", cerrar.emit))


func para_cargar() -> void:
	_guardando = false
	_titulo.text = "CARGAR PARTIDA"
	_nueva.hide()
	_listar()
	show()


func para_guardar(nombre: String) -> void:
	_guardando = true
	_titulo.text = "GUARDAR PARTIDA"
	_nombre.text = nombre
	_nueva.show()
	_listar()
	show()


## Dice cómo salió lo último y vuelve a leer la carpeta.
func avisar(texto: String) -> void:
	_listar()
	if texto:
		_aviso.text = texto


func _guardar_nueva() -> void:
	guardar.emit(Guardado.ruta_nueva(), _nombre.text.strip_edges())


func _listar() -> void:
	for fila in _filas.get_children():
		_filas.remove_child(fila)
		fila.queue_free()
	var todas := Guardado.lista()
	_aviso.text = "%d guardadas" % todas.size() if todas.size() > 1 else "Una guardada" if todas else "Todavía no hay partidas guardadas."
	for partida in todas:
		# El guardado rápido es de su tecla: desde aquí no se escribe encima.
		if not (_guardando and partida.rapida):
			_filas.add_child(_fila(partida))


func _fila(partida: Dictionary) -> Control:
	var marco := PanelContainer.new()
	marco.add_theme_stylebox_override(&"panel", Estilo.placa(Estilo.COLOR_CASILLA, Estilo.COLOR_BORDE))
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override(&"separation", 8)
	marco.add_child(fila)
	var textos := VBoxContainer.new()
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(textos)
	var titulo := Estilo.letrero(nombre_de(partida), 18, textos)
	titulo.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	Estilo.letrero(detalle_de(partida), 14, textos).modulate = SUAVE
	var ruta: String = partida.ruta
	if _guardando:
		fila.add_child(Estilo.boton_seguro("Reemplazar", "¿Seguro?", func() -> void:
			guardar.emit(ruta, _nombre.text.strip_edges())))
	elif hay_partida:
		fila.add_child(Estilo.boton_seguro("Cargar", "¿Dejar la actual?", abrir.emit.bind(ruta)))
	else:
		fila.add_child(Estilo.boton("Cargar", abrir.emit.bind(ruta)))
	fila.add_child(Estilo.boton_seguro("Borrar", "¿Borrarla?", func() -> void:
		var fallo := Guardado.borrar(ruta)
		avisar("No se pudo borrar: %s." % error_string(fallo) if fallo else "Partida borrada.")))
	return marco


static func nombre_de(partida: Dictionary) -> String:
	if partida.rapida:
		return "Guardado rápido"
	return partida.ficha.nombre if partida.ficha.get("nombre") else partida.ficha.get("ciudad", "Partida guardada")


static func detalle_de(partida: Dictionary) -> String:
	var local: int = partida.fecha + Time.get_time_zone_from_system().bias * 60
	var fecha := Time.get_datetime_dict_from_unix_time(local)
	var cuando := "%02d/%02d/%d %02d:%02d" % [fecha.day, fecha.month, fecha.year, fecha.hour, fecha.minute]
	var ficha: Dictionary = partida.ficha
	if ficha.is_empty():
		return cuando
	return "%s   %s   %s   %s%s   %s de juego" % [cuando, ficha.get("ciudad", ""), ficha.get("bando", ""),
		ficha.get("dificultad", ""), "   %s" % ficha.modo if ficha.get("modo", "Destrucción") != "Destrucción" else "", preload("res://interfaz/grafica_tropas.gd").reloj(int(ficha.get("tick", 0)))]
