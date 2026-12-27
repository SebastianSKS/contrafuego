extends Control
## Lo primero que se ve: la portada con el menú y, al pedir una partida nueva, las
## elecciones de ejército, reglas y ciudad.

const JUEGO := "res://principal.tscn"
const Principal := preload("res://principal.gd")
const LADO_VISTA := 330
const LADO_MINIATURA := 52
## Por bando, la portada del menú.
const PORTADAS: Array[Texture2D] = [preload("res://arte/portada/litoral.webp"), preload("res://arte/portada/interior.webp")]
## La parte de la portada que sale en la tarjeta de cada ejército.
const RECORTE := Rect2(560, 465, 1240, 318)
const ANCHO_COLUMNA := 430
## La licencia de los símbolos (CC BY 3.0) pide decirlo dentro del juego.
const CREDITO := "Símbolos: Lorc, Delapouite, Skoll, Sbed y DarkZaitzev, de game-icons.net (CC BY 3.0), adaptados. Letra: Saira, de Omnibus-Type (OFL)."
const ELIGE := "Elige en qué ciudad pelear"

@export var ciudades: Array[DatosMapa]
## Una por bando: sus colores marcan cada base en el plano.
@export var facciones: Array[DatosFaccion]
@export var dificultades: Array[DatosDificultad]

## El mapa generado que se enseña, o null mientras se traza.
var generado: DatosMapa
## La ciudad marcada en la lista. Con el mapa nuevo, null mientras se traza.
var elegida: DatosMapa

var _partidas := PanelPartidas.new()
var _opciones := PanelOpciones.new()
var _portada := VBoxContainer.new()
var _nueva := PanelContainer.new()
var _aviso_portada: Label
var _aviso: Label
var _continuar: Button
var _del_bando: Label
var _de_la_dificultad: Label
var _de_como: Label
## Por ciudad: su miniatura en la lista y su plano sin marcas. Al cambiar de bando cambian los colores.
var _planos: Dictionary[DatosMapa, TextureRect] = {}
var _sin_marcas: Dictionary[DatosMapa, Image] = {}
var _lista := VBoxContainer.new()
var _grupo := ButtonGroup.new()
var _vista: TextureRect
var _nombre: Label
var _medidas: Label
var _texto: Label
var _jugar: Button
## Lo del mapa generado: su renglón de la lista y lo que solo se ve con él elegido.
var _miniatura: TextureRect
var _del_generado := HBoxContainer.new()
var _numero := LineEdit.new()
var _con_generado := false
## Se traza en otro hilo: tarda cerca de un segundo. -1 si no hay ninguno en marcha.
var _trazando := -1
var _trazado: Array[DatosMapa] = [null]

@onready var _fondo: TextureRect = $Fondo


func _ready() -> void:
	PanelOpciones.aplicar(get_window())
	Principal.lado = clampi(Ajustes.leer("partida", "bando", 0), 0, 1)
	var nivel: String = Ajustes.leer("partida", "dificultad", "Normal")
	var cual := maxi(dificultades.find_custom(func(d: DatosDificultad) -> bool: return d.nombre == nivel), 0)
	Principal.dificultad = dificultades[cual]
	Principal.por_puntos = Ajustes.leer("partida", "conquista", false)
	Principal.por_zonas = Ajustes.leer("partida", "zonas", false)
	Estilo.acento = facciones[Principal.lado].color
	_oscurecer()
	_poner_portada()
	_poner_nueva(cual)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centro)
	for panel: Control in [_nueva, _partidas, _opciones]:
		centro.add_child(panel)
	for panel: Control in [_partidas, _opciones]:
		panel.connect(&"cerrar", _volver)
	_partidas.abrir.connect(_seguir)
	_vestir()
	_describir()
	trazar(randi_range(1, GeneradorMapas.NUMERO_MAXIMO))
	elegir_ciudad(ciudades[0])
	_volver()
	if Principal.otra_ciudad:
		Principal.otra_ciudad = false
		_ver(_nueva, _nueva.show)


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
	_portada.hide()
	preparar.call()
	panel.show()


func _volver() -> void:
	for panel: Control in [_nueva, _partidas, _opciones]:
		panel.hide()
	_continuar.visible = not Guardado.lista().is_empty()
	_portada.show()


## Más oscuro a la izquierda, donde va el menú.
func _oscurecer() -> void:
	var tono := Gradient.new()
	tono.offsets = PackedFloat32Array([0.0, 0.3, 0.62])
	tono.colors = PackedColorArray([Color(0.035, 0.045, 0.05, 0.95), Color(0.035, 0.045, 0.05, 0.72), Color(0.035, 0.045, 0.05, 0.0)])
	var textura := GradientTexture2D.new()
	textura.gradient = tono
	var sombra := TextureRect.new()
	sombra.texture = textura
	sombra.set_anchors_preset(Control.PRESET_FULL_RECT)
	sombra.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sombra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sombra)


func _poner_portada() -> void:
	_portada.name = "Portada"
	_portada.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	_portada.grow_vertical = Control.GROW_DIRECTION_BOTH
	_portada.offset_left = 96
	_portada.add_theme_constant_override(&"separation", 10)
	add_child(_portada)
	var credito := Estilo.letrero(CREDITO, 13, self)
	credito.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	credito.grow_vertical = Control.GROW_DIRECTION_BEGIN
	credito.position += Vector2(96, -18)
	credito.add_theme_color_override(&"font_color", Color(Estilo.SUAVE, 0.75))
	var titulo := VBoxContainer.new()
	titulo.add_theme_constant_override(&"separation", -26)
	_portada.add_child(titulo)
	Estilo.titulo("CONTRAFUEGO", 84, titulo)
	var lema := Estilo.letrero("Guerra sucia, calle por calle", 22, titulo)
	lema.add_theme_color_override(&"font_color", Estilo.AMARILLO)
	var aire := Control.new()
	aire.custom_minimum_size.y = 34
	_portada.add_child(aire)
	_continuar = _boton_grande("Continuar", func() -> void: _seguir(Guardado.lista()[0].ruta))
	_boton_grande("Nueva partida", func() -> void: _ver(_nueva, _nueva.show))
	_boton_grande("Partidas guardadas", func() -> void: _ver(_partidas, _partidas.para_cargar))
	_boton_grande("Opciones", func() -> void: _ver(_opciones, _opciones.show))
	_boton_grande("Salir", func() -> void: get_tree().quit())
	_aviso_portada = Estilo.letrero("", 17, _portada)
	_aviso_portada.custom_minimum_size.x = 420
	_aviso_portada.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _boton_grande(texto: String, al_pulsar: Callable) -> Button:
	var boton := Estilo.boton(texto, al_pulsar)
	boton.name = texto.get_slice(" ", 0)
	boton.custom_minimum_size = Vector2(330, 52)
	boton.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	boton.alignment = HORIZONTAL_ALIGNMENT_LEFT
	boton.add_theme_font_override(&"font", Estilo.NEGRITA)
	boton.add_theme_font_size_override(&"font_size", 21)
	_portada.add_child(boton)
	return boton


## Tres columnas: con quién y con qué reglas, en qué ciudad, y cómo es la elegida.
func _poner_nueva(nivel: int) -> void:
	_nueva.name = "Nueva"
	var todo := VBoxContainer.new()
	todo.add_theme_constant_override(&"separation", 16)
	_nueva.add_child(todo)
	var arriba := HBoxContainer.new()
	todo.add_child(arriba)
	Estilo.titulo("NUEVA PARTIDA", 36, arriba).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var volver := Estilo.boton("Volver   (Esc)", _volver)
	volver.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	arriba.add_child(volver)
	var lados := HBoxContainer.new()
	lados.add_theme_constant_override(&"separation", 30)
	todo.add_child(lados)
	_poner_reglas(_columna(lados, ANCHO_COLUMNA), nivel)
	_poner_ciudades(_columna(lados, 350))
	_poner_vista(_columna(lados, LADO_VISTA + 40))


func _columna(en: Control, ancho: float) -> VBoxContainer:
	var columna := VBoxContainer.new()
	columna.custom_minimum_size.x = ancho
	columna.add_theme_constant_override(&"separation", 8)
	en.add_child(columna)
	return columna


func _poner_reglas(columna: VBoxContainer, nivel: int) -> void:
	Estilo.seccion("Tu ejército", columna)
	var grupo := ButtonGroup.new()
	for i in facciones.size():
		columna.add_child(_tarjeta_de_ejercito(i, grupo))
	_del_bando = _explicacion(columna)
	Estilo.seccion("Dificultad", columna)
	_de_la_dificultad = _eleccion(columna, dificultades.map(func(d: DatosDificultad) -> String: return d.nombre), nivel, elegir_dificultad)
	Estilo.seccion("Se gana por", columna)
	_de_como = _eleccion(columna, ["Destrucción", "Conquista", "Por zonas"], 2 if Principal.por_zonas else int(Principal.por_puntos), elegir_como)


## Su gente y sus máquinas, con el nombre abajo.
func _tarjeta_de_ejercito(cual: int, grupo: ButtonGroup) -> Button:
	var tarjeta := Estilo.boton(facciones[cual].nombre, elegir_bando.bind(cual))
	tarjeta.toggle_mode = true
	tarjeta.button_group = grupo
	tarjeta.set_pressed_no_signal(cual == Principal.lado)
	tarjeta.custom_minimum_size = Vector2(ANCHO_COLUMNA, 146)
	tarjeta.add_theme_font_override(&"font", Estilo.NEGRITA)
	tarjeta.add_theme_font_size_override(&"font_size", 19)
	var parte := AtlasTexture.new()
	parte.atlas = PORTADAS[cual]
	parte.region = RECORTE
	tarjeta.icon = parte
	tarjeta.expand_icon = true
	tarjeta.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tarjeta.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	return tarjeta


func _eleccion(en: Control, textos: Array, cual: int, al_elegir: Callable) -> Label:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override(&"separation", 6)
	en.add_child(fila)
	Estilo.opciones(fila, textos, cual, al_elegir)
	return _explicacion(en)


func _explicacion(en: Control) -> Label:
	var texto := Estilo.letrero("", 15, en)
	# Siempre dos renglones: al cambiar de opción nada se mueve de su sitio.
	texto.custom_minimum_size = Vector2(ANCHO_COLUMNA, 44)
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.add_theme_color_override(&"font_color", Estilo.SUAVE)
	return texto


func _poner_ciudades(columna: VBoxContainer) -> void:
	Estilo.seccion("Ciudad", columna)
	var marco := ScrollContainer.new()
	marco.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	marco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columna.add_child(marco)
	_lista.name = "Ciudades"
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.add_theme_constant_override(&"separation", 6)
	marco.add_child(_lista)
	for ciudad in ciudades:
		_planos[ciudad] = _renglon(ciudad.resource_path.get_file().get_basename(), ciudad.nombre, _de_que_tamano(ciudad), elegir_ciudad.bind(ciudad))
		_planos[ciudad].texture = ImageTexture.create_from_image(plano_de(ciudad))
	_miniatura = _renglon("generado", "Mapa nuevo", "Cada vez, uno distinto", elegir_generado)


## Un renglón de la lista. Devuelve dónde va su miniatura.
func _renglon(cual: String, titulo: String, detalle: String, al_elegir: Callable) -> TextureRect:
	var boton := Estilo.boton("", al_elegir)
	boton.name = cual
	boton.toggle_mode = true
	boton.button_group = _grupo
	boton.custom_minimum_size.y = LADO_MINIATURA + 16
	_lista.add_child(boton)
	var fila := HBoxContainer.new()
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_theme_constant_override(&"separation", 14)
	fila.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	boton.add_child(fila)
	var miniatura := Estilo.simbolo(null, LADO_MINIATURA, Color.WHITE, fila)
	var textos := VBoxContainer.new()
	textos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	textos.alignment = BoxContainer.ALIGNMENT_CENTER
	textos.add_theme_constant_override(&"separation", -4)
	fila.add_child(textos)
	Estilo.letrero(titulo, 19, textos).add_theme_font_override(&"font", Estilo.NEGRITA)
	Estilo.letrero(detalle, 14, textos).add_theme_color_override(&"font_color", Estilo.SUAVE)
	return miniatura


func _poner_vista(columna: VBoxContainer) -> void:
	_nombre = Estilo.letrero("", 26, columna)
	_nombre.add_theme_font_override(&"font", Estilo.NEGRITA)
	_medidas = Estilo.letrero("", 15, columna)
	_medidas.add_theme_color_override(&"font_color", Estilo.SUAVE)
	_vista = Estilo.simbolo(null, LADO_VISTA, Color.WHITE, columna)
	_texto = Estilo.letrero("", 16, columna)
	_texto.custom_minimum_size = Vector2(LADO_VISTA + 40, 72)
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_del_generado.add_theme_constant_override(&"separation", 8)
	columna.add_child(_del_generado)
	Estilo.letrero("Número", 16, _del_generado)
	_numero.max_length = 6
	_numero.custom_minimum_size.x = 96
	_numero.tooltip_text = "Escríbelo y pulsa Entrar. El mismo número da siempre el mismo mapa"
	_numero.text_submitted.connect(func(_texto_nuevo: String) -> void: _pedir_numero())
	_del_generado.add_child(_numero)
	var otro := Estilo.boton("Otro mapa", func() -> void: trazar(randi_range(1, GeneradorMapas.NUMERO_MAXIMO)))
	otro.name = "Otro"
	otro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_del_generado.add_child(otro)
	_aviso = Estilo.letrero(ELIGE, 15, columna)
	_aviso.add_theme_color_override(&"font_color", Estilo.SUAVE)
	_jugar = Estilo.boton("JUGAR", func() -> void: jugar(elegida))
	_jugar.name = "Jugar"
	_jugar.custom_minimum_size.y = 58
	_jugar.add_theme_font_override(&"font", Estilo.TITULAR)
	_jugar.add_theme_font_size_override(&"font_size", 26)
	columna.add_child(_jugar)


## El color del ejército elegido, en la portada, los paneles y el botón de jugar.
func _vestir() -> void:
	var color := facciones[Principal.lado].color
	Estilo.acento = color
	_fondo.texture = PORTADAS[Principal.lado]
	for panel: PanelContainer in [_nueva, _partidas, _opciones]:
		panel.add_theme_stylebox_override(&"panel", Estilo.fondo_menu())
	_jugar.add_theme_stylebox_override(&"normal", Estilo.placa(color.darkened(0.12), color.lightened(0.3)))
	_jugar.add_theme_stylebox_override(&"hover", Estilo.placa(color.lightened(0.12), Estilo.HUESO))
	_jugar.add_theme_stylebox_override(&"pressed", Estilo.placa(color.darkened(0.3), Estilo.HUESO))
	_jugar.add_theme_color_override(&"font_color", Color.WHITE)
	_jugar.add_theme_color_override(&"font_pressed_color", Color.WHITE)


func elegir_bando(cual: int) -> void:
	Principal.lado = cual
	Ajustes.poner("partida", "bando", cual)
	_vestir()
	_describir()
	for ciudad in _planos:
		_planos[ciudad].texture = ImageTexture.create_from_image(plano_de(ciudad))
	_mostrar_elegida()


func elegir_dificultad(cual: int) -> void:
	Principal.dificultad = dificultades[cual]
	Ajustes.poner("partida", "dificultad", dificultades[cual].nombre)
	_describir()


## 0, destruir el Puesto; 1, además por puntos; 2, tomar el mapa zona por zona.
func elegir_como(cual: int) -> void:
	Principal.por_puntos = cual == 1
	Principal.por_zonas = cual == 2
	Ajustes.poner("partida", "conquista", Principal.por_puntos)
	Ajustes.poner("partida", "zonas", Principal.por_zonas)
	_describir()


func _describir() -> void:
	_de_como.text = "Abres el mapa zona por zona: elimina a los defensores y aguanta dos minutos contra las oleadas." if Principal.por_zonas \
		else "Las banderas suman puntos y la central, el triple. Gana quien llegue primero a la meta." if Principal.por_puntos \
		else "Gana quien destruya el Puesto de Mando del otro."
	_del_bando.text = facciones[Principal.lado].descripcion
	_de_la_dificultad.text = Principal.dificultad.descripcion_de_zonas if Principal.por_zonas else Principal.dificultad.descripcion


func elegir_ciudad(ciudad: DatosMapa) -> void:
	_con_generado = false
	elegida = ciudad
	(_lista.get_node(ciudad.resource_path.get_file().get_basename()) as Button).set_pressed_no_signal(true)
	_mostrar_elegida()


func elegir_generado() -> void:
	_con_generado = true
	elegida = generado
	_mostrar_elegida()


func _mostrar_elegida() -> void:
	_del_generado.visible = _con_generado
	_jugar.disabled = elegida == null
	if elegida == null:
		_nombre.text = "Mapa nuevo"
		_medidas.text = ""
		_vista.texture = null
		_texto.text = "Trazando el mapa..." if _trazando != -1 else "Con ese número no salió un mapa. Prueba otro."
		return
	_nombre.text = elegida.nombre
	_medidas.text = _de_que_tamano(elegida)
	_texto.text = elegida.descripcion
	_vista.texture = _planos[elegida].texture


static func _de_que_tamano(ciudad: DatosMapa) -> String:
	return "%d x %d m, %d banderas" % [ciudad.filas[0].length(), ciudad.filas.size(), ciudad.puntos_suministro.size()]


## Empieza a trazar el mapa de ese número. Mientras tanto no se puede jugar ni pedir otro.
func trazar(numero: int) -> void:
	if _trazando != -1:
		return
	_olvidar_generado()
	_aviso.text = ELIGE
	_numero.text = str(numero)
	_trazado[0] = null
	_trazando = WorkerThreadPool.add_task(func() -> void: _trazado[0] = GeneradorMapas.crear(numero))
	if _con_generado:
		elegir_generado()


func _olvidar_generado() -> void:
	_planos.erase(generado)
	_sin_marcas.erase(generado)
	generado = null


func _mostrar_generado() -> void:
	generado = _trazado[0]
	if generado:
		_planos[generado] = _miniatura
		_miniatura.texture = ImageTexture.create_from_image(plano_de(generado))
	if _con_generado:
		elegir_generado()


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
		_aviso_portada.text = leida.problema
		return
	Principal.por_continuar = leida.datos
	get_tree().change_scene_to_file(JUEGO)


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
