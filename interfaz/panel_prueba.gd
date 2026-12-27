extends PanelContainer
## Panel con los FPS y los controles disponibles. Su tecla lo muestra u oculta.

const CONTROLES := """Elegir: clic o arrastrar una caja
Todos los del mismo tipo: doble clic
Sumar o quitar: Mayús + clic, también en su tarjeta
Mover: clic derecho en el suelo
Atacar: clic derecho en un enemigo o su base
Avanzar atacando: {orden_avanzar} y clic
Registrar una zona casa por casa: {orden_patrullar} y arrastrar
Entrar a una casa: clic derecho en ella. Salir: clic derecho afuera
Elegir a los de adentro: clic en la casa. Azotea: clic derecho en su casa
Derribar una casa o un puente: Ctrl + clic derecho
Capturar: mover fusileros a una bandera
Construir: {construir_1}, {construir_2}, {construir_3}, {construir_4} o {construir_5} y clic
Base avanzada: {construir_4}, junto a un punto tuyo. Fortín: {construir_5}, junto a ella
Fortín vacío: acerca un soldado y es tuyo
Reclutar: clic en el edificio y {reclutar_1}, {reclutar_2}, {reclutar_3}, {reclutar_4}, {reclutar_5}, {reclutar_6}, {reclutar_7} o {reclutar_8}
Fortificar: elige un ingeniero, {reclutar_1}, {reclutar_2}, {reclutar_3} o {reclutar_4} y clic. Girar: {girar_defensa}. Una casa: {reclutar_5}
Herido: clic derecho con un médico, o con otro para llevarlo
Bandera blanca: se rindió. Acércale un soldado a pie
Mandar un dron a vigilar: {orden_dron} y clic
Estrellarlo: clic derecho en un enemigo. Volarlo tú: {volar_dron}
Ataque aéreo: {apoyo_avion} y arrastrar por dónde cruza. Helicóptero: {apoyo_helicoptero} y clic. Piden un taller
Franja roja: ahí va a caer fuego. Lo que vuela se tira con antiaéreas
Quitar defensas: clic derecho con un ingeniero. Tuyas: + Ctrl
Reparar un puente: clic derecho en él con un ingeniero
Tirador: quieto y callado no lo ven
Galones amarillos: rango. Clic para ver su ficha
Escudo: a cubierto. Rojo: lo flanquean
Barra amarilla: suprimido
Hasta dónde tiran y ven los elegidos: mantener Ctrl
Por qué no le tiran: cursor sobre el enemigo
Granada: {orden_granada} y clic. Humo: {orden_humo} y clic. Con Mayús, varias
El humo tapa la vista y los tiros de los dos bandos
Granada a una casa: clic en ella. Alcanza a todos los de adentro
Dejar de disparar, o volver a hacerlo: {orden_alto_el_fuego}
Cuidar un lado: {orden_orientar} y clic, o arrastrar, hacia allá
Bombardear un lugar: elige mortero u obús, {orden_bombardear} y clic
Anillo rojo en el suelo: ahí va a caer. Muévete
Blindado y tanque: cohetes por un lado o por detrás
Subir a un transporte: clic derecho en él
Bajar: elige el transporte y {orden_bajar}. Con Mayús, al llegar
Tanque: atraviesa muros, costales y árboles
Camión: trabaja solo. Clic derecho en un punto tuyo: esa es su ruta
Camión enemigo cargado: destrúyelo y te quedas con la mitad
Encadenar órdenes: Mayús + clic derecho
Alto: {orden_alto}     Pausa: {pausa}     Menú: Esc
Mantener posición, sin hacer nada por su cuenta: {orden_mantener}
Crear grupo: Ctrl + 1 a 9, o el botón +     Llamarlo: 1 a 9

Cámara: flechas, bordes de la pantalla o botón central
Minimapa: clic para ir. Clic derecho para mandar a los elegidos
Acercar: rueda     Girar: {camara_girar_izquierda} / {camara_girar_derecha}     Bases: {camara_inicio} / {camara_base_enemiga}
Guardar: {guardar}     Cargar: {cargar}     Volumen: {volumen}
Pantalla completa: {pantalla_completa}     Ocultar esto: {ver_panel}
Ver por qué se mueve cada soldado: {ver_decisiones}"""

var _texto := Label.new()
var _controles: String


func _ready() -> void:
	add_theme_stylebox_override(&"panel", Estilo.fondo_panel())
	_texto.add_theme_font_size_override(&"font_size", 15)
	_texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_texto)
	add_to_group(Acciones.GRUPO)
	poner_teclas()


func poner_teclas() -> void:
	_controles = Acciones.con_teclas(CONTROLES)


func _process(_delta: float) -> void:
	if visible:
		_texto.text = "%d FPS\n%s" % [Engine.get_frames_per_second(), _controles]


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed(&"ver_panel"):
		visible = not visible
