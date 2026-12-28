class_name Rescoldos
extends Node3D
## Lo que ya estaba cuando llegaste: coches y troncos que siguen ardiendo, con su columna de humo.
## Solo es dibujo. Se apagan si ahí ya no queda nada.

## Metros cuadrados de mapa por cada uno, y cuántos caben.
const TERRENO := 4600.0
const TOPE := 26
## Metros entre uno y otro.
const SEPARACION := 34.0
## Segundos entre una bocanada y otra, y lo que dura cada una.
const PAUSA := 0.36
const DURA := 9.0
const SUBE := 1.9
const COLOR := Color(0.17, 0.162, 0.152, 0.6)
## Metros más allá de lo que se ve en que ya echan humo, para que la columna no brote de golpe.
const HOLGURA := 14.0

var particulas: Particulas
## Cuánto se lleva el humo por cada metro que sube.
var viento := Vector2.ZERO
## {lugar, celda, coche, tipo, a_la_vista}.
var fuegos: Array[Dictionary] = []
var _mapa: MapaSim
var _reloj := 0.0
var _cuenta := 0


## Los coches primero; donde no alcanzan, troncos. Siempre los mismos en cada mapa.
func preparar(mapa: MapaSim, datos: DatosMapa) -> void:
	_mapa = mapa
	var faltan := mini(ceili(mapa.ancho * mapa.alto / TERRENO), TOPE)
	var candidatos: Array[Vector3] = []
	for pieza: String in datos.adornos:
		if pieza.begins_with("coche_"):
			for sitio: Vector3 in datos.adornos[pieza]:
				candidatos.append(Vector3(sitio.x, sitio.y, 1.0))
	_revolver(candidatos)
	var troncos: Array[Vector3] = []
	for y in mapa.alto:
		for x in mapa.ancho:
			if mapa.tipo(Vector2i(x, y)) == MapaSim.Celda.ARBOL and VistaCasas.variante_de(Vector2i(x, y)) % 23 == 0:
				troncos.append(Vector3(x + 0.5, y + 0.5, 0.0))
	_revolver(troncos)
	for sitio in candidatos + troncos:
		if fuegos.size() >= faltan:
			break
		var lugar := Vector2(sitio.x, sitio.y)
		var celda := Vector2i(lugar.floor())
		if not mapa.contiene(celda) or fuegos.any(func(f: Dictionary) -> bool: return f.lugar.distance_to(lugar) < SEPARACION) \
				or lugar.distance_to(Vector2(mapa.inicio_jugador)) < SEPARACION / 2.0:
			continue
		fuegos.append({lugar = lugar, celda = celda, coche = sitio.z > 0.5, tipo = mapa.tipo(celda), a_la_vista = false})


## Los cambia de orden, pero siempre igual.
static func _revolver(sitios: Array[Vector3]) -> void:
	sitios.sort_custom(func(a: Vector3, b: Vector3) -> bool: return hash(a) < hash(b))


## "vista" es lo que abarca la cámara en el suelo, en metros.
func actualizar(vista: Rect2, delta: float) -> void:
	_reloj += delta
	if _reloj < PAUSA:
		return
	_reloj = 0.0
	_cuenta += 1
	var cerca := vista.grow(HOLGURA)
	for fuego in fuegos:
		var se_ve: bool = cerca.has_point(fuego.lugar) and _mapa.tipo(fuego.celda) == fuego.tipo
		if se_ve and not fuego.a_la_vista:
			# La columna ya venía de antes.
			for i in roundi(DURA / PAUSA) - 1:
				_humear(fuego, (i + 1.0) * PAUSA / DURA)
		fuego.a_la_vista = se_ve
		if se_ve:
			_humear(fuego, 0.0)
			if fuego.coche:
				for i in 2:
					particulas.llama(Vector3(fuego.lugar.x + randf_range(-0.8, 0.8), 0.55, fuego.lugar.y + randf_range(-0.5, 0.5)), randf_range(0.5, 0.9), randf_range(0.7, 1.5))
			elif _cuenta % 2 == 0:
				particulas.llama(Vector3(fuego.lugar.x + randf_range(-0.2, 0.2), 0.0, fuego.lugar.y + randf_range(-0.2, 0.2)), 0.7, randf_range(0.4, 0.8))


func _humear(fuego: Dictionary, edad: float) -> void:
	var grueso := 1.0 if fuego.coche else 0.62
	var base := Vector3(fuego.lugar.x + randf_range(-0.3, 0.3), 1.0 if fuego.coche else 0.5, fuego.lugar.y + randf_range(-0.3, 0.3))
	particulas.bocanada(base + Vector3(viento.x, 1.0, viento.y) * SUBE * DURA * edad, DURA, COLOR,
		0.45 * grueso, randf_range(1.9, 2.7) * grueso, SUBE, 0.0, Vector3.ZERO, 2.5, edad)
