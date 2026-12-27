class_name Frente
extends RefCounted
## De quién es cada parte del terreno, para pintarlo en el suelo y en el minimapa. Cada
## lugar es de la bandera o base más próxima. Es solo dibujo: usa lo que el jugador ya sabe.

## Metros por lado de cada píxel.
const ESCALA := 4
## Metros en los que se desvanece el color al llegar a tierra de otro, o de nadie.
const ORILLA := 14.0
## Más lejos que esto de cualquier bandera o base, no es de nadie.
const ALCANCE := 75.0
## Segundos entre una revisión y otra. Solo se vuelve a pintar si algo cambió de manos.
const INTERVALO := 0.5

## Medio gris, de nadie; blanco, del jugador; negro, del rival.
var textura: ImageTexture
var _ancho: int
var _alto: int
var _falta := 0.0
## Con lo que se pintó la última vez: [lugar, bando] de cada bandera y base.
var _duenos: Array[Array] = []


func _init(mapa: MapaSim) -> void:
	_ancho = ceili(float(mapa.ancho) / ESCALA)
	_alto = ceili(float(mapa.alto) / ESCALA)
	textura = ImageTexture.create_from_image(_pintar([]))


## Devuelve si se volvió a pintar.
func actualizar(simulacion: Simulacion, delta: float) -> bool:
	_falta -= delta
	if _falta > 0.0:
		return false
	_falta = INTERVALO
	if simulacion.zonas.activa:
		return _pintar_zonas(simulacion)
	var ahora: Array[Array] = []
	for punto in simulacion.economia.puntos:
		ahora.append([punto.lugar, punto.bando])
	for edificio in simulacion.edificios:
		if edificio.vida > 0.0 and (edificio.datos.es_nucleo or edificio.datos.avanzada or Fortines.es_fortin(edificio) and Fortines.es_apoyo(edificio)) \
				and VistaEdificios.lo_conoce_el_jugador(edificio):
			ahora.append([edificio.centro(), edificio.bando])
	if ahora == _duenos:
		return false
	_duenos = ahora
	textura.update(_pintar(ahora))
	return true


## Por zonas no hay que adivinar: cada celda es de quien tenga la suya.
func _pintar_zonas(simulacion: Simulacion) -> bool:
	var ahora: Array[Array] = []
	var tono: PackedByteArray = []
	for zona in simulacion.zonas.lista:
		ahora.append([zona.lugar, zona.estado])
		tono.append({Zona.Estado.PROPIA: 255, Zona.Estado.CERRADA: 128}.get(zona.estado, 0))
	if ahora == _duenos:
		return false
	_duenos = ahora
	var mapa := simulacion.mapa
	var datos: PackedByteArray = []
	datos.resize(_ancho * _alto)
	for y in _alto:
		for x in _ancho:
			datos[y * _ancho + x] = tono[mapa.zona_de[mini(y * ESCALA, mapa.alto - 1) * mapa.ancho + mini(x * ESCALA, mapa.ancho - 1)]]
	textura.update(Image.create_from_data(_ancho, _alto, false, Image.FORMAT_R8, datos))
	return true


## De -1, del rival, a 1, del jugador.
func dominio_en(lugar: Vector2) -> float:
	return _dominio(lugar, _duenos)


static func _dominio(lugar: Vector2, duenos: Array[Array]) -> float:
	var cerca: PackedFloat32Array = [ALCANCE, ALCANCE, ALCANCE]
	for dueno in duenos:
		# El último lugar es el de los que no son de nadie.
		var de: int = dueno[1] if dueno[1] >= 0 else 2
		cerca[de] = minf(cerca[de], lugar.distance_to(dueno[0]))
	var mio := clampf((minf(cerca[1], cerca[2]) - cerca[0]) / ORILLA, 0.0, 1.0)
	var suyo := clampf((minf(cerca[0], cerca[2]) - cerca[1]) / ORILLA, 0.0, 1.0)
	return mio - suyo


func _pintar(duenos: Array[Array]) -> Image:
	var datos: PackedByteArray = []
	datos.resize(_ancho * _alto)
	for y in _alto:
		for x in _ancho:
			datos[y * _ancho + x] = roundi(127.5 + 127.5 * _dominio((Vector2(x, y) + Vector2(0.5, 0.5)) * ESCALA, duenos))
	return Image.create_from_data(_ancho, _alto, false, Image.FORMAT_R8, datos)
