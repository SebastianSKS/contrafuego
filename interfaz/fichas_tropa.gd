class_name FichasTropa
extends Control
## Una tarjeta por elegido, con su icono, vida, rango y estado. Si son muchos, una por
## tipo con cuántos hay y cuántos están mal.

## Clic en una tarjeta: quedarse solo con estos.
signal elegir(ids: PackedInt32Array)
## Mayús + clic: sacarlos de los elegidos.
signal quitar(ids: PackedInt32Array)
## Clic derecho: llevar la cámara con ellos.
signal centrar(ids: PackedInt32Array)

const TAMANO := Vector2(86.0, 62.0)
const HUECO := 6.0
const POR_FILA := 8
## Con más elegidos que esto se juntan por tipo.
const SUELTAS := 16
const LADO_ICONO := 36.0
const COLOR_FICHA := Color(0.13, 0.17, 0.18, 0.95)
const COLOR_SENALADA := Color(0.2, 0.27, 0.29, 0.95)
const COLOR_GALON := Color(1.0, 0.82, 0.3)
## Segundos entre una revisión y otra.
const INTERVALO := 0.1
## Con menos de esta parte de su vida cuenta como "mal".
const MAL := 0.6

## De cada tarjeta: {ids, icono, vida, texto, color, rango, cuantos, ayuda}.
var fichas: Array[Dictionary] = []
var _senalada := -1
## Segundos para volver a mirar cómo están, si siguen elegidos los mismos.
var _falta := 0.0
var _de_quienes: PackedInt32Array = []


func _ready() -> void:
	mouse_exited.connect(func() -> void: _senalar(-1))


func actualizar(simulacion: Simulacion, seleccion: Seleccion, delta: float) -> void:
	_falta -= delta
	if _falta > 0.0 and _de_quienes == seleccion.ids():
		return
	_falta = INTERVALO
	_de_quienes = seleccion.ids()
	var unidades: Array[Unidad] = []
	for id in seleccion.ids():
		unidades.append(simulacion.unidad(id))
	var nuevas := _sueltas(simulacion, unidades) if unidades.size() <= SUELTAS else _por_tipo(simulacion, unidades)
	if nuevas == fichas:
		return
	fichas = nuevas
	var filas := ceili(float(fichas.size()) / POR_FILA)
	custom_minimum_size = Vector2(mini(fichas.size(), POR_FILA), filas) * (TAMANO + Vector2.ONE * HUECO) - Vector2.ONE * HUECO
	queue_redraw()


func _sueltas(simulacion: Simulacion, unidades: Array[Unidad]) -> Array[Dictionary]:
	var salen: Array[Dictionary] = []
	for unidad in unidades:
		var estado := EstadoTropa.de(simulacion, unidad)
		var quien := unidad.datos.nombre if unidad.datos.es_vehiculo \
			else "%s, %s" % [Escalafon.tratamiento(unidad), unidad.datos.nombre.to_lower()]
		salen.append({ids = PackedInt32Array([unidad.id]), icono = unidad.datos.icono, vida = snappedf(unidad.vida / unidad.datos.vida, 0.01),
			texto = estado.texto, color = estado.color, rango = unidad.rango, cuantos = 0,
			ayuda = "%s\nVida: %d de %d. %s" % [quien, ceili(unidad.vida), unidad.datos.vida, estado.texto]})
	return salen


func _por_tipo(simulacion: Simulacion, unidades: Array[Unidad]) -> Array[Dictionary]:
	var de_tipo: Dictionary[DatosUnidad, Dictionary] = {}
	for unidad in unidades:
		if not de_tipo.has(unidad.datos):
			de_tipo[unidad.datos] = {ids = PackedInt32Array(), vida = 0.0, mal = 0, fuego = 0}
		var suma := de_tipo[unidad.datos]
		var llena := unidad.vida / unidad.datos.vida
		suma.ids.append(unidad.id)
		suma.vida += llena
		suma.mal += int(llena < MAL)
		suma.fuego += int(EstadoTropa.le_tiran(simulacion, unidad) or unidad.esta_suprimida())
	var salen: Array[Dictionary] = []
	for datos in de_tipo:
		var suma := de_tipo[datos]
		var cuantos: int = suma.ids.size()
		var texto := "En calma"
		var color := EstadoTropa.COLOR_NORMAL
		if suma.fuego:
			texto = "%d bajo fuego" % suma.fuego
			color = EstadoTropa.COLOR_FUEGO
		elif suma.mal:
			texto = "%d mal" % suma.mal
			color = EstadoTropa.COLOR_PELIGRO
		salen.append({ids = suma.ids, icono = datos.icono, vida = snappedf(suma.vida / cuantos, 0.01), texto = texto, color = color,
			rango = 0, cuantos = cuantos, ayuda = "%d %s\nCon poca vida: %d. Bajo fuego: %d" % [cuantos,
			datos.nombre if cuantos == 1 else datos.nombre_plural, suma.mal, suma.fuego]})
	return salen


func lugar_de(cual: int) -> Rect2:
	return Rect2(Vector2(cual % POR_FILA, floorf(float(cual) / POR_FILA)) * (TAMANO + Vector2.ONE * HUECO), TAMANO)


func ficha_en(punto: Vector2) -> int:
	for i in fichas.size():
		if lugar_de(i).has_point(punto):
			return i
	return -1


func _senalar(cual: int) -> void:
	if cual != _senalada:
		_senalada = cual
		queue_redraw()


func _get_tooltip(punto: Vector2) -> String:
	var cual := ficha_en(punto)
	return "" if cual == -1 else fichas[cual].ayuda + "\n\nClic: elegir solo esto\nMayús + clic: quitar\nClic derecho: ir ahí"


func _gui_input(evento: InputEvent) -> void:
	if evento is InputEventMouseMotion:
		_senalar(ficha_en(evento.position))
	var boton := evento as InputEventMouseButton
	if boton == null or boton.button_index not in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		return
	accept_event()
	var cual := ficha_en(boton.position)
	if cual == -1 or not boton.pressed:
		return
	if boton.button_index == MOUSE_BUTTON_RIGHT:
		centrar.emit(fichas[cual].ids)
	elif boton.shift_pressed:
		quitar.emit(fichas[cual].ids)
	else:
		elegir.emit(fichas[cual].ids)


func _draw() -> void:
	var letra := get_theme_default_font()
	for i in fichas.size():
		var ficha := fichas[i]
		var lugar := lugar_de(i)
		draw_rect(lugar, COLOR_SENALADA if i == _senalada else COLOR_FICHA)
		if ficha.icono:
			draw_texture_rect(ficha.icono, Rect2(lugar.position + Vector2(6.0, 2.0), Vector2.ONE * LADO_ICONO), false)
		if ficha.cuantos:
			draw_string(letra, lugar.position + Vector2(46.0, 27.0), str(ficha.cuantos), HORIZONTAL_ALIGNMENT_LEFT, -1, 20)
		for galon in ficha.rango:
			var pico := lugar.position + Vector2(66.0, 9.0 + 6.0 * galon)
			draw_polyline([pico + Vector2(-7.0, 5.0), pico, pico + Vector2(7.0, 5.0)], COLOR_GALON, 2.2, true)
		barra(self, Rect2(lugar.position + Vector2(5.0, 39.0), Vector2(TAMANO.x - 10.0, 5.0)), ficha.vida)
		draw_string(letra, lugar.position + Vector2(5.0, 57.0), ficha.texto, HORIZONTAL_ALIGNMENT_LEFT,
			TAMANO.x - 8.0, 12, ficha.color)


static func barra(lienzo: Control, lugar: Rect2, llena: float) -> void:
	lienzo.draw_rect(lugar, Color(0.03, 0.04, 0.04))
	lienzo.draw_rect(Rect2(lugar.position, Vector2(lugar.size.x * clampf(llena, 0.0, 1.0), lugar.size.y)), EstadoTropa.color_de_vida(llena))
