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

@export_group("Comandante")
## Con un taller, quiere una camioneta por cada tantos soldados, hasta el máximo.
@export var tropas_por_camioneta := 10
@export var camionetas_maximas := 2
