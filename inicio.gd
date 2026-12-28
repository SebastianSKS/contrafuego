extends Control
## Lo primero que se ve: la portada, una calle que todavía arde, y, al pedir una partida nueva, las
## elecciones de ejército, reglas y ciudad.

const JUEGO := "res://principal.tscn"
const Principal := preload("res://principal.gd")
const LADO_VISTA := 330
const LADO_MINIATURA := 52
## Por bando, la portada del menú.
const PORTADAS: Array[Texture2D] = [preload("res://arte/portada/litoral.webp"), preload("res://arte/portada/interior.webp")]
## La tarjeta con que se elige cada ejército.
const TARJETAS: Array[Texture2D] = [preload("res://arte/portada/tarjeta_litoral.webp"), preload("res://arte/portada/tarjeta_interior.webp")]
const PORTADA_EN := Vector2(92, 150)
const LEMA := "Varn. Cuatrocientos doce días de guerra."
## Ceniza en el aire de la portada.
const CENIZA := 150
const ANCHO_COLUMNA := 430
## La licencia de los símbolos (CC BY 3.0) pide decirlo dentro del juego.
const CREDITO := "Símbolos: Lorc, Delapouite, Skoll, Sbed y DarkZaitzev, de game-icons.net (CC BY 3.0), adaptados. Letra: Saira, de Omnibus-Type (OFL)."
const ELIGE := "Elige en qué ciudad pelear"

@export var ciudades: Array[DatosMapa]
## Una por bando: sus colores marcan cada base en el plano.
@export var facciones: Array[DatosFaccion]
@export var dificultades: Array[DatosDificultad]

@onready var _fondo: TextureRect = $Fondo

## El mapa generado que se enseña, o null mientras se traza.
var generado: DatosMapa
## La ciudad marcada en la lista. Con el mapa nuevo, null mientras se traza.
var elegida: DatosMapa

var _partidas := PanelPartidas.new()
var _opciones := PanelOpciones.new()
var _portada := VBoxContainer.new()
var _nueva := PanelContainer.new()
var _credito: Label
var _ceniza := GPUParticles2D.new()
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


func _ready() -> void:
	PanelOpciones.aplicar(get_window())
	Principal.lado = clampi(Ajustes.leer("partida", "bando", 0), 0, 1)
	var nivel: String = Ajustes.leer("partida", "dificultad", "Normal")
	var cual := maxi(dificultades.find_custom(func(d: DatosDificultad) -> bool: return d.nombre == nivel), 0)
	Principal.dificultad = dificultades[cual]
	Principal.por_puntos = Ajustes.leer("partida", "conquista", false)
	Principal.por_zonas = Ajustes.leer("partida", "zonas", false)
	Estilo.acento = facciones[Principal.lado].color
	_poner_ceniza()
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
	for cosa: Control in [_portada, _credito]:
		cosa.hide()
	_apagar(1.0)
	preparar.call()
	panel.show()


func _volver() -> void:
	for panel: Control in [_nueva, _partidas, _opciones]:
		panel.hide()
	_continuar.visible = not Guardado.lista().is_empty()
	for cosa: Control in [_portada, _credito]:
		cosa.show()
	_apagar(0.0)


## Con un panel abierto, la foto se oscurece.
func _apagar(cuanto: float) -> void:
	create_tween().tween_property(_fondo.material, ^"shader_parameter/apagada", cuanto, 0.25)


func _poner_ceniza() -> void:
	var cae := ParticleProcessMaterial.new()
	cae.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	cae.direction = Vector3(-0.55, 1.0, 0.0)
	cae.spread = 12.0
	cae.initial_velocity_min = 16.0
	cae.initial_velocity_max = 62.0
	cae.gravity = Vector3.ZERO
	cae.scale_min = 0.12
	cae.scale_max = 0.62
	cae.turbulence_enabled = true
	cae.turbulence_noise_strength = 1.6
	cae.turbulence_noise_scale = 3.0
	cae.turbulence_influence_min = 0.03
	cae.turbulence_influence_max = 0.09
	# Casi toda gris; alguna todavía encendida.
	var tonos := Gradient.new()
	tonos.set_color(0, Color(0.62, 0.6, 0.57, 0.55))
	tonos.set_color(1, Color(1.0, 0.5, 0.2, 0.9))
	tonos.add_point(0.86, Color(0.3, 0.29, 0.28, 0.6))
	tonos.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	cae.color_initial_ramp = GradientTexture1D.new()
	(cae.color_initial_ramp as GradientTexture1D).gradient = tonos
	_ceniza.name = "Ceniza"
	_ceniza.process_material = cae
	_ceniza.texture = Ambiente.copo()
	_ceniza.amount = CENIZA
	_ceniza.lifetime = 24.0
	_ceniza.preprocess = 24.0
	add_child(_ceniza)


func _medir_ceniza() -> void:
	_ceniza.position = Vector2(size.x * 0.6, size.y * 0.35)
	(_ceniza.process_material as ParticleProcessMaterial).emission_box_extents = Vector3(size.x * 0.62, size.y * 0.55, 0.0)
	_ceniza.visibility_rect = Rect2(-size * 1.2, size * 2.4)


func _poner_portada() -> void:
	_portada.name = "Portada"
	_portada.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_portada.add_theme_constant_override(&"separation", 2)
	add_child(_portada)
	_credito = Estilo.letrero(CREDITO, 13, self)
	_credito.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_credito.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_credito.position += Vector2(PORTADA_EN.x, -18)
	_credito.modulate = Color(Estilo.HUESO, 0.42)
	_medir_portada()
	resized.connect(_medir_portada)
	var rotulo := Estilo.simbolo(preload("res://arte/interfaz/rotulo.png"), 0.0, Color.WHITE, _portada)
	rotulo.custom_minimum_size = Vector2(660, 78)
	rotulo.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var lema := Estilo.letrero(LEMA, 21, _portada)
	lema.modulate = Color(Estilo.HUESO, 0.66)
	var aire := Control.new()
	aire.custom_minimum_size.y = 92
	_portada.add_child(aire)
	_continuar = _pinta("Continuar", func() -> void: _seguir(Guardado.lista()[0].ruta))
	_pinta("Nueva partida", func() -> void: _ver(_nueva, _nueva.show))
	_pinta("Partidas guardadas", func() -> void: _ver(_partidas, _partidas.para_cargar))
	_pinta("Opciones", func() -> void: _ver(_opciones, _opciones.show))
	_pinta("Salir", func() -> void: get_tree().quit())
	_aviso_portada = Estilo.letrero("", 17, _portada)
	_aviso_portada.add_theme_color_override(&"font_color", Estilo.COLOR_ALERTA.lightened(0.2))
	_aviso_portada.custom_minimum_size.x = 420
	_aviso_portada.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


## La portada se pensó en 1600 x 900: en otra pantalla crece o encoge completa.
func _medir_portada() -> void:
	var cuanto := minf(size.x / 1600.0, size.y / 900.0)
	_portada.scale = Vector2.ONE * cuanto
	_portada.position = PORTADA_EN * cuanto
	_medir_ceniza()
	_credito.add_theme_font_size_override(&"font_size", maxi(roundi(13.0 * cuanto), 10))


## Una opción de la portada: solo letra. Al señalarla se corre y le sale una raya al lado.
func _pinta(texto: String, al_pulsar: Callable) -> Button:
	var boton := Estilo.boton(texto, al_pulsar)
	boton.name = texto.get_slice(" ", 0)
	boton.custom_minimum_size = Vector2(400, 54)
	boton.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	boton.alignment = HORIZONTAL_ALIGNMENT_LEFT
	boton.add_theme_font_override(&"font", Estilo.NEGRITA)
	boton.add_theme_font_size_override(&"font_size", 31)
	var nada := StyleBoxEmpty.new()
	nada.content_margin_left = 2
	var raya := StyleBoxFlat.new()
	raya.bg_color = Color.TRANSPARENT
	raya.border_color = Estilo.AMARILLO
	raya.border_width_left = 4
	raya.content_margin_left = 20
	for estado: StringName in [&"normal", &"hover", &"pressed"]:
		boton.add_theme_stylebox_override(estado, nada if estado == &"normal" else raya)
	boton.add_theme_color_override(&"font_color", Color(Estilo.HUESO, 0.86))
	_portada.add_child(boton)
	return boton


## Tres columnas: con quién y con qué reglas, en qué ciudad, y cómo es la elegida.
func _poner_nueva(nivel: int) -> void:
	_nueva.name = "Nueva"
	Estilo.de_papel(_nueva)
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
	tarjeta.icon = TARJETAS[cual]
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
	texto.theme_type_variation = &"Nota"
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
	_miniatura = _renglon("generado", "Mapa nuevo", "Grande: cada vez, uno distinto", elegir_generado)


## Un renglón de la lista. Devuelve dónde va su miniatura.
func _renglon(cual: String, titulo: String, detalle: String, al_elegir: Callable) -> TextureRect:
	var boton := Estilo.boton("", al_elegir)
	boton.name = cual
	boton.toggle_mode = true
	boton.button_group = _grupo
	boton.custom_minimum_size.y = LADO_MINIATURA + 16
	# Lleva sus letreros encima: marcado, sigue claro y solo cambia la orilla.
	for estado: StringName in [&"pressed", &"hover_pressed"]:
		boton.add_theme_stylebox_override(estado, Estilo.ficha("encima"))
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
	Estilo.nota(detalle, 14, textos)
	return miniatura


func _poner_vista(columna: VBoxContainer) -> void:
	_nombre = Estilo.letrero("", 26, columna)
	_nombre.add_theme_font_override(&"font", Estilo.NEGRITA)
	_medidas = Estilo.nota("", 15, columna)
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
	_aviso = Estilo.nota(ELIGE, 15, columna)
	_jugar = Estilo.boton("JUGAR", func() -> void: jugar(elegida))
	_jugar.name = "Jugar"
	_jugar.custom_minimum_size.y = 58
	_jugar.add_theme_font_override(&"font", Estilo.TITULAR)
	_jugar.add_theme_font_size_override(&"font_size", 26)
	for estado: String in ["normal", "hover", "pressed", "disabled"]:
		_jugar.add_theme_stylebox_override(estado, Estilo.ficha({normal = "sello", hover = "sello_encima", pressed = "elegido", disabled = "apagado"}[estado]))
	for color: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color"]:
		_jugar.add_theme_color_override(color, Estilo.HUESO)
	columna.add_child(_jugar)


## El ejército elegido, en la foto de la portada.
func _vestir() -> void:
	Estilo.acento = facciones[Principal.lado].color
	_fondo.texture = PORTADAS[Principal.lado]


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
	_de_como.text = "Zona por zona: elimina a los defensores, acomoda a tu gente y aguanta dos minutos de oleadas." if Principal.por_zonas \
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
	var lado := ciudad.filas[0].length()
	return "%s: %d x %d m, %d banderas" % ["Enorme" if lado > 400 else "Grande" if lado > 200 else "Chico", lado, ciudad.filas.size(), ciudad.puntos_suministro.size()]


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
