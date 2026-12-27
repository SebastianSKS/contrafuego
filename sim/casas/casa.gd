class_name Casa
extends Construccion
## Una casa del pueblo. No es de nadie. Al caer deja escombro: los soldados pasan
## por encima y se cubren en él, y los vehículos lo rodean.

enum Estado { ENTERA, DANADA, ESCOMBRO }

## Las casas se numeran hacia abajo desde aquí, lejos de los edificios.
const PRIMER_ID := -100000
## Una casa grande aguanta más que una chica.
const VIDA_POR_CELDA := 20.0
## Con menos de esta parte de su vida ya se ve destrozada.
const PARTE_DANADA := 0.6
## Metros desde la pared hasta donde caen los cascotes, y lo que hieren.
const RADIO_CASCOTES := 1.6
const DANO_CASCOTES := 45.0
## Caben la mitad de los que tendrían ventana, hasta este número.
const CUPO_MAXIMO := 8

## Fortificarla: lo que cuesta, lo que tarda un ingeniero y la parte del daño que le entra después.
const COSTO_OBRA := 40
const TICKS_OBRA := 10 * Simulacion.TICKS_POR_SEGUNDO
const DANO_FORTIFICADA := 0.6
## Desde este ancho ya no es casa sino bodega: una sola nave de lámina.
const ANCHO_BODEGA := 10
## Desde este largo, y sin ser bodega, es un edificio de departamentos.
const LARGO_DEPARTAMENTOS := 16
const PISOS_DEPARTAMENTOS := 4

## Ticks de trabajo que lleva la obra que la fortifica. Le sirve a quien la ocupe.
var obra := 0.0

## Las ventanas de cada zona. Se calculan una vez y no son de ninguna partida.
static var _ventanas: Dictionary[Rect2i, PackedVector2Array] = {}


func fortificada() -> bool:
	return obra >= TICKS_OBRA


## Variación fija por posición. De ella salen la forma y el aspecto de cada casa.
static func variante_de(celda: Vector2i) -> int:
	return absi(hash(celda))


static func es_bodega(zona_casa: Rect2i) -> bool:
	return mini(zona_casa.size.x, zona_casa.size.y) >= ANCHO_BODEGA


static func pisos_de(zona_casa: Rect2i) -> int:
	if maxi(zona_casa.size.x, zona_casa.size.y) >= LARGO_DEPARTAMENTOS and not es_bodega(zona_casa):
		return PISOS_DEPARTAMENTOS
	return 2 if es_bodega(zona_casa) else 1 + variante_de(zona_casa.position) % 2


## Las bodegas y las de teja no tienen a dónde subir.
static func techo_plano(zona_casa: Rect2i) -> bool:
	return not es_bodega(zona_casa) \
		and (pisos_de(zona_casa) == PISOS_DEPARTAMENTOS or variante_de(zona_casa.position) / 3 % 4 != 0)


## Si ahora se puede subir: la dañada ya perdió parte del techo.
func con_azotea() -> bool:
	return techo_plano(zona) and estado() == Estado.ENTERA


func vida_maxima() -> float:
	return zona.get_area() * VIDA_POR_CELDA


func estado() -> Estado:
	if vida <= 0.0:
		return Estado.ESCOMBRO
	return Estado.DANADA if vida < vida_maxima() * PARTE_DANADA else Estado.ENTERA


## Metros del centro de cada cara a la que da cada hueco: uno cada dos metros.
static func corrido(ancho: int, hueco: int) -> float:
	return (hueco - (ancho / 2 - 1) / 2.0) * 2.0


## Si en ese hueco de la planta baja va la puerta o el comercio y no una ventana.
static func es_entrada(zona_casa: Rect2i, ancho: int, hueco: int) -> bool:
	return ancho == maxi(zona_casa.size.x, zona_casa.size.y) and hueco == ancho / 4


## Los puntos de la fachada a los que se puede asomar alguien. Los lados van como
## los dibuja VistaCasas: sur, este, norte y oeste.
func ventanas() -> PackedVector2Array:
	if not _ventanas.has(zona):
		var suyas: PackedVector2Array = []
		for lado in 4:
			var ancho := zona.size.x if lado % 2 == 0 else zona.size.y
			var hondo := (zona.size.y if lado % 2 == 0 else zona.size.x) / 2.0 + FACHADA
			for hueco in ancho / 2:
				if not es_entrada(zona, ancho, hueco):
					suyas.append(centro() + Vector2(corrido(ancho, hueco), hondo).rotated(-lado * PI / 2.0))
		_ventanas[zona] = suyas
	return _ventanas[zona]


## Cuántos caben.
func cupo() -> int:
	return mini(ventanas().size() / 2, CUPO_MAXIMO)


## Hacia dónde mira la cara en la que está ese punto.
func hacia_afuera(ventana: Vector2) -> Vector2:
	var desde := (ventana - centro()) / (Vector2(zona.size) / 2.0)
	if absf(desde.x) > absf(desde.y):
		return Vector2(signf(desde.x), 0.0)
	return Vector2(0.0, signf(desde.y))


## Las de un mapa, enteras. El orden no cambia mientras no cambie el mapa.
static func de_mapa(mapa: MapaSim) -> Array[Casa]:
	var todas: Array[Casa] = []
	for zona_casa in mapa.casas:
		var casa := Casa.new()
		casa.id = PRIMER_ID - todas.size()
		casa.zona = zona_casa
		casa.vida = casa.vida_maxima()
		todas.append(casa)
	return todas
