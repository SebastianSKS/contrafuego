class_name Acciones
## Teclas del juego en un solo lugar. Usa la posición física de la tecla,
## así funciona igual con cualquier distribución de teclado.

const TECLAS: Dictionary[StringName, Key] = {
	&"camara_izquierda": KEY_LEFT,
	&"camara_derecha": KEY_RIGHT,
	&"camara_arriba": KEY_UP,
	&"camara_abajo": KEY_DOWN,
	&"camara_girar_izquierda": KEY_Q,
	&"camara_girar_derecha": KEY_E,
	&"camara_inicio": KEY_HOME,
	&"camara_base_enemiga": KEY_END,
	&"orden_alto": KEY_S,
	&"orden_avanzar": KEY_A,
	&"orden_mantener": KEY_H,
	&"orden_dron": KEY_D,
	&"orden_bombardear": KEY_W,
	&"orden_bajar": KEY_U,
	&"orden_patrullar": KEY_P,
	&"orden_granada": KEY_L,
	&"orden_humo": KEY_I,
	&"orden_alto_el_fuego": KEY_Y,
	&"orden_orientar": KEY_O,
	&"orden_atrincherar": KEY_COMMA,
	&"orden_escuadra": KEY_PERIOD,
	&"orden_replegar": KEY_BACKSPACE,
	&"orden_reserva": KEY_INSERT,
	&"radio_si": KEY_ENTER,
	&"radio_no": KEY_DELETE,
	&"construir_1": KEY_C,
	&"construir_2": KEY_T,
	&"construir_3": KEY_M,
	&"construir_4": KEY_K,
	&"construir_5": KEY_F2,
	&"construir_6": KEY_F1,
	# En un teclado en español es la Ñ, y la siguiente está a su derecha.
	&"construir_7": KEY_SEMICOLON,
	&"reclutar_1": KEY_Z,
	&"reclutar_2": KEY_X,
	&"reclutar_3": KEY_V,
	&"reclutar_4": KEY_B,
	&"reclutar_5": KEY_N,
	&"reclutar_6": KEY_G,
	&"reclutar_7": KEY_F,
	&"reclutar_8": KEY_J,
	&"reclutar_9": KEY_APOSTROPHE,
	&"girar_defensa": KEY_R,
	&"cancelar": KEY_ESCAPE,
	&"pausa": KEY_SPACE,
	&"apoyo_avion": KEY_F6,
	&"apoyo_helicoptero": KEY_F7,
	&"apoyo_paracaidistas": KEY_F12,
	&"volar_dron": KEY_F8,
	&"ver_panel": KEY_F3,
	&"ver_decisiones": KEY_F4,
	# En un teclado en español son − y +.
	&"ritmo_menos": KEY_SLASH,
	&"ritmo_mas": KEY_BRACKETRIGHT,
	&"guardar": KEY_F5,
	&"cargar": KEY_F9,
	&"volumen": KEY_F10,
	&"pantalla_completa": KEY_F11,
}


## Cómo se llama cada una en las opciones, por grupos. "cancelar" no está: Esc siempre
## cierra o cancela, para que nadie se quede atrapado en un menú.
const NOMBRES: Dictionary[String, Dictionary] = {
	"Órdenes": {
		&"orden_avanzar": "Avanzar atacando", &"orden_alto": "Alto", &"orden_mantener": "Mantener posición",
		&"orden_patrullar": "Patrullar una zona", &"orden_dron": "Mandar un dron",
		&"volar_dron": "Volar tú el dron", &"apoyo_avion": "Pedir un ataque aéreo", &"apoyo_helicoptero": "Pedir un helicóptero",
		&"apoyo_paracaidistas": "Pedir paracaidistas",
		&"orden_bombardear": "Bombardear o suprimir un lugar", &"orden_bajar": "Bajar del transporte",
		&"orden_granada": "Lanzar una granada", &"orden_humo": "Lanzar humo",
		&"orden_alto_el_fuego": "Alto el fuego / fuego libre", &"orden_orientar": "Orientar hacia un lado",
		&"orden_atrincherar": "Atrincherarse donde están", &"orden_escuadra": "Hacer un pelotón con los elegidos",
		&"orden_replegar": "Replegarse a lo tuyo", &"orden_reserva": "Dejar en reserva / sacar de ella",
	},
	"Radio": {
		&"radio_si": "Autorizar lo que propone un comandante", &"radio_no": "Decirle que no",
	},
	"Construir": {
		&"construir_1": "Cuartel", &"construir_2": "Taller", &"construir_3": "Hospital",
		&"construir_4": "Base avanzada", &"construir_5": "Fortín", &"construir_6": "Torre", &"construir_7": "Búnker", &"girar_defensa": "Girar lo que vas a colocar",
	},
	"Reclutar y fortificar": {
		&"reclutar_1": "Opción 1", &"reclutar_2": "Opción 2", &"reclutar_3": "Opción 3",
		&"reclutar_4": "Opción 4", &"reclutar_5": "Opción 5 / fortificar casa", &"reclutar_6": "Opción 6",
		&"reclutar_7": "Opción 7", &"reclutar_8": "Opción 8", &"reclutar_9": "Opción 9",
	},
	"Cámara": {
		&"camara_arriba": "Arriba", &"camara_abajo": "Abajo", &"camara_izquierda": "Izquierda",
		&"camara_derecha": "Derecha", &"camara_girar_izquierda": "Girar a la izquierda",
		&"camara_girar_derecha": "Girar a la derecha", &"camara_inicio": "Ir a tu base",
		&"camara_base_enemiga": "Ir a la base enemiga",
	},
	"Partida": {
		&"pausa": "Pausa", &"ritmo_menos": "Más despacio", &"ritmo_mas": "Más rápido", &"guardar": "Guardado rápido", &"cargar": "Cargar el guardado rápido",
		&"volumen": "Cambiar el volumen", &"pantalla_completa": "Pantalla completa",
		&"ver_panel": "Lista de controles", &"ver_decisiones": "Por qué se mueve cada soldado",
	},
}
## Las que tienen un uso fijo: Esc, los números de los grupos y las que modifican un clic.
const RESERVADAS: Array[Key] = [KEY_NONE, KEY_ESCAPE, KEY_0, KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6,
	KEY_7, KEY_8, KEY_9, KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META]
const EN_ESPANOL: Dictionary[Key, String] = {
	KEY_SPACE: "Espacio", KEY_HOME: "Inicio", KEY_END: "Fin", KEY_LEFT: "Izquierda", KEY_RIGHT: "Derecha",
	KEY_UP: "Arriba", KEY_DOWN: "Abajo", KEY_PAGEUP: "Re Pág", KEY_PAGEDOWN: "Av Pág", KEY_INSERT: "Insertar",
	KEY_DELETE: "Suprimir", KEY_BACKSPACE: "Retroceso", KEY_ENTER: "Entrar", KEY_KP_ENTER: "Entrar (num.)",
	KEY_COMMA: ",", KEY_PERIOD: ".",
	KEY_CAPSLOCK: "Bloq Mayús", KEY_ESCAPE: "Esc",
}
## Quien muestra teclas entra a este grupo y las vuelve a escribir en poner_teclas().
const GRUPO := &"con_teclas"
const _SECCION := "teclas"

## Solo las que el jugador cambió.
static var _cambiadas: Dictionary[StringName, Key] = {}


static func registrar() -> void:
	if InputMap.has_action(&"cancelar"):
		return
	for accion in TECLAS:
		InputMap.add_action(accion)
		var suya := Ajustes.leer(_SECCION, accion, int(TECLAS[accion])) as Key
		if suya != TECLAS[accion] and accion != &"cancelar" and not suya in RESERVADAS:
			_cambiadas[accion] = suya
	# Un archivo editado a mano podría repetir una tecla: entonces no se usa ninguno de sus cambios.
	var usadas: Dictionary[Key, bool] = {}
	for accion in TECLAS:
		usadas[tecla(accion)] = true
	if usadas.size() < TECLAS.size():
		_cambiadas.clear()
	for accion in TECLAS:
		_conectar(accion)


static func tecla(accion: StringName) -> Key:
	return _cambiadas.get(accion, TECLAS[accion])


## Le da esa tecla. Si otra acción la tenía, se queda con la que esta deja.
## Devuelve esa otra acción, o nada.
static func cambiar(accion: StringName, nueva: Key) -> StringName:
	assert(accion != &"cancelar" and not nueva in RESERVADAS)
	var dejada := tecla(accion)
	var otra := &""
	for actual in TECLAS:
		if actual != accion and tecla(actual) == nueva:
			otra = actual
			_poner(actual, dejada)
	_poner(accion, nueva)
	return otra


static func restablecer() -> void:
	_cambiadas.clear()
	Ajustes.olvidar(_SECCION)
	for accion in TECLAS:
		_conectar(accion)


const SIGNOS := {",": "coma", ".": "punto"}


## Cómo se lee en el teclado del jugador, sea cual sea su distribución.
static func letrero(accion: StringName) -> String:
	var cual := tecla(accion)
	if EN_ESPANOL.has(cual):
		return EN_ESPANOL[cual]
	if DisplayServer.get_name() != "headless":
		cual = DisplayServer.keyboard_get_label_from_physical(cual)
		# Las que son un signo o una letra con tilde se leen mejor así que por su nombre en inglés.
		if cual > KEY_SPACE and cual < KEY_SPECIAL:
			return String.chr(cual).to_upper()
	return OS.get_keycode_string(cual)


static func nombre(accion: StringName) -> String:
	for grupo in NOMBRES:
		if NOMBRES[grupo].has(accion):
			return NOMBRES[grupo][accion]
	return ""


## Cambia cada {accion} de un texto por la tecla que tiene ahora. La coma y el punto van con
## su nombre: sueltos en una frase no se ven.
static func con_teclas(texto: String) -> String:
	for accion in TECLAS:
		texto = texto.replace("{%s}" % accion, SIGNOS.get(letrero(accion), letrero(accion)))
	return texto


static func _poner(accion: StringName, nueva: Key) -> void:
	_cambiadas[accion] = nueva
	Ajustes.poner(_SECCION, accion, int(nueva))
	_conectar(accion)


static func _conectar(accion: StringName) -> void:
	InputMap.action_erase_events(accion)
	var evento := InputEventKey.new()
	evento.physical_keycode = tecla(accion)
	InputMap.action_add_event(accion, evento)
