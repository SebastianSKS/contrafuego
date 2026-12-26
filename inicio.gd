extends Control
## Lo primero que se ve: elegir en qué ciudad jugar, pedir un mapa nuevo o seguir la partida guardada.

const JUEGO := "res://principal.tscn"
const Principal := preload("res://principal.gd")
const LADO_VISTA := 300
## Colores del plano de cada ciudad.
const COLORES: Dictionary[MapaSim.Celda, Color] = {
	MapaSim.Celda.SUELO: Color("5d5a36"),
	MapaSim.Celda.CAMINO: Color("86694a"),
	MapaSim.Celda.PUENTE: Color("a98a55"),
	MapaSim.Celda.AGUA: Color("24464f"),
	MapaSim.Celda.MURO_BAJO: Color("b3a67c"),
	MapaSim.Celda.MURO_ALTO: Color("9c5a3c"),
	MapaSim.Celda.EDIFICIO: Color("c9bfa8"),
	MapaSim.Celda.ARBOL: Color("3c4a28"),
	MapaSim.Celda.PATIO: Color("77736a"),
	MapaSim.Celda.ASFALTO: Color("45454a"),
	MapaSim.Celda.ESTORBO: Color("b58a2e"),
}

@export var ciudades: Array[DatosMapa]
## Una por bando: sus colores marcan cada base en el plano.
@export var facciones: Array[DatosFaccion]

## El mapa generado que se enseña, o null mientras se traza.
var generado: DatosMapa

var _plano: TextureRect
var _nombre: Label
var _texto: Label
var _numero: LineEdit
var _jugar_generado: Button
## Se traza en otro hilo: tarda cerca de un segundo. -1 si no hay ninguno en marcha.
var _trazando := -1
var _trazado: Array[DatosMapa] = [null]

@onready var _lista: HBoxContainer = $Centro/Columna/Ciudades
@onready var _aviso: Label = $Centro/Columna/Aviso
@onready var _continuar: Button = $Centro/Columna/Botones/Continuar


func _ready() -> void:
	for ciudad in ciudades:
		_lista.add_child(_ficha(ciudad))
	_lista.add_child(_ficha_generada())
	trazar(randi_range(1, GeneradorMapas.NUMERO_MAXIMO))
	_continuar.visible = Guardado.existe()
	_continuar.pressed.connect(_seguir)
	$Centro/Columna/Botones/Salir.pressed.connect(func() -> void: get_tree().quit())


func _process(_delta: float) -> void:
	if _trazando != -1 and WorkerThreadPool.is_task_completed(_trazando):
		WorkerThreadPool.wait_for_task_completion(_trazando)
		_trazando = -1
		_mostrar_generado()


func _exit_tree() -> void:
	if _trazando != -1:
		WorkerThreadPool.wait_for_task_completion(_trazando)
		_trazando = -1


## Empieza a trazar el mapa de ese número. Mientras tanto no se puede jugar ni pedir otro.
func trazar(numero: int) -> void:
	if _trazando != -1:
		return
	generado = null
	_aviso.text = "Elige en qué ciudad pelear"
	_numero.text = str(numero)
	_texto.text = "Trazando el mapa..."
	_jugar_generado.disabled = true
	_trazado[0] = null
	_trazando = WorkerThreadPool.add_task(func() -> void: _trazado[0] = GeneradorMapas.crear(numero))


func _mostrar_generado() -> void:
	generado = _trazado[0]
	if generado == null:
		_texto.text = "Con ese número no salió un mapa. Prueba otro."
		return
	_plano.texture = ImageTexture.create_from_image(plano_de(generado))
	_nombre.text = generado.nombre
	_texto.text = generado.descripcion
	_jugar_generado.disabled = false


## Lo que se escribió, si es un número que sirve.
func _pedir_numero() -> void:
	var texto := _numero.text.strip_edges()
	if texto.is_valid_int() and int(texto) >= 1 and int(texto) <= GeneradorMapas.NUMERO_MAXIMO:
		trazar(int(texto))
	else:
		_aviso.text = "Escribe un número del 1 al %d" % GeneradorMapas.NUMERO_MAXIMO


func jugar(ciudad: DatosMapa) -> void:
	Principal.ciudad = ciudad
	Principal.por_continuar = {}
	get_tree().change_scene_to_file(JUEGO)


func _seguir() -> void:
	var leida := Principal.leer_guardada()
	if leida.has("problema"):
		_aviso.text = leida.problema
		return
	Principal.por_continuar = leida.datos
	get_tree().change_scene_to_file(JUEGO)


func _ficha(ciudad: DatosMapa) -> Control:
	var marco := _marco(ciudad.resource_path.get_file().get_basename())
	var columna := marco.get_child(0)
	_poner_plano(columna).texture = ImageTexture.create_from_image(plano_de(ciudad))
	_poner_letrero(columna, 24).text = ciudad.nombre
	_poner_descripcion(columna).text = ciudad.descripcion
	_poner_jugar(columna, jugar.bind(ciudad))
	return marco


## Un mapa que no existía. Con el mismo número sale siempre el mismo.
func _ficha_generada() -> Control:
	var marco := _marco("generado")
	var columna := marco.get_child(0)
	_plano = _poner_plano(columna)
	_nombre = _poner_letrero(columna, 24)
	_nombre.text = "Mapa nuevo"
	_texto = _poner_descripcion(columna)
	_texto.custom_minimum_size.y = 28
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override(&"separation", 8)
	columna.add_child(fila)
	_poner_letrero(fila, 16).text = "Número"
	_numero = LineEdit.new()
	_numero.max_length = 6
	_numero.custom_minimum_size.x = 90
	_numero.tooltip_text = "Escríbelo y pulsa Entrar. El mismo número da siempre el mismo mapa"
	_numero.text_submitted.connect(func(_texto_nuevo: String) -> void: _pedir_numero())
	fila.add_child(_numero)
	var otro := Estilo.boton("Otro mapa", func() -> void: trazar(randi_range(1, GeneradorMapas.NUMERO_MAXIMO)))
	otro.name = "Otro"
	otro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(otro)
	_jugar_generado = _poner_jugar(columna, func() -> void: jugar(generado))
	return marco


func _marco(nombre: String) -> PanelContainer:
	var marco := PanelContainer.new()
	marco.name = nombre
	marco.add_theme_stylebox_override(&"panel", Estilo.fondo_panel())
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override(&"separation", 10)
	marco.add_child(columna)
	return marco


func _poner_plano(columna: Node) -> TextureRect:
	var plano := TextureRect.new()
	plano.custom_minimum_size = Vector2(LADO_VISTA, LADO_VISTA)
	plano.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plano.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	columna.add_child(plano)
	return plano


func _poner_letrero(en: Node, tamano: int) -> Label:
	var letrero := Label.new()
	letrero.add_theme_font_size_override(&"font_size", tamano)
	en.add_child(letrero)
	return letrero


func _poner_descripcion(columna: Node) -> Label:
	var texto := Label.new()
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.custom_minimum_size = Vector2(LADO_VISTA, 76)
	columna.add_child(texto)
	return texto


func _poner_jugar(columna: Node, al_pulsar: Callable) -> Button:
	var boton := Estilo.boton("Jugar aquí", al_pulsar)
	boton.name = "Jugar"
	columna.add_child(boton)
	return boton


## Un píxel por metro, con las bases y los puntos de suministro marcados.
func plano_de(ciudad: DatosMapa) -> Image:
	var alto := ciudad.filas.size()
	var imagen := Image.create_empty(ciudad.filas[0].length(), alto, false, Image.FORMAT_RGB8)
	for y in alto:
		for x in ciudad.filas[y].length():
			imagen.set_pixel(x, y, COLORES[MapaSim.SIMBOLOS[ciudad.filas[y][x]]])
	for punto in ciudad.puntos_suministro:
		imagen.fill_rect(Rect2i(Vector2i(punto) - Vector2i(2, 2), Vector2i(4, 4)), Color.WHITE)
	for bando in 2:
		var esquina := ciudad.puesto_jugador if bando == 0 else ciudad.puesto_enemigo
		imagen.fill_rect(Rect2i(esquina - Vector2i.ONE, Vector2i(7, 7)), facciones[bando].color.lightened(0.3))
	return imagen
