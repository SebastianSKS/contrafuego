class_name PuntoSuministro
extends RefCounted
## Lugar del mapa que da suministros al bando que lo domina.

const NADIE := -1
const RADIO := 6.0
## Segundos que tarda un solo soldado en tomar un punto que no es de nadie.
const DURACION := 12.0
## Cada compañero suma la mitad de lo que hace el primero, hasta este número.
const MANOS_MAXIMAS := 3

var lugar: Vector2
var bando := NADIE
## De -1 a 1: 1 lo domina el bando 0 por completo y -1 el bando 1. Tomar un
## punto ajeno pasa por el 0, así que cuesta el doble que uno libre.
var dominio := 0.0
## Hay soldados de los dos bandos: nadie avanza.
var disputado := false
## Tick en que cambió de dueño por última vez.
var tomado_en := -1000000


func contiene(punto: Vector2) -> bool:
	return punto.distance_squared_to(lugar) <= RADIO * RADIO


## Avanza "segundos" con esos soldados dentro. "capturan" son los que saben tomar
## puntos y "presentes" todos los que pueden estorbar. Devuelve si cambió de dueño.
func avanzar(capturan: Array[int], presentes: Array[int], segundos: float) -> bool:
	disputado = presentes[0] > 0 and presentes[1] > 0
	if disputado:
		return false
	var antes := bando
	var paso := segundos / DURACION
	for quien in 2:
		if capturan[quien] > 0:
			var manos := 1.0 + 0.5 * (mini(capturan[quien], MANOS_MAXIMAS) - 1)
			dominio = clampf(dominio + _signo(quien) * paso * manos, -1.0, 1.0)
			if absf(dominio) == 1.0 and signf(dominio) == _signo(quien):
				bando = quien
			elif bando == 1 - quien and dominio * _signo(quien) >= 0.0:
				bando = NADIE
			return bando != antes
	# Sin nadie tomándolo, vuelve poco a poco a como estaba.
	dominio = move_toward(dominio, 0.0 if bando == NADIE else _signo(bando), paso)
	return false


static func _signo(de_bando: int) -> float:
	return 1.0 if de_bando == 0 else -1.0
