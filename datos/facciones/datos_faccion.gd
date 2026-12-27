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
## Lo que puede construir, en el orden en que se muestra.
@export var edificios: Array[DatosEdificio]

## Lo que vuela con otro aspecto en este bando: el modelo común y el suyo.
@export var modelos_propios: Dictionary[PackedScene, PackedScene]
## Igual con el retrato de lo que comparten los dos bandos.
@export var retratos_propios: Dictionary[Texture2D, Texture2D]

@export_group("Comandante")
## Con un taller, quiere una camioneta por cada tantos soldados, hasta el máximo.
@export var tropas_por_camioneta := 10
@export var camionetas_maximas := 2


func modelo_de(comun: PackedScene) -> PackedScene:
	return modelos_propios.get(comun, comun)


func retrato_de(comun: Texture2D) -> Texture2D:
	return retratos_propios.get(comun, comun)
