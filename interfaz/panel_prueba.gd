extends PanelContainer
## Panel con los FPS y los controles disponibles. F3 lo muestra u oculta.

const CONTROLES := """Elegir: clic o arrastrar una caja
Todos los del mismo tipo: doble clic
Sumar o quitar: Mayús + clic, también en su tarjeta
Mover: clic derecho en el suelo
Atacar: clic derecho en un enemigo o su base
Avanzar atacando: A y clic
Registrar una zona casa por casa: P y arrastrar
Entrar a una casa: clic derecho en ella. Salir: clic derecho afuera
Elegir a los de adentro: clic en la casa
Derribar una casa o un puente: Ctrl + clic derecho
Capturar: mover fusileros a una bandera
Construir: C, T, M o K y clic
Base avanzada: K, junto a un punto tuyo
Reclutar: clic en el edificio y Z, X, V, B, N, G, F o J
Fortificar: elige un ingeniero, Z, X, V o B y clic. Girar: R
Herido: clic derecho con un médico, o con otro para llevarlo
Bandera blanca: se rindió. Acércale un soldado a pie
Mandar un dron a vigilar: D y clic
Estrellarlo: clic derecho en un enemigo
Quitar defensas: clic derecho con un ingeniero. Tuyas: + Ctrl
Reparar un puente: clic derecho en él con un ingeniero
Tirador: quieto y callado no lo ven
Galones amarillos: rango. Clic para ver su ficha
Escudo: a cubierto. Rojo: lo flanquean
Barra amarilla: suprimido
Bombardear un lugar: elige mortero u obús, W y clic
Anillo rojo en el suelo: ahí va a caer. Muévete
Blindado y tanque: cohetes por un lado o por detrás
Subir a un transporte: clic derecho en él
Bajar: elige el transporte y U. Con Mayús, al llegar
Tanque: atraviesa muros, costales y árboles
Camión: trabaja solo. Clic derecho en un punto tuyo: esa es su ruta
Camión enemigo cargado: destrúyelo y te quedas con la mitad
Encadenar órdenes: Mayús + clic derecho
Alto: S     Pausa: Espacio
Mantener posición, sin hacer nada por su cuenta: H
Crear grupo: Ctrl + 1 a 9, o el botón +     Llamarlo: 1 a 9

Cámara: flechas, bordes o botón central
Minimapa: clic para ir. Clic derecho para mandar a los elegidos
Acercar: rueda     Girar: Q / E     Bases: Inicio / Fin
Guardar: F5     Cargar: F9     Volumen: F10
Pantalla completa: F11     Ocultar esto: F3
Ver por qué se mueve cada soldado: F4"""

var _texto := Label.new()


func _ready() -> void:
	add_theme_stylebox_override(&"panel", Estilo.fondo_panel())
	_texto.add_theme_font_size_override(&"font_size", 15)
	_texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_texto)


func _process(_delta: float) -> void:
	if visible:
		_texto.text = "%d FPS\n%s" % [Engine.get_frames_per_second(), CONTROLES]


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed(&"ver_panel"):
		visible = not visible
