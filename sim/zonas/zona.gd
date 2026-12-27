class_name Zona
extends RefCounted
## Una de las zonas del modo por zonas. Qué le pasa lo decide Zonas.

enum Estado {
	## Con niebla y sin paso.
	CERRADA,
	## La que se está atacando.
	ATACADA,
	PROPIA,
	## Fue del jugador y un contraataque se la quitó.
	PERDIDA,
}

var nombre: String
## Su punto de control. En la zona de la base del jugador no hay: ahí cuidas el Puesto.
var lugar: Vector2
## Lugar en Economia.puntos, o -1.
var punto := -1
var estado := Estado.CERRADA
var vecinas: PackedInt32Array = []
## Por dónde puede llegar el enemigo.
var entradas: PackedVector2Array = []
## Quienes la cuidan, y quienes vienen por ella.
var defensores: PackedInt32Array = []
var atacantes: PackedInt32Array = []
## Los que sobran tras echar al jugador: se van por donde llegaron.
var se_van: PackedInt32Array = []
## Ya cayeron sus defensores: desde aquí cuenta el punto.
var limpia := false
## Los últimos ya salieron de su escondite.
var rematan := false
## Ticks aguantados en el punto, y los que lleva solo.
var avance := 0
## Ticks que quedan para acomodarse antes de que cuente.
var tregua := 0
var sola := 0
## Hay de los dos bandos en el punto: el contador espera.
var en_disputa := false
## Oleadas que ya llegaron, y por dónde viene la que está avisada. INF si ninguna.
var oleada := 0
var viene := Vector2.INF
var vino := Vector2.INF
## Ticks que lleva peleando la oleada que llegó.
var peleando := 0
## Ticks que el enemigo lleva solo en el punto de una zona propia.
var asedio := 0


func es_del_rival() -> bool:
	return estado != Estado.PROPIA


func resumen() -> Array:
	return [estado, defensores, atacantes, se_van, limpia, rematan, avance, tregua, sola, en_disputa, oleada, viene, vino, asedio, peleando]
