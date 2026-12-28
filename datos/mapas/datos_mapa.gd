class_name DatosMapa
extends Resource
## Un mapa dibujado con texto: cada carácter es una celda de 1 metro.
## Los símbolos válidos están en MapaSim.SIMBOLOS.

@export var nombre: String
## Qué tiene de particular, en una o dos frases.
@export_multiline var descripcion: String
## Con el que lo trazó GeneradorMapas. 0 si está hecho a mano.
@export var numero := 0
@export var inicio_jugador: Vector2i
@export var inicio_enemigo: Vector2i
## Primera celda, arriba a la izquierda, del Puesto de Mando de cada bando.
@export var puesto_jugador: Vector2i
@export var puesto_enemigo: Vector2i
## Centro de cada punto de suministro.
@export var puntos_suministro: PackedVector2Array

## Las del modo por zonas: su nombre y dónde está su punto de control. Cada una abarca lo
## que le quede más cerca caminando. La que tiene tu Puesto es donde empiezas. Se pueden
## poner más o menos de seis. Vacía, Zonas las saca de las bases y los puntos de suministro.
@export var zonas: Dictionary[String, Vector2]

## Nevado: fuera de los caminos se anda más despacio y el agua es hielo. Ver MapaSim.
@export var nieve := false

@export_group("Aspecto")
## Piezas que salen donde hay un árbol, al azar. Repetir una la hace más común.
@export var arboles: PackedStringArray = ["arbol_pino", "arbol_pino", "arbol_ralo", "arbol_ralo", "arbol_ralo",
	"arbol_seco", "arbol_seco", "arbol_seco", "arbol_roble", "arbol_alamo", "arbol_quemado", "arbol_partido"]
## Su luz y su aire. Vacío, cielo cerrado, o nieve si está nevado.
@export var clima: DatosClima
## El agua es de mar y no de río.
@export var mar := false
## Familia de los letreros y anuncios de toda la ciudad (ver VistaCasas.MARCAS). Vacía,
## cada lado lleva las del bando que tiene más cerca.
@export var marcas := ""
## Piezas sueltas: su nombre y, de cada copia, dónde va (x, z) y su giro en grados.
## Solo son dibujo. Lo que deba estorbar lleva debajo celdas "X".
@export var adornos: Dictionary[String, PackedVector3Array]

@export_group("")
@export var filas: PackedStringArray
