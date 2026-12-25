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


func vida_maxima() -> float:
	return zona.get_area() * VIDA_POR_CELDA


func estado() -> Estado:
	if vida <= 0.0:
		return Estado.ESCOMBRO
	return Estado.DANADA if vida < vida_maxima() * PARTE_DANADA else Estado.ENTERA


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
