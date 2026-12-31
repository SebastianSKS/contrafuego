extends PanelContainer
## Todos los controles, por temas, y los FPS. Su tecla lo muestra u oculta.

## Cada tema empieza con "# ". Las llaves son la tecla de esa acción.
const CONTROLES := """# Elegir y mover
Elegir: clic o arrastrar una caja
Todos los del mismo tipo: doble clic
Sumar o quitar: Mayús + clic, también en su tarjeta
Crear grupo: Ctrl + 1 a 9. Llamarlo: 1 a 9
Mover: clic derecho en el suelo
Formarse en línea: arrastrar con el botón derecho
Encadenar órdenes: Mayús + clic derecho
Alto: {orden_alto}. Mantener posición: {orden_mantener}
Cuidar un lado: {orden_orientar} y clic, o arrastrar
Registrar casa por casa: {orden_patrullar} y arrastrar
# Pelear
Atacar: clic derecho en un enemigo o su base
Avanzar atacando: {orden_avanzar} y clic
Granada: {orden_granada} y clic. Humo: {orden_humo} y clic
Dejar de disparar, o volver a hacerlo: {orden_alto_el_fuego}
Bombardear o suprimir un lugar: {orden_bombardear} y clic, o arrastrar
Sacarlos de ahí antes de perderlos: {orden_replegar}
Hasta dónde tiran y ven: mantener Ctrl
Por qué no le tiran: cursor sobre el enemigo
Blindado y tanque: cohetes por un lado o por detrás
Tirador: quieto y callado no lo ven
Anillo o franja roja: ahí va a caer fuego. Muévete
# Casas y puentes
Entrar: clic derecho en la casa. Salir: clic derecho afuera
Elegir a los de adentro: clic en la casa
Subir a la azotea: clic derecho en su casa
Derribar una casa o un puente: Ctrl + clic derecho
Reparar un puente: clic derecho en él con un ingeniero
# Base y suministros
Capturar: mover fusileros a una bandera
Construir: {construir_1}, {construir_2}, {construir_3}, {construir_4}, {construir_5}, {construir_6} o {construir_7} y clic
Base avanzada: junto a un punto tuyo. Hasta tres
Fortín: junto a una base avanzada o a otro fortín unido
Búnker: en esa cadena o junto a tu Puesto. Hasta dos
Mejorar un edificio: clic en él y en la mejora
Fortín o búnker vacío: acerca un soldado y es tuyo
Reclutar: clic en el edificio y {reclutar_1}, {reclutar_2}, {reclutar_3}, {reclutar_4}...
Curar y completar un pelotón: junto a un hospital
Elegir a uno solo de su pelotón: Alt + clic
Partir o juntar pelotones: elígelos y {orden_escuadra}
Camiones: llegan solos a tu Puesto y a tus bases. Cuida su camino
Camión comprado: clic derecho en un punto: su ruta
Más despacio o más rápido: {ritmo_menos} y {ritmo_mas}
Camión enemigo cargado: destrúyelo y te quedas la mitad
# Ingeniero y heridos
Fortificar: su botón y clic. Arrastrando se traza una línea
Girar lo que vas a colocar: {girar_defensa}
Atrincherarse donde están: {orden_atrincherar}
Fortificar una casa: {reclutar_5} y clic
Quitar defensas: clic derecho. Las tuyas: + Ctrl
Herido: clic derecho con un médico, o con otro para llevarlo
Bandera blanca: se rindió. Acércale un soldado a pie
# Lo que se ve
Galones amarillos: rango. Escudo: a cubierto
Rojo: lo flanquean. Barra amarilla: suprimido
Por qué se mueve cada soldado: {ver_decisiones}
# Vehículos y aire
Subir a un transporte: clic derecho en él. Bajar: {orden_bajar}
Tanque: atraviesa muros, costales y árboles. Lleva 4 encima
Tanque, blindado y transporte: dañados sueltan humo solos
Taller móvil: parado, repara a los que tenga cerca
Cohetes: de 38 m en adelante, y recargan un minuto
Zanja antitanque: la rodean. Con un ingeniero, {reclutar_9}
Dron que vigila: {orden_dron} y clic. Volarlo tú: {volar_dron}
Estrellar el dron: clic derecho en un enemigo
Línea morada: ahí bases y camiones cortan su señal
Ataque aéreo: {apoyo_avion} y arrastrar por dónde cruza
Helicóptero: {apoyo_helicoptero} y clic
Paracaidistas: {apoyo_paracaidistas} y clic. Los tres piden un taller
# Radio y comandantes
Designar a uno: clic en un Cuartel, un Taller o el Puesto
Lo que te propone: {radio_si} es sí, {radio_no} es no
Dejarlos en reserva, para que él los mande: {orden_reserva}
Cualquier orden tuya los saca de la reserva
# Cámara y partida
Mover: flechas, bordes de la pantalla o botón central
Acercar: rueda. Girar: {camara_girar_izquierda} y {camara_girar_derecha}
Bases: la tuya, {camara_inicio}. La suya, {camara_base_enemiga}
Minimapa: clic para ir. Clic derecho para mandarlos
Pausa: {pausa}. Menú: Esc. Volumen: {volumen}
Guardar: {guardar}. Cargar: {cargar}
Pantalla completa: {pantalla_completa}"""
const COLUMNAS := 3
## Un tema gasta además lo de su título.
const RENGLONES_TITULO := 2

var _fps: Label
var _cierre: Label
var _lados := HBoxContainer.new()
var _controles: String


func _ready() -> void:
	Estilo.de_papel(self)
	var columna := VBoxContainer.new()
	columna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columna.add_theme_constant_override(&"separation", 14)
	add_child(columna)
	var arriba := HBoxContainer.new()
	columna.add_child(arriba)
	Estilo.titulo("CONTROLES", 30, arriba).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fps = Estilo.nota("", 15, arriba)
	_lados.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lados.add_theme_constant_override(&"separation", 34)
	columna.add_child(_lados)
	_cierre = Estilo.nota("", 15, columna)
	add_to_group(Acciones.GRUPO)
	poner_teclas()


func alternar() -> void:
	visible = not visible


func poner_teclas() -> void:
	_controles = Acciones.con_teclas(CONTROLES)
	_cierre.text = Acciones.con_teclas("{ver_panel}: cerrar. Las teclas se cambian en Menú, Opciones.")
	for vieja in _lados.get_children():
		_lados.remove_child(vieja)
		vieja.queue_free()
	var temas := _controles.trim_prefix("# ").split("\n# ")
	# Lo más corto que pueden ser las columnas sin partir ningún tema.
	var tope := RENGLONES_TITULO
	while _columnas_con(temas, tope) > COLUMNAS:
		tope += 1
	var llevan := tope
	var columna: VBoxContainer
	for tema in temas:
		if llevan + _largo(tema) > tope:
			columna = VBoxContainer.new()
			columna.mouse_filter = Control.MOUSE_FILTER_IGNORE
			columna.add_theme_constant_override(&"separation", 2)
			_lados.add_child(columna)
			llevan = 0
		var titulo := tema.get_slice("\n", 0)
		Estilo.seccion(titulo, columna)
		Estilo.letrero(tema.substr(titulo.length() + 1) + "\n", 15, columna)
		llevan += _largo(tema)


static func _largo(tema: String) -> int:
	return tema.count("\n") + RENGLONES_TITULO


static func _columnas_con(temas: PackedStringArray, tope: int) -> int:
	var cuantas := 1
	var llevan := 0
	for tema in temas:
		if _largo(tema) > tope:
			return temas.size() + 1
		if llevan + _largo(tema) > tope:
			cuantas += 1
			llevan = 0
		llevan += _largo(tema)
	return cuantas


func _process(_delta: float) -> void:
	if visible:
		_fps.text = "%d FPS" % Engine.get_frames_per_second()


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed(&"ver_panel"):
		alternar()
