class_name DatosFaccion
extends Resource

@export var nombre: String
@export var color: Color
## Su color, más vivo, para que se lea en una gráfica sobre fondo oscuro.
@export var color_grafica: Color
## En qué se distingue, en una frase. Se dice al empezar.
@export var descripcion: String
## Con lo que empieza. Los soldados iniciales son los primeros que recluta.
@export var puesto: DatosEdificio
## Suministros con los que empieza: le debe quedar lo mismo que al otro después de su primer pelotón.
@export var suministros_iniciales := 200
## Lo que puede construir, en el orden en que se muestra.
@export var edificios: Array[DatosEdificio]

## Lo que vuela con otro aspecto en este bando: el modelo común y el suyo.
@export var modelos_propios: Dictionary[PackedScene, PackedScene]
## Igual con el retrato de lo que comparten los dos bandos.
@export var retratos_propios: Dictionary[Texture2D, Texture2D]

## Los que saltan cuando este bando pide paracaidistas.
@export var paracaidistas: Array[DatosUnidad]
## A quiénes puede designar al frente de cada rama, tres por rama: ver Mando.
@export var oficiales: Array[DatosOficial]
## Cómo se llaman sus pelotones en la radio, en el orden en que salen.
@export var indicativos: PackedStringArray

@export_group("Comandante")
## Con un taller, quiere una camioneta por cada tantos soldados, hasta el máximo.
@export var tropas_por_camioneta := 10
@export var camionetas_maximas := 2

@export_group("Por zonas")
## Con quién defiende y ataca en ese modo, en orden y repitiéndose. Los vehículos, del más
## ligero al más pesado: traen uno mejor con cada zona que se les toma.
## En ese modo empieza con estos pelotones: con uno solo la primera zona no se podía tomar.
@export var pelotones_de_zonas: Array[DatosEscuadra]
@export var tropa_de_zonas: Array[DatosUnidad]
@export var vehiculos_de_zonas: Array[DatosUnidad]


func modelo_de(comun: PackedScene) -> PackedScene:
	return modelos_propios.get(comun, comun)


## El nombre del que salió después de "turno" pelotones. Cuando se acaban, vuelve a empezar: "Faro 2".
func indicativo(turno: int) -> String:
	var vuelta := floori(float(turno) / indicativos.size())
	return indicativos[turno % indicativos.size()] + (" %d" % (vuelta + 1) if vuelta else "")


func retrato_de(comun: Texture2D) -> Texture2D:
	return retratos_propios.get(comun, comun)
