class_name SenalesRadio
extends Control
## En el mapa: quién está pidiendo ayuda por radio y por dónde le va llegando. Si queda fuera
## de la pantalla, la señal se pega a la orilla y apunta hacia allá.

const LADO := 34.0
const ICONO := 22.0
## Lo que ocupan los paneles: izquierda y arriba, derecha y abajo. Ahí la señal no se vería.
const MARGEN := Vector2(350, 112)
const MARGEN_FINAL := Vector2(410, 190)
const FONDO := Color(0.045, 0.045, 0.043, 0.92)
## Más cerca que esto del lugar, ya llegaron: no hace falta la línea.
const YA_LLEGO := 9.0
## Metros sobre el suelo, para no tapar a quien llama.
const ALTURA := 4.5

var _simulacion: Simulacion
var _camara: CamaraRts
## Dónde quedó cada señal de este dibujo, para que dos del mismo lugar no se encimen.
var _puestas: Array[Rect2] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func preparar(simulacion: Simulacion, camara: CamaraRts) -> void:
	_simulacion = simulacion
	_camara = camara


func actualizar() -> void:
	visible = _simulacion.mando.escucha[ControlOrdenes.BANDO]
	if visible:
		queue_redraw()


## Las que se señalan: las que siguen abiertas.
static func abiertas(simulacion: Simulacion) -> Array[Peticion]:
	return simulacion.mando.peticiones.filter(func(p: Peticion) -> bool: return p.bando == ControlOrdenes.BANDO and p.abierta())


func _draw() -> void:
	if _camara == null:
		return
	_puestas.clear()
	for cual in abiertas(_simulacion):
		var color: Color = Radio.respuesta(_simulacion, cual).color.lightened(0.15)
		if cual.estado == Peticion.Estado.EN_CAMINO:
			_trazar_camino(cual, color)
		_senalar(cual, color)


func _en_pantalla(lugar: Vector2, alto := 0.0) -> Vector2:
	return _camara.unproject_position(Vector3(lugar.x, alto, lugar.y))


## De donde vienen los que mandó el comandante hasta donde los esperan.
func _trazar_camino(cual: Peticion, color: Color) -> void:
	var grupos: Dictionary[int, Array] = {}
	for unidad in _simulacion.mando.enviados(_simulacion, cual):
		grupos.get_or_add(Mando.numero_de(unidad), []).append(unidad)
	for numero in grupos:
		var suyos: Array[Unidad] = []
		suyos.assign(grupos[numero])
		var desde := Maniobra.centro_de(suyos)
		if desde.distance_to(cual.lugar) > YA_LLEGO:
			draw_dashed_line(_en_pantalla(desde, 0.3), _en_pantalla(cual.lugar, 0.3), Color(color, 0.75), 2.0, 9.0)


func _senalar(cual: Peticion, color: Color) -> void:
	var punto := _en_pantalla(cual.lugar, ALTURA)
	while _puestas.any(func(r: Rect2) -> bool: return r.has_point(punto)):
		punto.x += LADO + 6.0
	_puestas.append(Rect2(punto - Vector2.ONE * LADO / 2.0, Vector2.ONE * LADO))
	var campo := Rect2(MARGEN, size - MARGEN - MARGEN_FINAL)
	var urge := cual.estado in [Peticion.Estado.ABIERTA, Peticion.Estado.PROPUESTA]
	var pulso := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 190.0) if urge else 0.0
	var marco := Rect2(-Vector2.ONE * LADO / 2.0, Vector2.ONE * LADO).grow(2.0 * pulso)
	if campo.has_point(punto):
		marco.position += punto
		draw_colored_polygon([punto + Vector2(-6.0, LADO / 2.0), punto + Vector2(6.0, LADO / 2.0), punto + Vector2(0.0, LADO / 2.0 + 9.0)], color)
	else:
		var centro := campo.get_center()
		var hacia := centro.direction_to(punto)
		var cabe := campo.size / 2.0
		var donde := centro + hacia * minf(cabe.x / maxf(absf(hacia.x), 0.001), cabe.y / maxf(absf(hacia.y), 0.001))
		marco.position += donde
		var punta := donde + hacia * (LADO / 2.0 + 16.0)
		var lado := hacia.orthogonal() * 8.0
		draw_colored_polygon([punta, punta - hacia * 11.0 + lado, punta - hacia * 11.0 - lado], color)
		punto = donde
	draw_rect(marco, FONDO)
	draw_rect(marco, color, false, 2.0 + pulso)
	draw_texture_rect(Radio.ICONOS[cual.tipo], Rect2(punto - Vector2.ONE * ICONO / 2.0, Vector2.ONE * ICONO), false, color.lightened(0.35))
