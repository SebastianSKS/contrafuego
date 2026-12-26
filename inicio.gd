extends Control
## Lo primero que se ve: elegir en qué ciudad jugar o seguir la partida guardada.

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

@onready var _lista: HBoxContainer = $Centro/Columna/Ciudades
@onready var _aviso: Label = $Centro/Columna/Aviso
@onready var _continuar: Button = $Centro/Columna/Botones/Continuar


func _ready() -> void:
	for ciudad in ciudades:
		_lista.add_child(_ficha(ciudad))
	_continuar.visible = Guardado.existe()
	_continuar.pressed.connect(_seguir)
	$Centro/Columna/Botones/Salir.pressed.connect(func() -> void: get_tree().quit())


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
	var marco := PanelContainer.new()
	marco.name = ciudad.resource_path.get_file().get_basename()
	marco.add_theme_stylebox_override(&"panel", Estilo.fondo_panel())
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override(&"separation", 10)
	marco.add_child(columna)
	var plano := TextureRect.new()
	plano.texture = ImageTexture.create_from_image(plano_de(ciudad))
	plano.custom_minimum_size = Vector2(LADO_VISTA, LADO_VISTA)
	plano.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plano.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	columna.add_child(plano)
	var nombre := Label.new()
	nombre.text = ciudad.nombre
	nombre.add_theme_font_size_override(&"font_size", 24)
	columna.add_child(nombre)
	var texto := Label.new()
	texto.text = ciudad.descripcion
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.custom_minimum_size = Vector2(LADO_VISTA, 76)
	columna.add_child(texto)
	var boton := Estilo.boton("Jugar aquí", jugar.bind(ciudad))
	boton.name = "Jugar"
	columna.add_child(boton)
	return marco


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
