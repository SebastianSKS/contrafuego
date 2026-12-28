extends Control
## Con F4 muestra por qué cada soldado elegido está donde está: el punto que
## cuida, hasta dónde puede alejarse de él y el motivo de su última decisión.

const COLOR := Color(1.0, 0.9, 0.5)
const TAMANO_LETRA := 13
const LADOS := 32

## {soldado, ancla, borde, motivo}, todo en la pantalla.
var _notas: Array[Dictionary] = []


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed(&"ver_decisiones"):
		visible = not visible


func actualizar(simulacion: Simulacion, elegidas: Seleccion, camara: Camera3D, fraccion: float) -> void:
	_notas.clear()
	if visible:
		for id in elegidas.ids():
			var unidad := simulacion.unidad(id)
			if unidad:
				_anotar(simulacion, unidad, camara, fraccion)
	queue_redraw()


func notas() -> Array[Dictionary]:
	return _notas


func _anotar(simulacion: Simulacion, unidad: Unidad, camara: Camera3D, fraccion: float) -> void:
	var lugar := VistaUnidades.lugar_visible(unidad, fraccion)
	var borde: PackedVector2Array = []
	for i in LADOS + 1:
		var punto := unidad.ancla + Vector2.from_angle(TAU * i / LADOS) \
			* (Iniciativa.RADIO if unidad.iniciativa else IASoldado.RADIO)
		borde.append(camara.unproject_position(Vector3(punto.x, 0.0, punto.y)))
	_notas.append({
		soldado = camara.unproject_position(Vector3(lugar.x, 0.0, lugar.y)),
		ancla = camara.unproject_position(Vector3(unidad.ancla.x, 0.0, unidad.ancla.y)),
		borde = borde,
		motivo = "Patrulla: %s" % Patrullas.texto(simulacion, unidad) if unidad.patrulla else _motivo(unidad),
	})


func _motivo(unidad: Unidad) -> String:
	if unidad.mantener:
		return "Mantiene la posición"
	if unidad.tarea:
		match unidad.tarea.tipo:
			Orden.Tipo.MOVER:
				return "Obedece: mover"
			Orden.Tipo.REPLEGAR:
				return "Obedece: replegarse"
			Orden.Tipo.ENTRAR:
				return "Obedece: entrar a la casa"
			Orden.Tipo.REPARAR:
				return "Obedece: reparar el puente"
			Orden.Tipo.FORTIFICAR_CASA:
				return "Obedece: fortificar la casa"
			Orden.Tipo.SUBIR:
				return "Obedece: subir al transporte"
			Orden.Tipo.BAJAR:
				return "Obedece: bajar a su tropa"
			Orden.Tipo.ARRASTRAR:
				return "Obedece: llevar al herido"
			Orden.Tipo.ATENDER:
				return "Obedece: atender al herido"
			Orden.Tipo.AVANZAR when not unidad.tarea.desviada:
				return "Obedece: avanzar"
			Orden.Tipo.ATACAR when not unidad.tarea.desviada:
				return "Obedece: atacar"
	return ("En una azotea" if unidad.en_azotea else "Dentro de una casa") if unidad.dentro else unidad.motivo


func _draw() -> void:
	var letra := get_theme_default_font()
	for nota in _notas:
		draw_polyline(nota.borde, Color(COLOR, 0.35), 1.0)
		draw_line(nota.soldado, nota.ancla, Color(COLOR, 0.8), 1.5)
		draw_circle(nota.ancla, 3.0, COLOR)
		var donde: Vector2 = nota.soldado + Vector2(14.0, 8.0)
		draw_string_outline(letra, donde, nota.motivo, HORIZONTAL_ALIGNMENT_LEFT, -1,
			TAMANO_LETRA, 5, Color.BLACK)
		draw_string(letra, donde, nota.motivo, HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANO_LETRA, COLOR)
