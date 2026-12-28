class_name SenalesZonas
extends Control
## Por dónde vienen las oleadas y los contraataques: una flecha roja en el lugar o, si queda
## fuera de la pantalla, en la orilla y apuntando hacia allá.

const COLOR := Color(0.87, 0.18, 0.12)
## Lo que ocupan los paneles: arriba e izquierda, abajo y derecha. Ahí la flecha no se vería.
const MARGEN := Vector2(90, 200)
const MARGEN_FINAL := Vector2(400, 190)
## Segundos que sigue la flecha después de que llegaron.
const DURA := 6.0
const LETRA := 18

## Cada señal: {lugar, texto}.
var senales: Array[Dictionary] = []
var _simulacion: Simulacion
var _camara: CamaraRts
## Las que acaban de llegar: {lugar, texto, hasta}, en ticks.
var _recientes: Array[Dictionary] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func preparar(simulacion: Simulacion, camara: CamaraRts) -> void:
	_simulacion = simulacion
	_camara = camara


func actualizar() -> void:
	var zonas := _simulacion.zonas
	if not zonas.activa:
		return
	senales.clear()
	for zona in zonas.lista:
		if zona.viene != Vector2.INF:
			_recordar("viene", {lugar = zona.viene, texto = "Oleada %d" % (zona.oleada + 1)})
	if not zonas.contraataque.is_empty():
		_recordar("contra", {lugar = zonas.contraataque.desde, texto = "Contraataque"})
	_recientes = _recientes.filter(func(r: Dictionary) -> bool:
		return _simulacion.tick <= r.hasta and zonas.fase == Zonas.Fase.ATAQUE)
	for reciente in _recientes:
		senales.append(reciente)
	queue_redraw()


## Mientras esté avisada se renueva; después dura un poco más.
func _recordar(cual: String, senal: Dictionary) -> void:
	_recientes = _recientes.filter(func(r: Dictionary) -> bool: return r.cual != cual)
	senal.cual = cual
	senal.hasta = _simulacion.tick + roundi(DURA * Simulacion.TICKS_POR_SEGUNDO)
	_recientes.append(senal)


func _draw() -> void:
	var fuerza := 0.88 + 0.12 * sin(Time.get_ticks_msec() / 160.0)
	for senal in senales:
		var lugar: Vector2 = senal.lugar
		var punto := _camara.unproject_position(Vector3(lugar.x, 0.0, lugar.y))
		var campo := Rect2(MARGEN, size - MARGEN - MARGEN_FINAL)
		var centro := campo.get_center()
		var hacia := Vector2.DOWN
		var donde := punto - Vector2(0, 34)
		if not campo.has_point(punto):
			hacia = centro.direction_to(punto)
			var cabe := campo.size / 2.0
			donde = centro + hacia * minf(cabe.x / maxf(absf(hacia.x), 0.001), cabe.y / maxf(absf(hacia.y), 0.001))
		_flecha(donde, hacia, Color(COLOR, fuerza))
		var ancho := Estilo.NEGRITA.get_string_size(senal.texto, HORIZONTAL_ALIGNMENT_LEFT, -1, LETRA).x
		var base := donde - hacia * 46.0 + Vector2(-ancho / 2.0, 6.0)
		draw_string_outline(Estilo.NEGRITA, base, senal.texto, HORIZONTAL_ALIGNMENT_LEFT, -1, LETRA, 6, Color(0, 0, 0, 0.8))
		draw_string(Estilo.NEGRITA, base, senal.texto, HORIZONTAL_ALIGNMENT_LEFT, -1, LETRA, COLOR.lightened(0.45))


func _flecha(punta: Vector2, hacia: Vector2, color: Color) -> void:
	var lado := hacia.orthogonal()
	var forma: PackedVector2Array = [punta + hacia * 20.0, punta - hacia * 18.0 + lado * 25.0, punta - hacia * 7.0,
		punta - hacia * 18.0 - lado * 25.0]
	draw_colored_polygon(forma, color)
	forma.append(forma[0])
	draw_polyline(forma, Color(0, 0, 0, 0.8), 2.0, true)
