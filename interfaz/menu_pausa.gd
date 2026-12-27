class_name MenuPausa
extends Control
## El menú de Esc. Mientras está abierto, ni el ratón ni las teclas llegan al juego.

signal continuar
signal guardar(ruta: String, nombre: String)
signal cargar(ruta: String)

const ANCHO := 360

var partidas := PanelPartidas.new()
var opciones := PanelOpciones.new()

var _principal := PanelContainer.new()
var _donde: Label
var _nombre := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var sombra := ColorRect.new()
	sombra.color = Color(0.0, 0.0, 0.0, 0.55)
	sombra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sombra.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(sombra)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	for panel: Control in [_principal, partidas, opciones]:
		centro.add_child(panel)
	_principal.add_theme_stylebox_override(&"panel", Estilo.fondo_menu())
	var columna := VBoxContainer.new()
	columna.custom_minimum_size.x = ANCHO
	columna.add_theme_constant_override(&"separation", 10)
	_principal.add_child(columna)
	Estilo.titulo("PAUSA", 36, columna)
	_donde = Estilo.letrero("", 15, columna)
	_donde.add_theme_color_override(&"font_color", Estilo.SUAVE)
	columna.add_child(Estilo.boton("Continuar   (Esc)", continuar.emit))
	columna.add_child(Estilo.boton("Guardar partida", func() -> void: _ver(partidas, partidas.para_guardar.bind(_nombre))))
	columna.add_child(Estilo.boton("Cargar partida", func() -> void: _ver(partidas, partidas.para_cargar)))
	columna.add_child(Estilo.boton("Opciones", func() -> void: _ver(opciones, opciones.show)))
	columna.add_child(HSeparator.new())
	const PIERDE := "Se pierde lo no guardado. ¿Seguro?"
	columna.add_child(Estilo.boton_seguro("Empezar de nuevo", PIERDE, func() -> void: get_tree().reload_current_scene()))
	columna.add_child(Estilo.boton_seguro("Ir al inicio", PIERDE, func() -> void: get_tree().change_scene_to_file("res://inicio.tscn")))
	columna.add_child(Estilo.boton_seguro("Salir del juego", PIERDE, func() -> void: get_tree().quit()))
	partidas.hay_partida = true
	partidas.guardar.connect(guardar.emit)
	partidas.abrir.connect(cargar.emit)
	partidas.cerrar.connect(_volver)
	opciones.cerrar.connect(_volver)
	hide()


func abrir(ciudad: String, bando: DatosFaccion, dificultad: DatosDificultad, tick: int, por_puntos: bool) -> void:
	var reloj: String = preload("res://interfaz/grafica_tropas.gd").reloj(tick)
	_donde.text = "%s   %s\n%s   Dificultad: %s   Tiempo: %s" % [ciudad, bando.nombre, "Conquista" if por_puntos else "Destrucción", dificultad.nombre, reloj]
	_nombre = "%s, minuto %d" % [ciudad, tick / (60 * Simulacion.TICKS_POR_SEGUNDO)]
	_volver()
	show()


## Cómo salió guardar o cargar.
func avisar(texto: String) -> void:
	partidas.avisar(texto)


func _ver(panel: Control, preparar: Callable) -> void:
	_principal.hide()
	preparar.call()
	panel.show()


func _volver() -> void:
	partidas.hide()
	opciones.hide()
	_principal.show()


func _unhandled_input(evento: InputEvent) -> void:
	if not visible:
		return
	get_viewport().set_input_as_handled()
	if evento.is_action_pressed(&"cancelar"):
		if _principal.visible:
			continuar.emit()
		else:
			_volver()
