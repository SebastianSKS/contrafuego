extends Control
## Tropas de cada bando a lo largo de la partida. Al pasar el cursor dice cuántas había.

const TEXTO := Color(1.0, 1.0, 1.0, 0.95)
const TEXTO_SUAVE := Color(1.0, 1.0, 1.0, 0.62)
const REJILLA := Color(1.0, 1.0, 1.0, 0.1)
const FONDO := Color(0.05, 0.07, 0.08)
const LETRA := 14
## Hueco para los números de la izquierda, el nombre de cada línea y los minutos.
const MARGENES := {izquierda = 32.0, arriba = 18.0, derecha = 78.0, abajo = 24.0}
## Minutos entre marcas: la primera que no pase de seis marcas.
const PASOS_MINUTOS: Array[float] = [0.5, 1.0, 2.0, 5.0, 10.0, 15.0, 30.0, 60.0]
const NOMBRES: PackedStringArray = ["Tú", "Enemigo"]

var _informe: Informe
var _colores: Array[Color] = []
var _tope := 10
var _senalada := -1


func preparar(informe: Informe, colores: Array[Color]) -> void:
	_informe = informe
	_colores = colores
	_tope = 10
	for muestra in informe.muestras:
		_tope = maxi(_tope, ceili(maxi(muestra[1], muestra[2]) / 10.0) * 10)
	mouse_exited.connect(func() -> void: _senalar(-1))
	queue_redraw()


func _gui_input(evento: InputEvent) -> void:
	if evento is InputEventMouseMotion and _informe:
		var cerca := -1
		for i in _informe.muestras.size():
			if cerca == -1 or absf(_punto(i, 0).x - evento.position.x) < absf(_punto(cerca, 0).x - evento.position.x):
				cerca = i
		_senalar(cerca)


func _senalar(cual: int) -> void:
	_senalada = cual
	queue_redraw()


## Lo que dice al señalar esa muestra.
func leyenda(cual: int) -> PackedStringArray:
	var muestra: Array = _informe.muestras[cual]
	var lineas: PackedStringArray = [reloj(muestra[0]), "Tú: %d" % muestra[1], "Enemigo: %d" % muestra[2]]
	for momento in _informe.momentos:
		if momento.edificio and momento.tick <= muestra[0] and momento.tick > muestra[0] - Informe.TICKS_ENTRE_MUESTRAS:
			lineas.append("%s: %s" % ["Perdiste" if momento.bando == ControlOrdenes.BANDO else "El enemigo perdió", momento.edificio])
	return lineas


static func reloj(tick: int) -> String:
	var segundos := tick / Simulacion.TICKS_POR_SEGUNDO
	return "%d:%02d" % [segundos / 60, segundos % 60]


func _marco() -> Rect2:
	return Rect2(MARGENES.izquierda, MARGENES.arriba, size.x - MARGENES.izquierda - MARGENES.derecha,
		size.y - MARGENES.arriba - MARGENES.abajo)


func _x(tick: float) -> float:
	var marco := _marco()
	var primero: int = _informe.muestras[0][0]
	var dura: int = maxi(_informe.muestras[-1][0] - primero, 1)
	return marco.position.x + marco.size.x * (tick - primero) / dura


func _y(cuantos: float) -> float:
	return _marco().end.y - _marco().size.y * cuantos / _tope


func _punto(cual: int, bando: int) -> Vector2:
	var muestra: Array = _informe.muestras[cual]
	return Vector2(_x(muestra[0]), _y(muestra[1 + bando]))


func _draw() -> void:
	if _informe == null or _informe.muestras.size() < 2:
		return
	var fuente := get_theme_default_font()
	var marco := _marco()
	for i in 3:
		var valor := _tope * i / 2
		draw_line(Vector2(marco.position.x, _y(valor)), Vector2(marco.end.x, _y(valor)), REJILLA, 1.0)
		draw_string(fuente, Vector2(0, _y(valor) + 5), str(valor), HORIZONTAL_ALIGNMENT_RIGHT,
			marco.position.x - 8, LETRA, TEXTO_SUAVE)
	var primero: int = _informe.muestras[0][0]
	var ultimo: int = _informe.muestras[-1][0]
	var por_minuto := 60.0 * Simulacion.TICKS_POR_SEGUNDO
	var paso: float = PASOS_MINUTOS[-1]
	for posible in PASOS_MINUTOS:
		if (ultimo - primero) / por_minuto / posible <= 6.0:
			paso = posible
			break
	var marca := ceilf(primero / por_minuto / paso) * paso
	while marca * por_minuto <= ultimo:
		draw_string(fuente, Vector2(_x(marca * por_minuto) - 30, size.y - 4), reloj(roundi(marca * por_minuto)),
			HORIZONTAL_ALIGNMENT_CENTER, 60, LETRA, TEXTO_SUAVE)
		marca += paso
	# Un triángulo arriba por cada edificio perdido.
	for momento in _informe.momentos:
		if momento.edificio:
			var x := _x(momento.tick)
			draw_colored_polygon([Vector2(x - 5, 2), Vector2(x + 5, 2), Vector2(x, 11)], _colores[momento.bando])
	var finales: Array[float] = []
	for bando in 2:
		var linea: PackedVector2Array = []
		for i in _informe.muestras.size():
			linea.append(_punto(i, bando))
		draw_polyline(linea, _colores[bando], 2.0, true)
		draw_circle(linea[-1], 6.0, FONDO)
		draw_circle(linea[-1], 4.0, _colores[bando])
		finales.append(linea[-1].y)
	# El nombre va junto al final de su línea; si se encimarían, se separan.
	var hueco := LETRA + 4.0 - absf(finales[0] - finales[1])
	if hueco > 0.0:
		var arriba := 0 if finales[0] <= finales[1] else 1
		finales[arriba] -= hueco / 2.0
		finales[1 - arriba] += hueco / 2.0
	for bando in 2:
		draw_string(fuente, Vector2(marco.end.x + 10, finales[bando] + 5), NOMBRES[bando],
			HORIZONTAL_ALIGNMENT_LEFT, -1, LETRA, TEXTO)
	if _senalada != -1:
		_dibujar_senal(fuente, marco)


func _dibujar_senal(fuente: Font, marco: Rect2) -> void:
	var x := _punto(_senalada, 0).x
	draw_line(Vector2(x, marco.position.y), Vector2(x, marco.end.y), TEXTO_SUAVE, 1.0)
	for bando in 2:
		draw_circle(_punto(_senalada, bando), 6.0, FONDO)
		draw_circle(_punto(_senalada, bando), 4.0, _colores[bando])
	var lineas := leyenda(_senalada)
	var ancho := 0.0
	for linea in lineas:
		ancho = maxf(ancho, fuente.get_string_size(linea, HORIZONTAL_ALIGNMENT_LEFT, -1, LETRA).x)
	var caja := Rect2(x + 10, marco.position.y, ancho + 16, lineas.size() * 19 + 10)
	if caja.end.x > size.x:
		caja.position.x = x - 10 - caja.size.x
	draw_rect(caja, Color(FONDO.lightened(0.12), 0.97))
	for i in lineas.size():
		draw_string(fuente, caja.position + Vector2(8, 19 + i * 19), lineas[i],
			HORIZONTAL_ALIGNMENT_LEFT, -1, LETRA, TEXTO)
