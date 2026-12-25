extends PanelContainer
## Panel con los FPS y los controles disponibles. F3 lo muestra u oculta.

const CONTROLES := """Elegir: clic o arrastrar una caja
Todos los del mismo tipo: doble clic
Sumar o quitar: Mayús + clic
Mover: clic derecho en el suelo
Atacar: clic derecho en un enemigo o su base
Avanzar atacando: A y clic
Capturar: mover fusileros a una bandera
Construir: C o T y clic
Escudo: a cubierto. Rojo: lo flanquean
Barra amarilla: suprimido
Encadenar órdenes: Mayús + clic derecho
Alto: S     Pausa: Espacio
Mantener posición, sin cubrirse: H
Crear grupo: Ctrl + 1 a 9     Llamarlo: 1 a 9

Cámara: flechas, bordes o botón central
Acercar: rueda     Girar: Q / E
Volver a la base: Inicio     Base enemiga: Fin
Pantalla completa: F11     Ocultar esto: F3
Ver por qué se mueve cada soldado: F4"""

var _texto := Label.new()


func _ready() -> void:
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0.05, 0.07, 0.08, 0.78)
	fondo.set_corner_radius_all(4)
	fondo.set_content_margin_all(12)
	add_theme_stylebox_override(&"panel", fondo)
	_texto.add_theme_font_size_override(&"font_size", 15)
	_texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_texto)


func _process(_delta: float) -> void:
	if visible:
		_texto.text = "%d FPS\n%s" % [Engine.get_frames_per_second(), CONTROLES]


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed(&"ver_panel"):
		visible = not visible
