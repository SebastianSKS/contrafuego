class_name Peticion
extends RefCounted
## Lo que una tropa pide por radio y lo que se hizo con ello. La lleva Mando.

enum Tipo {
	## Los superan o ya cayeron muchos.
	REFUERZO,
	## Tienen enfrente un blindado y nada que le haga daño.
	BLINDADO,
	## Los tienen clavados desde un lugar cubierto.
	FUEGO,
	## Un herido al que nadie llega.
	MEDICO,
	## Un helicóptero encima.
	AEREO,
	## Un vehículo a punto de perderse.
	AVERIA,
	## Atacan un edificio o les quitan un punto, y ahí no hay quien lo defienda.
	DEFENDER,
}
enum Estado {
	ABIERTA,
	## El comandante ya decidió y espera que el jugador lo autorice.
	PROPUESTA,
	EN_CAMINO,
	CUMPLIDA,
	## No se pudo, por ahora: ver motivo.
	NEGADA,
	## Dejó de hacer falta antes de que nadie fuera.
	OLVIDADA,
}

var id := 0
var tipo := Tipo.REFUERZO
var estado := Estado.ABIERTA
var bando := 0
## Dónde están los que piden y, si se sabe, de dónde les pegan. INF si no.
var lugar := Vector2.ZERO
var blanco := Vector2.INF
## Quién llama: una unidad, un herido o un edificio. Y su pelotón, o 0.
var quien := 0
var escuadra := 0
var desde := 0
## Último tick en que todavía hacía falta, y en que cambió de estado.
var vigente := 0
var cambio_en := 0
## Fuerza del enemigo contra la que hay que ir: su gente y sus blindados.
var gente := 0.0
var blindados := 0.0
## La que ya hay de este lado ahí: contra gente (x) y contra blindados (y). Ver Mando.fuerza().
var propia := Vector2.ZERO
## La rama que contestó, o -1.
var rama := -1
var enviados: PackedInt32Array = []
## Qué propone o por qué no puede. Lo dice la interfaz: ver Radio.MOTIVOS.
var motivo := &""
## El jugador contestó que sí a lo que se le propuso.
var autorizada := false
## Tick desde el que cada rama puede volver a decidir sobre ella, y en el que dijo que no. 0 si no lo ha dicho.
var piensa_en: PackedInt32Array = [0, 0, 0]
var nego_en: PackedInt32Array = [0, 0, 0]
## 1 si esa rama ya mandó algo para esto.
var contestaron: PackedInt32Array = [0, 0, 0]
## Tick desde el que se les puede volver a mandar avanzar, y desde el que se puede volver a bombardear.
var empuja_en := 0
var fuego_en := 0


func abierta() -> bool:
	return estado in [Estado.ABIERTA, Estado.PROPUESTA, Estado.EN_CAMINO, Estado.NEGADA]


func resumen() -> Array:
	return [id, tipo, estado, bando, lugar, blanco, quien, escuadra, desde, vigente, cambio_en, gente, blindados,
		propia, rama, enviados, motivo, autorizada, piensa_en, nego_en, contestaron, empuja_en, fuego_en]
