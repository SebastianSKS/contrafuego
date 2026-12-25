class_name Caso
extends RefCounted
## Base de las pruebas. Cada método que empieza por "prueba_" es una prueba.

var arbol: SceneTree
var fallos: PackedStringArray = []
var comprobaciones := 0


func verificar(condicion: bool, mensaje: String) -> void:
	comprobaciones += 1
	if not condicion:
		fallos.append(mensaje)


func verificar_igual(obtenido: Variant, esperado: Variant, mensaje: String) -> void:
	verificar(obtenido == esperado, "%s: se esperaba %s y salió %s" % [mensaje, esperado, obtenido])


func esperar_cuadros(cuantos: int) -> void:
	for i in cuantos:
		await arbol.process_frame
