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
	&"construir_1": KEY_C,
	&"construir_2": KEY_T,
	&"construir_3": KEY_M,
	&"construir_4": KEY_K,
	&"reclutar_1": KEY_Z,
	&"reclutar_2": KEY_X,
	&"reclutar_3": KEY_V,
	&"reclutar_4": KEY_B,
	&"reclutar_5": KEY_N,
	&"reclutar_6": KEY_G,
	&"reclutar_7": KEY_F,
	&"reclutar_8": KEY_J,
	&"girar_defensa": KEY_R,
	&"cancelar": KEY_ESCAPE,
	&"pausa": KEY_SPACE,
	&"ver_panel": KEY_F3,
	&"ver_decisiones": KEY_F4,
	&"guardar": KEY_F5,
	&"cargar": KEY_F9,
	&"volumen": KEY_F10,
	&"pantalla_completa": KEY_F11,
}


static func registrar() -> void:
	for accion in TECLAS:
		if InputMap.has_action(accion):
			continue
		InputMap.add_action(accion)
		var evento := InputEventKey.new()
		evento.physical_keycode = TECLAS[accion]
		InputMap.action_add_event(accion, evento)
