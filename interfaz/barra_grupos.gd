class_name BarraGrupos
extends Control
## Al pie de la pantalla, siempre en el mismo lugar: los grupos del 1 al 9 y el botón
## para formar uno con los elegidos.

## Clic en un grupo. Si "sumar", se agrega a los elegidos.
signal llamar(numero: int, sumar: bool)
signal formar(numero: int)

const TAMANO := Vector2(70.0, 52.0)
const HUECO := 6.0
const LADO_ICONO := 42.0
const LETRA := 14

## De cada grupo con gente: {numero, icono, vida, cuantos, heridos, fuego, elegido}.
var grupos: Array[Dictionary] = []
## El primer número libre, o 0 si ya no hay o no hay nadie elegido.
var libre := 0
var _senalado := -1
## El de siempre, el del señalado y el de los elegidos.
var _fondos: Array[StyleBoxFlat] = [Estilo.placa(Estilo.COLOR_PANEL, Estilo.COLOR_BORDE),
	Estilo.placa(Estilo.COLOR_CASILLA, Estilo.HUESO), Estilo.placa(Estilo.COLORES_BOTON[&"pressed"][0], Estilo.AMARILLO)]
## Segundos para volver a mirar cómo están, si siguen elegidos los mismos.
var _falta := 0.0
var _elegidos: PackedInt32Array = []


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_exited.connect(func() -> void: _senalar(-1))


func actualizar(simulacion: Simulacion, seleccion: Seleccion, delta: float) -> void:
	_falta -= delta
	if _falta > 0.0 and _elegidos == seleccion.ids():
		return
	_falta = FichasTropa.INTERVALO
	_elegidos = seleccion.ids()
	var nuevos: Array[Dictionary] = []
	var sin_usar := 0
	for numero in range(1, 10):
		var grupo := _resumir(simulacion, seleccion, numero)
		if not grupo.is_empty():
			nuevos.append(grupo)
		elif sin_usar == 0:
			sin_usar = numero
	if seleccion.esta_vacia():
		sin_usar = 0
	if nuevos == grupos and sin_usar == libre:
		return
	grupos = nuevos
	libre = sin_usar
	custom_minimum_size = Vector2(_cuantos() * (TAMANO.x + HUECO) - HUECO, TAMANO.y)
	# Anclada al centro: se ensancha hacia los dos lados.
	offset_left = -custom_minimum_size.x / 2.0
	offset_right = custom_minimum_size.x / 2.0
	visible = _cuantos() > 0
	queue_redraw()


## Vacío si no le queda nadie.
static func _resumir(simulacion: Simulacion, seleccion: Seleccion, numero: int) -> Dictionary:
	var ids := seleccion.grupo(numero)
	if ids.is_empty():
		return {}
	var de_pie: Array[Unidad] = []
	var fuego := false
	var elegido := false
	for id in ids:
		var unidad := simulacion.unidad(id)
		if unidad:
			de_pie.append(unidad)
			fuego = fuego or EstadoTropa.le_tiran(simulacion, unidad)
			elegido = elegido or seleccion.contiene(id)
	for pasajero in simulacion.a_bordo:
		if ids.has(pasajero.id):
			de_pie.append(pasajero)
	var heridos := simulacion.heridos.filter(func(u: Unidad) -> bool: return ids.has(u.id)).size()
	if de_pie.is_empty() and heridos == 0:
		return {}
	var vida := 0.0
	var veces: Dictionary[Texture2D, int] = {}
	var icono: Texture2D = null
	for unidad in de_pie:
		vida += unidad.vida / unidad.datos.vida / de_pie.size()
		veces[unidad.datos.icono] = veces.get(unidad.datos.icono, 0) + 1
		if icono == null or veces[unidad.datos.icono] > veces[icono]:
			icono = unidad.datos.icono
	return {numero = numero, icono = icono, vida = snappedf(vida, 0.01), cuantos = de_pie.size(),
		heridos = heridos, fuego = fuego, elegido = elegido}


func _cuantos() -> int:
	return grupos.size() + int(libre > 0)


func lugar_de(cual: int) -> Rect2:
	return Rect2(Vector2(cual * (TAMANO.x + HUECO), 0.0), TAMANO)


func _en(punto: Vector2) -> int:
	for i in _cuantos():
		if lugar_de(i).has_point(punto):
			return i
	return -1


func _senalar(cual: int) -> void:
	if cual != _senalado:
		_senalado = cual
		queue_redraw()


func _get_tooltip(punto: Vector2) -> String:
	var cual := _en(punto)
	if cual == -1:
		return ""
	if cual == grupos.size():
		return "Formar el grupo %d con los elegidos (Ctrl + %d)" % [libre, libre]
	var grupo := grupos[cual]
	return "Grupo %d: %d en pie%s%s\n\nClic, o tecla %d: elegirlo\nDos veces: ir ahí\nMayús + clic: sumarlo\nCtrl + %d: cambiarlo por los elegidos" % [
		grupo.numero, grupo.cuantos, ", heridos: %d" % grupo.heridos if grupo.heridos else "",
		". Le disparan" if grupo.fuego else "", grupo.numero, grupo.numero]


func _gui_input(evento: InputEvent) -> void:
	if evento is InputEventMouseMotion:
		_senalar(_en(evento.position))
	var boton := evento as InputEventMouseButton
	if boton == null or boton.button_index not in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		return
	accept_event()
	var cual := _en(boton.position)
	if cual == -1 or not boton.pressed or boton.button_index != MOUSE_BUTTON_LEFT:
		return
	if cual == grupos.size():
		formar.emit(libre)
	else:
		llamar.emit(grupos[cual].numero, boton.shift_pressed)


func _draw() -> void:
	var letra := get_theme_default_font()
	for i in _cuantos():
		var lugar := lugar_de(i)
		var elegido: bool = i < grupos.size() and grupos[i].elegido
		draw_style_box(_fondos[2 if elegido else int(i == _senalado)], lugar)
		if i == grupos.size():
			draw_string(letra, lugar.position + Vector2(0.0, 22.0), "+", HORIZONTAL_ALIGNMENT_CENTER, TAMANO.x, 22)
			draw_string(letra, lugar.position + Vector2(0.0, 41.0), "Grupo %d" % libre, HORIZONTAL_ALIGNMENT_CENTER, TAMANO.x, LETRA)
			continue
		var grupo := grupos[i]
		if grupo.icono:
			draw_texture_rect(grupo.icono, Rect2(lugar.position + Vector2(16.0, 2.0), Vector2.ONE * LADO_ICONO), false)
		draw_string(Estilo.NEGRITA, lugar.position + Vector2(8.0, 18.0), str(grupo.numero), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Estilo.AMARILLO)
		draw_string(letra, lugar.position + Vector2(0.0, 40.0), str(grupo.cuantos), HORIZONTAL_ALIGNMENT_RIGHT, TAMANO.x - 5.0, LETRA)
		# Rojo: hay un herido por salvar. Ámbar: le disparan.
		if grupo.heridos or grupo.fuego:
			draw_circle(lugar.position + Vector2(TAMANO.x - 9.0, 9.0), 4.5,
				EstadoTropa.COLOR_PELIGRO if grupo.heridos else EstadoTropa.COLOR_FUEGO, true, -1.0, true)
		FichasTropa.barra(self, Rect2(lugar.position + Vector2(5.0, 45.0), Vector2(TAMANO.x - 10.0, 4.0)), grupo.vida)
