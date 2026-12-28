class_name DatosClima
extends Resource
## La luz, el tono de la imagen y lo que hay en el aire de un lugar. Solo es cómo se ve: ninguna
## regla lo lee. Lo pone en pantalla vista/ambiente/ambiente.gd.

@export var nombre: String

@export_group("Luz")
@export var sol := Color(0.86, 0.88, 0.9)
@export var fuerza_sol := 1.0
## En grados: qué tan alto está y desde dónde alumbra.
@export var altura_sol := 46.0
@export var rumbo_sol := 100.0
## Qué tan marcadas salen las sombras. Con el cielo cerrado, apenas.
@export_range(0.0, 1.0) var sombra := 0.6
@export var cielo := Color(0.62, 0.66, 0.7)
@export var fuerza_cielo := 0.7

@export_group("Tono")
@export var exposicion := 0.9
@export var contraste := 1.05
@export var saturacion := 0.75
## Hacia qué color tiran lo oscuro y lo claro. Blanco los deja igual.
@export var oscuros := Color(0.92, 1.0, 1.08)
@export var claros := Color(1.0, 0.985, 0.94)

@export_group("Aire")
## De 0 a 1: la bruma pegada al suelo.
@export_range(0.0, 1.0) var bruma := 0.0
@export var color_bruma := Color(0.5, 0.53, 0.55)
## Cuánto se lleva el humo por cada metro que sube.
@export var viento := Vector2(0.4, 0.12)
## De 0 a 1: charcos y lodo. Con 0 quedan solo los más hondos.
@export_range(0.0, 1.0) var mojado := 0.3
## Cuántas gotas, pavesas y copos hay a la vez en el aire.
@export var gotas := 0
@export var pavesas := 0
@export var copos := 0
