extends Control
## Lo primero que se ve: elegir bando, dificultad y ciudad, pedir un mapa nuevo o seguir una partida guardada.

const JUEGO := "res://principal.tscn"
const Principal := preload("res://principal.gd")
const LADO_VISTA := 266

@export var ciudades: Array[DatosMapa]
## Una por bando: sus colores marcan cada base en el plano.
@export var facciones: Array[DatosFaccion]
@export var dificultades: Array[DatosDificultad]

## El mapa generado que se enseña, o null mientras se traza.
var generado: DatosMapa

var _partidas := PanelPartidas.new()
var _opciones := PanelOpciones.new()
var _del_bando: Label
var _de_la_dificultad: Label
var _de_como: Label
## Por ciudad: su recuadro y su plano sin marcas. Al cambiar de bando cambian los colores.
var _planos: Dictionary[DatosMapa, TextureRect] = {}
var _sin_marcas: Dictionary[DatosMapa, Image] = {}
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
	PanelOpciones.aplicar(get_window())
	Principal.lado = clampi(Ajustes.leer("partida", "bando", 0), 0, 1)
	var nivel: String = Ajustes.leer("partida", "dificultad", "Normal")
	var cual := maxi(dificultades.find_custom(func(d: DatosDificultad) -> bool: return d.nombre == nivel), 0)
	Principal.dificultad = dificultades[cual]
	Principal.por_puntos = Ajustes.leer("partida", "conquista", false)
	_poner_elecciones(cual)
	for ciudad in ciudades:
		_lista.add_child(_ficha(ciudad))
	_lista.add_child(_ficha_generada())
	trazar(randi_range(1, GeneradorMapas.NUMERO_MAXIMO))
	_continuar.pressed.connect(func() -> void: _seguir(Guardado.lista()[0].ruta))
	var botones := $Centro/Columna/Botones
	for boton: Button in [Estilo.boton("Partidas guardadas", func() -> void: _ver(_partidas, _partidas.para_cargar)),
			Estilo.boton("Opciones", func() -> void: _ver(_opciones, _opciones.show))]:
		boton.name = boton.text.get_slice(" ", 0)
		boton.custom_minimum_size = Vector2(150, 46)
		boton.add_theme_font_size_override(&"font_size", 18)
		botones.add_child(boton)
		botones.move_child(boton, botones.get_child_count() - 2)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centro)
	for panel: Control in [_partidas, _opciones]:
		centro.add_child(panel)
		panel.cerrar.connect(_volver)
	_partidas.abrir.connect(_seguir)
	_volver()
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


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed(&"cancelar"):
		_volver()
	elif evento.is_action_pressed(&"pantalla_completa"):
		PanelOpciones.poner_pantalla_completa(get_window(), get_window().mode != Window.MODE_FULLSCREEN)


func _ver(panel: Control, preparar: Callable) -> void:
	$Centro.hide()
	preparar.call()
	panel.show()


func _volver() -> void:
	_partidas.hide()
	_opciones.hide()
	_continuar.visible = not Guardado.lista().is_empty()
	$Centro.show()


## A la izquierda, con quién juegas; a la derecha, qué tan difícil.
func _poner_elecciones(nivel: int) -> void:
	var fila := HBoxContainer.new()
	fila.name = "Elecciones"
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override(&"separation", 40)
	_lista.add_sibling(fila)
	_lista.get_parent().move_child(fila, _lista.get_index())
	_del_bando = _eleccion(fila, "Diriges a", facciones.map(func(f: DatosFaccion) -> String: return f.nombre),
		Principal.lado, elegir_bando)
	_de_la_dificultad = _eleccion(fila, "Dificultad", dificultades.map(func(d: DatosDificultad) -> String: return d.nombre),
		nivel, elegir_dificultad)
	_de_como = _eleccion(fila, "Se gana por", ["Destrucción", "Conquista"], int(Principal.por_puntos), elegir_como)
	_describir()


func _eleccion(en: Control, titulo: String, textos: Array, elegida: int, al_elegir: Callable) -> Label:
	var columna := VBoxContainer.new()
	en.add_child(columna)
	var fila := HBoxContainer.new()
	fila.name = "Fila"
	fila.add_theme_constant_override(&"separation", 8)
	columna.add_child(fila)
	Estilo.letrero(titulo, 18, fila)
	Estilo.opciones(fila, textos, elegida, al_elegir)
	var texto := Estilo.letrero("", 15, columna)
	texto.custom_minimum_size.x = 460
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.modulate.a = 0.75
	return texto


func elegir_bando(cual: int) -> void:
	Principal.lado = cual
	Ajustes.poner("partida", "bando", cual)
	_describir()
	for ciudad in _planos:
		_planos[ciudad].texture = ImageTexture.create_from_image(plano_de(ciudad))


func elegir_dificultad(cual: int) -> void:
	Principal.dificultad = dificultades[cual]
	Ajustes.poner("partida", "dificultad", dificultades[cual].nombre)
	_describir()


## 0, destruir el Puesto; 1, además por puntos.
func elegir_como(cual: int) -> void:
	Principal.por_puntos = cual == 1
	Ajustes.poner("partida", "conquista", Principal.por_puntos)
	_describir()


func _describir() -> void:
	_de_como.text = "Las banderas suman puntos y la central, el triple. Gana quien llegue primero a la meta." if Principal.por_puntos \
		else "Gana quien destruya el Puesto de Mando del otro."
	_del_bando.text = facciones[Principal.lado].descripcion
	_de_la_dificultad.text = Principal.dificultad.descripcion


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
	var anterior: DatosMapa = _planos.find_key(_plano)
	_planos.erase(anterior)
	_sin_marcas.erase(anterior)
	_planos[generado] = _plano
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


func _seguir(cual: String) -> void:
	var leida := Principal.leer_guardada(cual)
	if leida.has("problema"):
		_partidas.avisar(leida.problema)
		_aviso.text = leida.problema
		return
	Principal.por_continuar = leida.datos
	get_tree().change_scene_to_file(JUEGO)


func _ficha(ciudad: DatosMapa) -> Control:
	var marco := _marco(ciudad.resource_path.get_file().get_basename())
	var columna := marco.get_child(0)
	_planos[ciudad] = _poner_plano(columna)
	_planos[ciudad].texture = ImageTexture.create_from_image(plano_de(ciudad))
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
	if not _sin_marcas.has(ciudad):
		_sin_marcas[ciudad] = PlanoMapa.imagen_de(ciudad)
	var imagen: Image = _sin_marcas[ciudad].duplicate()
	# En una ciudad grande, las marcas crecen para verse igual en la ficha.
	var veces := maxi(imagen.get_width() / 128, 1)
	for punto in ciudad.puntos_suministro:
		imagen.fill_rect(Rect2i(Vector2i(punto) - Vector2i(2, 2) * veces, Vector2i(4, 4) * veces), Color.WHITE)
	for bando in 2:
		var esquina := ciudad.puesto_jugador if bando == 0 else ciudad.puesto_enemigo
		var centro := esquina + Vector2i(2, 2)
		imagen.fill_rect(Rect2i(centro - Vector2i(3, 3) * veces, Vector2i(7, 7) * veces),
			facciones[(bando + Principal.lado) % 2].color.lightened(0.3))
	return imagen
