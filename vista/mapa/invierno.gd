class_name Invierno
extends Node3D
## Las huellas de quien pasa por la nieve. Solo dibuja: que en ella se ande más despacio lo decide
## MapaSim, y la luz y los copos los pone Ambiente.

## Puntos por metro del dibujo de las huellas.
const DETALLE := 4
## Metros que se avanza entre una pisada y otra.
const ZANCADA := 0.55
const HUELLA_VEHICULO := 0.3
## Del centro de un vehículo a cada rodada.
const RODADA := 0.95
## Segundos entre un envío a la tarjeta gráfica y otro.
const INTERVALO := 0.15

var _imagen: Image
var _textura: ImageTexture
var _ultimas: Dictionary[int, Vector2] = {}
var _lados: Dictionary[int, float] = {}
var _sucia := false
var _reloj := 0.0


## Pinta de nieve casas, muros y árboles, o los deja como siempre.
static func cubrir(si: bool) -> void:
	RenderingServer.global_shader_parameter_set(&"nieve", 1.0 if si else 0.0)


func preparar(mapa: MapaSim, suelo: VistaMapa) -> void:
	_imagen = Image.create_empty(mapa.ancho * DETALLE, mapa.alto * DETALLE, false, Image.FORMAT_L8)
	_textura = ImageTexture.create_from_image(_imagen)
	suelo.poner_huellas(_textura)


func actualizar(simulacion: Simulacion, delta: float) -> void:
	for unidad in simulacion.unidades:
		if unidad.dentro or not VistaUnidades.la_ve_el_jugador(simulacion, unidad):
			# Al volver a verlo no se traza una línea desde donde se perdió.
			_ultimas.erase(unidad.id)
			continue
		var antes: Vector2 = _ultimas.get(unidad.id, unidad.posicion)
		var paso := unidad.posicion - antes
		if paso.length() < (HUELLA_VEHICULO if unidad.datos.es_vehiculo else ZANCADA):
			if not _ultimas.has(unidad.id):
				_ultimas[unidad.id] = unidad.posicion
			continue
		_ultimas[unidad.id] = unidad.posicion
		var de_lado := paso.normalized().orthogonal()
		if unidad.datos.es_vehiculo:
			for lado: float in [-RODADA, RODADA]:
				_pisar(unidad.posicion + de_lado * lado, 2)
		else:
			_lados[unidad.id] = -_lados.get(unidad.id, 1.0)
			_pisar(unidad.posicion + de_lado * 0.16 * _lados[unidad.id], 1)
	_reloj += delta
	if _sucia and _reloj >= INTERVALO:
		_reloj = 0.0
		_sucia = false
		_textura.update(_imagen)


func _pisar(lugar: Vector2, tamano: int) -> void:
	_imagen.fill_rect(Rect2i(Vector2i(lugar * DETALLE), Vector2i(tamano, tamano)), Color.WHITE)
	_sucia = true


func pisado(lugar: Vector2) -> bool:
	return _imagen.get_pixelv(Vector2i(lugar * DETALLE)).r > 0.5
